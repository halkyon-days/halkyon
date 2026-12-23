import 'dart:math' as math;

import 'package:flutter/services.dart';

/// What typing made of the text: it, and where the closing brackets and
/// quotes stand that were put in and not typed yet.
typedef TypedCode = ({TextEditingValue value, List<int> closers});

/// [after], which one key made of [before], with what writing code in
/// [language] adds (Halkyon's ADR 0062, D9): brackets and quotes closed as
/// they are opened, or put around what was selected; the closing ones at
/// [closers] typed over, or taken with the one before them by Backspace; and
/// a new line as far in as it belongs. Anything else, as pasted text or what
/// a keyboard is still composing, stays as it is.
TypedCode typedCode(
  TextEditingValue before,
  TextEditingValue after, {
  required String? language,
  required List<int> closers,
}) {
  final kept = _closersIn(after, before, closers);
  final TextEditingValue(:text, :selection) = before;
  final composing = after.composing.isValid && !after.composing.isCollapsed;
  if (!selection.isValid || !after.selection.isCollapsed || composing) {
    return (value: after, closers: kept);
  }
  final start = selection.start;
  final end = selection.end;
  if (selection.isCollapsed &&
      start > 0 &&
      after.text == text.replaceRange(start - 1, start, '')) {
    return closers.contains(start) && _pairs[text[start - 1]] == text[start]
        ? (
            value: after.replaced(TextRange(start: start - 1, end: start), ''),
            closers: [
              for (final closer in closers)
                if (closer > start) closer - 2,
            ],
          )
        : (value: after, closers: kept);
  }
  if (after.selection.start != start + 1 ||
      after.text.length != text.length - (end - start) + 1) {
    return (value: after, closers: kept);
  }
  final key = after.text[start];
  if (after.text != text.replaceRange(start, end, key)) {
    return (value: after, closers: kept);
  }
  if (key == '\n') {
    return (value: _newLine(before, language), closers: const []);
  }
  if (selection.isCollapsed && closers.contains(start) && text[start] == key) {
    return (
      value: before.copyWith(
        selection: TextSelection.collapsed(offset: start + 1),
        composing: TextRange.empty,
      ),
      closers: [
        for (final closer in closers)
          if (closer != start) closer,
      ],
    );
  }
  final closing = _closes(key, language) ? _pairs[key] : null;
  if (closing == null) {
    return (value: after, closers: kept);
  }
  if (!selection.isCollapsed) {
    return (
      value: TextEditingValue(
        text: text.replaceRange(
          start,
          end,
          '$key${text.substring(start, end)}$closing',
        ),
        selection: TextSelection(
          baseOffset: selection.baseOffset + 1,
          extentOffset: selection.extentOffset + 1,
        ),
      ),
      closers: const [],
    );
  }
  final next = start < text.length ? text[start] : ' ';
  final last = start > 0 ? text[start - 1] : ' ';
  final quote = key == closing;
  if (!_endsWord.hasMatch(next) ||
      quote && (last == key || _word.hasMatch(last))) {
    return (value: after, closers: kept);
  }
  return (
    value: after.copyWith(
      text: after.text.replaceRange(start + 1, start + 1, closing),
    ),
    closers: [
      start + 1,
      for (final closer in kept) closer + 1,
    ],
  );
}

/// [value] with the lines chosen a step further in, or the step put in at
/// the caret.
TextEditingValue indented(TextEditingValue value, String? language) {
  final TextEditingValue(:text, :selection) = value;
  final step = _stepOf(text, language);
  return selection.isCollapsed
      ? value.replaced(TextRange.collapsed(selection.start), step)
      : _edited(value, [
          for (final (:start, :end) in _linesOf(value))
            if (text.substring(start, end).trim().isNotEmpty)
              (at: start, remove: 0, insert: step, behind: false),
        ]);
}

/// [value] with the lines chosen, or the caret's, a step back out.
TextEditingValue outdented(TextEditingValue value, String? language) {
  final TextEditingValue(:text) = value;
  final step = _stepOf(text, language);
  final width = step == '\t' ? 4 : step.length;
  return _edited(value, [
    for (final (:start, :end) in _linesOf(value))
      if (RegExp('^(?:\t| {1,$width})').stringMatch(text.substring(start, end))
          case final out?)
        (at: start, remove: out.length, insert: '', behind: false),
  ]);
}

