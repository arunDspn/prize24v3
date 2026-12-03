import 'package:dependencies/di.dart' hide test;
import 'package:flutter_test/flutter_test.dart';
import 'package:storage_sdk_shared_preferences/storage_sdk_shared_preferences.dart';
import 'package:storage_sdk_shared_preferences/testing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('StorageSdkSharedPreferencesTestPrerequisite', () {
    test(
      'owner and reason name the package and the call that needs faking',
      () {
        final sut = StorageSdkSharedPreferencesTestPrerequisite();
        expect(sut.owner, 'storage_sdk_shared_preferences');
        expect(sut.reason, contains('SharedPreferencesAsync'));
      },
    );

    test('install() lets the DI-registered StorageProvider read and write a '
        'non-secure namespace', () async {
      await StorageSdkSharedPreferencesTestPrerequisite().install();
      final getIt = GetIt.asNewInstance();
      addTearDown(getIt.reset);
      await StorageSdkSharedPreferencesPackageModule().init(GetItHelper(getIt));

      final storage = getIt<StorageProvider>().forNamespace('prereq_test');
      await storage.setString('key', 'value');

      expect(await storage.getString('key'), 'value');
    });

    test('install() twice is a no-op -- stored data survives', () async {
      await StorageSdkSharedPreferencesTestPrerequisite().install();
      final prefs = SharedPreferencesStorageProvider().forNamespace('twice');
      await prefs.setString('key', 'kept');

      await StorageSdkSharedPreferencesTestPrerequisite().install();

      expect(
        await SharedPreferencesStorageProvider()
            .forNamespace('twice')
            .getString('key'),
        'kept',
      );
    });
  });
}
