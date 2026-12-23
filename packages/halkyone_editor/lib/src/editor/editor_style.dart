import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/foundation.dart';
import 'package:halkyone_editor/src/editor/basic_blocks.dart';
import 'package:halkyone_editor/src/editor/editor_blocks.dart';
import 'package:halkyone_editor/src/editor/scripts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The rich text's look at [context], editing or showing it: the theme's
/// text and colours, in light and dark mode alike, and no padding of its
/// own, as what holds the text pads it. The editor's defaults are black text
/// and 100 dp beside it on desktops.
///
/// Phones get the touch variant, with handles to drag the selection. Both
/// draw superscript and subscript text (`withScripts`) and the marks of
/// [blocks] (of those above [context] without): marked or as their source
/// while [editing], else set.
/// The text is the theme's `bodyLarge` unless [textStyle] says otherwise, in
/// the device's reading typeface and spacing ([ReadingLookScope], Halkyon's
/// ADR 0060).
EditorStyle editorStyleOf(
  BuildContext context, {
  bool editing = true,
  TextStyle? textStyle,
  EditorBlocks? blocks,
}) {
  final marks = (blocks ?? editorBlocksOf(context)).textMarks;
  TextSpanDecoratorForAttribute marked(TextSpanDecoratorForAttribute base) =>
      marks.fold(
        withScripts(base),
        (decorator, mark) => mark(decorator, editing: editing),
      );
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  final text = TextStyleConfiguration(
    text:
        ReadingLookScope.of(
              context,
            )
            .apply(textStyle ?? theme.textTheme.bodyLarge!)
            .copyWith(color: colors.onSurface),
    href: TextStyle(
      color: colors.primary,
      decoration: TextDecoration.underline,
    ),
    code: TextStyle(
      fontFamily: appMonoFontFamily,
      color: colors.onSurfaceVariant,
      backgroundColor: colors.surfaceContainerHighest,
    ),
  );
  final selection = colors.primary.withValues(alpha: 0.25);
  return switch (defaultTargetPlatform) {
    TargetPlatform.android || TargetPlatform.iOS => EditorStyle.mobile(
      padding: EdgeInsets.zero,
      cursorColor: colors.primary,
      selectionColor: selection,
      dragHandleColor: colors.primary,
      textStyleConfiguration: text,
      textSpanDecorator: marked(mobileTextSpanDecoratorForAttribute),
    ),
    _ => EditorStyle.desktop(
      padding: EdgeInsets.zero,
      cursorColor: colors.primary,
      selectionColor: selection,
      textStyleConfiguration: text,
      textSpanDecorator: marked(defaultTextSpanDecoratorForAttribute),
    ),
  };
}

/// [child], an editor, with what its blocks paint as ink (a box behind code or
/// a formula, a button's splash) painted within it. Ink goes on the nearest
/// [Material], which without this is the whole screen's: the editor, its
/// scrolling and a preview's fade don't cut that off.
class const EditorInk({required final Widget child, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    textStyle: DefaultTextStyle.of(context).style,
    child: child,
  );
}
