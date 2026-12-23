import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/citation/model/source.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/citation/widget/source_list.dart';
import 'package:halkyone_halkyon_flutter/src/core/citation/widget/source_view.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/rich_text_screen.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/save_status.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_host.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/conflict_versions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feedback/widget/feedback_actions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/bloc/step_editor_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/widget/step_kind_labels.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Writes a step of a learning path in the whole window, over the tabs: its
/// title and text, its kind's exercise, the feedback after a right and a
/// wrong answer, and its sources (`StepEditorBloc`). A step devices changed
/// differently shows the versions to keep first.
class const StepEditorScreen({super.key}) extends StatefulWidget {
  @override
  State<StepEditorScreen> createState() => _StepEditorScreenState();
}

class _StepEditorScreenState() extends State<StepEditorScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Hidden, the app may be ended without a word: save first.
    _lifecycle = AppLifecycleListener(
      onHide: () => context.read<StepEditorBloc>().add(
        const StepEditorEventSaveRequested(),
      ),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<StepEditorBloc, StepEditorState>(
      builder: (context, state) => TopGradient(
        background: Theme.of(context).colorScheme.surface,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            systemOverlayStyle: TopGradient.overlayStyle(context),
            title: Text(
              state.loaded
                  ? '${l10n.stepEditTitle} · ${stepKindLabel(l10n, state.kind)}'
                  : l10n.stepEditTitle,
            ),
            actions: [
              SaveStatusLabel(status: state.status),
              if (fromRelease(state.content.published))
                IconButton(
                  tooltip: l10n.suggestToAuthor,
                  icon: const Icon(LucideIcons.pencilLine),
                  onPressed: () => suggestToAuthor(
                    context,
                    studysetId:
                        GoRouterState.of(context)
                            .pathParameters['studysetId'] ??
                        '',
                    send: (feedback, body) => feedback.suggestStep(
                      state.content.normalized,
                      body: body,
                      itemId: GoRouterState.of(
                        context,
                      ).pathParameters['stepId'],
                    ),
                  ),
                ),
            ],
          ),
          body: switch (state) {
            StepEditorState(loaded: false) => const Center(
              child: AppLoadingIndicator(),
            ),
            StepEditorState(gone: true) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(l10n.notFoundGone, textAlign: TextAlign.center),
              ),
            ),
            _ => _Form(state: state),
          },
        ),
      ),
    );
  }
}

class const _Form({required final StepEditorState state})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final content = state.content;
    final readOnly = state.unresolved.isNotEmpty;
    void change(StepField field, Object? value) => context
        .read<StepEditorBloc>()
        .add(StepEditorEventChanged(field, value));
    final exercise = content.exercise;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: readableContentMaxWidth),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (readOnly) ...[
              _Conflicts(state: state),
              const SizedBox(height: 16),
            ],
            TextFormField(
              maxLength: TextLimits.title,
              buildCounter: nearLimitCounter,
              key: ValueKey('title-${state.revision}'),
              initialValue: content.title,
              readOnly: readOnly,
              style: theme.textTheme.titleLarge,
              decoration: InputDecoration(hintText: l10n.stepTitleHint),
              onChanged: (text) => change(StepField.title, text),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 260,
              child: readOnly
                  ? SingleChildScrollView(
                      child: HalkyonContentView(content: content.body),
                    )
                  : HalkyonContentEditor(
                      key: ValueKey('body-${state.revision}'),
                      initialContent: content.body,
                      onChanged: (body) => change(StepField.body, body),
                      formatBar: true,
                      grammar: GrammarLanguage.recognised,
                    ),
            ),
            if (exercise != null) ...[
              const SizedBox(height: 16),
              IgnorePointer(
                ignoring: readOnly,
                child: _ExerciseEditor(
                  key: ValueKey('exercise-${state.revision}'),
                  exercise: exercise,
                  onChanged: (exercise) => change(StepField.exercise, exercise),
                ),
              ),
              if (!exercise.isComplete)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    l10n.stepIncomplete,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              _FeedbackTile(
                label: l10n.stepFeedbackRight,
                feedback: content.rightFeedback,
                onChanged: readOnly
                    ? null
                    : (feedback) => change(StepField.rightFeedback, feedback),
              ),
              _FeedbackTile(
                label: l10n.stepFeedbackWrong,
                feedback: content.wrongFeedback,
                onChanged: readOnly
                    ? null
                    : (feedback) => change(StepField.wrongFeedback, feedback),
              ),
            ],
            const SizedBox(height: 16),
            _Sources(
              sources: content.sources,
              onChanged: readOnly
                  ? null
                  : (sources) => change(StepField.sources, sources),
            ),
          ],
        ),
      ),
    );
  }
}

