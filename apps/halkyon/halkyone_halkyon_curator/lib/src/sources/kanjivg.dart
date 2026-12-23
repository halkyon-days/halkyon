import 'package:xml/xml.dart';

/// How a character is written, from KanjiVG: its `strokes` in the order
/// they are written, each an SVG path in a 109 × 109 box, and the
/// `components` it is built from, as KanjiVG first splits it (語: 言, 吾).
typedef CharacterStrokes = ({List<String> strokes, List<String> components});

/// KanjiVG's combined file ([text], `kanjivg-<date>.xml`) as each
/// character's strokes, by the character. The character is the code point
/// in its id (`kvg:kanji_098df`), which KanjiVG's own `kvg:element` doesn't
/// always match (its 橅 says 機).
Map<String, CharacterStrokes> kanjivgStrokes(String text) => {
  for (final kanji in XmlDocument.parse(text).rootElement.findElements('kanji'))
    if ((kanji.getAttribute('id') ?? '').split('_') case [_, final code])
      if (int.tryParse(code, radix: 16) case final code?)
        if (kanji.getElement('g') case final group?)
          String.fromCharCode(code): (
            strokes: [
              for (final path in group.findAllElements('path'))
                ?path.getAttribute('d'),
            ],
            components: _components(group).toList(),
          ),
};

/// The characters [group]'s children are, looking through the groups that
/// are none (a stroke's or a position's).
Iterable<String> _components(XmlElement group) sync* {
  for (final child in group.childElements.where(
    (child) => child.name.local == 'g',
  )) {
    if (child.getAttribute('kvg:element') case final element?) {
      yield element;
    } else {
      yield* _components(child);
    }
  }
}

/// Which of the app's stroke files holds [character]: those of each 256
/// code points, named by the code point's upper bits in hexadecimal
/// (食, U+98DF, in `098`).
String strokeFileOf(String character) =>
    (character.runes.first >> 8).toRadixString(16).padLeft(3, '0');

/// [strokes] as the app's stroke files, by name: for each character its
/// strokes (`s`) and, when it has any, its components (`c`); each file
/// with [notice] (`notice`), where its licence asks a changed file to say
/// how it was changed.
Map<String, Map<String, Object>> strokeFiles(
  Map<String, CharacterStrokes> strokes, {
  String? notice,
}) {
  final files = <String, Map<String, Object>>{};
  for (final MapEntry(key: character, value: (:strokes, :components))
      in strokes.entries) {
    files.putIfAbsent(
      strokeFileOf(character),
      () => {'notice': ?notice},
    )[character] = {
      's': strokes,
      if (components.isNotEmpty) 'c': components,
    };
  }
  return files;
}
