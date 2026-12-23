import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:halkyone_halkyon_curator/src/dictionary_file.dart';
import 'package:halkyone_halkyon_curator/src/fold.dart';

/// Who made the word frequencies, and what they are drawn from (wordfreq's
/// licence asks that the SUBTLEX authors be credited).
const wordfreqCredits = [
  Credit(
    name: 'wordfreq',
    by: 'Robyn Speer',
    license: 'CC-BY-SA-4.0',
    url: 'https://github.com/rspeer/wordfreq',
  ),
  Credit(
    name: 'SUBTLEX',
    by: 'Marc Brysbaert et al.',
    license: 'CC-BY-SA-4.0',
    url: 'http://crr.ugent.be/programs-data/subtitle-frequencies',
  ),
];

/// How often words are used in a language, as wordfreq's lists say: each
/// word's place among them, the most used first. Words compare case-folded
/// ([casefold]), as the lists are made.
final class WordFrequencies(final Map<String, int> _places) {
  /// No word known.
  static final none = WordFrequencies(const {});

  /// wordfreq's list [file] (`small_de.msgpack.gz`): msgpack of a header
  /// and then a list of words for each frequency, the most used first,
  /// each a tenth of a decibel (a centibel) rarer than the one before.
  static Future<WordFrequencies> read(File file) async {
    final bytes = gzip.decode(await file.readAsBytes());
    final lists = switch (_Msgpack(Uint8List.fromList(bytes)).read()) {
      [{'format': 'cB', 'version': 1}, ...final lists] => lists,
      _ => throw FormatException('Not a list of wordfreq ($file).'),
    };
    final places = <String, int>{};
    for (final words in lists) {
      for (final word in (words! as List).cast<String>()) {
        places.putIfAbsent(casefold(word), () => places.length);
      }
    }
    return WordFrequencies(places);
  }

  /// [word]'s place, the most used word 0; null for a word the list lacks.
  int? placeOf(String word) => _places[casefold(word)];

  /// How many words the list holds.
  int get length => _places.length;

  /// The words, the most used first.
  Iterable<String> get words => _places.keys;
}

/// Just enough of msgpack (https://msgpack.org) to read wordfreq's lists:
/// lists, maps, strings, whole numbers, nil and booleans.
final class _Msgpack(final Uint8List _bytes) {
  late final _data = ByteData.sublistView(_bytes);
  var _at = 0;

  Object? read() {
    final byte = _bytes[_at++];
    if (byte <= 0x7f) {
      return byte;
    }
    if (byte >= 0xe0) {
      return byte - 0x100;
    }
    if (byte & 0xf0 == 0x80) {
      return _map(byte & 0x0f);
    }
    if (byte & 0xf0 == 0x90) {
      return _list(byte & 0x0f);
    }
    if (byte & 0xe0 == 0xa0) {
      return _string(byte & 0x1f);
    }
    return switch (byte) {
      0xc0 => null,
      0xc2 => false,
      0xc3 => true,
      0xcc => _bytes[_at++],
      0xcd => _uint(2),
      0xce => _uint(4),
      0xd9 => _string(_bytes[_at++]),
      0xda => _string(_uint(2)),
      0xdb => _string(_uint(4)),
      0xdc => _list(_uint(2)),
      0xdd => _list(_uint(4)),
      0xde => _map(_uint(2)),
      0xdf => _map(_uint(4)),
      _ => throw FormatException(
        'msgpack type 0x${byte.toRadixString(16)} not read here.',
      ),
    };
  }

  int _uint(int length) {
    final value = switch (length) {
      2 => _data.getUint16(_at),
      _ => _data.getUint32(_at),
    };
    _at += length;
    return value;
  }

  String _string(int length) {
    final text = utf8.decode(Uint8List.sublistView(_bytes, _at, _at + length));
    _at += length;
    return text;
  }

  List<Object?> _list(int length) => [for (var i = 0; i < length; i++) read()];

  Map<Object?, Object?> _map(int length) => {
    for (var i = 0; i < length; i++) read(): read(),
  };
}
