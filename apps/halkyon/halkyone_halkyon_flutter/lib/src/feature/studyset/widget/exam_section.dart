import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/exam_plan.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_focus.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/bloc/exam_cubit.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The exam the person prepares for in the studyset [studysetId], at the
/// top of its study plan (decided 2026-10-14). Without one, a row to
/// prepare for one; with one, its name and how many days are left, how far
/// the person has come with what it covers (flashcards started, steps
/// done, pages read), and until the exam's day is over the pace that gets
/// them through by the exam and a button to study for it: what it covers
/// alone, its new cards at that pace.
class const ExamSection({required final String studysetId, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final state = context.watch<ExamCubit>().state;
    if (state.plans == null) {
      return const SizedBox.shrink();
    }
    void change() => _chooseExam(context);
    final choice = state.choice;
    if (choice == null) {
      return ListTile(
        tileColor: colors.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: colors.outlineVariant),
        ),
        leading: Icon(LucideIcons.graduationCap, color: colors.primary),
        title: Text(l10n.examPrepare),
        subtitle: Text(l10n.examPrepareHint),
        trailing: const Icon(LucideIcons.chevronRight),
        onTap: change,
      );
    }
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final plan = state.plan;
    final progress = state.progress;
    final today = clock.now();
    final date = MaterialLocalizations.of(context).formatMediumDate(
      choice.date,
    );
    final past = choice.isPastAt(today);
    final pace = progress == null || past
        ? null
        : examPace(
            today: today,
            examDate: choice.date,
            newCards: progress.newCards + progress.startedToday,
            stepsLeft: progress.steps - progress.stepsDone,
            pagesLeft: progress.pages - progress.pagesRead,
          );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 4, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(LucideIcons.graduationCap, color: colors.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        plan?.name ?? l10n.examPlanGone,
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        past
                            ? l10n.examPast(date)
                            : l10n.examDaysLeft(choice.daysLeftAt(today), date),
                        style: muted,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(LucideIcons.pencil),
                  tooltip: l10n.examChange,
                  onPressed: change,
                ),
              ],
            ),
            if (plan != null && progress != null)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 12),
                    _Bar(
                      done: progress.cards - progress.newCards,
                      total: progress.cards,
                      label: l10n.examCardsStarted(
                        progress.cards - progress.newCards,
                        progress.cards,
                      ),
                    ),
                    if (progress.steps > 0)
                      _Bar(
                        done: progress.stepsDone,
                        total: progress.steps,
                        label: l10n.planStepsDone(
                          progress.stepsDone,
                          progress.steps,
                        ),
                      ),
                    if (progress.pages > 0)
                      _Bar(
                        done: progress.pagesRead,
                        total: progress.pages,
                        label: l10n.examPagesRead(
                          progress.pagesRead,
                          progress.pages,
                        ),
                      ),
                    if (pace != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        l10n.examPaceTitle,
                        style: theme.textTheme.labelLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        switch ([
                          if (pace.newPerDay > 0)
                            l10n.examPaceNew(pace.newPerDay),
                          if (pace.stepsPerWeek > 0)
                            l10n.examPaceSteps(pace.stepsPerWeek),
                          if (pace.pagesPerDay > 0)
                            l10n.examPacePages(pace.pagesPerDay),
                        ]) {
                          final parts when parts.isEmpty => l10n.examPaceDone,
                          final parts => parts.join(' · '),
                        },
                        style: muted,
                      ),
                      if (progress.cards > 0) ...[
                        const SizedBox(height: 12),
                        FilledButton.tonalIcon(
                          icon: const Icon(LucideIcons.layers),
                          label: Text(l10n.examStudy),
                          onPressed: () => context.push(
                            RoutePaths.study(
                              studysetId,
                              query: const StudyFocus(exam: true).toQuery(),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The exam on a studyset's Progress (decided 2026-11-02, after Vaia's,
/// which asks for the exam's date below its figures): with one chosen,
/// [ExamSection]'s view of how ready the person is for it; without one, an
/// invitation to choose it, opening the same sheet as the study plan's
/// row. Nothing while the plans are read.
class const ProgressExam({required final String studysetId, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = context.watch<ExamCubit>().state;
    if (state.plans == null) {
      return const SizedBox.shrink();
    }
    if (state.choice != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: ExamSection(studysetId: studysetId),
      );
    }
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          // Tinted, as Vaia's stands out from the figures above it.
          color: Color.alphaBlend(
            colors.primary.withValues(alpha: 0.16),
            colors.surfaceContainerHigh,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    LucideIcons.calendarPlus,
                    size: 36,
                    color: colors.primary,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.progressExamTitle,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.progressExamHint,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FilledButton.tonalIcon(
                icon: const Icon(LucideIcons.graduationCap),
                label: Text(l10n.progressExamChoose),
                onPressed: () => _chooseExam(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// How far something has come: a bar, then [label].
class const _Bar({
  required final int done,
  required final int total,
  required final String label,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : done / total,
              minHeight: 4,
              borderRadius: BorderRadius.circular(2),
              backgroundColor: colors.surfaceContainerHighest,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Asks which exam to prepare for and when it is, and lets the studyset's
/// own plans be made, changed and deleted on the way.
Future<void> _chooseExam(BuildContext context) {
  final cubit = context.read<ExamCubit>();
  return showAdaptiveSheet<void>(
    context,
    builder: (context) =>
        BlocProvider.value(value: cubit, child: const _ExamSheet()),
  );
}

class const _ExamSheet() extends StatefulWidget {
  @override
  State<_ExamSheet> createState() => _ExamSheetState();
}

class _ExamSheetState() extends State<_ExamSheet> {
  late final _today = clock.now();
  late final ExamChoice? _current = context.read<ExamCubit>().state.choice;
  late String? _planId =
      _current?.plan ?? context.read<ExamCubit>().state.plans?.firstOrNull?.id;

  /// Twelve weeks from today unless chosen: an exam is months off, as a
  /// rule, rather than days.
  late DateTime _date =
      _current?.date ??
      DateTime(_today.year, _today.month, _today.day + 7 * 12);

  Future<void> _edit([ExamPlan? plan]) async {
    final cubit = context.read<ExamCubit>();
    final saved = await showAdaptiveSheet<String>(
      context,
      builder: (context) => BlocProvider.value(
        value: cubit,
        child: _PlanEditor(plan: plan),
      ),
    );
    if (saved != null && mounted) {
      setState(() => _planId = saved);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final cubit = context.watch<ExamCubit>();
    final plans = cubit.state.plans ?? const <ExamPlan>[];
    final planId = plans.any((plan) => plan.id == _planId) ? _planId : null;
    final heading = theme.textTheme.labelLarge?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    Widget option(ExamPlan plan) => RadioListTile<String>(
      value: plan.id,
      contentPadding: EdgeInsets.zero,
      title: Text(plan.name),
      subtitle: CutText(
        [
          if (plan.topics.isNotEmpty)
            l10n.examPlanTopicCount(plan.topics.length),
          ...plan.tags,
        ].join(' · '),
        maxLines: 2,
      ),
      secondary: plan.automatic
          ? null
          : IconButton(
              icon: const Icon(LucideIcons.pencil),
              tooltip: l10n.examPlanEdit,
              onPressed: () => _edit(plan),
            ),
    );
    final authored = [
      for (final plan in plans)
        if (!plan.automatic) plan,
    ];
    final automatic = [
      for (final plan in plans)
        if (plan.automatic) plan,
    ];
    return SheetScaffold(
      title: l10n.examPrepare,
      footer: Row(
        children: [
          if (_current != null)
            TextButton(
              style: TextButton.styleFrom(foregroundColor: colors.error),
              onPressed: () async {
                Navigator.of(context).pop();
                await cubit.choose(null, null);
              },
              child: Text(l10n.examRemove),
            ),
          const Spacer(),
          FilledButton(
            onPressed: planId == null
                ? null
                : () async {
                    Navigator.of(context).pop();
                    await cubit.choose(planId, _date);
                  },
            child: Text(l10n.commonSave),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.examSheetHelp, style: muted),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(LucideIcons.calendarCheck),
            title: Text(l10n.examDate),
            subtitle: Text(
              MaterialLocalizations.of(context).formatMediumDate(_date),
            ),
            onTap: () async {
              final first = DateTime(_today.year, _today.month, _today.day);
              if (await showDatePicker(
                    context: context,
                    initialDate: _date.isBefore(first) ? first : _date,
                    firstDate: first,
                    lastDate: DateTime(
                      _today.year + 5,
                      _today.month,
                      _today.day,
                    ),
                  )
                  case final picked?) {
                setState(() => _date = picked);
              }
            },
          ),
          const SizedBox(height: 12),
          RadioGroup<String>(
            groupValue: planId,
            onChanged: (id) => setState(() => _planId = id),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (plans.isEmpty)
                  Text(l10n.examSheetNoPlans, style: muted)
                else ...[
                  if (authored.isNotEmpty) ...[
                    Text(l10n.examSheetPlans, style: heading),
                    for (final plan in authored) option(plan),
                  ],
                  if (automatic.isNotEmpty) ...[
                    if (authored.isNotEmpty) const SizedBox(height: 12),
                    Text(l10n.examSheetFromTags, style: heading),
                    for (final plan in automatic) option(plan),
                  ],
                ],
              ],
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              icon: const Icon(LucideIcons.plus),
              label: Text(l10n.examPlanNew),
              onPressed: _edit,
            ),
          ),
        ],
      ),
    );
  }
}

/// Makes a plan of the studyset's own, or changes or deletes [plan]:
/// its name, the topics it takes whole and the tags whose flashcards it
/// takes. Completes with the id of the plan saved; null otherwise.
class const _PlanEditor({required final ExamPlan? plan})
    extends StatefulWidget {
  @override
  State<_PlanEditor> createState() => _PlanEditorState();
}

class _PlanEditorState() extends State<_PlanEditor> {
  late final _name = TextEditingController(text: widget.plan?.name);
  late final _topics = {...?widget.plan?.topics};
  late final _tags = {...?widget.plan?.tags};

  /// What the plan may cover. Once it is read, only what shows stays
  /// chosen: no topic deleted or moved out since, and each tag as the cards
  /// spell it, so that its chip shows it chosen and ticking it never adds
  /// it twice.
  late final Future<
    ({List<({Studyset studyset, int depth})> topics, List<String> tags})
  >
  _coverable = context.read<ExamCubit>().coverable().then((coverable) {
    final topics = {for (final topic in coverable.topics) topic.studyset.id};
    final spelled = {for (final tag in coverable.tags) tag.toLowerCase(): tag};
    if (mounted) {
      setState(() {
        _topics.retainAll(topics);
        final tags = {for (final tag in _tags) ?spelled[tag.toLowerCase()]};
        _tags
          ..clear()
          ..addAll(tags);
      });
    }
    return coverable;
  });

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final heading = theme.textTheme.labelLarge?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    final complete =
        _name.text.trim().isNotEmpty &&
        (_topics.isNotEmpty || _tags.isNotEmpty);
    return SheetScaffold(
      title: widget.plan == null ? l10n.examPlanNew : l10n.examPlanEdit,
      footer: Row(
        children: [
          if (widget.plan case final plan?)
            TextButton(
              style: TextButton.styleFrom(foregroundColor: colors.error),
              onPressed: () async {
                final cubit = context.read<ExamCubit>();
                Navigator.of(context).pop();
                await cubit.deletePlan(plan.id);
              },
              child: Text(l10n.examPlanDelete),
            ),
          const Spacer(),
          FilledButton(
            onPressed: !complete
                ? null
                : () async {
                    final cubit = context.read<ExamCubit>();
                    final plan = ExamPlan(
                      id: widget.plan?.id ?? _newPlanId(),
                      name: _name.text.trim(),
                      topics: [..._topics],
                      tags: [..._tags],
                    );
                    Navigator.of(context).pop(plan.id);
                    await cubit.savePlan(plan);
                  },
            child: Text(l10n.commonSave),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.examPlanHelp, style: muted),
          const SizedBox(height: 16),
          TextField(
            controller: _name,
            autofocus: widget.plan == null,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: l10n.examPlanName,
              hintText: l10n.examPlanNameHint,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          FutureBuilder(
            future: _coverable,
            builder: (context, snapshot) {
              final coverable = snapshot.data;
              if (coverable == null) {
                return const SizedBox.shrink();
              }
              if (coverable.topics.isEmpty && coverable.tags.isEmpty) {
                return Text(l10n.examPlanEmpty, style: muted);
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (coverable.topics.isNotEmpty) ...[
                    Text(l10n.examPlanTopics, style: heading),
                    for (final (:studyset, :depth) in coverable.topics)
                      CheckboxListTile(
                        value: _topics.contains(studyset.id),
                        dense: true,
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: EdgeInsetsDirectional.only(
                          start: 16.0 * math.max(0, depth - 1),
                        ),
                        title: CutText(
                          studyset.content.title,
                          maxLines: 1,
                        ),
                        onChanged: (on) => setState(
                          () => on ?? false
                              ? _topics.add(studyset.id)
                              : _topics.remove(studyset.id),
                        ),
                      ),
                    const SizedBox(height: 12),
                  ],
                  if (coverable.tags.isNotEmpty) ...[
                    Text(l10n.examPlanTags, style: heading),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final tag in coverable.tags)
                          FilterChip(
                            label: Text(tag),
                            selected: _tags.contains(tag),
                            onSelected: (on) => setState(
                              () => on ? _tags.add(tag) : _tags.remove(tag),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// A new id for a plan among the studyset's own: unlikely to meet another,
/// and never `auto:…`.
String _newPlanId() =>
    'e${clock.now().microsecondsSinceEpoch.toRadixString(36)}'
    '${math.Random().nextInt(1 << 30).toRadixString(36)}';
