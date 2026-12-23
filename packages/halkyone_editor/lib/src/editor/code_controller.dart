import 'dart:async';

import 'package:flutter/services.dart';
import 'package:halkyone_editor/src/editor/code_colours.dart';
import 'package:halkyone_editor/src/editor/code_tokens.dart';
import 'package:halkyone_editor/src/editor/code_typing.dart';
import 'package:material_ui/material_ui.dart';

/// Code as it is written: its text in its colours, read anew once typing
/// pauses, and what typing adds to it ([typedCode]; Halkyon's ADR 0062, D8
/// and D9). As a formatter it goes into its own field.
class CodeController({super.text, var String? _language})
    extends TextEditingController
    implements TextInputFormatter {
  /// How long typing pauses before the colours are read anew.
  static const _pause = Duration(milliseconds: 150);

  late var _pieces = codeTokens(text, _language);
  Timer? _reading;

  /// The closing brackets and quotes put in and not typed yet, and those of
  /// the text just typed, until it is this one.
  var _closers = const <int>[];
  TypedCode? _typed;

  /// Behind the first bracket or quote they close: a caret before it has
  /// left them.
  var _opened = 0;

  /// The language the code is in, if any.
  String? get language => _language;
  set language(String? language) {
    _language = language;
    _read();
  }

  @override
  set value(TextEditingValue newValue) {
    final before = value;
    final typed = _typed;
    _typed = null;
    if (typed != null && typed.value.text == newValue.text) {
      if (_closers.isEmpty) {
        _opened = newValue.selection.start;
      }
      _closers = typed.closers;
    } else if (before.text != newValue.text ||
        newValue.selection.start < _opened) {
      _closers = const [];
    } else {
      _closers = closersAfterMove(newValue, _closers);
    }
    if (before.text != newValue.text) {
      _pieces = movedTokens(_pieces, before.text, newValue.text);
      _reading?.cancel();
      _reading = Timer(_pause, _read);
    }
    super.value = newValue;
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final typed = typedCode(
      oldValue,
      newValue,
      language: _language,
      closers: _closers,
    );
    _typed = typed;
    return typed.value;
  }

  void _read() {
    _reading?.cancel();
    _pieces = codeTokens(text, _language);
    notifyListeners();
  }

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    required bool withComposing,
    TextStyle? style,
  }) => codeSpan(
    Theme.of(context),
    text,
    _pieces,
    style: style,
    composing: withComposing && value.isComposingRangeValid
        ? value.composing
        : TextRange.empty,
  );

  @override
  void dispose() {
    _reading?.cancel();
    super.dispose();
  }
}
