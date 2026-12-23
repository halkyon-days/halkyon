import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/practice_item.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/item_actions.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/studyset_access.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/model/study_activity.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/bloc/practice_list_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/widget/practice_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/widget/practice_sheets.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/card_schedule.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The practice of the studyset [studysetId] (ADR 0082, D3), from the
/// [PracticeListCubit] above: each environment a header, its size below its
/// name, and its scenarios here below it, an environment of a studyset above
/// heading those that run in it; each with its options behind its … button
/// or a long press. Slivers, for a scrolling view to hold.
class const SliverPracticeList({
  required final String studysetId,

  /// The space around the list in the scrolling view.
  final EdgeInsets padding = EdgeInsets.zero,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      BlocBuilder<PracticeListCubit, PracticeListState>(
        builder: (context, state) {
          final l10n = AppLocalizations.of(context);
          if (!state.loaded) {
            return SliverCentered(
              padding: padding,
              child: const AppLoadingIndicator(),
            );
          }
          if (state.failed && state.environments.isEmpty) {
            return SliverCentered(
              padding: padding,
              child: Text(l10n.practiceReadFailed),
            );
          }
          // the environments above, only where scenarios here run in them
          final used = {for (final s in state.scenarios) s.environmentId};
          final groups = [
            for (final environment in state.environments)
              (environment: environment, from: null as String?),
            for (final held in state.above)
              if (used.contains(held.environment.id))
                (environment: held.environment, from: held.studyset),
          ];
          if (groups.isEmpty) {
            return SliverCentered(
              padding: padding,
              child: EmptyListMessage(
                icon: LucideIcons.terminal,
                title: l10n.practiceEmpty,
                hint: l10n.practiceEmptyHint,
              ),
            );
          }
          return SliverPadding(
            padding: padding,
            sliver: SliverList.list(
              children: [
                for (final group in groups) ...[
                  _EnvironmentHeader(
                    key: ValueKey('env ${group.environment.id}'),
                    environment: group.environment,
                    from: group.from,
                    scenarios: state.scenarios
                        .where((s) => s.environmentId == group.environment.id)
                        .length,
                  ),
                  ...switch ([
                    for (final scenario in state.scenarios)
                      if (scenario.environmentId == group.environment.id)
                        scenario,
                  ]) {
                    [] => [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: Text(
                          l10n.practiceScenarioNone,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                    final scenarios => [
                      for (final scenario in scenarios)
                        _ScenarioTile(
                          key: ValueKey(scenario.id),
                          studysetId: studysetId,
                          scenario: scenario,
                          schedule: state.schedules[scenario.id],
                          environments: state.usable,
                        ),
                    ],
                  },
                  const Divider(height: 1),
                ],
              ],
            ),
          );
        },
      );
}

/// An environment heading its scenarios: its name, its release and size,
/// and, for one of a studyset above, where it is from; its options (edit,
/// delete) for one of the studyset's own.
class const _EnvironmentHeader({
  required final PracticeEnvironment environment,
  required final String? from,
  required final int scenarios,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final content = environment.content;
    final size = l10n.practiceEnvironmentSize(
      content.release,
      content.cpus,
      _gb(content.memoryMb),
      content.diskGb,
    );
    final from = this.from;
    final own = from == null && !StudysetAccess.of(context).viewOnly;
    final actions = <ItemAction>[
      if (own) ...[
        (
          icon: LucideIcons.pencil,
          label: l10n.practiceEdit,
          onChosen: () => unawaited(_edit(context)),
          destroys: false,
        ),
        (
          icon: LucideIcons.trash2,
          label: l10n.practiceDelete,
          onChosen: () => unawaited(_delete(context)),
          destroys: true,
        ),
      ],
    ];
    final tile = ListTile(
      leading: const Icon(LucideIcons.monitorCog),
      title: CutText(
        content.title,
        maxLines: 1,
        style: theme.textTheme.titleSmall,
      ),
      subtitle: CutText(
        [
          ?(from == null ? null : l10n.practiceEnvironmentAbove(from)),
          size,
        ].join(' · '),
        maxLines: 2,
      ),
    );
    if (actions.isEmpty) {
      return tile;
    }
    return MenuAnchor(
      menuChildren: itemActionButtons(context, actions),
      builder: (context, menu, _) => LiftableItem(
        actions: actions,
        child: ListTile(
          leading: tile.leading,
          title: tile.title,
          subtitle: tile.subtitle,
          trailing: IconButton(
            icon: const Icon(LucideIcons.ellipsis),
            tooltip: l10n.practiceOptions,
            onPressed: () => menu.isOpen ? menu.close() : menu.open(),
          ),
        ),
      ),
    );
  }

  /// Memory in GB as people read it: whole where it is, else one decimal.
  static String _gb(int mb) =>
      mb % 1024 == 0 ? '${mb ~/ 1024}' : (mb / 1024).toStringAsFixed(1);

  Future<void> _edit(BuildContext context) async {
    final practice = PersonDependencies.of(context).practice;
    if (await askForEnvironment(context, initial: environment.content)
        case final content?) {
      await practice.saveEnvironment(
        environment.id,
        content,
        basedOn: environment.heads,
      );
    }
  }

  Future<void> _delete(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final practice = PersonDependencies.of(context).practice;
    if (await confirmDestructiveAction(
      context,
      title: l10n.practiceEnvironmentDeleteTitle,
      message: l10n.practiceEnvironmentDeleteMessage(scenarios),
      confirmLabel: l10n.practiceDelete,
    )) {
      await practice.deleteEnvironment(environment.id);
    }
  }
}

/// One scenario: its title and when it is due (new, due, due in some days:
/// ADR 0082, D5), practised on a tap; its options (edit, delete) behind the
/// … button, or a long press.
class const _ScenarioTile({
  required final String studysetId,
  required final PracticeScenario scenario,
  required final CardSchedule? schedule,
  required final List<PracticeEnvironment> environments,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final viewOnly = StudysetAccess.of(context).viewOnly;
    final actions = <ItemAction>[
      if (!viewOnly) ...[
        (
          icon: LucideIcons.pencil,
          label: l10n.practiceEdit,
          onChosen: () => unawaited(_edit(context)),
          destroys: false,
        ),
        (
          icon: LucideIcons.trash2,
          label: l10n.practiceDelete,
          onChosen: () => unawaited(_delete(context)),
          destroys: true,
        ),
      ],
    ];
    final title = CutText(scenario.content.title, maxLines: 1);
    final subtitle = Text(_dueText(l10n));
    if (actions.isEmpty) {
      return ListTile(
        contentPadding: const EdgeInsetsDirectional.only(start: 56, end: 16),
        title: title,
        subtitle: subtitle,
        onTap: () => unawaited(practiseScenario(context, scenario)),
      );
    }
    return MenuAnchor(
      menuChildren: itemActionButtons(context, actions),
      builder: (context, menu, _) => LiftableItem(
        actions: actions,
        child: ListTile(
          contentPadding: const EdgeInsetsDirectional.only(start: 56, end: 4),
          title: title,
          subtitle: subtitle,
          onTap: () => unawaited(practiseScenario(context, scenario)),
          trailing: IconButton(
            icon: const Icon(LucideIcons.ellipsis),
            tooltip: l10n.practiceOptions,
            onPressed: () => menu.isOpen ? menu.close() : menu.open(),
          ),
        ),
      ),
    );
  }

  /// When it is due, by the local days from today.
  String _dueText(AppLocalizations l10n) {
    final due = schedule?.due;
    if (due == null) {
      return l10n.practiceScenarioUnstarted;
    }
    // rounded: a day with a clock change is 23 or 25 hours long
    final days = (localDay(due).difference(localDay(clock.now())).inHours / 24)
        .round();
    return days <= 0
        ? l10n.practiceScenarioDue
        : l10n.practiceScenarioDueIn(days);
  }

  Future<void> _edit(BuildContext context) async {
    final practice = PersonDependencies.of(context).practice;
    if (await askForScenario(
          context,
          environments: environments,
          studysetId: studysetId,
          initial: scenario.content,
          environmentId: scenario.environmentId,
        )
        case final choice?) {
      await practice.saveScenario(
        scenario.id,
        choice.content,
        basedOn: scenario.heads,
      );
    }
  }

  Future<void> _delete(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final practice = PersonDependencies.of(context).practice;
    if (await confirmDestructiveAction(
      context,
      title: l10n.practiceScenarioDeleteTitle,
      message: l10n.practiceScenarioDeleteMessage,
      confirmLabel: l10n.practiceDelete,
    )) {
      await practice.deleteScenario(scenario.id);
    }
  }
}

/// Starts today's practice over the studyset and its topics (ADR 0082, D6),
/// saying how many it holds: [labelled] with its words, else an icon with
/// them as its tooltip, as the tab's tools fold. Nothing while none is left
/// today.
class const PractiseTodayButton({final bool labelled = true, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final count = context.select<PracticeListCubit, int>(
      (cubit) => cubit.state.today.length,
    );
    if (count == 0) {
      return const SizedBox.shrink();
    }
    void start() => unawaited(
      practiseToday(context, context.read<PracticeListCubit>().today),
    );
    return labelled
        ? FilledButton.tonalIcon(
            icon: const Icon(LucideIcons.play),
            label: Text(l10n.practiceStart(count)),
            onPressed: start,
          )
        : IconButton.filledTonal(
            // how many, still seen folded
            icon: Badge.count(
              count: count,
              child: const Icon(LucideIcons.play),
            ),
            tooltip: l10n.practiceStart(count),
            onPressed: start,
          );
  }
}
