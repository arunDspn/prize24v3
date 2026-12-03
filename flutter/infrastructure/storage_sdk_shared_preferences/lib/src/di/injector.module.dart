// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:async' as _i687;

import 'package:injectable/injectable.dart' as _i526;
import 'package:storage_sdk_api/storage_sdk_api.dart' as _i711;
import 'package:storage_sdk_shared_preferences/src/di/register_module.dart'
    as _i926;

class StorageSdkSharedPreferencesPackageModule
    extends _i526.MicroPackageModule {
  // initializes the registration of main-scope dependencies inside of GetIt
  @override
  _i687.FutureOr<void> init(_i526.GetItHelper gh) {
    final registerModule = _$RegisterModule();
    gh.lazySingleton<_i711.StorageProvider>(
      () => registerModule.storageProvider(),
    );
  }
}

class _$RegisterModule extends _i926.RegisterModule {}
