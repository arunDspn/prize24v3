import 'package:dio/dio.dart' as dio;
import 'package:network_sdk_api/network_sdk_api.dart' as api;

/// Attaches the installation's device id as a header on every request.
///
/// The provider is resolved per request, like `AuthInterceptor`, so a project
/// without one sends nothing and registration order does not matter. A header
/// the caller already set wins.
class DeviceIdInterceptor(
  final api.DeviceIdProvider? Function() _resolveProvider, {
  final String header = 'X-Device-Id',
}) extends dio.Interceptor {
  @override
  Future<void> onRequest(
    dio.RequestOptions options,
    dio.RequestInterceptorHandler handler,
  ) async {
    if (!options.headers.containsKey(header)) {
      final id = await _resolveProvider()?.deviceId;
      if (id != null && id.isNotEmpty) options.headers[header] = id;
    }
    handler.next(options);
  }
}
