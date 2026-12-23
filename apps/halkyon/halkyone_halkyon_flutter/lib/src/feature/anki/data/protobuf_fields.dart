import 'dart:convert';
import 'dart:typed_data';

// The few protocol buffer messages an Anki package holds (its version, its
// media list, a note type's kind) are read field by field here: the wire
// format is small, and a generated library for three fields would be more.

/// The fields of the protocol buffer message [bytes], in order: the field
/// number, and its value as an int (varint) or bytes (length-delimited).
/// Fields of the two fixed-width types are skipped.
///
/// Throws a [FormatException] for a malformed message.
Iterable<(int, Object)> protobufFields(Uint8List bytes) sync* {
  var at = 0;
  int varint() {
    var value = 0;
    for (var shift = 0; shift < 64; shift += 7) {
      if (at >= bytes.length) {
        throw const FormatException('Truncated protocol buffer.');
      }
      final byte = bytes[at++];
      value |= (byte & 0x7f) << shift;
      if (byte & 0x80 == 0) {
        return value;
      }
    }
    throw const FormatException('Malformed protocol buffer varint.');
  }

  while (at < bytes.length) {
    final key = varint();
    final field = key >> 3;
    switch (key & 7) {
      case 0:
        yield (field, varint());
      case 1:
        at += 8;
      case 2:
        final length = varint();
        if (length < 0 || at + length > bytes.length) {
          throw const FormatException('Truncated protocol buffer.');
        }
        yield (field, Uint8List.sublistView(bytes, at, at + length));
        at += length;
      case 5:
        at += 4;
      default:
        throw const FormatException('Unknown protocol buffer wire type.');
    }
  }
  if (at != bytes.length) {
    throw const FormatException('Truncated protocol buffer.');
  }
}

/// The UTF-8 string of a length-delimited field's [value].
String protobufString(Object value) =>
    utf8.decode(value as Uint8List, allowMalformed: true);