/// [value] with the lines chosen, or the caret's, commented out in
/// [language], or no longer so where they all were; null for a language
/// without comments, or none.
TextEditingValue? toggledComment(TextEditingValue value, String? language) {
  final marks = _comments[language];
  final text = value.text;
  final lines = [
    for (final line in _linesOf(value))
      if (text.substring(line.start, line.end).trim().isNotEmpty) line,
  ];
  if (marks == null || lines.isEmpty) {
    return null;
  }
  final (open, close) = marks;
  String body(_Line line) => text.substring(line.start, line.end);
  int indentOf(_Line line) => body(line).length - body(line).trimLeft().length;
  if (lines.every((line) {
    final written = body(line).trim();
    return written.startsWith(open) &&
        written.endsWith(close) &&
        written.length >= open.length + close.length;
  })) {
    return _edited(value, [
      for (final line in lines) ...[
        (
          at: line.start + indentOf(line),
          remove:
              open.length +
              (body(line).trimLeft().startsWith('$open ') ? 1 : 0),
          insert: '',
          behind: false,
        ),
        if (close.isNotEmpty)
          () {
            final written = body(line).trimRight();
            final length = close.length + (written.endsWith(' $close') ? 1 : 0);
            return (
              at: line.start + written.length - length,
              remove: length,
              insert: '',
              behind: false,
            );
          }(),
      ],
    ]);
  }
  final indent = lines.map(indentOf).reduce(math.min);
  return _edited(value, [
    for (final line in lines) ...[
      (at: line.start + indent, remove: 0, insert: '$open ', behind: false),
      if (close.isNotEmpty)
        (at: line.end, remove: 0, insert: ' $close', behind: true),
    ],
  ]);
}

/// [value] with the lines chosen, or the caret's, changing places with the
/// line above or below; null at either end.
TextEditingValue? movedLines(TextEditingValue value, {required bool up}) {
  final TextEditingValue(:text, :selection) = value;
  final lines = _linesOf(value);
  if (lines.isEmpty) {
    return null;
  }
  final start = lines.first.start;
  final end = lines.last.end;
  if (up ? start == 0 : end == text.length) {
    return null;
  }
  final moved = text.substring(start, end);
  final String changed;
  final int by;
  if (up) {
    final above = start < 2 ? 0 : text.lastIndexOf('\n', start - 2) + 1;
    final other = text.substring(above, start - 1);
    changed = text.replaceRange(above, end, '$moved\n$other');
    by = above - start;
  } else {
    final below = text.indexOf('\n', end + 1);
    final other = text.substring(end + 1, below < 0 ? text.length : below);
    changed = text.replaceRange(
      start,
      end + 1 + other.length,
      '$other\n$moved',
    );
    by = other.length + 1;
  }
  return TextEditingValue(
    text: changed,
    selection: TextSelection(
      baseOffset: math.min(selection.baseOffset + by, changed.length),
      extentOffset: math.min(selection.extentOffset + by, changed.length),
    ),
  );
}

/// The [closers] of [before] still waiting in [after]: in their text, behind
/// the caret and on its line.
List<int> _closersIn(
  TextEditingValue after,
  TextEditingValue before,
  List<int> closers,
) {
  final caret = after.selection.isValid ? after.selection.end : 0;
  final behind = after.text.length - caret;
  final from = before.text.length - behind;
  if (closers.isEmpty ||
      from < 0 ||
      before.text.substring(from) != after.text.substring(caret)) {
    return const [];
  }
  final by = after.text.length - before.text.length;
  return [
    for (final closer in closers)
      if (closer >= from &&
          !after.text.substring(caret, closer + by).contains('\n'))
        closer + by,
  ];
}

/// The [closers] still waiting once the caret moved without typing.
List<int> closersAfterMove(TextEditingValue value, List<int> closers) =>
    _closersIn(value, value, closers);

TextEditingValue _newLine(TextEditingValue before, String? language) {
  final TextEditingValue(:text, :selection) = before;
  final line = text.substring(
    selection.start == 0 ? 0 : text.lastIndexOf('\n', selection.start - 1) + 1,
    selection.start,
  );
  final indent = _indent.stringMatch(line)!;
  final written = line.trimRight();
  final last = written.isEmpty ? '' : written[written.length - 1];
  final opens = language != null && last.isNotEmpty && '{[(:'.contains(last);
  final further = opens ? '$indent${_stepOf(text, language)}' : indent;
  final closes =
      opens &&
      last != ':' &&
      selection.end < text.length &&
      text[selection.end] == _pairs[last];
  return TextEditingValue(
    text: text.replaceRange(
      selection.start,
      selection.end,
      closes ? '\n$further\n$indent' : '\n$further',
    ),
    selection: TextSelection.collapsed(
      offset: selection.start + 1 + further.length,
    ),
  );
}

