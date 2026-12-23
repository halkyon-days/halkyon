import 'package:dart_style/dart_style.dart';
import 'package:halkyone_editor/halkyone_editor.dart';

/// How code blocks' code is laid out on this device, by language (Halkyon's
/// ADR 0062, D11): Dart by dart_style.
const Map<String, CodeFormatter> halkyonCodeFormatters = {'dart': formatDart};

/// [code] laid out as `dart format` does: a file, or statements alone, as a
/// flashcard holds them. Ends in a new line only where [code] does.
Future<String> formatDart(String code) async {
  final formatter = DartFormatter(
    languageVersion: DartFormatter.latestLanguageVersion,
  );
  try {
    return _endingAs(code, formatter.format(code));
  } on FormatterException catch (asFile) {
    // Statements alone: in a function's body, then out of it again.
    const head = 'void _() {\n';
    final String body;
    try {
      body = formatter.format('$head$code\n}\n');
    } on FormatterException {
      throw CodeFormatException(_where(code, asFile));
    }
    final lines = body.split('\n');
    return _endingAs(
      code,
      [
        for (final line in lines.sublist(1, lines.length - 2))
          if (line.startsWith('  ')) line.substring(2) else line,
      ].join('\n'),
    );
  }
}

String _endingAs(String code, String laidOut) =>
    code.endsWith('\n') ? '${laidOut.trimRight()}\n' : laidOut.trimRight();

/// The first error of [error], as `line:column: what`.
String _where(String code, FormatterException error) {
  final first = error.errors.first;
  final before = code.substring(0, first.offset.clamp(0, code.length));
  final line = '\n'.allMatches(before).length + 1;
  final column = before.length - (before.lastIndexOf('\n') + 1) + 1;
  return '$line:$column: ${first.message}';
}
