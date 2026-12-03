import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:network_sdk_dio/network_sdk_dio.dart';

Uint8List _tlv(int tag, List<int> content) {
  final n = content.length;
  final length = n < 0x80 ? [n] : [0x81, n];
  return Uint8List.fromList([tag, ...length, ...content]);
}

// A certificate skeleton: only the fields the parser walks over.
Uint8List _cert(Uint8List spki, {bool withVersion = true}) {
  final fields = [
    if (withVersion) ..._tlv(0xA0, _tlv(0x02, [2])),
    ..._tlv(0x02, [1]),
    for (var i = 0; i < 4; i++) ..._tlv(0x30, [i]),
    ...spki,
  ];
  return _tlv(0x30, _tlv(0x30, fields));
}

String _pin(Uint8List spki) => base64.encode(sha256.convert(spki).bytes);

void main() {
  // 200 bytes forces the long-form DER length.
  final spki = _tlv(0x30, List.filled(200, 7));

  test('matches the pin of the key', () {
    expect(matchesSpkiPin(_cert(spki), ['other', _pin(spki)]), isTrue);
  });

  test('matches a certificate without a version field', () {
    expect(
      matchesSpkiPin(_cert(spki, withVersion: false), [_pin(spki)]),
      isTrue,
    );
  });

  test('rejects a different key', () {
    final other = _tlv(0x30, List.filled(10, 9));
    expect(matchesSpkiPin(_cert(other), [_pin(spki)]), isFalse);
  });

  test('rejects bytes that are not a certificate', () {
    expect(
      matchesSpkiPin(Uint8List.fromList([1, 2, 3]), [_pin(spki)]),
      isFalse,
    );
  });
}