/// An exercise of any kind, to write.
class const _ExerciseEditor({
  required final Exercise exercise,
  required final ValueChanged<Exercise> onChanged,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => switch (exercise) {
    SingleChoice(:final options, :final correct) => _OptionsEditor(
      options: options,
      correct: {?correct},
      multiple: false,
      onChanged: (options, correct) => onChanged(
        SingleChoice(options: options, correct: correct.firstOrNull),
      ),
    ),
    MultipleChoice(:final options, :final correct) => _OptionsEditor(
      options: options,
      correct: correct,
      multiple: true,
      onChanged: (options, correct) =>
          onChanged(MultipleChoice(options: options, correct: correct)),
    ),
    final DragAndDrop exercise => _DragAndDropEditor(
      exercise: exercise,
      onChanged: onChanged,
    ),
    final FillInTheBlank exercise => _FillInTheBlankEditor(
      exercise: exercise,
      onChanged: onChanged,
    ),
  };
}

/// Options to choose from, each with whether it is right: one of them for
/// a single choice, any for a multiple one. At least two options.
class const _OptionsEditor({
  required final List<String> options,
  required final Set<int> correct,
  required final bool multiple,
  required final void Function(List<String> options, Set<int> correct)
  onChanged,
}) extends StatelessWidget {
  static const _most = 8;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.stepOptions, style: theme.textTheme.titleSmall),
        for (final (index, option) in options.indexed)
          Row(
            children: [
              IconButton(
                tooltip: multiple
                    ? l10n.stepCorrectOptions
                    : l10n.stepCorrectOption,
                isSelected: correct.contains(index),
                icon: Icon(switch ((multiple, correct.contains(index))) {
                  (false, true) => LucideIcons.circleDot,
                  (false, false) => LucideIcons.circle,
                  (true, true) => LucideIcons.squareCheck,
                  (true, false) => LucideIcons.square,
                }),
                onPressed: () => onChanged(
                  options,
                  switch ((multiple, correct.contains(index))) {
                    (false, _) => {index},
                    (true, true) => {...correct}..remove(index),
                    (true, false) => {...correct, index},
                  },
                ),
              ),
              Expanded(
                child: TextFormField(
                  maxLength: TextLimits.phrase,
                  buildCounter: nearLimitCounter,
                  key: ValueKey('option-$index-of-${options.length}'),
                  initialValue: option,
                  decoration: InputDecoration(
                    hintText: l10n.stepOptionHint(index + 1),
                  ),
                  onChanged: (text) =>
                      onChanged([...options]..[index] = text, correct),
                ),
              ),
              if (options.length > 2)
                IconButton(
                  tooltip: l10n.stepRemoveOption,
                  icon: const Icon(LucideIcons.x),
                  onPressed: () => onChanged(
                    [...options]..removeAt(index),
                    {
                      for (final at in correct)
                        if (at > index) at - 1 else if (at < index) at,
                    },
                  ),
                ),
            ],
          ),
        if (options.length < _most)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(LucideIcons.plus),
              label: Text(l10n.stepAddOption),
              onPressed: () => onChanged([...options, ''], correct),
            ),
          ),
      ],
    );
  }
}

