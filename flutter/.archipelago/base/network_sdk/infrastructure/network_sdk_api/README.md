# network_sdk_api

Pure HTTP client interfaces with zero external dependencies.

This package defines the contract for HTTP clients used throughout the application.
It contains no implementation details — only abstract interfaces and immutable data classes.

## Contents

- `HttpClient` — Abstract interface for HTTP operations (GET, POST, PUT, PATCH, DELETE)
- `HttpInterceptor` — Abstract class for request/response/error interception
- `NetworkInterceptorRegistry` — Port a package that cannot see the app's client (the debug network inspector) uses to hand it a vendor-native interceptor; the Dio client adopts a Dio `Interceptor`, the http client a `void Function(http.Response)` observer, in any DI order
- `HttpRequest` — Immutable request representation with factory constructors
- `RequestOptions` — Immutable request configuration (headers, timeouts, query params)
- `RequestConfigs` — Predefined timeout presets (standard, fast, long, fileTransfer)
- `HttpResponse` — Immutable response with status helpers and data accessors
- `HttpException` — Sealed exception hierarchy (request, timeout, cancelled, network, parse)
- `HttpMethod` — Enum for HTTP methods
- `MultipartBody` / `MultipartFile` — A `multipart/form-data` body: text fields
  plus files built from bytes, a file path or a stream
- `RequestOptions.onSendProgress` — `(sent, total)` callback while the body goes out
- `AuthTokenProvider` — The transport's view of the app's session: the bearer
  to attach, and "may I retry this 401?". Implemented by the auth feature,
  resolved optionally, so the transport never depends on `auth_api`
- `AuthExemptRequest` / `AuthRequestMarkers` — Opt a request out of the auth
  lifecycle (no bearer attached, no refresh on 401). Required for the
  sign-in and token-renewal endpoints themselves

## Usage

Depend on this package for type definitions. Use `network_sdk_dio` or `network_sdk_http`
for concrete implementations.

## Multipart upload with progress

Pass a `MultipartBody` as the `body` of `post`, `put` or `patch`; the client
sets the content type and boundary. `onSendProgress` goes in `RequestOptions`
next to the cancel token:

```dart
final token = HttpCancelToken();

await client.put(
  '/auth/me/avatar',
  body: MultipartBody(
    fields: {'caption': 'me'},
    files: [
      MultipartFile.fromBytes(
        'avatar',
        bytes,
        filename: 'me.png',
        contentType: 'image/png',
      ),
    ],
  ),
  options: RequestOptions(
    cancelToken: token,
    onSendProgress: (sent, total) => print('${sent * 100 ~/ total}%'),
  ),
);
```

- `MultipartFile.fromPath(field, path)` reads the file when the request is
  sent; `MultipartFile.fromStream(field, stream, length, filename: ...)` needs
  the exact byte count.
- `total` is `-1` when the size is unknown. The Dio client reports progress
  for every body; the http client reports it for a `MultipartBody`.
- A stream file can be read once, so the request cannot be replayed after a
  session renewal (`MultipartBody.isReplayable` is false). The http client
  replays any other multipart request once after a renewal. The Dio client
  never replays a multipart request: the original `401` reaches the caller,
  who retries.
- The http client starts the receive timeout once the multipart body has been
  sent; a timeout aborts the request like a cancel does.
- Cancelling the `HttpCancelToken` aborts the upload and throws
  `HttpCancelledException`, as for any request.
