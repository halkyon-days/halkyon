import 'package:halkyone_content/rich_text.dart';
import 'package:test/test.dart';

/// The languages of code blocks (Halkyon's ADR 0062, D1).
void main() {
  test('a language is kept by its usual name, however a fence says it', () {
    expect(codeLanguageOf('dart'), 'dart');
    expect(codeLanguageOf(' Dart '), 'dart');
    expect(codeLanguageOf('py'), 'python');
    expect(codeLanguageOf('C++'), 'cpp');
    expect(codeLanguageOf('sh'), 'bash');
    expect(codeLanguageOf('dart title="main.dart"'), 'dart');
    expect(codeLanguageOf('{.python}'), 'python');
  });

  test('one not listed stays as it is called', () {
    expect(codeLanguageOf('Brainfuck'), 'brainfuck');
    expect(codeLanguageName('brainfuck'), 'brainfuck');
  });

  test('none, plain text or nonsense is no language', () {
    for (final fence in [
      null,
      '',
      '  ',
      'text',
      'plaintext',
      'txt',
      '"quoted"',
      'x' * 41,
    ]) {
      expect(codeLanguageOf(fence), isNull, reason: fence);
    }
  });

  test('every alias leads to a listed language, every name to itself', () {
    for (final id in codeLanguages.keys) {
      expect(codeLanguageOf(id), id, reason: id);
    }
    expect(codeLanguageName('cpp'), 'C++');
  });
}
