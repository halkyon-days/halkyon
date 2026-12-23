import 'dart:typed_data';

import 'package:halkyone_taygete_flutter/src/feature/workout/data/fit_encoder.dart';

/// A FIT message as read: its global number and its fields' values by
/// number, invalid values left out.
typedef FitMessage = ({int global, Map<int, int> fields});

/// Reads a FIT file as the FIT SDK's protocol 1.0 lays it out, written
/// from its specification apart from [FitWriter]: the header and the file's
/// CRC checked, each definition (little-endian only) and the messages of
/// normal headers; throws a [FormatException] on anything else.
List<FitMessage> readFit(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  final headerSize = bytes[0];
  if (headerSize != 14 || String.fromCharCodes(bytes, 8, 12) != '.FIT') {
    throw const FormatException('Not a FIT header');
  }
  if (data.getUint16(12, Endian.little) != fitCrc(bytes.sublist(0, 12))) {
    throw const FormatException("The header's CRC");
  }
  final size = data.getUint32(4, Endian.little);
  if (bytes.length != headerSize + size + 2) {
    throw const FormatException("The data's size");
  }
  final end = headerSize + size;
  if (data.getUint16(end, Endian.little) != fitCrc(bytes.sublist(0, end))) {
    throw const FormatException("The file's CRC");
  }
  final definitions = <int, ({int global, List<(int, int, int)> fields})>{};
  final messages = <FitMessage>[];
  var at = headerSize;
  while (at < end) {
    final header = bytes[at++];
    if (header & 0x80 != 0) {
      throw const FormatException('A compressed timestamp');
    }
    final local = header & 0x0F;
    if (header & 0x40 != 0) {
      if (bytes[at + 1] != 0) {
        throw const FormatException('Big-endian');
      }
      final global = data.getUint16(at + 2, Endian.little);
      final count = bytes[at + 4];
      at += 5;
      definitions[local] = (
        global: global,
        fields: [
          for (var i = 0; i < count; i++)
            (bytes[at + i * 3], bytes[at + i * 3 + 1], bytes[at + i * 3 + 2]),
        ],
      );
      at += count * 3;
      continue;
    }
    final definition = definitions[local]!;
    final fields = <int, int>{};
    for (final (number, size, base) in definition.fields) {
      final (value, invalid) = switch ((base, size)) {
        (0x00 || 0x02, 1) => (bytes[at], 0xFF),
        (0x84, 2) => (data.getUint16(at, Endian.little), 0xFFFF),
        (0x85, 4) => (data.getInt32(at, Endian.little), 0x7FFFFFFF),
        (0x86, 4) => (data.getUint32(at, Endian.little), 0xFFFFFFFF),
        _ => throw FormatException('Base type $base of $size bytes'),
      };
      if (value != invalid) {
        fields[number] = value;
      }
      at += size;
    }
    messages.add((global: definition.global, fields: fields));
  }
  return messages;
}
