import 'package:halkyone_halkyon_core/feature/course/data/book_chapters.dart';
import 'package:halkyone_halkyon_core/feature/course/model/course.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/widget/step_names.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_picker.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// What the chapters' sheet settled on: the book, the chapters to add in
/// their order, and the steps of the course the first comes after.
typedef ChaptersChoice = ({
  String studysetId,
  List<TagRef> chapters,
  Set<String> needs,
});

/// Adds a book's chapters to [course] (ADR 0079, D3, Q3): the book is a
/// studyset, its chapters the tags its cards have, each to become a step
/// after the one before. Every chapter is ticked at first. Completes with
/// the choice, or with null when the person closes the sheet.
Future<ChaptersChoice?> showChaptersSheet(
  BuildContext context, {
  required Course course,
  required Map<String, Studyset> studysets,

  /// The steps the first chapter needs at first: the one it is added after.
  Set<String> needs = const {},

  /// The stage the chapters go into, whose steps the first may need
  /// (ADR 0079, A4).
  String? stage,
}) async {
  final person = PersonDependencies.of(context);
  final l10n = AppLocalizations.of(context);
  final studysetId = await pickStudyset(
    context,
    title: l10n.stepSheetStudysetChoose,
  );
  if (studysetId == null || !context.mounted) {
    return null;
  }
  return await showAdaptiveSheet<ChaptersChoice>(
    context,
    builder: (context) => _ChaptersSheet(
      course: course,
      studysets: studysets,
      studysetId: studysetId,
      needs: needs,
      stage: stage,
      chapters: BookChapters(
        person.studysets,
        person.cards,
        person.tags,
      ).of(studysetId),
    ),
  );
}

class const _ChaptersSheet({
  required final Course course,
  required final Map<String, Studyset> studysets,
  required final String studysetId,
  required final Set<String> needs,
  required final String? stage,
  required final Future<List<Tag>> chapters,
}) extends StatefulWidget {
  @override
  State<_ChaptersSheet> createState() => _ChaptersSheetState();
}

class _ChaptersSheetState() extends State<_ChaptersSheet> {
  /// The chapters left out, by their tags' ids.
  final _left = <String>{};
  late final _needs = {...widget.needs};

  /// The steps of the stage the chapters go into.
  late final _mayNeed = [
    for (final (:stage, :steps) in widget.course.stages)
      if (stage.id == widget.stage) ...steps,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return FutureBuilder(
      future: widget.chapters,
      builder: (context, snapshot) {
        final chapters = snapshot.data;
        final chosen = [
          for (final tag in chapters ?? const <Tag>[])
            if (!_left.contains(tag.id)) tag.ref,
        ];
        return SheetScaffold(
          title: l10n.chaptersSheetTitle,
          heightFactor: 0.85,
          footer: FilledButton(
            onPressed: chosen.isEmpty
                ? null
                : () => Navigator.of(context).pop<ChaptersChoice>((
                    studysetId: widget.studysetId,
                    chapters: chosen,
                    needs: {..._needs},
                  )),
            child: Text(l10n.chaptersSheetAdd(chosen.length)),
          ),
          body: switch (chapters) {
            null => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: AppLoadingIndicator()),
            ),
            [] => Padding(
              padding: const EdgeInsets.all(24),
              child: Text(l10n.chaptersSheetNone, textAlign: TextAlign.center),
            ),
            final chapters => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                Text(
                  widget.studysets[widget.studysetId]?.content.title ?? '',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.chaptersSheetHelper,
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                for (final tag in chapters)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(tag.name),
                    value: !_left.contains(tag.id),
                    onChanged: (ticked) => setState(
                      () => ticked ?? false
                          ? _left.remove(tag.id)
                          : _left.add(tag.id),
                    ),
                  ),
                if (_mayNeed.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(l10n.stepSheetNeeds, style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final step in _mayNeed)
                        FilterChip(
                          label: Text(stepName(step, widget.studysets, l10n)),
                          selected: _needs.contains(step.id),
                          onSelected: (selected) => setState(
                            () => selected
                                ? _needs.add(step.id)
                                : _needs.remove(step.id),
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
              ],
            ),
          },
        );
      },
    );
  }
}
