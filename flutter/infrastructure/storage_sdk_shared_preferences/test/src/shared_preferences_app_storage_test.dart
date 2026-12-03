import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:storage_sdk_api/storage_sdk_api.dart';
import 'package:storage_sdk_shared_preferences/src/shared_preferences_app_storage.dart';
import 'package:storage_sdk_shared_preferences/src/shared_preferences_storage_provider.dart';

class _MockFlutterSecureStorage() extends Mock implements FlutterSecureStorage;

void main() {
  late SharedPreferencesAsync prefs;
  late _MockFlutterSecureStorage secureStorage;
  late Map<String, String> secureBacking;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    prefs = SharedPreferencesAsync();

    secureBacking = {};
    secureStorage = _MockFlutterSecureStorage();
    when(
      () => secureStorage.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((invocation) async {
      secureBacking[invocation.namedArguments[#key] as String] =
          invocation.namedArguments[#value] as String;
    });
    when(() => secureStorage.read(key: any(named: 'key'))).thenAnswer(
      (invocation) async =>
          secureBacking[invocation.namedArguments[#key] as String],
    );
    when(() => secureStorage.delete(key: any(named: 'key'))).thenAnswer(
      (invocation) async =>
          secureBacking.remove(invocation.namedArguments[#key] as String),
    );
    when(() => secureStorage.readAll())
        .thenAnswer((_) async => Map<String, String>.from(secureBacking));
  });

  group('SharedPreferencesAppStorage', () {
    test('round-trips every primitive type', () async {
      final storage = SharedPreferencesAppStorage(
        prefs: prefs,
        namespace: 'feature_a',
      );

      await storage.setString('s', 'hello');
      await storage.setBool('b', true);
      await storage.setInt('i', 42);
      await storage.setDouble('d', 3.14);
      await storage.setStringList('l', ['x', 'y']);

      expect(await storage.getString('s'), 'hello');
      expect(await storage.getBool('b'), true);
      expect(await storage.getInt('i'), 42);
      expect(await storage.getDouble('d'), 3.14);
      expect(await storage.getStringList('l'), ['x', 'y']);
    });

    test('remove deletes only the targeted key', () async {
      final storage = SharedPreferencesAppStorage(
        prefs: prefs,
        namespace: 'feature_a',
      );
      await storage.setString('keep', 'a');
      await storage.setString('drop', 'b');

      await storage.remove('drop');

      expect(await storage.getString('keep'), 'a');
      expect(await storage.getString('drop'), isNull);
    });

    test(
      'two namespaces sharing the same underlying store never collide',
      () async {
        final a = SharedPreferencesAppStorage(
          prefs: prefs,
          namespace: 'feature_a',
        );
        final b = SharedPreferencesAppStorage(
          prefs: prefs,
          namespace: 'feature_b',
        );

        await a.setString('shared_key', 'from_a');
        await b.setString('shared_key', 'from_b');

        expect(await a.getString('shared_key'), 'from_a');
        expect(await b.getString('shared_key'), 'from_b');
      },
    );

    test(
      "getKeys only returns this namespace's own keys, unprefixed",
      () async {
        final a = SharedPreferencesAppStorage(
          prefs: prefs,
          namespace: 'feature_a',
        );
        final b = SharedPreferencesAppStorage(
          prefs: prefs,
          namespace: 'feature_b',
        );
        await a.setString('one', '1');
        await a.setString('two', '2');
        await b.setString('three', '3');

        expect(await a.getKeys(), {'one', 'two'});
      },
    );

    test('clear only wipes this namespace, leaving others untouched', () async {
      final a = SharedPreferencesAppStorage(
        prefs: prefs,
        namespace: 'feature_a',
      );
      final b = SharedPreferencesAppStorage(
        prefs: prefs,
        namespace: 'feature_b',
      );
      await a.setString('key', 'a-value');
      await b.setString('key', 'b-value');

      await a.clear();

      expect(await a.getString('key'), isNull);
      expect(await b.getString('key'), 'b-value');
    });

    test('clear on an already-empty namespace is a no-op', () async {
      final storage = SharedPreferencesAppStorage(
        prefs: prefs,
        namespace: 'feature_a',
      );

      await storage.clear();

      expect(await storage.getKeys(), isEmpty);
    });
  });

  group('SharedPreferencesStorageProvider', () {
    test('forNamespace returns the same instance for the same namespace', () {
      final provider = SharedPreferencesStorageProvider(prefs: prefs);

      final first = provider.forNamespace('feature_a');
      final second = provider.forNamespace('feature_a');

      expect(identical(first, second), isTrue);
    });

    test(
      'forNamespace returns isolated instances for different namespaces',
      () async {
        final provider = SharedPreferencesStorageProvider(prefs: prefs);

        final a = provider.forNamespace('feature_a');
        final b = provider.forNamespace('feature_b');

        await a.setString('key', 'a-value');

        expect(await b.getString('key'), isNull);
      },
    );

    test('secure: true routes to a different backend than secure: false for '
        'the same namespace name', () async {
      final provider = SharedPreferencesStorageProvider(
        prefs: prefs,
        secureStorage: secureStorage,
      );

      final plain = provider.forNamespace('feature_a');
      final secure = provider.forNamespace('feature_a', secure: true);

      await plain.setString('key', 'plain-value');
      await secure.setString('key', 'secure-value');

      expect(await plain.getString('key'), 'plain-value');
      expect(await secure.getString('key'), 'secure-value');
    });

    test('clearAllUserScoped clears only namespaces requested with '
        'scope: user, across both secure and non-secure backends', () async {
      final provider = SharedPreferencesStorageProvider(
        prefs: prefs,
        secureStorage: secureStorage,
      );

      final userPlain = provider.forNamespace(
        'session',
        scope: StorageScope.user,
      );
      final userSecure = provider.forNamespace(
        'token',
        secure: true,
        scope: StorageScope.user,
      );
      final appPlain = provider.forNamespace('settings');

      await userPlain.setString('key', 'value');
      await userSecure.setString('key', 'value');
      await appPlain.setString('key', 'value');

      await provider.clearAllUserScoped();

      expect(await userPlain.getString('key'), isNull);
      expect(await userSecure.getString('key'), isNull);
      expect(await appPlain.getString('key'), 'value');
    });

    group('hardening', () {
      test('hardening: null resolves to the exact secureStorage instance '
          'passed at construction — unhardened namespaces are unaffected', () {
        final provider = SharedPreferencesStorageProvider(
          prefs: prefs,
          secureStorage: secureStorage,
        );

        expect(
          identical(
            provider.resolveSecureStorageForTesting(null),
            secureStorage,
          ),
          isTrue,
        );
      });

      test('the default (no-hardening) secureStorage now passes explicit '
          'MacOsOptions instead of falling back to the unlocked default', () {
        final provider = SharedPreferencesStorageProvider(prefs: prefs);

        final defaultStorage = provider.resolveSecureStorageForTesting(null);

        expect(defaultStorage.mOptions, isA<MacOsOptions>());
        expect(
          defaultStorage.mOptions.accessibility,
          KeychainAccessibility.first_unlock,
        );
        expect(defaultStorage.mOptions.useSecureEnclave, isTrue);
      });

      test('two namespaces requesting equal (but not identical) hardening '
          'share one FlutterSecureStorage instance', () {
        final provider = SharedPreferencesStorageProvider(prefs: prefs);
        // Deliberately non-const: proves the cache keys on == / hashCode
        // rather than relying on const-expression canonicalization.
        // ignore: prefer_const_constructors
        final first = SecureStorageHardening(
          accessibility: SecureAccessibility.firstUnlockThisDevice,
          androidStorageNamespace: 'database_dek',
        );
        // Deliberately non-const, see above.
        // ignore: prefer_const_constructors
        final second = SecureStorageHardening(
          accessibility: SecureAccessibility.firstUnlockThisDevice,
          androidStorageNamespace: 'database_dek',
        );

        expect(identical(first, second), isFalse);

        provider.forNamespace('feature_a', secure: true, hardening: first);
        provider.forNamespace('feature_b', secure: true, hardening: second);

        expect(
          identical(
            provider.resolveSecureStorageForTesting(first),
            provider.resolveSecureStorageForTesting(second),
          ),
          isTrue,
        );
      });

      test('two namespaces requesting different hardening get different '
          'FlutterSecureStorage instances', () {
        final provider = SharedPreferencesStorageProvider(prefs: prefs);
        const dekHardening = SecureStorageHardening(
          accessibility: SecureAccessibility.firstUnlockThisDevice,
          androidStorageNamespace: 'database_dek',
        );
        const tokenHardening = SecureStorageHardening(
          accessibility: SecureAccessibility.firstUnlock,
        );

        final dekStorage = provider.resolveSecureStorageForTesting(
          dekHardening,
        );
        final tokenStorage = provider.resolveSecureStorageForTesting(
          tokenHardening,
        );

        expect(identical(dekStorage, tokenStorage), isFalse);
      });

      test('hardening maps to matching iOS/macOS accessibility and an '
          'Android storageNamespace', () {
        final provider = SharedPreferencesStorageProvider(prefs: prefs);
        const hardening = SecureStorageHardening(
          accessibility: SecureAccessibility.firstUnlockThisDevice,
          androidStorageNamespace: 'database_dek',
        );

        final storage = provider.resolveSecureStorageForTesting(hardening);

        expect(
          storage.iOptions.accessibility,
          KeychainAccessibility.first_unlock_this_device,
        );
        expect(storage.mOptions, isA<MacOsOptions>());
        expect(
          storage.mOptions.accessibility,
          KeychainAccessibility.first_unlock_this_device,
        );
        expect(storage.aOptions.storageNamespace, 'database_dek');
      });

      test('hardening on a non-secure namespace fails an assertion instead of '
          'being silently ignored', () {
        final provider = SharedPreferencesStorageProvider(prefs: prefs);
        const hardening = SecureStorageHardening(
          accessibility: SecureAccessibility.firstUnlock,
        );

        expect(
          () => provider.forNamespace('feature_a', hardening: hardening),
          throwsA(isA<AssertionError>()),
        );
      });

      test('requesting a namespace with two different non-null hardening '
          'values across calls fails an assertion', () {
        final provider = SharedPreferencesStorageProvider(prefs: prefs);
        const first = SecureStorageHardening(
          accessibility: SecureAccessibility.firstUnlock,
        );
        const second = SecureStorageHardening(
          accessibility: SecureAccessibility.firstUnlockThisDevice,
        );

        provider.forNamespace('feature_a', secure: true, hardening: first);

        expect(
          () => provider.forNamespace(
            'feature_a',
            secure: true,
            hardening: second,
          ),
          throwsA(isA<AssertionError>()),
        );
      });
    });
  });
}
