import 'dart:convert';

/// What stands between a card's front and its back on a line of text.
enum CardSeparator(final String char) {
  /// What Quizlet and Anki export, and what text rarely holds otherwise.
  tab('\t'),
  comma(','),
  semicolon(';');

  /// The separator a file named [fileName] most likely uses: commas in a
  /// CSV file, tabs in anything else.
  static CardSeparator forFile(String fileName) =>
      fileName.toLowerCase().endsWith('.csv') ? comma : tab;
}

/// A card's front and back, read from a line of text.
typedef CardLine = ({String front, String back});

/// The cards in [text]: one per record, as spreadsheets write them: a line,
/// unless a field in double quotes runs over several (a doubled quote
/// inside stands for one). A record's fields are split at [separator]
/// outside quotes; the first is the front, the rest the back, joined by the
/// separator again, so a back may hold one too. Blank records, those
/// without a second field and those with an empty side (a header without a
/// back, say) are left out, and so is a line whose quote never closes.
List<CardLine> parseCardLines(String text, CardSeparator separator) => [
  for (final fields in _records(_withoutBom(text), separator.char))
    if (fields.length >= 2)
      if ((
            front: fields.first.trim(),
            back: fields.skip(1).join(separator.char).trim(),
          )
          case final card when card.front.isNotEmpty && card.back.isNotEmpty)
        card,
];

/// The separator [text] uses, by what most of its first lines hold outside
/// quotes: tabs, semicolons (what spreadsheets write where a comma is the
/// decimal mark, in German say) or commas; by [fileName] when they hold
/// none ([CardSeparator.forFile]).
CardSeparator guessSeparator(String text, {required String fileName}) {
  final lines = [
    for (final line in const LineSplitter().convert(_withoutBom(text)))
      if (line.trim().isNotEmpty) line.replaceAll(RegExp('"[^"]*"'), ''),
  ].take(20);
  var best = CardSeparator.forFile(fileName);
  var bestCount = 0;
  for (final separator in CardSeparator.values) {
    final count = lines.where((line) => line.contains(separator.char)).length;
    if (count > bestCount) {
      best = separator;
      bestCount = count;
    }
  }
  return best;
}

/// The text in [bytes] as a spreadsheet or text editor saved it: UTF-8, or
/// UTF-16 with its byte order mark (what Excel saves as "Unicode text"), or
/// else Windows-1252 (what older Excel saves as CSV in western Europe).
String decodeCardText(List<int> bytes) {
  if (bytes.length >= 2) {
    final (first, second) = (bytes[0], bytes[1]);
    final littleEndian = first == 0xFF && second == 0xFE;
    if (littleEndian || (first == 0xFE && second == 0xFF)) {
      return String.fromCharCodes([
        for (var i = 2; i + 1 < bytes.length; i += 2)
          if (littleEndian)
            bytes[i] | bytes[i + 1] << 8
          else
            bytes[i] << 8 | bytes[i + 1],
      ]);
    }
  }
  try {
    return utf8.decode(bytes);
  } on FormatException {
    return String.fromCharCodes([
      for (final byte in bytes) _windows1252[byte] ?? byte,
    ]);
  }
}

/// Where Windows-1252 differs from Latin-1: 0x80 to 0x9F hold signs (€,
/// curly quotes, dashes) rather than control characters.
const _windows1252 = {
  0x80: 0x20AC,
  0x82: 0x201A,
  0x83: 0x0192,
  0x84: 0x201E,
  0x85: 0x2026,
  0x86: 0x2020,
  0x87: 0x2021,
  0x88: 0x02C6,
  0x89: 0x2030,
  0x8A: 0x0160,
  0x8B: 0x2039,
  0x8C: 0x0152,
  0x8E: 0x017D,
  0x91: 0x2018,
  0x92: 0x2019,
  0x93: 0x201C,
  0x94: 0x201D,
  0x95: 0x2022,
  0x96: 0x2013,
  0x97: 0x2014,
  0x98: 0x02DC,
  0x99: 0x2122,
  0x9A: 0x0161,
  0x9B: 0x203A,
  0x9C: 0x0153,
  0x9E: 0x017E,
  0x9F: 0x0178,
};

/// [text] without the byte order mark spreadsheets put before UTF-8 text.
String _withoutBom(String text) =>
    text.startsWith('\uFEFF') ? text.substring(1) : text;

/// The records of [text], each its fields: split at [separator] outside
/// double quotes, a record ending at a line break outside them. A quote
/// that never closes spoils only its own line: reading goes on after it.
List<List<String>> _records(String text, String separator) {
  final records = <List<String>>[];
  var i = 0;
  while (i < text.length) {
    final start = i;
    final fields = <String>[];
    var field = StringBuffer();
    var quoted = false;
    var unclosed = false;
    while (true) {
      if (i >= text.length) {
        unclosed = quoted;
        break;
      }
      final char = text[i];
      if (quoted) {
        if (char == '"' && text.startsWith('""', i)) {
          field.write('"');
          i += 2;
        } else if (char == '"') {
          quoted = false;
          i++;
        } else {
          field.write(char);
          i++;
        }
      } else if (char == '"' && field.toString().trim().isEmpty) {
        // A quoted field, spaces before it left out.
        field = StringBuffer();
        quoted = true;
        i++;
      } else if (text.startsWith(separator, i)) {
        fields.add(field.toString());
        field = StringBuffer();
        i += separator.length;
      } else if (char == '\n' || char == '\r') {
        i += char == '\r' && text.startsWith('\r\n', i) ? 2 : 1;
        break;
      } else {
        field.write(char);
        i++;
      }
    }
    if (unclosed) {
      final end = text.indexOf('\n', start);
      i = end < 0 ? text.length : end + 1;
      continue;
    }
    fields.add(field.toString());
    records.add(fields);
  }
  return records;
}
