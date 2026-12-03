import 'dart:typed_data';

import 'package:network_sdk_api/network_sdk_api.dart';
import 'package:test/test.dart';

void main() {
  group('MultipartBody.isReplayable', () {
    test('is true for bytes and path files', () {
      final body = MultipartBody(
        files: [
          MultipartFile.fromBytes('a', Uint8List(1), filename: 'a.bin'),
          const MultipartFile.fromPath('b', '/tmp/b.bin'),
        ],
      );

      expect(body.isReplayable, isTrue);
    });

    test('is false once a one-shot stream is part of it', () {
      const body = MultipartBody(
        files: [
          MultipartFile.fromStream(
            'a',
            Stream<List<int>>.empty(),
            0,
            filename: 'a.bin',
          ),
        ],
      );

      expect(body.isReplayable, isFalse);
    });
  });

  group('RequestOptions.onSendProgress', () {
    void noop(int sent, int total) {}

    test('survives copyWith', () {
      final options = RequestOptions(onSendProgress: noop)
          .copyWith(headers: const {'a': 'b'});

      expect(options.onSendProgress, same(noop));
    });

    test('merge prefers the other options and keeps this one otherwise', () {
      final base = RequestOptions(onSendProgress: noop);

      expect(base.merge(const RequestOptions()).onSendProgress, same(noop));
      expect(const RequestOptions().merge(base).onSendProgress, same(noop));
    });
  });
}
