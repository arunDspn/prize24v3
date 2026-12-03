import 'dart:io';

import 'package:auth_impl/src/data/store/auth_token_store.dart';
import 'package:auth_impl/src/data/store/secure_auth_token_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../support/fakes.dart';

void main() {
  group('SecureAuthTokenStore', () {
    late InMemoryAppStorage storage;
    late AuthTokenStore store;

    setUp(() {
      storage = InMemoryAppStorage();
      store = SecureAuthTokenStore(FakeStorageProvider(storage));
    });

    test('writes the refresh token BEFORE the access token', () async {
      await store.save(accessToken: 'a1', refreshToken: 'r1');

      // If the process dies between the two writes, this ordering leaves a
      // live refresh token with a stale access token -- recoverable on the
      // next 401. The opposite ordering leaves a usable access token and a
      // dead refresh token, stranding the session with no way back.
      expect(storage.writes.map((w) => w.$1), [
        SecureAuthTokenStore.refreshTokenKey,
        SecureAuthTokenStore.accessTokenKey,
      ]);
    });

    test('round-trips a saved pair', () async {
      await store.save(accessToken: 'a1', refreshToken: 'r1');

      final stored = await store.read();

      expect(stored.accessToken, 'a1');
      expect(stored.refreshToken, 'r1');
      expect(stored.canRefresh, isTrue);
      expect(await store.readAccessToken(), 'a1');
    });

    test('reports missing values as null rather than throwing', () async {
      final stored = await store.read();

      expect(stored.accessToken, isNull);
      expect(stored.refreshToken, isNull);
      expect(stored.canRefresh, isFalse);
    });

    test('canRefresh is false for an empty refresh token', () {
      const stored = StoredTokens(accessToken: 'a1', refreshToken: '');

      expect(stored.canRefresh, isFalse);
    });

    test('clear removes the tokens and the session kind', () async {
      await store.save(accessToken: 'a1', refreshToken: 'r1');
      storage.deletes.clear();

      await store.clear();

      expect(storage.values, isEmpty);
      expect(storage.deletes, [
        SecureAuthTokenStore.accessTokenKey,
        SecureAuthTokenStore.refreshTokenKey,
        SecureAuthTokenStore.sessionKindKey,
      ]);
    });

    test('a guest session reads back as a guest', () async {
      await store.save(accessToken: 'a1', refreshToken: 'r1', guest: true);

      expect((await store.read()).isGuest, isTrue);
    });

    test('a full session replaces a stored guest kind', () async {
      await store.save(accessToken: 'a1', refreshToken: 'r1', guest: true);
      await store.save(accessToken: 'a2', refreshToken: 'r2');

      expect((await store.read()).isGuest, isFalse);
    });

    test('tokens with no stored kind are not a guest session', () async {
      storage.values[SecureAuthTokenStore.refreshTokenKey] = 'r1';

      expect((await store.read()).isGuest, isFalse);
    });

    test('rotate replaces the pair and keeps the session kind', () async {
      await store.save(accessToken: 'a1', refreshToken: 'r1', guest: true);

      final rotated = await store.rotate(
        presented: 'r1',
        accessToken: 'a2',
        refreshToken: 'r2',
      );

      final stored = await store.read();
      expect(rotated, isTrue);
      expect(stored.accessToken, 'a2');
      expect(stored.refreshToken, 'r2');
      expect(stored.isGuest, isTrue);
    });

    test('rotate writes nothing after the session was cleared', () async {
      await store.save(accessToken: 'a1', refreshToken: 'r1');
      // Not awaited: the rotation is queued behind a sign-out in progress.
      final cleared = store.clear();

      final rotated = await store.rotate(
        presented: 'r1',
        accessToken: 'a2',
        refreshToken: 'r2',
      );
      await cleared;

      expect(rotated, isFalse);
      expect(storage.values, isEmpty);
    });

    test('rotate writes nothing after another session was saved', () async {
      await store.save(accessToken: 'a1', refreshToken: 'r1');
      final saved = store.save(accessToken: 'b1', refreshToken: 's1');

      final rotated = await store.rotate(
        presented: 'r1',
        accessToken: 'a2',
        refreshToken: 'r2',
      );
      await saved;

      final stored = await store.read();
      expect(rotated, isFalse);
      expect(stored.accessToken, 'b1');
      expect(stored.refreshToken, 's1');
    });

    test('StoredTokens.toString never leaks bearer material', () {
      const stored = StoredTokens(accessToken: 'a1', refreshToken: 'r1');

      expect(stored.toString(), isNot(contains('a1')));
      expect(stored.toString(), isNot(contains('r1')));
      expect(stored.toString(), contains('redacted'));
    });
  });

  group('single writer of the token keys', () {
    // Two uncoordinated writers of `access_token`/`refresh_token` is how a
    // rotated refresh token gets lost: whichever writer runs last wins, and
    // nothing enforces the write ordering asserted above. These tests make
    // "exactly one owner" a structural fact rather than a code-review
    // question.

    /// Every `.dart` file under `lib/` that is neither the token store nor
    /// the composition root.
    ///
    /// `auth_global_module.dart` is exempt because wiring is not writing: it
    /// names `StorageProvider` once, to hand it to the store's constructor.
    /// Something has to, and that is exactly the one place it should happen.
    Future<List<(String, String)>> otherLibSources() async {
      const exempt = {
        'secure_auth_token_store.dart',
        'auth_global_module.dart',
      };

      final result = <(String, String)>[];
      await for (final entity in Directory('lib').list(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        if (exempt.any(entity.path.endsWith)) continue;
        result.add((entity.path, await entity.readAsString()));
      }
      return result;
    }

    test('no other file passes a token key to a storage call', () async {
      // Deliberately narrow: it matches `getString('access_token')`,
      // `setString('refresh_token', ...)`, `remove('access_token')` and the
      // `key: 'access_token'` named-argument form -- the shapes that
      // actually touch storage. It does *not* match `data['access_token']`,
      // which is a JSON wire field of the same name and none of this
      // contract's business.
      final storageCall = RegExp(
        r"""(?:getString|setString|remove)\s*\(\s*['"](?:access|refresh)_token['"]"""
        r"""|key:\s*['"](?:access|refresh)_token['"]""",
      );

      final offenders = [
        for (final (path, source) in await otherLibSources())
          if (storageCall.hasMatch(source)) path,
      ];

      expect(
        offenders,
        isEmpty,
        reason:
            'Only SecureAuthTokenStore may read/write the token storage '
            'keys. Everything else must go through AuthTokenStore.',
      );
    });

    test('no other file depends on StorageProvider directly', () async {
      // The structural half of the same invariant: a file that cannot reach
      // the storage provider cannot become a second writer, whatever it
      // names its keys.
      final offenders = [
        for (final (path, source) in await otherLibSources())
          if (source.contains('package:storage_sdk_api/')) path,
      ];

      expect(
        offenders,
        isEmpty,
        reason:
            'SecureAuthTokenStore is the only class that may hold a '
            'StorageProvider. Everything else must go through AuthTokenStore.',
      );
    });
  });
}
