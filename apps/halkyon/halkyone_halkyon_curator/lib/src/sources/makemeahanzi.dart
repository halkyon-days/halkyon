import 'dart:convert';

import 'package:halkyone_halkyon_curator/src/sources/kanjivg.dart';

/// How Chinese characters are written, from Make Me a Hanzi
/// (<https://github.com/skishore/makemeahanzi>): its `graphics.txt`
/// ([graphics], a JSON object per line, Arphic Public License) as each
/// character's strokes in the order they are written, each the median
/// Make Me a Hanzi draws through its outline as a line in KanjiVG's 109 ×
/// 109 square (the outlines are left out: the app draws and checks strokes
/// along their middle, as KanjiVG gives them); and its `dictionary.txt`
/// ([dictionary], LGPL-3.0-or-later) as the characters each is built from,
/// the first split of its decomposition (海: 氵, 每).
Map<String, CharacterStrokes> makemeahanziStrokes(
  Iterable<String> graphics, {
  Iterable<String> dictionary = const [],
}) {
  final components = <String, List<String>>{};
  for (final line in dictionary) {
    if (line.trim().isEmpty) {
      continue;
    }
    final json = jsonDecode(line);
    if (json case {
      'character': final String character,
      'decomposition': final String decomposition,
    }) {
      components[character] = _firstSplit(decomposition);
    }
  }
  return {
    for (final line in graphics)
      if (line.trim().isNotEmpty)
        if (jsonDecode(line) case {
          'character': final String character,
          'medians': final List<Object?> medians,
        })
          character: (
            strokes: [
              for (final median in medians)
                if (median is List<Object?> && median.isNotEmpty)
                  _pathOf(median),
            ],
            components: components[character] ?? const [],
          ),
  };
}

/// A median, Make Me a Hanzi's points (`[[336, 704], …]`) in its 1024
/// square whose y axis points up from 124 below the bottom, as SVG path
/// data in KanjiVG's 109 square, y pointing down.
String _pathOf(List<Object?> median) {
  String point(Object? xy) {
    final [x, y] = switch (xy) {
      [final num x, final num y] => [x, y],
      _ => const [0, 0],
    };
    String scaled(num value) =>
        (value * 109 / 1024).toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '');
    return '${scaled(x)},${scaled(900 - y)}';
  }

  return [
    'M${point(median.first)}',
    for (final xy in median.skip(1)) 'L${point(xy)}',
  ].join(' ');
}

/// The characters an ideographic description sequence ([ids], `⿰氵每`)
/// joins at its top: each part that is one character, none that is a
/// sequence of its own or unknown (`？`).
List<String> _firstSplit(String ids) {
  final characters = ids.runes.map(String.fromCharCode).toList();
  if (characters.isEmpty || !_operands.containsKey(characters.first)) {
    return const [];
  }
  final parts = <String>[];
  var at = 1;
  for (var part = 0; part < _operands[characters.first]!; part++) {
    if (at >= characters.length) {
      break;
    }
    final start = at;
    at = _skip(characters, at);
    if (at == start + 1 && characters[start] != '？') {
      parts.add(characters[start]);
    }
  }
  return parts;
}

/// Where the part of [characters] starting at [at] ends.
int _skip(List<String> characters, int at) {
  if (at >= characters.length) {
    return at;
  }
  final operands = _operands[characters[at]];
  if (operands == null) {
    return at + 1;
  }
  var next = at + 1;
  for (var i = 0; i < operands; i++) {
    next = _skip(characters, next);
  }
  return next;
}

/// The ideographic description characters, by how many parts each joins.
const _operands = {
  '⿰': 2,
  '⿱': 2,
  '⿲': 3,
  '⿳': 3,
  '⿴': 2,
  '⿵': 2,
  '⿶': 2,
  '⿷': 2,
  '⿸': 2,
  '⿹': 2,
  '⿺': 2,
  '⿻': 2,
};

/// What each stroke file made from Make Me a Hanzi says of it, as the
/// Arphic Public License asks of a changed file: how and when ([date]) it
/// was changed.
String makemeahanziNotice(String date) =>
    "Changed from Make Me a Hanzi's graphics.txt (Arphic Public License) and "
    'dictionary.txt (LGPL-3.0-or-later) by halkyone_halkyon_curator on $date: '
    "each stroke's median scaled into a 109 by 109 square with its y axis "
    'pointing down, the outlines left out, the characters split up across '
    "files by code point; a character's components are the first split of "
    'its decomposition.';
