import 'dart:typed_data';

import 'package:dependencies_core/meta.dart';

/// Called while a request body is being sent: [sent] bytes out of [total].
///
/// [total] is `-1` when the size is not known in advance.
typedef SendProgressCallback = void Function(int sent, int total);

/// One file part of a [MultipartBody].
///
/// Build it from bytes, a file path or a stream. A stream can be read once, so
/// a request that carries one cannot be replayed after a session renewal (see
/// [MultipartBody.isReplayable]).
@immutable
class MultipartFile {
  /// A file held in memory.
  const new fromBytes(
    this.field,
    Uint8List this.bytes, {
    required String this.filename,
    this.contentType,
  }) : path = null,
       stream = null,
       length = null;

  /// A file read from [path] when the request is sent. [filename] defaults to
  /// the last segment of [path].
  const new fromPath(
    this.field,
    String this.path, {
    this.filename,
    this.contentType,
  }) : bytes = null,
       stream = null,
       length = null;

  /// A file read from [stream], which must hold exactly [length] bytes.
  const new fromStream(
    this.field,
    Stream<List<int>> this.stream,
    int this.length, {
    required String this.filename,
    this.contentType,
  }) : bytes = null,
       path = null;

  /// The form field name.
  final String field;

  /// The file name sent to the server.
  final String? filename;

  /// The media type, e.g. `image/png`. Defaults to `application/octet-stream`.
  final String? contentType;

  /// The content, for [MultipartFile.fromBytes].
  final Uint8List? bytes;

  /// The source path, for [MultipartFile.fromPath].
  final String? path;

  /// The content, for [MultipartFile.fromStream].
  final Stream<List<int>>? stream;

  /// The byte count of [stream].
  final int? length;
}

/// A `multipart/form-data` request body: text [fields] and [files].
///
/// Pass it as the `body` of a request; the client sets the content type and
/// boundary. Pair it with `RequestOptions.onSendProgress` for an upload bar.
@immutable
class const MultipartBody({
  /// Plain text parts.
  final Map<String, String> fields = const {},

  /// File parts.
  final List<MultipartFile> files = const [],
}) {
  /// Whether the body can be sent a second time (no one-shot stream parts).
  bool get isReplayable => files.every((file) => file.stream == null);
}
