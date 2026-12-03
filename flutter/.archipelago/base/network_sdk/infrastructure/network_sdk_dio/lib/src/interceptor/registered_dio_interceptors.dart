import 'package:dio/dio.dart';
import 'package:network_sdk_api/network_sdk_api.dart' as api;

/// The Dio interceptors registered through [api.NetworkInterceptorRegistry]
/// so far (for example the debug network inspector's adapter).
///
/// `DioHttpClient` adopts these on its own. A Dio built elsewhere, such as the
/// client a third-party SDK creates, does not, and sub-brick modules register
/// late in the injector. Add them when you build that client:
///
/// ```dart
/// final dio = Dio()..interceptors.addAll(registeredDioInterceptors());
/// ```
///
/// Call it after the module that registers the interceptor has run, or the
/// list misses that entry.
List<Interceptor> registeredDioInterceptors() => api
    .NetworkInterceptorRegistry
    .instance
    .registered
    .whereType<Interceptor>()
    .toList();
