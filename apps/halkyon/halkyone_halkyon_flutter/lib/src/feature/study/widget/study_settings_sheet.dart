import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/bloc/study_settings_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_options.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/study_quiet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/widget/tag_chip.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Shows how the studyset [studysetId] is studied, to change it: the study
/// options and the tags its session narrows to. Completes with true once a
/// change is saved; saving while a round is [inProgress] warns first that
/// it starts anew.
Future<bool> showStudySettingsSheet(
  BuildContext context, {
  required String studysetId,
  bool inProgress = false,

  /// Whether the session studies the reviews due across every tag first.
  bool clearingBacklog = false,
}) async =>
    await showAdaptiveSheet<bool>(
      context,
      builder: (context) {
        final person = PersonDependencies.of(context);
        return BlocProvider(
          create: (context) => StudySettingsBloc(
            person.studysets,
            person.cards,
            person.tags,
            person.settings,
            studysetId,
          )..add(const StudySettingsEventStarted()),
          child: _StudySettings(
            inProgress: inProgress,
            clearingBacklog: clearingBacklog,
          ),
        );
      },
    ) ??
    false;

class const _StudySettings({
  required final bool inProgress,
  required final bool clearingBacklog,
}) extends StatelessWidget {
  /// Saves, once the person agreed to start the round anew if one is under
  /// way.
  Future<void> _save(BuildContext context) async {
    final bloc = context.read<StudySettingsBloc>();
    if (inProgress) {
      final l10n = AppLocalizations.of(context);
      final apply = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.studySettingsHeadsUpTitle),
          content: Text(l10n.studySettingsHeadsUpBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.studySettingsApplyChanges),
            ),
          ],
        ),
      );
      if (apply != true) {
        return;
      }
    }
    bloc.add(const StudySettingsEventSaveRequested());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return BlocConsumer<StudySettingsBloc, StudySettingsState>(
      listenWhen: (previous, current) =>
          current is StudySettingsStateLoaded && current.isDone,
      listener: (context, state) => Navigator.of(context).pop(true),
      builder: (context, state) => SheetScaffold(
        title: l10n.settingsTitle,
        footer: switch (state) {
          final StudySettingsStateLoaded loaded => SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: loaded.canSave && !loaded.isDone
                  ? () => _save(context)
                  : null,
              child: Text(l10n.studySettingsSave),
            ),
          ),
          _ => null,
        },
        body: switch (state) {
          StudySettingsStateLoading() => const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: AppLoadingIndicator()),
          ),
          StudySettingsStateFailed() => Text(l10n.tagsReadFailed),
          final StudySettingsStateLoaded loaded => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 8),
              _Options(
                options: loaded.options,
                words: loaded.holdsWords,
                drawnScript: loaded.holdsDrawnScript,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.studySettingsFilterByTags,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  TextButton(
                    onPressed: loaded.chosen.isEmpty
                        ? null
                        : () => context.read<StudySettingsBloc>().add(
                            const StudySettingsEventResetRequested(),
                          ),
                    child: Text(l10n.studySettingsReset),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              if (clearingBacklog) ...[
                Text(
                  l10n.studySettingsTagFilterPausedForBacklog,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              _ChosenTags(tags: loaded.tags, chosen: loaded.chosen),
              const SizedBox(height: 12),
              // The device's, acting at once rather than on Save.
              const QuietWhileStudyingTile(),
              const SizedBox(height: 8),
            ],
          ),
        },
      ),
    );
  }
}

/// How a session quizzes vocabulary: as multiple choice or by typing the
/// reading, either or neither.
enum VocabularyQuiz() {
  multipleChoice,
  typeReading,
}

