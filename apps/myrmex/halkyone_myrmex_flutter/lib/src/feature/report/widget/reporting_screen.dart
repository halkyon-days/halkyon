import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/project_icon.dart';
import 'package:halkyone_myrmex_flutter/src/feature/report/model/productivity.dart';
import 'package:halkyone_myrmex_flutter/src/feature/report/widget/goal_editor.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/myrmex_sharing.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_texts.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/tab_screen.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/week_strip.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

enum _Page() {
  daily,
  weekly,
  history,
}

/// Reporting (ADR 0033, D36): the daily and the weekly goal, each with its
/// progress, its streak and what was done lately, and the history of what
/// was done, by project. Worked out on the device from the tasks kept: no
/// karma (D8), nothing to share.
class const ReportingScreen({super.key}) extends StatefulWidget {
  @override
  State<ReportingScreen> createState() => _ReportingScreenState();
}

class _ReportingScreenState() extends State<ReportingScreen> {
  var _page = _Page.daily;

  /// The project the history keeps to; none: all.
  String? _projectId;

  Widget _goal(
    BuildContext context, {
    required String title,
    required int done,
    required int goal,
  }) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final goals = context.read<MyrmexCubit>().state.settings;
    return SectionCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  l10n.goalsProgress(done, goal),
                  style: theme.textTheme.bodyLarge,
                ),
                if (goals.goals.onVacation)
                  Text(
                    l10n.goalsOnVacation,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                TextButton(
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: () async {
                    final myrmex = PersonScope.of<MyrmexPerson>(context);
                    if (await editGoals(context, goals.goals)
                        case final edited?) {
                      await myrmex.settings.write(
                        goals.copyWith(goals: edited),
                      );
                    }
                  },
                  child: Text(l10n.goalsEdit),
                ),
              ],
            ),
          ),
          SizedBox.square(
            dimension: 64,
            child: CircularProgressIndicator(
              value: (done / goal).clamp(0, 1),
              strokeWidth: 6,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              semanticsLabel: l10n.goalsProgress(done, goal),
            ),
          ),
        ],
      ),
    );
  }

  Widget _streak(
    BuildContext context,
    Streak streak, {
    required String title,
    required String Function(int) length,
  }) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final today = Day.of(clock.now());
    return SectionCard(
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(length(streak.current)),
            if (streak.longest case final longest?)
              Text(
                l10n.goalsLongest(
                  length(longest.length),
                  dayText(context, longest.from, today),
                  dayText(context, longest.to, today),
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _bars(
    BuildContext context, {
    required String title,
    required List<(String, int)> rows,
  }) {
    final theme = Theme.of(context);
    final most = rows.fold(1, (most, row) => row.$2 > most ? row.$2 : most);
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final (label, count) in rows)
            _Bar(label: label, count: count, share: count / most),
        ],
      ),
    );
  }

  Widget _history(BuildContext context, MyrmexState state) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final today = Day.of(clock.now());
    final entries = [
      for (final entry in completedEntries(
        state.tasks,
        counts: countsAsOwn(context, state),
      ))
        if (_projectId == null || entry.task.content.projectId == _projectId)
          entry,
    ];
    Day? day;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String?>(
          initialValue: _projectId,
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.historyProject),
          items: [
            DropdownMenuItem(child: Text(l10n.historyAllProjects)),
            for (final project in state.projects)
              if (project.content case final content?)
                DropdownMenuItem(
                  value: project.id,
                  child: Row(
                    children: [
                      Icon(
                        projectIconOf(project),
                        size: 18,
                        color: switch (state.colorOf(project.id)) {
                          final color? when !project.inbox => paletteText(
                            context,
                            color,
                          ),
                          _ => null,
                        },
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          project.inbox ? l10n.shellTabInbox : content.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
          ],
          onChanged: (id) => setState(() => _projectId = id),
        ),
        if (entries.isEmpty)
          Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              l10n.historyNothing,
              textAlign: TextAlign.center,
              style: TextStyle(color: muted),
            ),
          ),
        for (final entry in entries) ...[
          if (Day.of(entry.at.toLocal()) case final on when on != day) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 16, 4, 4),
              child: Text(
                dayText(context, day = on, today),
                style: theme.textTheme.titleSmall,
              ),
            ),
          ],
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            dense: true,
            leading: Icon(LucideIcons.circleCheck, color: muted),
            title: Text(entry.task.content.title),
            subtitle: Text(
              [
                timeText(
                  context,
                  entry.at.toLocal().hour * 60 + entry.at.toLocal().minute,
                ),
                switch (state.projectOf(entry.task.content.projectId)) {
                  final project? when project.inbox => l10n.shellTabInbox,
                  final project? => project.content!.name,
                  null => '',
                },
              ].where((part) => part.isNotEmpty).join(' · '),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<MyrmexCubit>().state;
    final goals = state.settings.goals;
    final today = Day.of(clock.now());
    final thisWeek = WeekStrip.weekOf(today, firstWeekdayOf(context));
    final counts = completedPerDay(
      state.tasks,
      counts: countsAsOwn(context, state),
    );
    final locale = Localizations.localeOf(context).toString();
    final weekday = DateFormat.E(locale);
    final dayMonth = DateFormat.Md(locale);
    final thisWeekCount = lastWeeks(counts, thisWeek, 1).single.$2;
    const gap = SizedBox(height: 12);
    return TabScreen(
      title: l10n.reportingTitle,
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: readableContentMaxWidth),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              12,
              8,
              12,
              24 + FlushNavigationBar.coverOf(context),
            ),
            children: [
              SegmentedButton<_Page>(
                segments: [
                  ButtonSegment(
                    value: _Page.daily,
                    label: Text(l10n.reportingDaily),
                  ),
                  ButtonSegment(
                    value: _Page.weekly,
                    label: Text(l10n.reportingWeekly),
                  ),
                  ButtonSegment(
                    value: _Page.history,
                    label: Text(l10n.reportingHistory),
                  ),
                ],
                selected: {_page},
                showSelectedIcon: false,
                onSelectionChanged: (picked) =>
                    setState(() => _page = picked.single),
              ),
              gap,
              ...switch (_page) {
                _Page.daily => [
                  _goal(
                    context,
                    title: l10n.goalsDailyTitle,
                    done: counts[today] ?? 0,
                    goal: goals.daily,
                  ),
                  gap,
                  _streak(
                    context,
                    dailyStreak(counts, goals, today),
                    title: l10n.goalsDailyStreak,
                    length: l10n.goalsDays,
                  ),
                  gap,
                  _bars(
                    context,
                    title: l10n.reportingLast7Days,
                    rows: [
                      for (final (day, count) in lastDays(counts, today, 7))
                        (weekday.format(day.toDate()), count),
                    ],
                  ),
                ],
                _Page.weekly => [
                  _goal(
                    context,
                    title: l10n.goalsWeeklyTitle,
                    done: thisWeekCount,
                    goal: goals.weekly,
                  ),
                  gap,
                  _streak(
                    context,
                    weeklyStreak(counts, goals, thisWeek),
                    title: l10n.goalsWeeklyStreak,
                    length: l10n.goalsWeeks,
                  ),
                  gap,
                  _bars(
                    context,
                    title: l10n.reportingLast4Weeks,
                    rows: [
                      for (final (week, count) in lastWeeks(
                        counts,
                        thisWeek,
                        4,
                      ))
                        (dayMonth.format(week.toDate()), count),
                    ],
                  ),
                ],
                _Page.history => [_history(context, state)],
              },
            ],
          ),
        ),
      ),
    );
  }
}

