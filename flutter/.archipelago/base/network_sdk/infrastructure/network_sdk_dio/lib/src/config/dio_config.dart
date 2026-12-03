import 'package:dependencies/meta.dart';

/// Configuration for Dio HTTP client.
@immutable
class const DioConfig({
  /// Base URL for all requests.
  final String baseUrl = '',

  /// Timeout for establishing a connection.
  final Duration connectTimeout = const Duration(seconds: 30),

  /// Timeout for receiving data.
  final Duration receiveTimeout = const Duration(seconds: 30),

  /// Timeout for sending data.
  final Duration sendTimeout = const Duration(seconds: 30),

  /// Default content type for requests.
  final String contentType = 'application/json',

  /// Whether to follow redirects.
  final bool followRedirects = true,

  /// Maximum number of redirects to follow.
  final int maxRedirects = 5,

  /// Default headers for all requests.
  final Map<String, String>? headers,

  /// Header the device id is sent in, when a `DeviceIdProvider` is registered.
  final String deviceIdHeader = 'X-Device-Id',

  /// Base64 SHA-256 hashes of the server's public key (SPKI). When not empty,
  /// connections to the [baseUrl] host are rejected unless the certificate's
  /// key matches one of them. Include a backup pin for the next key.
  final List<String> spkiPins = const [],

  /// Kill-switch for pinning: `false` ignores [spkiPins], for a rotation
  /// gone wrong. Read once, when the client is built, so feed it from a flag
  /// or env value the app can change without a release.
  final bool pinningEnabled = true,
}) {
  /// Creates a copy with updated values.
  DioConfig copyWith({
    String? baseUrl,
    Duration? connectTimeout,
    Duration? receiveTimeout,
    Duration? sendTimeout,
    String? contentType,
    bool? followRedirects,
    int? maxRedirects,
    Map<String, String>? headers,
    String? deviceIdHeader,
    List<String>? spkiPins,
    bool? pinningEnabled,
  }) => DioConfig(
    baseUrl: baseUrl ?? this.baseUrl,
    connectTimeout: connectTimeout ?? this.connectTimeout,
    receiveTimeout: receiveTimeout ?? this.receiveTimeout,
    sendTimeout: sendTimeout ?? this.sendTimeout,
    contentType: contentType ?? this.contentType,
    followRedirects: followRedirects ?? this.followRedirects,
    maxRedirects: maxRedirects ?? this.maxRedirects,
    headers: headers ?? this.headers,
    deviceIdHeader: deviceIdHeader ?? this.deviceIdHeader,
    spkiPins: spkiPins ?? this.spkiPins,
    pinningEnabled: pinningEnabled ?? this.pinningEnabled,
  );
}