/// Categories, and the items that belong in each. At least two
/// categories.
class const _DragAndDropEditor({
  required final DragAndDrop exercise,
  required final ValueChanged<Exercise> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final targets = exercise.targets;
    final items = exercise.items;
    void emit({List<String>? targets, List<DragItem>? items}) => onChanged(
      DragAndDrop(
        targets: targets ?? exercise.targets,
        items: items ?? exercise.items,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.stepCategories, style: theme.textTheme.titleSmall),
        for (final (index, target) in targets.indexed)
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  maxLength: TextLimits.phrase,
                  buildCounter: nearLimitCounter,
                  key: ValueKey('target-$index-of-${targets.length}'),
                  initialValue: target,
                  decoration: InputDecoration(
                    hintText: l10n.stepCategoryHint(index + 1),
                  ),
                  onChanged: (text) =>
                      emit(targets: [...targets]..[index] = text),
                ),
              ),
              if (targets.length > 2)
                IconButton(
                  tooltip: l10n.stepRemoveCategory,
                  icon: const Icon(LucideIcons.x),
                  onPressed: () => emit(
                    targets: [...targets]..removeAt(index),
                    // Its items go to the first category left.
                    items: [
                      for (final item in items)
                        DragItem(
                          text: item.text,
                          target: switch (item.target) {
                            final at when at == index => 0,
                            final at when at > index => at - 1,
                            final at => at,
                          },
                        ),
                    ],
                  ),
                ),
            ],
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            icon: const Icon(LucideIcons.plus),
            label: Text(l10n.stepAddCategory),
            onPressed: () => emit(targets: [...targets, '']),
          ),
        ),
        const SizedBox(height: 12),
        Text(l10n.stepItems, style: theme.textTheme.titleSmall),
        for (final (index, item) in items.indexed)
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  maxLength: TextLimits.phrase,
                  buildCounter: nearLimitCounter,
                  key: ValueKey('item-$index-of-${items.length}'),
                  initialValue: item.text,
                  decoration: InputDecoration(
                    hintText: l10n.stepItemHint(index + 1),
                  ),
                  onChanged: (text) => emit(
                    items: [...items]
                      ..[index] = DragItem(text: text, target: item.target),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              DropdownButton<int>(
                value: item.target < targets.length ? item.target : 0,
                hint: Text(l10n.stepItemCategory),
                items: [
                  for (final (at, target) in targets.indexed)
                    DropdownMenuItem(
                      value: at,
                      child: Text(
                        target.isEmpty ? l10n.stepCategoryHint(at + 1) : target,
                      ),
                    ),
                ],
                onChanged: (at) => emit(
                  items: [...items]
                    ..[index] = DragItem(text: item.text, target: at ?? 0),
                ),
              ),
              IconButton(
                tooltip: l10n.stepRemoveItem,
                icon: const Icon(LucideIcons.x),
                onPressed: () => emit(items: [...items]..removeAt(index)),
              ),
            ],
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            icon: const Icon(LucideIcons.plus),
            label: Text(l10n.stepAddItem),
            onPressed: () => emit(
              items: [
                ...items,
                const DragItem(text: '', target: 0),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// A passage with gaps, and the word for each gap.
class const _FillInTheBlankEditor({
  required final FillInTheBlank exercise,
  required final ValueChanged<Exercise> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final blanks = exercise.blanks;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.stepPassage, style: theme.textTheme.titleSmall),
        TextFormField(
          maxLength: TextLimits.passage,
          buildCounter: nearLimitCounter,
          initialValue: exercise.passage,
          minLines: 2,
          maxLines: null,
          decoration: InputDecoration(hintText: l10n.stepPassageHint),
          onChanged: (passage) {
            // One word per gap: as many as the passage has, those written
            // kept.
            final gaps = gapMarker.allMatches(passage).length;
            onChanged(
              FillInTheBlank(
                passage: passage,
                blanks: [
                  for (var gap = 0; gap < gaps; gap++)
                    if (gap < blanks.length) blanks[gap] else '',
                ],
              ),
            );
          },
        ),
        for (var gap = 0; gap < blanks.length; gap++)
          TextFormField(
            maxLength: TextLimits.phrase,
            buildCounter: nearLimitCounter,
            key: ValueKey('blank-$gap-of-${blanks.length}'),
            initialValue: blanks[gap],
            decoration: InputDecoration(hintText: l10n.stepBlankHint(gap + 1)),
            onChanged: (word) => onChanged(
              FillInTheBlank(
                passage: exercise.passage,
                blanks: [...blanks]..[gap] = word,
              ),
            ),
          ),
      ],
    );
  }
}

