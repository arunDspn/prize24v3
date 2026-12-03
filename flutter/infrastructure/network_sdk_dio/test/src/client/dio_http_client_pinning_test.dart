import 'package:dio/io.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:network_sdk_dio/network_sdk_dio.dart';

void main() {
  IOHttpClientAdapter adapterOf(DioConfig config) =>
      DioHttpClient.init(config: config).httpClientAdapter
          as IOHttpClientAdapter;

  const base = DioConfig(baseUrl: 'https://api.example.com');

  test('no validator without pins', () {
    expect(adapterOf(base).validateCertificate, isNull);
  });

  test('the kill-switch removes the validator', () {
    final config = base.copyWith(spkiPins: ['p'], pinningEnabled: false);
    expect(adapterOf(config).validateCertificate, isNull);
  });

  test('pins reject an unmatched key on the base host only', () {
    final validate = adapterOf(base.copyWith(spkiPins: ['p']))
        .validateCertificate!;
    expect(validate(null, 'api.example.com', 443), isFalse);
    expect(validate(null, 'files.example.net', 443), isTrue);
  });
}
