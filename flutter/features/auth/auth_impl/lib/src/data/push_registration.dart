import 'dart:async';
import 'dart:math';

import 'package:auth_api/auth_api.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

typedef InstallationIdStorage = ({
  Future<String?> Function() read,
  Future<void> Function(String) write,
});

/// The registration ID stays between the FCM plugin and the trusted backend.
/// The local random installation identifier is reused across account switches.
class PushRegistration {
  new(this._session, this._functions, this._storage);

  final IdentitySession? Function() _session;
  final FirebaseFunctions Function() _functions;
  final InstallationIdStorage? _storage;
  final _announcements = StreamController<ShopAnnouncement>.broadcast();
  final _seen = <String>{};
  StreamSubscription<String>? _tokenRefresh;
  StreamSubscription<RemoteMessage>? _foreground;
  StreamSubscription<RemoteMessage>? _opened;
  Future<void> _tail = Future.value();
  bool _disposed = false;

  Stream<ShopAnnouncement> get announcements => _announcements.stream;

  bool get _eligible =>
      _session()?.role == IdentityRole.customer &&
      _session()?.marketingEnabled == true;

  bool get _ios => defaultTargetPlatform == TargetPlatform.iOS;

  void _observe() {
    _tokenRefresh ??= FirebaseMessaging.instance.onTokenRefresh.listen(
      (_) => unawaited(synchronize()),
      onError: (Object _) {},
    );
    _foreground ??= FirebaseMessaging.onMessage.listen(
      (message) => _receive(message, opened: false),
    );
    _opened ??= FirebaseMessaging.onMessageOpenedApp.listen(
      (message) => _receive(message, opened: true),
    );
  }

  ShopAnnouncement? _announcement(
    RemoteMessage message, {
    required bool opened,
  }) {
    if (!_eligible || message.data['notificationType'] != 'shop_announcement') {
      return null;
    }
    final shopId = message.data['shopId'];
    final broadcastId = message.data['broadcastId'];
    if (shopId is! String || broadcastId is! String) return null;
    return ShopAnnouncement(
      shopId: shopId,
      broadcastId: broadcastId,
      opened: opened,
    );
  }

  void _receive(RemoteMessage message, {required bool opened}) {
    if (_disposed) return;
    final announcement = _announcement(message, opened: opened);
    if (announcement == null) return;
    if (!opened) {
      if (!_seen.add(announcement.broadcastId)) return;
      if (_seen.length > 100) _seen.remove(_seen.first);
    }
    _announcements.add(announcement);
  }

  Future<ShopAnnouncement?> initialAnnouncement() async {
    if (_storage == null) return null;
    try {
      final message = await FirebaseMessaging.instance.getInitialMessage();
      return message == null ? null : _announcement(message, opened: true);
    } on Exception {
      return null;
    }
  }

  Future<String?> _installation({required bool create}) async {
    final storage = _storage;
    if (storage == null) return null;
    final existing = await storage.read();
    if (existing != null || !create) return existing;
    final random = Random.secure();
    final value = List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    await storage.write(value);
    return value;
  }

  Future<void> _call(String operation, Map<String, dynamic> data) async {
    await _functions()
        .httpsCallable(
          'followerAction',
          options: HttpsCallableOptions(timeout: const Duration(seconds: 8)),
        )
        .call<Object?>({'operation': operation, 'data': data});
  }

  Future<bool> synchronize({bool requestPermission = false}) async {
    final actor = _session()?.uid;
    if (actor == null || _disposed || _storage == null) return false;
    final result = _tail.then((_) async {
      if (_disposed || _session()?.uid != actor) return false;
      try {
        if (!_eligible) {
          // Current role/preference is enforced server-side for every device.
          // Keep same-account bindings so restoration works while they are offline.
          await _detach(accountSwitchOnly: true);
          return false;
        }
        _observe();
        final messaging = FirebaseMessaging.instance;
        final settings = requestPermission
            ? await messaging.requestPermission()
            : await messaging.getNotificationSettings();
        if (settings.authorizationStatus != AuthorizationStatus.authorized &&
            settings.authorizationStatus != AuthorizationStatus.provisional) {
          await _detach();
          return false;
        }
        if (_session()?.uid != actor || !_eligible) return false;
        await messaging.setAutoInitEnabled(true);
        // APNs registration may complete shortly after the permission prompt.
        if (_ios) {
          for (var attempt = 0; attempt < 3; attempt++) {
            if (await messaging.getAPNSToken() != null) break;
            if (_session()?.uid != actor || !_eligible) return false;
            await Future<void>.delayed(const Duration(milliseconds: 300));
          }
          if (await messaging.getAPNSToken() == null) return false;
        }
        final token = await messaging.getToken();
        if (token == null || _session()?.uid != actor || !_eligible) {
          return false;
        }
        final installationId = await _installation(create: true);
        if (installationId == null ||
            _session()?.uid != actor ||
            !_eligible ||
            _disposed) {
          return false;
        }
        await _call('registerInstallation', {
          'installationId': installationId,
          'registrationId': token,
          'platform': _ios ? 'ios' : 'android',
        });
        return true;
      } on Exception {
        // Delivery setup is recoverable on resume or token refresh. Keep
        // provider errors and registration identifiers out of telemetry.
        return false;
      }
    });
    _tail = result.then<void>((_) {});
    return await result;
  }

  Future<void> _detach({bool accountSwitchOnly = false}) async {
    final installationId = await _installation(create: false);
    if (installationId != null) {
      await _call('deactivateInstallation', {
        'installationId': installationId,
        if (accountSwitchOnly) 'accountSwitchOnly': true,
      });
    }
  }

  /// Called before Firebase Auth signs out, while the backend can authenticate
  /// the installation deactivation. Retire local FCM registration as well.
  Future<void> signOut() async {
    if (_storage == null) return;
    final work = _tail.then((_) async {
      try {
        await _detach();
      } on Exception {
        // Account switching reconciles the retained installation identifier.
      }
      try {
        final messaging = FirebaseMessaging.instance;
        await messaging.setAutoInitEnabled(false);
        if (!_ios || await messaging.getAPNSToken() != null) {
          await messaging.deleteToken();
        }
      } on Exception {
        // A disconnected device cannot guarantee provider unsubscription.
      }
      _seen.clear();
    });
    _tail = work;
    await work;
  }

  Future<void> dispose() async {
    _disposed = true;
    await _tokenRefresh?.cancel();
    await _foreground?.cancel();
    await _opened?.cancel();
    await _announcements.close();
  }
}
