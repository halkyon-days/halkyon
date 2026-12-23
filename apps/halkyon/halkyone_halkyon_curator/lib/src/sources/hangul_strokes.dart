import 'package:halkyone_halkyon_curator/src/sources/kanjivg.dart';

/// How the Hangul letters (jamo) are written, the curator's own (CC0): no
/// openly licensed data draws them, so they are drawn here, each stroke a
/// line through KanjiVG's 109 × 109 square, in the order Korean schools
/// teach (ㄹ: ㄱ, the middle bar, ㄴ; ㅇ from the top, anticlockwise).
/// Doubled consonants and the clusters that close syllables (ㄲ, ㄺ) are
/// their two letters side by side, each narrowed to its half.
Map<String, CharacterStrokes> hangulStrokes() => {
  for (final MapEntry(key: letter, value: strokes) in _letters.entries)
    letter: (strokes: strokes, components: const []),
  for (final (letter, left, right) in _pairs)
    letter: (
      strokes: [
        for (final stroke in _letters[left]!) _narrowed(stroke, 12, 53),
        for (final stroke in _letters[right]!) _narrowed(stroke, 56, 97),
      ],
      components: [left, right],
    ),
};

/// The letters drawn on their own, each filling the square as a letter
/// learnt alone is written.
const _letters = {
  'ㄱ': ['M24,26 L80,26 L79,58 L66,88'],
  'ㄴ': ['M28,22 L28,82 L86,82'],
  'ㄷ': ['M26,24 L84,24', 'M28,24 L28,84 L86,84'],
  'ㄹ': ['M26,22 L80,22 L80,52', 'M28,52 L80,52', 'M28,52 L28,86 L84,86'],
  'ㅁ': ['M26,24 L26,86', 'M26,24 L82,24 L82,86', 'M26,86 L82,86'],
  'ㅂ': ['M28,20 L28,86', 'M80,20 L80,86', 'M28,52 L80,52', 'M28,86 L80,86'],
  'ㅅ': ['M56,20 L52,48 L24,86', 'M52,50 L86,86'],
  'ㅇ': [_ieung],
  'ㅈ': ['M24,26 L80,26 L50,56 L22,88', 'M52,54 L86,88'],
  'ㅊ': ['M54,12 L56,24', 'M24,34 L80,34 L50,62 L22,92', 'M52,60 L86,92'],
  'ㅋ': ['M24,26 L80,26 L79,58 L66,88', 'M26,54 L78,54'],
  'ㅌ': ['M28,22 L84,22', 'M28,52 L82,52', 'M28,22 L28,86 L86,86'],
  'ㅍ': ['M22,24 L86,24', 'M38,24 L40,84', 'M70,24 L68,84', 'M18,86 L90,86'],
  'ㅎ': ['M54,10 L54,22', 'M26,32 L82,32', _hieutCircle],
  'ㅏ': ['M46,12 L46,96', 'M46,52 L76,52'],
  'ㅑ': ['M46,12 L46,96', 'M46,40 L76,40', 'M46,64 L76,64'],
  'ㅓ': ['M30,52 L62,52', 'M62,12 L62,96'],
  'ㅕ': ['M30,40 L62,40', 'M30,64 L62,64', 'M62,12 L62,96'],
  'ㅗ': ['M54,38 L54,66', 'M14,68 L94,68'],
  'ㅛ': ['M40,40 L40,66', 'M68,40 L68,66', 'M14,68 L94,68'],
  'ㅜ': ['M14,42 L94,42', 'M54,44 L54,76'],
  'ㅠ': ['M14,42 L94,42', 'M40,44 L40,76', 'M68,44 L68,76'],
  'ㅡ': ['M14,54 L94,54'],
  'ㅣ': ['M54,12 L54,96'],
  'ㅐ': ['M34,12 L34,96', 'M34,52 L56,52', 'M66,12 L66,96'],
  'ㅒ': ['M34,12 L34,96', 'M34,40 L56,40', 'M34,64 L56,64', 'M66,12 L66,96'],
  'ㅔ': ['M22,52 L48,52', 'M48,12 L48,96', 'M72,12 L72,96'],
  'ㅖ': ['M22,40 L48,40', 'M22,64 L48,64', 'M48,12 L48,96', 'M72,12 L72,96'],
  'ㅘ': ['M36,48 L36,68', 'M10,70 L60,70', 'M72,10 L72,98', 'M72,54 L94,54'],
  'ㅙ': [
    'M30,48 L30,68',
    'M8,70 L50,70',
    'M62,10 L62,98',
    'M62,54 L78,54',
    'M86,10 L86,98',
  ],
  'ㅚ': ['M38,48 L38,68', 'M10,70 L64,70', 'M78,10 L78,98'],
  'ㅝ': ['M8,46 L58,46', 'M34,48 L34,76', 'M56,58 L76,58', 'M76,10 L76,98'],
  'ㅞ': [
    'M6,46 L48,46',
    'M28,48 L28,76',
    'M50,58 L64,58',
    'M64,10 L64,98',
    'M86,10 L86,98',
  ],
  'ㅟ': ['M8,46 L62,46', 'M36,48 L36,76', 'M78,10 L78,98'],
  'ㅢ': ['M10,58 L64,58', 'M78,10 L78,98'],
};

/// ㅇ's circle, from its top anticlockwise.
const _ieung =
    'M54.5,24.5 C38,24.5 24.5,38 24.5,54.5 C24.5,71 38,84.5 54.5,84.5 '
    'C71,84.5 84.5,71 84.5,54.5 C84.5,38 71,24.5 54.5,24.5';

/// ㅎ's circle, smaller below its bars.
const _hieutCircle =
    'M54,42 C42,42 32,52 32,64 C32,76 42,86 54,86 C66,86 76,76 76,64 '
    'C76,52 66,42 54,42';

/// The letters of two consonants side by side: the doubled ones, and the
/// clusters that close syllables (닭's ㄺ).
const _pairs = [
  ('ㄲ', 'ㄱ', 'ㄱ'),
  ('ㄸ', 'ㄷ', 'ㄷ'),
  ('ㅃ', 'ㅂ', 'ㅂ'),
  ('ㅆ', 'ㅅ', 'ㅅ'),
  ('ㅉ', 'ㅈ', 'ㅈ'),
  ('ㄳ', 'ㄱ', 'ㅅ'),
  ('ㄵ', 'ㄴ', 'ㅈ'),
  ('ㄶ', 'ㄴ', 'ㅎ'),
  ('ㄺ', 'ㄹ', 'ㄱ'),
  ('ㄻ', 'ㄹ', 'ㅁ'),
  ('ㄼ', 'ㄹ', 'ㅂ'),
  ('ㄽ', 'ㄹ', 'ㅅ'),
  ('ㄾ', 'ㄹ', 'ㅌ'),
  ('ㄿ', 'ㄹ', 'ㅍ'),
  ('ㅀ', 'ㄹ', 'ㅎ'),
  ('ㅄ', 'ㅂ', 'ㅅ'),
];

/// [stroke] with its x coordinates narrowed from the square's 10 to 99
/// into [from] to [to], its y as it was.
String _narrowed(String stroke, double from, double to) {
  String scaled(String x) {
    final value = from + (double.parse(x) - 10) * (to - from) / 89;
    return value.toStringAsFixed(1).replaceAll(RegExp(r'\.0$'), '');
  }

  // Every point is `x,y` after a command letter or a space.
  return stroke.replaceAllMapped(
    RegExp(r'(-?\d+(?:\.\d+)?),(-?\d+(?:\.\d+)?)'),
    (match) => '${scaled(match[1]!)},${match[2]}',
  );
}