/// What a step further in is in [text]: as it steps already, else as code in
/// [language] usually does.
String _stepOf(String text, String? language) {
  var least = 0;
  for (final line in text.split('\n')) {
    if (line.trim().isEmpty) {
      continue;
    }
    if (line.startsWith('\t')) {
      return '\t';
    }
    final spaces = line.length - line.trimLeft().length;
    if (spaces > 0 && (least == 0 || spaces < least)) {
      least = spaces;
    }
  }
  return switch (least) {
    2 || 3 || 4 || 8 => ' ' * least,
    _ => switch (language) {
      'go' => '\t',
      'python' ||
      'java' ||
      'csharp' ||
      'rust' ||
      'kotlin' ||
      'php' ||
      'swift' => '    ',
      _ => '  ',
    },
  };
}

typedef _Line = ({int start, int end});

/// The lines the selection of [value] touches; the one it only reaches the
/// start of left out.
List<_Line> _linesOf(TextEditingValue value) {
  final TextEditingValue(:text, :selection) = value;
  if (!selection.isValid) {
    return const [];
  }
  final last =
      !selection.isCollapsed &&
          selection.end > 0 &&
          text[selection.end - 1] == '\n'
      ? selection.end - 1
      : selection.end;
  var start = selection.start == 0
      ? 0
      : text.lastIndexOf('\n', selection.start - 1) + 1;
  final lines = <_Line>[];
  while (true) {
    final next = text.indexOf('\n', start);
    final end = next < 0 ? text.length : next;
    lines.add((start: start, end: end));
    if (end >= last) {
      return lines;
    }
    start = end + 1;
  }
}

/// A change within lines; what is put in `behind` a place leaves a caret
/// there before it.
typedef _Edit = ({int at, int remove, String insert, bool behind});

/// [value] with [edits], in their order, made; its selection stays on the
/// text it was on.
TextEditingValue _edited(TextEditingValue value, List<_Edit> edits) {
  final TextEditingValue(:text, :selection) = value;
  final changed = StringBuffer();
  var from = 0;
  for (final edit in edits) {
    changed
      ..write(text.substring(from, edit.at))
      ..write(edit.insert);
    from = edit.at + edit.remove;
  }
  changed.write(text.substring(from));
  int moved(int offset) {
    var by = 0;
    for (final edit in edits) {
      if (offset < edit.at || edit.behind && offset == edit.at) {
        break;
      }
      by += edit.insert.length - math.min(edit.remove, offset - edit.at);
    }
    return offset + by;
  }

  return TextEditingValue(
    text: changed.toString(),
    selection: TextSelection(
      baseOffset: moved(selection.baseOffset),
      extentOffset: moved(selection.extentOffset),
    ),
  );
}

/// Whether [key] is closed in [language]: brackets in all code, quotes where
/// they hold text.
bool _closes(String key, String? language) => switch (key) {
  '(' || '[' || '{' => true,
  '"' => language != null,
  // Elsewhere an apostrophe, a lifetime or a transposed matrix.
  "'" => language != null && !_bareApostrophe.contains(language),
  '`' => const {
    'javascript',
    'typescript',
    'go',
    'bash',
    'markdown',
  }.contains(language),
  _ => false,
};

const _bareApostrophe = {
  'rust',
  'haskell',
  'latex',
  'markdown',
  'html',
  'xml',
  'matlab',
  'julia',
};

const _pairs = {
  '(': ')',
  '[': ']',
  '{': '}',
  '"': '"',
  "'": "'",
  '`': '`',
};

final _indent = RegExp(r'^[ \t]*');
final _word = RegExp(r'[\p{L}\p{N}_]', unicode: true);
final _endsWord = RegExp(r'[\s)\]},;:]');

const _slashes = ('//', '');
const _hash = ('#', '');
const _dashes = ('--', '');
const _percent = ('%', '');
const _angled = ('<!--', '-->');

/// How a line is commented out: what comes before it, and behind it.
const _comments = <String, (String, String)>{
  'bash': _hash,
  'c': _slashes,
  'csharp': _slashes,
  'cpp': _slashes,
  'css': ('/*', '*/'),
  'dart': _slashes,
  'dockerfile': _hash,
  'elixir': _hash,
  'go': _slashes,
  'haskell': _dashes,
  'html': _angled,
  'java': _slashes,
  'javascript': _slashes,
  'julia': _hash,
  'kotlin': _slashes,
  'latex': _percent,
  'lua': _dashes,
  'markdown': _angled,
  'matlab': _percent,
  'perl': _hash,
  'php': _slashes,
  'powershell': _hash,
  'python': _hash,
  'r': _hash,
  'ruby': _hash,
  'rust': _slashes,
  'scala': _slashes,
  'sql': _dashes,
  'swift': _slashes,
  'typescript': _slashes,
  'xml': _angled,
  'yaml': _hash,
};