/// A row of a chart: its [label], one thin bar growing from the left, its
/// end rounded, to [share] of the width, and its [count] after it, in the
/// text's colour. A single series: the card's title names it.
class const _Bar({
  required final String label,
  required final int count,
  required final double share,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall;
    return Tooltip(
      message: l10n.reportingTasks(count),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            SizedBox(width: 48, child: Text(label, style: small)),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // Room for the number after the longest bar.
                  final room = constraints.maxWidth - 32;
                  return Row(
                    children: [
                      if (count > 0) ...[
                        Container(
                          width: room * share,
                          height: 10,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            borderRadius: const BorderRadius.horizontal(
                              right: Radius.circular(4),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Text('$count', style: small),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A quiet card on Today once the daily goal is reached (D36), until it is
/// dismissed that day: no sound, no confetti, nothing to share.
class const GoalReachedCard({super.key}) extends StatelessWidget {
  static const dismissKey = ValueKey('goal-reached-dismiss');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = context.watch<MyrmexCubit>().state;
    final settings = state.settings;
    final today = Day.of(clock.now());
    final done =
        completedPerDay(
          state.tasks,
          counts: countsAsOwn(context, state),
        )[today] ??
        0;
    if (!state.loaded ||
        done < settings.goals.daily ||
        settings.goals.celebrated == today) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: SectionCard(
        padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
        child: Row(
          children: [
            Expanded(
              child: Text(
                l10n.goalsReached(done),
                style: theme.textTheme.bodyMedium,
              ),
            ),
            IconButton(
              key: dismissKey,
              tooltip: l10n.clear,
              icon: const Icon(LucideIcons.x),
              onPressed: () =>
                  PersonScope.of<MyrmexPerson>(context).settings.write(
                    settings.copyWith(
                      goals: settings.goals.copyWith(celebrated: today),
                    ),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
