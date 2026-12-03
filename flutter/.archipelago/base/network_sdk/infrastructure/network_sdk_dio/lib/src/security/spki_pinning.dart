import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Whether the SubjectPublicKeyInfo of the DER certificate [certDer] hashes
/// (SHA-256, base64) to one of [pins].
///
/// Pinning the key rather than the certificate survives a renewal that keeps
/// the key. Ship a backup pin for the next key so a rotation does not lock
/// users out. Returns `false` for anything that is not a parsable certificate.
bool matchesSpkiPin(Uint8List certDer, Iterable<String> pins) {
  try {
    // Certificate ::= SEQUENCE { tbsCertificate SEQUENCE { [0] version?,
    // serial, signature, issuer, validity, subject, subjectPublicKeyInfo ... }
    var at = _tlv(certDer, 0).$1;
    at = _tlv(certDer, at).$1;
    if (certDer[at] == 0xA0) at = _tlv(certDer, at).$2;
    for (var i = 0; i < 5; i++) {
      at = _tlv(certDer, at).$2;
    }
    final spki = certDer.sublist(at, _tlv(certDer, at).$2);
    return pins.contains(base64.encode(sha256.convert(spki).bytes));
    // Truncated or malformed DER indexes out of range; that is a mismatch.
    // ignore: avoid_catching_errors
  } on RangeError {
    return false;
  }
}

/// Content start and end of the DER element at [at].
(int, int) _tlv(Uint8List der, int at) {
  var i = at + 1;
  var length = der[i++];
  if (length & 0x80 != 0) {
    final bytes = length & 0x7F;
    length = 0;
    for (var k = 0; k < bytes; k++) {
      length = (length << 8) | der[i++];
    }
  }
  return (i, i + length);
}
