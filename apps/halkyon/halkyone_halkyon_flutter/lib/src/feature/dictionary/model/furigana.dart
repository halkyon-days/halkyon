/// A piece of text and how it is read, shown above it; null for kana,
/// which read as written.
typedef RubyPiece = ({String text, String? reading});

/// [text] (a word as a sentence has it, `食べられなかった`) in pieces, each
/// run of kanji with its reading, as [headword] read [reading] (the word as
/// a dictionary lists it: `食べる`, `たべる`) gives it: the reading is split
/// at the kana the headword writes between its kanji (`取り消す`, `とりけす`:
/// 取 と, 消 け), and the pieces follow [text] as long as it is written as
/// the headword is; what a conjugation changed at its end is kana. The
/// whole text as one piece without a reading when they don't fit together.
List<RubyPiece> furigana(String text, String headword, String? reading) {
  if (reading == null || !_hasKanji(text)) {
    return [(text: text, reading: null)];
  }
  final runs = _runs(headword);
  // The headword's kanji runs as groups, its kana as themselves: the
  // groups' readings are what the reading holds in their places.
  final pattern = RegExp(
    [
      '^',
      for (final run in runs)
        if (run.kanji) '(.+?)' else RegExp.escape(_hiragana(run.text)),
      r'$',
    ].join(),
  );
  final match = pattern.firstMatch(_hiragana(reading));
  if (match == null) {
    return text == headword
        ? [(text: text, reading: reading)]
        : [(text: text, reading: null)];
  }
  final pieces = <RubyPiece>[];
  var at = 0;
  var group = 0;
  for (final run in runs) {
    final runReading = run.kanji ? match[++group] : null;
    if (!text.startsWith(run.text, at)) {
      break;
    }
    pieces.add((text: run.text, reading: runReading));
    at += run.text.length;
  }
  if (at < text.length) {
    final rest = text.substring(at);
    if (_hasKanji(rest)) {
      // Written otherwise than the headword (a kanji of its own): the
      // pieces can't be told apart.
      return [(text: text, reading: null)];
    }
    pieces.add((text: rest, reading: null));
  }
  return pieces;
}

typedef _Run = ({String text, bool kanji});

List<_Run> _runs(String text) {
  final runs = <_Run>[];
  for (final character in text.runes) {
    final kanji = _isKanji(character);
    final letter = String.fromCharCode(character);
    if (runs.isNotEmpty && runs.last.kanji == kanji) {
      runs.last = (text: runs.last.text + letter, kanji: kanji);
    } else {
      runs.add((text: letter, kanji: kanji));
    }
  }
  return runs;
}

bool _hasKanji(String text) => text.runes.any(_isKanji);

/// Whether [text] holds a Han character: a kanji, a hanzi (with 々).
bool hasHanCharacter(String text) => _hasKanji(text);

bool _isKanji(int character) =>
    (character >= 0x3400 && character <= 0x9FFF) ||
    (character >= 0xF900 && character <= 0xFAFF) ||
    (character >= 0x20000 && character <= 0x3134F) ||
    character == 0x3005;

String _hiragana(String text) => String.fromCharCodes([
  for (final character in text.runes)
    if (character >= 0x30A1 && character <= 0x30F6)
      character - 0x60
    else
      character,
]);
