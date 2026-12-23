import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/content_changes.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/core_blocks.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/file_blocks.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/widget/draft_changes.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/widget/suggestion_mode.dart';
import 'package:material_ui/material_ui.dart';

/// How [kind], what a suggestion does to a run of text ([suggestionAdded],
/// [suggestionRemoved]), shows over [style]: added highlighted and
/// underlined, removed struck through and faded, each in its colour.
TextStyle changeStyleOf(BuildContext context, String kind, TextStyle style) {
  final colours = suggestionColours(context);
  final text = style.color ?? Theme.of(context).colorScheme.onSurface;
  return kind == suggestionAdded
      ? style.copyWith(
          backgroundColor: colours.added.withValues(alpha: 0.16),
          decoration: TextDecoration.underline,
          decorationColor: colours.added,
          decorationThickness: 2,
        )
      : style.copyWith(
          color: text.withValues(alpha: 0.72),
          backgroundColor: colours.removed.withValues(alpha: 0.10),
          decoration: TextDecoration.lineThrough,
          decorationColor: colours.removed,
          decorationThickness: 2,
        );
}

/// [base], the way marked text is drawn, with what a suggestion adds or
/// removes drawn so (Halkyon's ADR 0065, D17), and named to screen
/// readers.
TextSpanDecoratorForAttribute withSuggestionMarks(
  TextSpanDecoratorForAttribute base, {
  required bool editing,
}) => (context, node, index, text, before, after) {
  final span = base(context, node, index, text, before, after);
  final kind = text.attributes?[suggestionKey];
  if (kind is! String || span is! TextSpan) {
    return span;
  }
  final l10n = AppLocalizations.of(context);
  return TextSpan(
    text: span.text,
    children: span.children,
    recognizer: span.recognizer,
    mouseCursor: span.mouseCursor,
    style: changeStyleOf(
      context,
      kind,
      span.style ?? before.style ?? const TextStyle(),
    ),
    semanticsLabel: kind == suggestionAdded
        ? l10n.suggestionAddedText(text.text)
        : l10n.suggestionRemovedText(text.text),
  );
};

/// [child], content shown with a suggestion's marks drawn ([markChanges]).
class const SuggestionMarksScope({required final Widget child, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => EditorBlocksScope(
    blocks: blocksOf(context).plus(
      EditorBlocks(
        builders: {imageChangeBlockType: imageChangeBlockBuilder},
        insertable: const [],
        textMarks: const [withSuggestionMarks],
      ),
    ),
    child: child,
  );
}

/// [proposed], a plain text, with what it changes in [now] marked.
class const ChangedText({
  required final String now,
  required final String proposed,
  final TextStyle? style,
  final int? maxLines,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final base = style ?? DefaultTextStyle.of(context).style;
    return Text.rich(
      TextSpan(
        children: [
          for (final (text, kind) in textChanges(now, proposed))
            if (kind == null)
              TextSpan(text: text)
            else
              TextSpan(
                text: text,
                style: changeStyleOf(context, kind, base),
                semanticsLabel: kind == suggestionAdded
                    ? l10n.suggestionAddedText(text)
                    : l10n.suggestionRemovedText(text),
              ),
        ],
      ),
      style: base,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
    );
  }
}

/// [proposed], rich text, with what it changes in [now] marked.
class const ChangedRichText({
  required final RichContent now,
  required final RichContent proposed,
  final TextStyle? textStyle,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SuggestionMarksScope(
    child: HalkyonContentView(
      content: markChanges(now: now, proposed: proposed),
      textStyle: textStyle,
    ),
  );
}

/// What an item holds, [proposed], with what it changes in [now] marked
/// in place: a note's, a step's, a path's or a studyset's title
/// and text, a file's title; anything else as proposed.
class const ChangedContent({
  required final Object now,
  required final Object proposed,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final titleStyle = theme.textTheme.titleMedium;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    Widget title(String now, String proposed) => ChangedText(
      now: now,
      proposed: proposed,
      style: titleStyle,
    );
    Widget rich(RichContent now, RichContent proposed) =>
        ChangedRichText(now: now, proposed: proposed);
    Widget? tagline(String? now, String? proposed) =>
        (now ?? '').isEmpty && (proposed ?? '').isEmpty
        ? null
        : ChangedText(
            now: now ?? '',
            proposed: proposed ?? '',
            style: muted,
          );
    const gap = SizedBox(height: 8);
    final children = switch ((now, proposed)) {
      (final NoteContent now, final NoteContent proposed) => [
        title(now.title, proposed.title),
        gap,
        rich(now.body, proposed.body),
      ],
      (final StepContent now, final StepContent proposed) => [
        if (now.title.isNotEmpty || proposed.title.isNotEmpty)
          title(now.title, proposed.title),
        gap,
        rich(now.body, proposed.body),
      ],
      (final LearningPathContent now, final LearningPathContent proposed) => [
        ?tagline(now.secondaryTitle, proposed.secondaryTitle),
        title(now.title, proposed.title),
        gap,
        rich(now.description, proposed.description),
      ],
      (final StudysetContent now, final StudysetContent proposed) => [
        ?tagline(now.secondaryTitle, proposed.secondaryTitle),
        title(now.title, proposed.title),
        gap,
        rich(now.description, proposed.description),
      ],
      (final PdfSourceContent now, final PdfSourceContent proposed) => [
        title(now.title, proposed.title),
      ],
      _ => [DraftContentView(proposed)],
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}

/// What a suggestion changes in an item, [proposed] with what differs
/// from [now] marked in place, as Google Docs' suggesting mode marks it
/// (Halkyon's ADR 0065, D17).
class const ChangesView({
  required final Object now,
  required final Object proposed,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: ChangedContent(now: now, proposed: proposed),
  );
}
