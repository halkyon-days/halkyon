import 'dart:math' as math;

import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/asset/widget/studyset_files.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_host.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/content_languages.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Edits rich text in the whole window, over what opened it, with the format
/// bar while writing: a studyset's description, a step's feedback, a card's
/// field on a phone. Completes with the new text once saved, or with null
/// when left without saving. It keeps the languages and the look of where
/// it was opened ([ContentLanguages], the fonts a studyset's language puts
/// first), which a route above lacks, and checks its text in [grammar].
///
/// Files added in it go where they would where it was opened
/// ([StudysetFiles]), or to [studysetId]'s tree: the route is above the
/// screen that opened it, so it carries that along (the reading of 22 Oct).
Future<RichContent?> editRichText(
  BuildContext context,
  RichContent initial, {

  /// The app bar's title, saying what is being written.
  required String title,

  /// The studyset what is written belongs to, where it isn't the one it is
  /// opened from.
  String? studysetId,

  /// The language its text is checked in as it is written (ADR 0024);
  /// unchecked with none.
  GrammarLanguage? grammar = GrammarLanguage.recognised,
}) {
  final scope = studysetId != null
      ? (studysetId: studysetId, forSuggestion: false)
      : StudysetFiles.scopeOf(context);
  final theme = Theme.of(context);
  final languages = ContentLanguages.of(context);
  return Navigator.of(context).push<RichContent>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (context) {
        final editor = Theme(
          data: theme,
          child: ContentLanguages(
            languages: languages,
            child: _RichTextEditor(initial, title: title, grammar: grammar),
          ),
        );
        return switch (scope) {
          (:final studysetId, :final forSuggestion) => StudysetFiles(
            studysetId: studysetId,
            forSuggestion: forSuggestion,
            child: editor,
          ),
          null => editor,
        };
      },
    ),
  );
}

class const _RichTextEditor(
  final RichContent initial, {
  required final String title,
  required final GrammarLanguage? grammar,
}) extends StatefulWidget {
  @override
  State<_RichTextEditor> createState() => _RichTextEditorState();
}

class _RichTextEditorState() extends State<_RichTextEditor> {
  late var _text = widget.initial;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: FilledButton(
              onPressed: () => Navigator.of(context).pop(_text),
              child: Text(l10n.richTextSave),
            ),
          ),
        ],
      ),
      // The editor gets a height of its own in a scrolling body: stretched
      // to fill an unbounded column, it never finishes laying out.
      body: LayoutBuilder(
        builder: (context, constraints) => Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: readableContentMaxWidth,
            ),
            child: ListView(
              // None below: the format bar sits on the keyboard, whose
              // place its lists take (Halkyon's ADR 0076, A2).
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              children: [
                SizedBox(
                  height: math.max(320, constraints.maxHeight - 16),
                  child: HalkyonContentEditor(
                    initialContent: widget.initial,
                    onChanged: (text) => _text = text,
                    // Opened to be written in.
                    autofocus: true,
                    formatBar: true,
                    // A page of its own, as Notion's (the developer's, 19
                    // Dec 2026).
                    page: true,
                    grammar: widget.grammar,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
