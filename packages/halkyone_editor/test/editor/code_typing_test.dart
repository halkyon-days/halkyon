import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/src/editor/code_typing.dart';

/// Text with its caret at `|`, or its selection between two.
TextEditingValue at(String marked) {
  final first = marked.indexOf('|');
  final last = marked.lastIndexOf('|');
  return TextEditingValue(
    text: marked.replaceAll('|', ''),
    selection: TextSelection(
      baseOffset: first,
      extentOffset: last == first ? first : last - 1,
    ),
  );
}

String marked(TextEditingValue value) {
  final TextSelection(:start, :end, :isCollapsed) = value.selection;
  final text = value.text;
  return isCollapsed
      ? '${text.substring(0, start)}|${text.substring(start)}'
      : '${text.substring(0, start)}|${text.substring(start, end)}|'
            '${text.substring(end)}';
}

/// Types [keys] one after another (`\b` is Backspace) into [from].
String type(String from, String keys, {String? language = 'dart'}) {
  var value = at(from);
  var closers = <int>[];
  for (final key in keys.split('')) {
    final TextEditingValue(:text, :selection) = value;
    final after = key == '\b'
        ? value.replaced(
            TextRange(
              start: selection.isCollapsed
                  ? selection.start - 1
                  : selection.start,
              end: selection.end,
            ),
            '',
          )
        : value.replaced(selection, key);
    // As a field reports it: the caret after what was typed.
    final typed = typedCode(
      value,
      after.copyWith(
        selection: TextSelection.collapsed(
          offset: key == '\b'
              ? text.length -
                    (text.length - selection.start) -
                    (selection.isCollapsed ? 1 : 0)
              : selection.start + 1,
        ),
      ),
      language: language,
      closers: closers,
    );
    value = typed.value;
    closers = typed.closers;
  }
  return marked(value);
}

/// What typing code does beside typing (Halkyon's ADR 0062, D9).
void main() {
  group('brackets and quotes', () {
    test('are closed as they are opened', () {
      expect(type('|', '('), '(|)');
      expect(type('|', '[{'), '[{|}]');
      expect(type('a = |;', '"'), 'a = "|";');
    });

    test('a closing one typed over the one put in moves past it', () {
      expect(type('f|', '(x)'), 'f(x)|');
      expect(type('|', "'a'"), "'a'|");
      expect(type('f|', '(g(x))'), 'f(g(x))|');
    });

    test('one that was there before is not typed over', () {
      expect(type('f(g(x|)', ')'), 'f(g(x)|)');
    });

    test('are not closed before a word, and an apostrophe is none', () {
      expect(type('|word', '('), '(|word');
      expect(type('don|', "'"), "don'|");
      expect(type('|word', '"'), '"|word');
    });

    test('wrap what is selected, which stays selected', () {
      expect(type('|word|', '('), '(|word|)');
      expect(type('a |b c| d', '"'), 'a "|b c|" d');
    });

    test('Backspace between a pair just opened takes both', () {
      expect(type('|', '(\b'), '|');
      expect(type('a|', '("\b\b'), 'a|');
      // A pair that was there already loses only what is before the caret.
      expect(type('(|)', '\b'), '|)');
    });

    test('quotes are left alone in plain text, and where a language means '
        'something else by them', () {
      expect(type('|', '"', language: null), '"|');
      expect(type('|', '(', language: null), '(|)');
      expect(type('&|', "'", language: 'rust'), "&'|");
      expect(type('|', '`', language: 'javascript'), '`|`');
      expect(type('|', '`'), '`|');
    });

    test('what is pasted, or still being composed, stays as it is', () {
      final before = at('|');
      final pasted = at('f(|');
      expect(
        typedCode(before, pasted, language: 'dart', closers: const []).value,
        pasted,
      );
      final composing = at('(|').copyWith(
        composing: const TextRange(start: 0, end: 1),
      );
      expect(
        typedCode(before, composing, language: 'dart', closers: const []).value,
        composing,
      );
    });
  });

  group('a new line', () {
    test('starts as far in as the one before, one step further after an '
        'opening bracket or a colon', () {
      expect(type('  a|', '\n'), '  a\n  |');
      expect(type('if (a) {|', '\n'), 'if (a) {\n  |');
      expect(type('def a():|', '\n', language: 'python'), 'def a():\n    |');
      expect(type('a {|', '\n', language: null), 'a {\n|');
    });

    test('between brackets puts the closing one on a line of its own', () {
      expect(type('  a |', '{\n'), '  a {\n    |\n  }');
      expect(type('  a {|}', '\n'), '  a {\n    |\n  }');
    });

    test('steps as the code does already', () {
      expect(type('a {\n    b\n}\nc {|', '\n'), contains('c {\n    |'));
      expect(type('a {\n\tb\n}\nc {|', '\n'), contains('c {\n\t|'));
      expect(type('func a() {|', '\n', language: 'go'), 'func a() {\n\t|');
    });
  });

  group('commenting out', () {
    String? toggled(String from, String? language) {
      final value = toggledComment(at(from), language);
      return value?.text;
    }

    test('comments the lines chosen, and takes it away again', () {
      expect(toggled('  |a\n  b|', 'dart'), '  // a\n  // b');
      expect(toggled('  |// a\n  // b|', 'dart'), '  a\n  b');
      expect(toggled('|a\n\n  b|', 'python'), '# a\n\n#   b');
      expect(toggled('a|', 'sql'), '-- a');
    });

    test('a line not commented yet comments them all', () {
      expect(toggled('|// a\nb|', 'dart'), '// // a\n// b');
    });

    test('goes around the line where a language has no other way', () {
      expect(toggled('<a>|', 'html'), '<!-- <a> -->');
      expect(toggled('<!-- <a> -->|', 'html'), '<a>');
      expect(toggled('a: b|', 'css'), '/* a: b */');
    });

    test('does nothing without comments to write', () {
      expect(toggled('{}|', 'json'), isNull);
      expect(toggled('a|', null), isNull);
      expect(toggled('a|', 'brainfuck'), isNull);
    });

    test('keeps the caret on its text', () {
      expect(marked(toggledComment(at('  ab|c'), 'dart')!), '  // ab|c');
      expect(marked(toggledComment(at('  // ab|c'), 'dart')!), '  ab|c');
    });
  });

  group('moving lines', () {
    String? moved(String from, {required bool up}) {
      final value = movedLines(at(from), up: up);
      return value == null ? null : marked(value);
    }

    test('moves the line of the caret, or those chosen', () {
      expect(moved('a\nb|\nc', up: true), 'b|\na\nc');
      expect(moved('a\nb|\nc', up: false), 'a\nc\nb|');
      expect(moved('a\n|b\nc|\nd', up: false), 'a\nd\n|b\nc|');
      expect(moved('a\n|b\nc|\nd', up: true), '|b\nc|\na\nd');
    });

    test('stops at either end', () {
      expect(moved('a|\nb', up: true), isNull);
      expect(moved('a\nb|', up: false), isNull);
    });

    test('a line chosen up to its end alone is not followed by the next', () {
      expect(moved('|a\n|b\nc', up: false), 'b\n|a\n|c');
    });
  });

  group('indenting', () {
    test('moves the lines chosen in and out', () {
      expect(
        indented(at('|one\ntwo|'), null).text,
        '  one\n  two',
      );
      expect(
        outdented(at('  |one\n  two|'), null).text,
        'one\ntwo',
      );
      expect(marked(indented(at('one|'), null)), 'one  |');
      expect(marked(indented(at('one|'), 'python')), 'one    |');
      expect(outdented(at('\tone|'), null).text, 'one');
    });
  });
}
