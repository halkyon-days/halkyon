import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_dependencies.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_paths.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/bloc/plan_editor_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/bloc/plans_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/widget/plan_texts.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/widget/step_sheet.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/widget/record_sheet.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/widget/recording_texts.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Opens [plan] to be changed, or made where [id] is null, over the tabs
/// (D60).
Future<void> openPlanScreen(
  BuildContext context,
  PlanContent plan, {
  String? id,
}) => context.push(TaygetePaths.plan(id), extra: plan);

/// The editor of [plan], stored as [id] or new, as the router builds it.
Widget planPage(BuildContext context, PlanContent plan, {String? id}) {
  final taygete = PersonScope.of<TaygetePerson>(context);
  return BlocProvider(
    create: (context) => PlanEditorCubit(taygete.plans, plan: plan, id: id),
    child: const PlanScreen(),
  );
}

/// An interval plan being made or changed (ADR 0030, D42): its name, what it
/// is for and whether a step off target is told; its steps, a repeat's
/// under how often it runs; saved with the button, deleted after asking.
class const PlanScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    PlanEditorCubit cubit() => context.read<PlanEditorCubit>();
    return BlocBuilder<PlanEditorCubit, PlanEditorState>(
      builder: (context, state) {
        final plan = state.plan;
        return Scaffold(
          appBar: AppBar(
            title: Text(state.id == null ? l10n.planNewTitle : l10n.planTitle),
            actions: [
              if (state.id != null)
                IconButton(
                  tooltip: l10n.planDelete,
                  icon: const Icon(LucideIcons.trash2),
                  onPressed: () => _delete(context),
                ),
              TextButton(
                onPressed: state.canSave ? () => _save(context) : null,
                child: Text(l10n.planSave),
              ),
            ],
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: readableContentMaxWidth,
                ),
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: TextFormField(
                        initialValue: plan.name,
                        decoration: InputDecoration(labelText: l10n.planName),
                        textCapitalization: TextCapitalization.sentences,
                        onChanged: (name) => cubit().rename(name),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      child: DropdownButtonFormField<Activity?>(
                        initialValue: plan.activity,
                        decoration: InputDecoration(
                          labelText: l10n.planActivity,
                        ),
                        items: [
                          DropdownMenuItem(child: Text(l10n.planActivityAny)),
                          for (final activity in recordedActivities)
                            DropdownMenuItem(
                              value: activity,
                              child: Text(activityName(l10n, activity)),
                            ),
                        ],
                        onChanged: (activity) => cubit().setActivity(activity),
                      ),
                    ),
                    SwitchListTile(
                      value: plan.offTargetCues,
                      title: Text(l10n.planOffTarget),
                      subtitle: Text(l10n.planOffTargetHint),
                      onChanged: (on) => cubit().setOffTargetCues(on),
                    ),
                    const Divider(),
                    for (final (index, block) in plan.blocks.indexed)
                      _Block(
                        index,
                        block,
                        last: index == plan.blocks.length - 1,
                      ),
                    if (plan.blocks.isNotEmpty)
                      ListTile(
                        title: Text(
                          planSummary(l10n, locale, plan),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            icon: const Icon(LucideIcons.plus),
                            label: Text(l10n.planAddStep),
                            onPressed: () => cubit().addStep(),
                          ),
                          OutlinedButton.icon(
                            icon: const Icon(LucideIcons.repeat),
                            label: Text(l10n.planAddRepeat),
                            onPressed: () => cubit().addRepeat(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _save(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (await context.read<PlanEditorCubit>().save()) {
      navigator.pop();
    } else {
      messenger.showSnackBar(SnackBar(content: Text(l10n.planNotSaved)));
    }
  }

  Future<void> _delete(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final plans = context.read<PlansCubit>();
    final id = context.read<PlanEditorCubit>().state.id!;
    final navigator = Navigator.of(context);
    if (!await confirmDestructiveAction(
      context,
      title: l10n.planDeleteTitle,
      message: l10n.planDeleteMessage,
      confirmLabel: l10n.planDelete,
    )) {
      return;
    }
    plans.delete(id);
    navigator.pop();
    if (context.mounted) {
      showUndoSnackBar(
        context,
        message: l10n.planDeleted,
        onUndo: () => plans.undo(id),
      );
    }
  }
}

/// A block of the plan: a step alone, or a repeat with how often it runs
/// over its steps.
class const _Block(
  final int _index,
  final PlanBlock _block, {
  required final bool last,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    PlanEditorCubit cubit() => context.read<PlanEditorCubit>();
    final menu = PopupMenuButton<String>(
      tooltip: l10n.planBlockMenu,
      onSelected: (action) => switch (action) {
        'up' => cubit().moveBlock(_index, up: true),
        'down' => cubit().moveBlock(_index, up: false),
        _ => cubit().removeBlock(_index),
      },
      itemBuilder: (context) => [
        if (_index > 0)
          PopupMenuItem(value: 'up', child: Text(l10n.planMoveUp)),
        if (!last) PopupMenuItem(value: 'down', child: Text(l10n.planMoveDown)),
        PopupMenuItem(value: 'remove', child: Text(l10n.planRemove)),
      ],
    );
    if (_block.repeat == 1 && _block.steps.length == 1) {
      return _StepTile(_index, 0, _block.steps.single, trailing: menu);
    }
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: [
          ListTile(
            leading: const Icon(LucideIcons.repeat),
            title: Text(l10n.planRepeat(_block.repeat)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: l10n.planFewer,
                  icon: const Icon(LucideIcons.minus),
                  onPressed: _block.repeat > 1
                      ? () => cubit().setRepeat(_index, _block.repeat - 1)
                      : null,
                ),
                IconButton(
                  tooltip: l10n.planMore,
                  icon: const Icon(LucideIcons.plus),
                  onPressed: () => cubit().setRepeat(_index, _block.repeat + 1),
                ),
                menu,
              ],
            ),
          ),
          for (final (step, planStep) in _block.steps.indexed)
            _StepTile(
              _index,
              step,
              planStep,
              trailing: IconButton(
                tooltip: l10n.planRemove,
                icon: const Icon(LucideIcons.x),
                onPressed: () => cubit().removeStep(_index, step),
              ),
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              icon: const Icon(LucideIcons.plus),
              label: Text(l10n.planAddStep),
              onPressed: () => cubit().addStep(block: _index),
            ),
          ),
        ],
      ),
    );
  }
}

/// A step: its kind, its length and its target; tapped, it is changed.
class const _StepTile(
  final int _block,
  final int _index,
  final PlanStep _step, {
  required final Widget trailing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    PlanEditorCubit cubit() => context.read<PlanEditorCubit>();
    return ListTile(
      leading: Icon(switch (_step.kind) {
        StepKind.warmUp => LucideIcons.sunrise,
        StepKind.work => LucideIcons.zap,
        StepKind.recovery => LucideIcons.wind,
        StepKind.coolDown => LucideIcons.sunset,
      }),
      title: Text(stepKindName(l10n, _step.kind)),
      subtitle: Text(
        [
          stepLength(l10n, locale, _step.end),
          if (_step.target case final target?) targetText(l10n, target),
        ].join(' · '),
      ),
      trailing: trailing,
      onTap: () async {
        final changed = await showStepSheet(context, _step);
        if (changed != null) {
          cubit().setStep(_block, _index, changed);
        }
      },
    );
  }
}
