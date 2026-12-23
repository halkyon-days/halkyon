import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:material_ui/material_ui.dart';

/// The inline mark of superscript text, which the editor has none of: `true`
/// on the text's attributes in the document.
const superscriptKey = 'superscript';

/// The inline mark of subscript text, as [superscriptKey].
const subscriptKey = 'subscript';

/// How much smaller raised or lowered text is.
const _scriptScale = 0.75;

/// Toggles [key] ([superscriptKey] or [subscriptKey]) over the editor's
/// selection, clearing the other one: text is never both. At a caret, the
/// next text typed takes it, as bold does.
void toggleScript(EditorState editorState, String key) {
  final selection = editorState.selection;
  if (selection == null) {
    return;
  }
  if (selection.isCollapsed) {
    editorState.toggleAttribute(key);
    return;
  }
  final other = key == superscriptKey ? subscriptKey : superscriptKey;
  final isOn =
      editorState.getDeltaAttributeValueInSelection<bool>(key) ?? false;
  editorState.formatDelta(selection, {key: isOn ? null : true, other: null});
}

/// [base], the editor's own way of drawing marked text (links, say), with
/// superscript and subscript drawn too: by the font's own raised and lowered
/// glyphs, a little smaller. A style rather than a widget of its own, since
/// the editor maps its caret through the text as drawn.
TextSpanDecoratorForAttribute withScripts(
  TextSpanDecoratorForAttribute base,
) => (context, node, index, text, before, after) {
  final span = base(context, node, index, text, before, after);
  final feature = switch (text.attributes) {
    {superscriptKey: true} => const FontFeature.superscripts(),
    {subscriptKey: true} => const FontFeature.subscripts(),
    _ => null,
  };
  if (feature == null || span is! TextSpan) {
    return span;
  }
  final style = span.style ?? const TextStyle();
  return TextSpan(
    text: span.text,
    children: span.children,
    style: style.copyWith(
      fontFeatures: [...?style.fontFeatures, feature],
      fontSize: (style.fontSize ?? 16) * _scriptScale,
    ),
    recognizer: span.recognizer,
    mouseCursor: span.mouseCursor,
    onEnter: span.onEnter,
    onExit: span.onExit,
    semanticsLabel: span.semanticsLabel,
    locale: span.locale,
    spellOut: span.spellOut,
  );
};
