import 'dart:typed_data';

import 'package:dio/dio.dart' hide RequestOptions;
import 'package:dio/dio.dart' as dio show RequestOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:network_sdk_dio/network_sdk_dio.dart'
    show DeviceIdInterceptor, DeviceIdProvider;

class _Provider(final String? id) implements DeviceIdProvider {
  @override
  Future<String?> get deviceId async => id;
}

class _Capture() implements HttpClientAdapter {
  Map<String, dynamic> headers = {};

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    dio.RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    headers = options.headers;
    return ResponseBody.fromString('{}', 200);
  }
}

Future<Map<String, dynamic>> _send(
  DeviceIdInterceptor interceptor, [
  Map<String, dynamic> preset = const {},
]) async {
  final capture = _Capture();
  final client = Dio()
    ..httpClientAdapter = capture
    ..interceptors.add(interceptor);
  await client.get<void>('/', options: Options(headers: preset));
  return capture.headers;
}

void main() {
  test('adds the device id under the default header', () async {
    final headers = await _send(DeviceIdInterceptor(() => _Provider('d1')));
    expect(headers['X-Device-Id'], 'd1');
  });

  test('uses a custom header name', () async {
    final headers = await _send(
      DeviceIdInterceptor(() => _Provider('d1'), header: 'X-Dev'),
    );
    expect(headers['X-Dev'], 'd1');
  });

  test('sends nothing without a provider or an id', () async {
    expect(
      await _send(DeviceIdInterceptor(() => null)),
      isNot(contains('X-Device-Id')),
    );
    expect(
      await _send(DeviceIdInterceptor(() => _Provider(''))),
      isNot(contains('X-Device-Id')),
    );
  });

  test('keeps a header the caller set', () async {
    final headers = await _send(DeviceIdInterceptor(() => _Provider('d1')), {
      'X-Device-Id': 'mine',
    });
    expect(headers['X-Device-Id'], 'mine');
  });
}
