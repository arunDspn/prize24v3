import 'dart:async';

import 'package:auth_api/auth_api.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Firebase manages provider tokens. Business authority is resolved online.
class FirebaseIdentityService implements IdentityService {
  new({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  }) : _authOverride = auth,
       _firestoreOverride = firestore,
       _functionsOverride = functions;

  final FirebaseAuth? _authOverride;
  final FirebaseFirestore? _firestoreOverride;
  final FirebaseFunctions? _functionsOverride;
  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;
  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;
  FirebaseFunctions get _functions =>
      _functionsOverride ??
      FirebaseFunctions.instanceFor(region: 'asia-south1');
  final _controller = StreamController<IdentitySession?>.broadcast();
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _authorization;
  StreamSubscription<User?>? _authChanges;
  Future<void>? _googleInitialization;
  int _epoch = 0;
  int _resolution = 0;
  bool _disposed = false;
  IdentitySession? _current;

  @override
  IdentitySession? get current => _current;
  @override
  Stream<IdentitySession?> get changes => _controller.stream;

  void _publish(IdentitySession? value) {
    if (_disposed) return;
    _current = value;
    _controller.add(value);
  }

  void _observeAuth() {
    _authChanges ??= _auth.authStateChanges().listen((user) {
      if (user == null) {
        _epoch++;
        _resolution++;
        unawaited(_authorization?.cancel());
        _authorization = null;
        _publish(null);
      }
    });
  }

  @override
  Future<bool> restore() async {
    _observeAuth();
    if (_auth.currentUser == null) return false;
    try {
      await refresh();
      _watchAuthorization();
      return current != null;
    } on Exception {
      _publish(null);
      // Keep the Firebase session so the user can retry verification online.
      return false;
    }
  }

  @override
  Future<bool> signIn(IdentityProvider provider) async {
    _observeAuth();
    try {
      if (provider == IdentityProvider.google) {
        final options = Firebase.app().options;
        if (defaultTargetPlatform == TargetPlatform.iOS &&
            options.iosClientId == null) {
          throw FirebaseAuthException(code: 'provider-not-configured');
        }
        _googleInitialization ??= GoogleSignIn.instance.initialize(
          clientId: options.iosClientId,
        );
        await _googleInitialization;
        final account = await GoogleSignIn.instance.authenticate();
        final token = account.authentication.idToken;
        if (token == null) {
          throw FirebaseAuthException(code: 'missing-google-id-token');
        }
        await _auth.signInWithCredential(
          GoogleAuthProvider.credential(idToken: token),
        );
      } else {
        await _auth.signInWithProvider(AppleAuthProvider());
      }
      _epoch++;
      await refresh();
      _watchAuthorization();
      return current != null;
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) return false;
      rethrow;
    } on FirebaseAuthException catch (error) {
      if ([
        'canceled',
        'web-context-canceled',
        'user-cancelled',
      ].contains(error.code)) {
        return false;
      }
      rethrow;
    }
  }

  void _watchAuthorization() {
    unawaited(_authorization?.cancel());
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    final epoch = _epoch;
    _authorization = _firestore
        .doc('access/$uid')
        .snapshots(includeMetadataChanges: true)
        .listen(
          (snapshot) {
            if (epoch != _epoch || _auth.currentUser?.uid != uid) return;
            final revision = snapshot.data()?['revision'];
            if (snapshot.metadata.isFromCache ||
                !snapshot.exists ||
                snapshot.data()?['status'] != 'active') {
              _resolution++;
              _publish(null);
            } else if (revision != current?.revision) {
              // Hide the prior role before resolving its replacement.
              _publish(null);
              unawaited(refresh().catchError((Object _) => _publish(null)));
            }
          },
          onError: (Object _) {
            if (epoch == _epoch) {
              _resolution++;
              _publish(null);
            }
          },
        );
  }

  @override
  Future<void> refresh() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      _publish(null);
      return;
    }
    final epoch = _epoch;
    final resolution = ++_resolution;
    _publish(null);
    final response = await _functions
        .httpsCallable('identitySession')
        .call<Object?>();
    if (_disposed ||
        epoch != _epoch ||
        resolution != _resolution ||
        _auth.currentUser?.uid != uid) {
      return;
    }
    final data = Map<String, dynamic>.from(response.data! as Map);
    if (data['uid'] != uid ||
        data['deploymentId'] != 'p24-development' ||
        data['status'] != 'active') {
      throw FirebaseAuthException(code: 'invalid-authorization-response');
    }
    final role = IdentityRole.values.byName(data['role'] as String);
    final profile = data['profile'] as Map?;
    _publish(
      IdentitySession(
        uid: uid,
        role: role,
        revision: data['revision'] as int,
        shopIds: List<String>.unmodifiable(data['shopIds'] as List),
        displayName: profile?['displayName'] as String? ?? '',
        phone: profile?['phone'] as String? ?? '',
      ),
    );
  }

  @override
  Future<Map<String, dynamic>> execute(
    String operation,
    Map<String, dynamic> data,
  ) async {
    try {
      final result = await _functions
          .httpsCallable('identityAction')
          .call<Object?>({'operation': operation, 'data': data});
      return Map<String, dynamic>.from(result.data! as Map);
    } on FirebaseFunctionsException catch (error) {
      if (['permission-denied', 'unauthenticated'].contains(error.code)) {
        _publish(null);
        unawaited(refresh().catchError((Object _) => _publish(null)));
      }
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>> directory({
    String? cursor,
    bool members = false,
  }) async {
    final result = await _functions
        .httpsCallable('identityDirectory')
        .call<Object?>({
          'section': members ? 'members' : 'shops',
          'cursor': ?cursor,
        });
    return Map<String, dynamic>.from(result.data! as Map);
  }

  @override
  Future<void> signOut() async {
    _epoch++;
    _resolution++;
    _publish(null);
    await _authorization?.cancel();
    _authorization = null;
    await _auth.signOut();
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    _epoch++;
    await _authorization?.cancel();
    await _authChanges?.cancel();
    await _controller.close();
  }
}
