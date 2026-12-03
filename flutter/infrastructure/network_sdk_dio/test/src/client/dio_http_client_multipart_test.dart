import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart' as dio;
import 'package:flutter_test/flutter_test.dart';
import 'package:network_sdk_api/network_sdk_api.dart' as api;
import 'package:network_sdk_dio/network_sdk_dio.dart';

/// Reads the whole request stream, like a real adapter, and records it.
class _CapturingAdapter() implements dio.HttpClientAdapter {
  dio.RequestOptions? options;
  String body = '';
  int calls = 0;

  @override
  void close({bool force = false}) {}

  @override
  Future<dio.ResponseBody> fetch(
    dio.RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    this.options = options;
    final bytes = <int>[];
    await requestStream?.forEach(bytes.addAll);
    body = latin1.decode(bytes);
    return dio.ResponseBody.fromString('{}', 200);
  }
}

/// Never answers; throws as a real adapter does once `cancelFuture` fires.
class _HangingAdapter() implements dio.HttpClientAdapter {
  final started = Completer<void>();

  @override
  void close({bool force = false}) {}

  @override
  Future<dio.ResponseBody> fetch(
    dio.RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    started.complete();
    await cancelFuture;
    throw dio.DioException.requestCancelled(
      requestOptions: options,
      reason: 'cancelled',
    );
  }
}

class _Provider() implements api.AuthTokenProvider {
  int renewals = 0;

  @override
  Future<String?> get accessToken async => 'access-$renewals';

  @override
  Future<bool> onUnauthorized({
    required int statusCode,
    String? endpoint,
  }) async {
    renewals++;
    return true;
  }
}

void main() {
  late _CapturingAdapter adapter;
  late DioHttpClientAdapter subject;

  setUp(() {
    final client = dio.Dio(dio.BaseOptions(baseUrl: 'https://api.example.com'));
    adapter = _CapturingAdapter();
    client.httpClientAdapter = adapter;
    subject = DioHttpClientAdapter(client);
  });

  test('sends fields and a bytes file as multipart/form-data', () async {
    await subject.put(
      '/auth/me/avatar',
      body: api.MultipartBody(
        fields: const {'note': 'hi'},
        files: [
          api.MultipartFile.fromBytes(
            'avatar',
            Uint8List.fromList([1, 2, 3]),
            filename: 'me.png',
            contentType: 'image/png',
          ),
        ],
      ),
    );

    expect(
      adapter.options?.headers['content-type'],
      startsWith('multipart/form-data; boundary='),
    );
    expect(adapter.body, contains('name="note"'));
    expect(adapter.body, contains('name="avatar"; filename="me.png"'));
    expect(adapter.body, contains('image/png'));
  });

  test('sends a file from a stream', () async {
    await subject.post(
      '/up',
      body: api.MultipartBody(
        files: [
          api.MultipartFile.fromStream(
            'doc',
            Stream.value([65, 66]),
            2,
            filename: 'a.txt',
          ),
        ],
      ),
    );

    expect(adapter.body, contains('filename="a.txt"'));
    expect(adapter.body, contains('AB'));
  });

  test('reports send progress up to the total', () async {
    final calls = <(int, int)>[];

    await subject.post(
      '/up',
      body: api.MultipartBody(
        files: [
          api.MultipartFile.fromBytes('f', Uint8List(10), filename: 'f.bin'),
        ],
      ),
      options: api.RequestOptions(
        onSendProgress: (sent, total) => calls.add((sent, total)),
      ),
    );

    expect(calls, isNotEmpty);
    expect(calls.last.$1, calls.last.$2);
  });

  test('a cancelled token still throws HttpCancelledException', () async {
    final token = api.HttpCancelToken()..cancel();

    await expectLater(
      subject.post(
        '/up',
        body: const api.MultipartBody(fields: {'a': 'b'}),
        options: api.RequestOptions(cancelToken: token),
      ),
      throwsA(isA<api.HttpCancelledException>()),
    );
  });

  test('a non-multipart body is passed through unchanged', () async {
    await subject.post('/json', body: {'a': 1});

    expect(adapter.body, '{"a":1}');
  });

  test('cancelling mid-upload throws HttpCancelledException', () async {
    final hanging = _HangingAdapter();
    final client = dio.Dio(dio.BaseOptions(baseUrl: 'https://api.example.com'))
      ..httpClientAdapter = hanging;
    final token = api.HttpCancelToken();

    final result = DioHttpClientAdapter(client).post(
      '/up',
      body: const api.MultipartBody(fields: {'a': 'b'}),
      options: api.RequestOptions(cancelToken: token),
    );
    await hanging.started.future;
    token.cancel('closed');

    await expectLater(result, throwsA(isA<api.HttpCancelledException>()));
  });

  test('a 401 on a multipart upload is renewed but not replayed', () async {
    final provider = _Provider();
    final seen = _CapturingAdapter();
    final client = DioHttpClient.init(
      config: const DioConfig(baseUrl: 'https://api.example.com'),
      authTokenProvider: () => provider,
    )..httpClientAdapter = _UnauthorizedAdapter(seen);

    await expectLater(
      DioHttpClientAdapter(client)
          .post('/up', body: const api.MultipartBody(fields: {'a': 'b'})),
      throwsA(
        isA<api.HttpRequestException>().having(
          (e) => e.statusCode,
          'statusCode',
          401,
        ),
      ),
    );
    expect(provider.renewals, 1);
    expect(seen.calls, 1);
  });

  test('a missing file path surfaces as HttpRequestException', () async {
    await expectLater(
      subject.post(
        '/up',
        body: const api.MultipartBody(
          files: [api.MultipartFile.fromPath('f', '/no/such/file.bin')],
        ),
      ),
      throwsA(isA<api.HttpRequestException>()),
    );
  });
}

/// Answers `401` and counts the requests it was handed.
class _UnauthorizedAdapter(final _CapturingAdapter _counter)
    implements dio.HttpClientAdapter {
  @override
  void close({bool force = false}) {}

  @override
  Future<dio.ResponseBody> fetch(
    dio.RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    _counter.calls++;
    await requestStream?.drain<void>();
    return dio.ResponseBody.fromString('{}', 401);
  }
}
