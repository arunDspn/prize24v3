import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:network_sdk_dio/network_sdk_dio.dart';

void main() {
  final registry = NetworkInterceptorRegistry.instance;
  setUp(registry.clear);
  tearDown(registry.clear);

  test('returns only the Dio interceptors that were registered', () {
    final interceptor = InterceptorsWrapper();
    registry
      ..register('not an interceptor')
      ..register(interceptor);

    expect(registeredDioInterceptors(), [interceptor]);
  });
}
