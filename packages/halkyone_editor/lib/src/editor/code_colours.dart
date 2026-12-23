import 'package:halkyone_editor/src/editor/code_tokens.dart';
import 'package:material_ui/material_ui.dart';

/// The colour of [token] on a code block's ground (Halkyon's ADR 0062, D8),
/// read at 4.5 to 1 and more in light and dark.
Color codeColour(ThemeData theme, CodeToken token) =>
    theme.brightness == Brightness.light
    ? switch (token) {
        CodeToken.comment => const Color(0xFF525C70),
        CodeToken.keyword => const Color(0xFF7A2A9C),
        CodeToken.string => const Color(0xFF1B6236),
        CodeToken.number => const Color(0xFF944000),
        CodeToken.type => const Color(0xFF0A5F6B),
        CodeToken.function => const Color(0xFF2440B5),
        CodeToken.meta => const Color(0xFF75500A),
        CodeToken.name => const Color(0xFF93284F),
      }
    : switch (token) {
        CodeToken.comment => const Color(0xFF9BA5BA),
        CodeToken.keyword => const Color(0xFFCBA6F5),
        CodeToken.string => const Color(0xFF93D3A2),
        CodeToken.number => const Color(0xFFF2AC7C),
        CodeToken.type => const Color(0xFF74D0D8),
        CodeToken.function => const Color(0xFF9FB8FF),
        CodeToken.meta => const Color(0xFFE4BE74),
        CodeToken.name => const Color(0xFFF2A3B9),
      };

/// What marks the line being written, over a block's ground.
Color codeLineColour(ThemeData theme) =>
    theme.colorScheme.onSurface.withValues(alpha: 0.05);

/// The colour of the lines' numbers.
Color codeNumberColour(ThemeData theme) => codeColour(theme, CodeToken.comment);

/// [text] with its [pieces] in their colours, underlining [composing] as
/// fields do with what a keyboard hasn't settled yet.
TextSpan codeSpan(
  ThemeData theme,
  String text,
  List<CodePiece> pieces, {
  TextStyle? style,
  TextRange composing = TextRange.empty,
}) {
  final children = <TextSpan>[];
  void add(int start, int end, CodeToken? token) {
    if (start >= end) {
      return;
    }
    final colour = token == null ? null : codeColour(theme, token);
    void piece(int from, int to, {bool underlined = false}) {
      if (from < to) {
        children.add(
          TextSpan(
            text: text.substring(from, to),
            style: colour == null && !underlined
                ? null
                : TextStyle(
                    color: colour,
                    decoration: underlined ? TextDecoration.underline : null,
                  ),
          ),
        );
      }
    }

    final from = composing.isValid ? composing.start.clamp(start, end) : end;
    final to = composing.isValid ? composing.end.clamp(start, end) : end;
    piece(start, from);
    piece(from, to, underlined: true);
    piece(to, end);
  }

  var at = 0;
  for (final (:start, :end, :token) in pieces) {
    // Never past the text, whatever it has become since.
    if (start < at || end > text.length) {
      continue;
    }
    add(at, start, null);
    add(start, end, token);
    at = end;
  }
  add(at, text.length, null);
  return TextSpan(style: style, children: children);
}
