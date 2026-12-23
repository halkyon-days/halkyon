import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/code_formatting.dart';

/// Code blocks' code laid out as its language's tools do (Halkyon's ADR
/// 0062, D11, the developer's, 3 Dec 2026).
void main() {
  final dart = halkyonCodeFormatters['dart']!;

  group('Dart, by dart_style', () {
    test('a file', () async {
      expect(
        await dart('void main( ){print( 1 );}\n'),
        'void main() {\n  print(1);\n}\n',
      );
    });

    test('statements alone, as a flashcard holds them, without the new line '
        'a file ends in', () async {
      expect(
        await dart('var x=1;\nif(x>0){print( x );}'),
        'var x = 1;\nif (x > 0) {\n  print(x);\n}',
      );
    });

    test("code that doesn't parse is refused, saying where", () async {
      await expectLater(
        dart('void main() {\n  print(1;\n}'),
        throwsA(
          isA<CodeFormatException>().having(
            (error) => error.message,
            'message',
            startsWith('2:'),
          ),
        ),
      );
    });
  });
}
