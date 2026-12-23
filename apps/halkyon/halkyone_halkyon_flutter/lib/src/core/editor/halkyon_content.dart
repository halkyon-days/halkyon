import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/core_blocks.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_host.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/studyset_access.dart';
import 'package:material_ui/material_ui.dart';

/// halkyone_editor's [RichContentEditor] with Learn's blocks ([blocksOf]) and,
/// with [grammar], spelling and grammar checked as the text is written, in
/// that language ([GrammarHost], ADR 0024). In a studyset the person only
/// views ([StudysetAccess]), the content shown, not editable.
class const HalkyonContentEditor({
  /// The content the editor opens with; later changes to it are ignored.
  required final RichContent initialContent,

  /// Called with the whole content after every change to the document.
  required final ValueChanged<RichContent> onChanged,

  /// Whether the editor takes the focus as it opens, its cursor at the end.
  final bool autofocus = false,

  /// The editor's focus, to follow or move it; one of its own otherwise.
  final FocusNode? focusNode,

  /// Whether a [FormatBar] shows below the editor while it has the focus.
  final bool formatBar = false,

  /// The room around the text, within the editor's scrolling.
  final EdgeInsets padding = EdgeInsets.zero,

  /// Whether it fills a page of its own: room for the handles and its
  /// headings' outline beside the text ([RichContentEditor.page]).
  final bool page = false,

  /// The language the text is checked in as it is written; null: it isn't.
  final GrammarLanguage? grammar,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => StudysetAccess.of(context).viewOnly
      // A Viewer reads what the editor would hold, unchanged (Halkyon's ADR
      // 0044, D35); a long text scrolls where the editor would have.
      ? SingleChildScrollView(
          padding: padding,
          child: HalkyonContentView(content: initialContent),
        )
      : RichContentEditor(
          initialContent: initialContent,
          onChanged: onChanged,
          autofocus: autofocus,
          focusNode: focusNode,
          formatBar: formatBar,
          padding: padding,
          page: page,
          blocks: blocksOf(context),
          wrapEditor: grammar == null ? null : _checked,
        );

  Widget _checked(
    BuildContext context,
    EditorState editorState,
    FocusNode focusNode,
    Widget editor,
  ) => switch (grammar) {
    // Checked for the person signed in; nobody is outside their app.
    final language? when PersonDependencies.maybeOf(context) != null =>
      GrammarHost(
        editorState: editorState,
        focusNode: focusNode,
        language: language,
        child: editor,
      ),
    _ => editor,
  };
}

/// halkyone_editor's [RichContentView] with Learn's blocks ([blocksOf]).
class const HalkyonContentView({
  /// The content to show.
  required final RichContent content,

  /// The text's style; the theme's `bodyLarge` without.
  final TextStyle? textStyle,

  /// How paragraphs and headings align where the editor gave them no
  /// alignment of their own; at the start without.
  final TextAlign? textAlign,

  /// Whether its text can be chosen with a mouse and copied
  /// ([RichContentView.selectable]).
  final bool selectable = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RichContentView(
    content: content,
    textStyle: textStyle,
    textAlign: textAlign,
    blocks: blocksOf(context),
    selectable: selectable,
  );
}