/// The study options: how many cards a round holds, the order, spaced
/// repetition or cramming, each a group of two under one (?) (the
/// developer's, 27 Nov 2026); how vocabulary is quizzed where the session
/// holds [words], and writing by hand where it holds characters or words
/// of a [drawnScript]. New cards a day are each studyset's own options and
/// the view of learning paths Settings', so neither is here.
class const _Options({
  required final StudyOptions options,
  required final bool words,
  required final bool drawnScript,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    void change(StudyOptions changed) => context.read<StudySettingsBloc>().add(
      StudySettingsEventOptionsChanged(changed),
    );
    final heading = theme.textTheme.titleSmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.studySettingsCardsPerRound, style: heading),
        const SizedBox(height: 8),
        CountStepper(
          value: '${options.cardsPerRound}',
          suffix: '   / ${StudyOptions.maxCardsPerRound}',
          onFewer: options.cardsPerRound > StudyOptions.minCardsPerRound
              ? () => change(
                  options.copyWith(cardsPerRound: options.cardsPerRound - 1),
                )
              : null,
          onMore: options.cardsPerRound < StudyOptions.maxCardsPerRound
              ? () => change(
                  options.copyWith(cardsPerRound: options.cardsPerRound + 1),
                )
              : null,
        ),
        const SizedBox(height: 20),
        Text(l10n.studySettingsSortBy, style: heading),
        const SizedBox(height: 8),
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: DropdownButton<StudyOrder>(
              value: options.effectiveOrder,
              isExpanded: true,
              underline: const SizedBox.shrink(),
              icon: const Icon(LucideIcons.chevronDown),
              items: [
                for (final order in StudyOrder.values)
                  // Newest first is for cramming.
                  if (order != StudyOrder.newestFirst ||
                      options.mode == LearnMode.cram)
                    DropdownMenuItem(
                      value: order,
                      child: Text(switch (order) {
                        StudyOrder.oldestFirst => l10n.studySortOldestFirst,
                        StudyOrder.random => l10n.studySortRandom,
                        StudyOrder.newestFirst => l10n.studySortNewestFirst,
                      }),
                    ),
              ],
              onChanged: (order) => change(options.copyWith(order: order)),
            ),
          ),
        ),
        const SizedBox(height: 20),
        ExplainedTitle(
          l10n.studySettingsLearnMode,
          style: heading,
          help:
              '${l10n.studyModeSpaced}: ${l10n.studyModeSpacedHint}\n\n'
              '${l10n.studyModeCram}: ${l10n.studyModeCramHint}',
        ),
        const SizedBox(height: 8),
        SegmentedButton<LearnMode>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: LearnMode.spaced,
              label: Text(l10n.studyModeSpaced),
            ),
            ButtonSegment(
              value: LearnMode.cram,
              label: Text(l10n.studyModeCram),
            ),
          ],
          selected: {options.mode},
          onSelectionChanged: (chosen) =>
              change(options.copyWith(mode: chosen.single)),
        ),
        if (words) ...[
          const SizedBox(height: 20),
          ExplainedTitle(
            l10n.studySettingsVocabulary,
            style: heading,
            help:
                '${l10n.studySettingsMultipleChoice}: '
                '${l10n.studySettingsQuizMcDescription}\n\n'
                '${l10n.studySettingsAspectDescription}\n\n'
                '${l10n.studySettingsTypeReading}: '
                '${l10n.studySettingsTypeReadingDescription}',
          ),
          const SizedBox(height: 8),
          SegmentedButton<VocabularyQuiz>(
            showSelectedIcon: false,
            emptySelectionAllowed: true,
            segments: [
              ButtonSegment(
                value: VocabularyQuiz.multipleChoice,
                label: Text(l10n.studySettingsMultipleChoice),
              ),
              ButtonSegment(
                value: VocabularyQuiz.typeReading,
                label: Text(l10n.studySettingsTypeReading),
              ),
            ],
            selected: {
              if (options.quizVocabulary) VocabularyQuiz.multipleChoice,
              if (options.typeReadings) VocabularyQuiz.typeReading,
            },
            onSelectionChanged: (chosen) => change(
              options.copyWith(
                quizVocabulary: chosen.contains(VocabularyQuiz.multipleChoice),
                typeReadings: chosen.contains(VocabularyQuiz.typeReading),
              ),
            ),
          ),
          if (options.quizVocabulary) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final aspect in VocabularyQuizAspect.values)
                  ChoiceChip(
                    label: Text(switch (aspect) {
                      VocabularyQuizAspect.meaning => l10n.studyAspectMeaning,
                      VocabularyQuizAspect.reading => l10n.studyAspectReading,
                      VocabularyQuizAspect.expression =>
                        l10n.studyAspectExpression,
                      VocabularyQuizAspect.mixed => l10n.studyAspectMixed,
                    }),
                    selected: options.quizAspect == aspect,
                    onSelected: (_) =>
                        change(options.copyWith(quizAspect: aspect)),
                  ),
              ],
            ),
          ],
        ],
        if (drawnScript) ...[
          const SizedBox(height: 20),
          Text(l10n.studySettingsCharacters, style: heading),
          const SizedBox(height: 4),
          SwitchListTile(
            value: options.writeByHand,
            onChanged: (write) => change(options.copyWith(writeByHand: write)),
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: ExplainedTitle(
              l10n.studySettingsWriteByHand,
              help: l10n.studySettingsWriteByHandDescription,
            ),
          ),
        ],
      ],
    );
  }
}

/// The tags chosen to narrow the session, each to unchoose, and a chip
/// opening every tag to choose from: "+3 more", or "Filter by tags" while
/// none is chosen.
class const _ChosenTags({
  required final List<Tag> tags,
  required final Set<String> chosen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    if (tags.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          l10n.studySettingsNoTags,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }
    void toggle(String tagId) => context.read<StudySettingsBloc>().add(
      StudySettingsEventTagToggled(tagId),
    );
    final shown = [
      for (final tag in tags)
        if (chosen.contains(tag.id)) tag,
    ];
    final others = tags.length - shown.length;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final tag in shown)
          SelectableTagChip(
            tag: tag,
            selected: true,
            onSelected: (_) => toggle(tag.id),
          ),
        if (others > 0)
          ActionChip(
            avatar: const Icon(LucideIcons.tag, size: 18),
            label: Text(
              shown.isEmpty
                  ? l10n.studySettingsFilterByTags
                  : l10n.studySettingsMoreTags(others),
            ),
            onPressed: () {
              final bloc = context.read<StudySettingsBloc>();
              showAdaptiveSheet<void>(
                context,
                builder: (context) =>
                    BlocProvider.value(value: bloc, child: const _AllTags()),
              );
            },
          ),
      ],
    );
  }
}

/// Every tag, to choose those that narrow the session; a choice applies at
/// once.
class const _AllTags() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SheetScaffold(
    title: AppLocalizations.of(context).studySettingsFilterByTags,
    body: BlocBuilder<StudySettingsBloc, StudySettingsState>(
      builder: (context, state) => switch (state) {
        final StudySettingsStateLoaded loaded => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final tag in loaded.tags)
                SelectableTagChip(
                  tag: tag,
                  selected: loaded.chosen.contains(tag.id),
                  onSelected: (_) => context.read<StudySettingsBloc>().add(
                    StudySettingsEventTagToggled(tag.id),
                  ),
                ),
            ],
          ),
        ),
        _ => const SizedBox.shrink(),
      },
    ),
  );
}