/// A feedback text: what it says so far, written in the whole window.
class const _FeedbackTile({
  required final String label,
  required final RichContent feedback,
  required final ValueChanged<RichContent>? onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final onChanged = this.onChanged;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(LucideIcons.messageSquare),
      title: Text(label),
      subtitle: CutText(
        feedback.isBlank ? l10n.stepFeedbackNone : feedback.plainText.trim(),
        maxLines: 2,
      ),
      onTap: onChanged == null
          ? null
          : () async {
              if (await editRichText(context, feedback, title: label)
                  case final edited?) {
                onChanged(edited);
              }
            },
    );
  }
}

/// The works the step draws on, each as cited in the device's style, to be
/// changed and removed, and a way to add one.
class const _Sources({
  required final List<Source> sources,
  required final ValueChanged<List<Source>>? onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        AppLocalizations.of(context).sources,
        style: Theme.of(context).textTheme.titleSmall,
      ),
      const SizedBox(height: 8),
      SourceList(sources: sources, onChanged: onChanged),
    ],
  );
}

/// The fields devices changed differently, each with every version and a
/// way to keep one; writing goes on once every field has one.
class const _Conflicts({required final StepEditorState state})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      color: theme.colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.stepConflict,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onErrorContainer,
              ),
            ),
            ConflictVersions<StepField>(
              versions: {
                for (final field in state.unresolved)
                  field: state.conflicts[field]!,
              },
              nameOf: (field) => _fieldName(l10n, field),
              show: (version) => _Version(version: version),
              onKept: (field, version) => context.read<StepEditorBloc>().add(
                StepEditorEventVersionChosen(field, version),
              ),
              keepLabel: l10n.noteKeepThis,
            ),
          ],
        ),
      ),
    );
  }

  String _fieldName(AppLocalizations l10n, StepField field) => switch (field) {
    StepField.title => l10n.stepFieldTitle,
    StepField.body => l10n.stepFieldBody,
    StepField.exercise => l10n.stepFieldExercise,
    StepField.rightFeedback => l10n.stepFieldRightFeedback,
    StepField.wrongFeedback => l10n.stepFieldWrongFeedback,
    StepField.sources => l10n.stepFieldSources,
    StepField.published => l10n.publishedField,
  };
}

/// One version of a field in conflict, as plain as it can be shown.
class const _Version({required final Object? version}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => switch (version) {
    final RichContent content => HalkyonContentView(content: content),
    SingleChoice(:final options, :final correct) => Text(
      [
        for (final (i, option) in options.indexed)
          '${i == correct ? '✓' : '·'} $option',
      ].join('\n'),
    ),
    MultipleChoice(:final options, :final correct) => Text(
      [
        for (final (i, option) in options.indexed)
          '${correct.contains(i) ? '✓' : '·'} $option',
      ].join('\n'),
    ),
    DragAndDrop(:final targets, :final items) => Text(
      [
        for (final (t, target) in targets.indexed)
          '$target: ${[
            for (final item in items)
              if (item.target == t) item.text,
          ].join(', ')}',
      ].join('\n'),
    ),
    FillInTheBlank(:final passage, :final blanks) => Text(
      '$passage\n${blanks.join(', ')}',
    ),
    PublishedRef(:final version) => Text(
      AppLocalizations.of(context).publishedVersion(version),
    ),
    final List<Source> sources => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final source in sources)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: SourceView(source: source),
          ),
      ],
    ),
    _ => Text('${version ?? ''}'),
  };
}
