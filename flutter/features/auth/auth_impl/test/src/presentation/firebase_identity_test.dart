import 'dart:async';

import 'package:auth_api/auth_api.dart';
import 'package:auth_impl/src/data/firebase_identity_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Auth extends Mock implements FirebaseAuth;

class _User extends Mock implements User;

class _Functions extends Mock implements FirebaseFunctions;

class _Callable extends Mock implements HttpsCallable;

class _Result extends Mock implements HttpsCallableResult<Object?>;

class _Firestore extends Mock implements FirebaseFirestore;

// Firebase platform boundary test double.
// ignore: subtype_of_sealed_class
class _Document extends Mock implements DocumentReference<Map<String, dynamic>>;

// Firebase platform boundary test double.
// ignore: subtype_of_sealed_class
class _Snapshot extends Mock implements DocumentSnapshot<Map<String, dynamic>>;

class _Metadata extends Mock implements SnapshotMetadata;

void main() {
  late _Auth auth;
  late _Functions functions;
  late _Callable callable;
  late _Firestore firestore;
  late _Document doc;
  late StreamController<DocumentSnapshot<Map<String, dynamic>>> snapshots;
  late StreamController<User?> users;
  late FirebaseIdentityService service;
  Map<String, dynamic> response(String role) => {
    'uid': 'uid',
    'deploymentId': 'p24-development',
    'status': 'active',
    'role': role,
    'shopIds': role == 'staff' ? <String>['shop-a'] : <String>[],
    'profile': role == 'customer'
        ? {'displayName': 'Existing Customer', 'phone': ''}
        : null,
  };
  _Result result(Map<String, dynamic> data) {
    final value = _Result();
    when(() => value.data).thenReturn(data);
    return value;
  }

  void snapshot(String role, {bool cached = false}) {
    final value = _Snapshot();
    final metadata = _Metadata();
    when(() => value.exists).thenReturn(true);
    when(() => value.metadata).thenReturn(metadata);
    when(() => metadata.isFromCache).thenReturn(cached);
    when(value.data).thenReturn({
      'status': 'active',
      'role': role,
      'shopIds': role == 'staff' ? <String>['shop-a'] : <String>[],
      'displayName': 'Existing Customer',
      'phone': '',
    });
    snapshots.add(value);
  }

  setUp(() {
    auth = _Auth();
    functions = _Functions();
    callable = _Callable();
    firestore = _Firestore();
    doc = _Document();
    snapshots = StreamController.broadcast(sync: true);
    users = StreamController.broadcast(sync: true);
    final user = _User();
    when(() => user.uid).thenReturn('uid');
    when(() => auth.currentUser).thenReturn(user);
    when(() => auth.authStateChanges()).thenAnswer((_) => users.stream);
    when(() => functions.httpsCallable('identitySession')).thenReturn(callable);
    when(() => callable.call<Object?>())
        .thenAnswer((_) async => result(response('customer')));
    when(() => firestore.doc('users/uid')).thenReturn(doc);
    when(() => doc.snapshots(includeMetadataChanges: true))
        .thenAnswer((_) => snapshots.stream);
    service = FirebaseIdentityService(
      auth: auth,
      firestore: firestore,
      functions: functions,
    );
  });
  tearDown(() async {
    await service.dispose();
    await snapshots.close();
    await users.close();
  });

  test(
    'restore resolves role online and cached authority hides the previous role',
    () async {
      expect(await service.restore(), isTrue);
      expect(service.current?.role, IdentityRole.customer);
      snapshot('customer', cached: true);
      expect(service.current, isNull);
      snapshot('customer');
      await Future<void>.delayed(Duration.zero);
      expect(service.current?.uid, 'uid');
    },
  );

  test('promotion clears Customer state before Staff resolution; removal restores profile with same UID', () async {
    await service.restore();
    final pending = Completer<HttpsCallableResult<Object?>>();
    when(() => callable.call<Object?>()).thenAnswer((_) => pending.future);
    snapshot('staff');
    expect(service.current, isNull);
    pending.complete(result(response('staff')));
    await Future<void>.delayed(Duration.zero);
    expect(service.current?.role, IdentityRole.staff);
    expect(service.current?.displayName, isEmpty);
    when(() => callable.call<Object?>())
        .thenAnswer((_) async => result(response('customer')));
    snapshot('customer');
    await Future<void>.delayed(Duration.zero);
    expect(service.current?.uid, 'uid');
    expect(service.current?.displayName, 'Existing Customer');
  });

  test('editing role alone resolves Owner without a revision bump', () async {
    await service.restore();
    when(() => callable.call<Object?>())
        .thenAnswer((_) async => result(response('owner')));
    snapshot('owner');
    expect(service.current, isNull);
    await Future<void>.delayed(Duration.zero);
    expect(service.current?.role, IdentityRole.owner);
  });

  test('sign-out during role resolution discards the late response', () async {
    await service.restore();
    final pending = Completer<HttpsCallableResult<Object?>>();
    when(() => callable.call<Object?>()).thenAnswer((_) => pending.future);
    final refreshing = service.refresh();
    when(() => auth.signOut()).thenAnswer((_) async {});
    await service.signOut();
    pending.complete(result(response('owner')));
    await refreshing;
    expect(service.current, isNull);
  });

  test(
    'network failure never restores cached privileged authorization',
    () async {
      await service.restore();
      when(() => callable.call<Object?>()).thenThrow(
        FirebaseFunctionsException(code: 'unavailable', message: 'offline'),
      );
      expect(await service.restore(), isFalse);
      expect(service.current, isNull);
    },
  );
}
