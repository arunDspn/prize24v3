import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:storage_sdk_shared_preferences/src/secure_app_storage.dart';

class _MockFlutterSecureStorage() extends Mock implements FlutterSecureStorage;

void main() {
  late _MockFlutterSecureStorage mockStorage;
  late Map<String, String> backing;

  setUp(() {
    backing = {};
    mockStorage = _MockFlutterSecureStorage();
    when(
      () => mockStorage.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((invocation) async {
      final key = invocation.namedArguments[#key] as String;
      final value = invocation.namedArguments[#value] as String;
      backing[key] = value;
    });
    when(() => mockStorage.read(key: any(named: 'key')))
        .thenAnswer((invocation) async {
          final key = invocation.namedArguments[#key] as String;
          return backing[key];
        });
    when(() => mockStorage.delete(key: any(named: 'key')))
        .thenAnswer((invocation) async {
          final key = invocation.namedArguments[#key] as String;
          backing.remove(key);
        });
    when(() => mockStorage.readAll())
        .thenAnswer((_) async => Map<String, String>.from(backing));
  });

  group('SecureAppStorage', () {
    test('round-trips every primitive type', () async {
      final storage = SecureAppStorage(
        storage: mockStorage,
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
      final storage = SecureAppStorage(
        storage: mockStorage,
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
        final a = SecureAppStorage(
          storage: mockStorage,
          namespace: 'feature_a',
        );
        final b = SecureAppStorage(
          storage: mockStorage,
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
        final a = SecureAppStorage(
          storage: mockStorage,
          namespace: 'feature_a',
        );
        final b = SecureAppStorage(
          storage: mockStorage,
          namespace: 'feature_b',
        );
        await a.setString('one', '1');
        await a.setString('two', '2');
        await b.setString('three', '3');

        expect(await a.getKeys(), {'one', 'two'});
      },
    );

    test('clear only wipes this namespace, leaving others untouched', () async {
      final a = SecureAppStorage(storage: mockStorage, namespace: 'feature_a');
      final b = SecureAppStorage(storage: mockStorage, namespace: 'feature_b');
      await a.setString('key', 'a-value');
      await b.setString('key', 'b-value');

      await a.clear();

      expect(await a.getString('key'), isNull);
      expect(await b.getString('key'), 'b-value');
    });

    test('clear on an already-empty namespace is a no-op', () async {
      final storage = SecureAppStorage(
        storage: mockStorage,
        namespace: 'feature_a',
      );

      await storage.clear();

      expect(await storage.getKeys(), isEmpty);
    });
  });
}
