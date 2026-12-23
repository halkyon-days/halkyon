import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_dependencies.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/bloc/places_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/equipment.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/widget/equipment_texts.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/bloc/strength_editor_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/bloc/strength_plans_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/exercise.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/widget/exercise_picker.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/widget/strength_texts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The person's own exercises in their plans, each once (ADR 0035, D1).
List<Exercise> ownExercisesOf(StrengthPlansState plans) => {
  for (final plan in plans.visible)
    if (plan.content case final content?)
      for (final exercise in content.exercises)
        if (!exercise.catalogued) exercise,
}.toList();

/// Opens a strength plan's editor over [context]'s: the kept plan [id], or
/// a new one.
Future<void> openStrengthPlanScreen(
  BuildContext context,
  StrengthPlanContent plan, {
  String? id,
}) {
  final taygete = PersonScope.of<TaygetePerson>(context);
  final plans = context.read<StrengthPlansCubit>();
  final places = context.read<PlacesCubit>();
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (context) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: plans),
          BlocProvider.value(value: places),
          BlocProvider(
            create: (context) =>
                StrengthEditorCubit(taygete.strengthPlans, plan: plan, id: id),
          ),
        ],
        child: const StrengthPlanScreen(),
      ),
    ),
  );
}

/// A strength plan being made or changed (ADR 0035, D2): its name, its
/// blocks (an exercise alone, or several done in turn) with their sets and
/// rests; Save keeps it, and leaving with changes asks first.
class const StrengthPlanScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<StrengthEditorCubit, StrengthEditorState>(
      listenWhen: (before, now) => !before.saved && now.saved,
      listener: (context, state) => Navigator.of(context).pop(),
      builder: (context, state) => PopScope(
        canPop: !state.changed || state.saved,
        onPopInvokedWithResult: (popped, _) async {
          if (popped) {
            return;
          }
          final navigator = Navigator.of(context);
          if (await confirmDestructiveAction(
            context,
            title: l10n.strengthDiscardTitle,
            message: l10n.strengthDiscardMessage,
            confirmLabel: l10n.strengthDiscard,
          )) {
            navigator.pop();
          }
        },
        child: Scaffold(
          appBar: AppBar(
            title: Text(l10n.strengthPlanTitle),
            actions: [
              if (state.id case final id?)
                IconButton(
                  tooltip: l10n.strengthPlanDelete,
                  icon: const Icon(LucideIcons.trash2),
                  onPressed: () {
                    final plans = context.read<StrengthPlansCubit>()
                      ..delete(id);
                    // The app's messenger, so the Undo outlives the screen.
                    showUndoSnackBar(
                      context,
                      message: l10n.strengthPlanDeleted,
                      onUndo: () => plans.undo(id),
                    );
                    Navigator.of(context).pop();
                  },
                ),
              TextButton(
                onPressed: state.savable
                    ? () => unawaited(_save(context))
                    : null,
                child: Text(l10n.strengthPlanSave),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: readableContentMaxWidth,
              ),
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  12,
                  12,
                  12,
                  24 + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  _NameField(name: state.plan.name),
                  const SizedBox(height: 8),
                  for (final (index, block) in state.plan.blocks.indexed) ...[
                    _BlockCard(
                      // A block moved keeps its fields with it.
                      key: ObjectKey(block),
                      index: index,
                      block: block,
                      last: index == state.plan.blocks.length - 1,
                    ),
                    const SizedBox(height: 12),
                  ],
                  Align(
                    child: FilledButton.tonalIcon(
                      onPressed: () => unawaited(_add(context)),
                      icon: const Icon(LucideIcons.plus),
                      label: Text(l10n.strengthAddExercise),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _save(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    try {
      await context.read<StrengthEditorCubit>().save();
    } on KeysMissing {
      messenger.showSnackBar(SnackBar(content: Text(l10n.planNotSaved)));
    }
  }

  Future<void> _add(BuildContext context) async {
    final editor = context.read<StrengthEditorCubit>();
    final exercise = await _pick(context);
    if (exercise != null) {
      editor.addExercise(exercise);
    }
  }
}

/// The exercise picked, offering the person's own and saying what the
/// place chosen lacks.
Future<Exercise?> _pick(BuildContext context) => showExercisePicker(
  context,
  own: ownExercisesOf(context.read<StrengthPlansCubit>().state),
  place: context.read<PlacesCubit>().state.chosen?.content,
);

class const _NameField({required final String name}) extends StatefulWidget {
  @override
  State<_NameField> createState() => _NameFieldState();
}

class _NameFieldState() extends State<_NameField> {
  late final _controller = TextEditingController(text: widget.name);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _controller,
    maxLength: TextLimits.title,
    buildCounter: nearLimitCounter,
    textCapitalization: TextCapitalization.sentences,
    decoration: requiredDecoration(
      context,
      InputDecoration(labelText: AppLocalizations.of(context).strengthPlanName),
      missing: _controller.text.trim().isEmpty,
    ),
    onChanged: (name) {
      setState(() {});
      context.read<StrengthEditorCubit>().rename(name);
    },
  );
}

/// A block: what it is, its exercises with their sets, its rests, and a
/// menu to move it and to add an exercise to do in turn.
class const _BlockCard({
  required final int index,
  required final StrengthBlock block,
  required final bool last,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    StrengthEditorCubit editor() => context.read<StrengthEditorCubit>();
    return SectionCard(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.strengthBlockKind(block.kind.name),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              MenuAnchor(
                menuChildren: [
                  MenuItemButton(
                    leadingIcon: const Icon(LucideIcons.plus),
                    onPressed: () async {
                      final exercise = await _pick(context);
                      if (exercise != null) {
                        editor().addToBlock(index, exercise);
                      }
                    },
                    child: Text(l10n.strengthAddToBlock),
                  ),
                  if (index > 0)
                    MenuItemButton(
                      leadingIcon: const Icon(LucideIcons.arrowUp),
                      onPressed: () => editor().moveBlock(index, up: true),
                      child: Text(l10n.strengthMoveUp),
                    ),
                  if (!last)
                    MenuItemButton(
                      leadingIcon: const Icon(LucideIcons.arrowDown),
                      onPressed: () => editor().moveBlock(index, up: false),
                      child: Text(l10n.strengthMoveDown),
                    ),
                ],
                builder: (context, menu, _) => IconButton(
                  icon: const Icon(LucideIcons.ellipsisVertical),
                  onPressed: () => menu.isOpen ? menu.close() : menu.open(),
                ),
              ),
            ],
          ),
          for (final (e, planned) in block.exercises.indexed)
            _ExerciseSets(block: index, index: e, planned: planned),
          const SizedBox(height: 8),
          _RestRow(
            label: l10n.strengthRest,
            rest: block.rest,
            onChanged: (rest) => editor().setRest(index, rest),
          ),
          if (block.exercises.length > 1)
            _RestRow(
              label: l10n.strengthRestBetween,
              rest: block.restBetween,
              onChanged: (rest) => editor().setRestBetween(index, rest),
            ),
        ],
      ),
    );
  }
}

class const _ExerciseSets({
  required final int block,
  required final int index,
  required final PlannedExercise planned,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    StrengthEditorCubit editor() => context.read<StrengthEditorCubit>();
    final exercise = planned.exercise;
    final missing = switch (context.select<PlacesCubit, PlaceContent?>(
      (cubit) => cubit.state.chosen?.content,
    )) {
      final place? => exercise.missingAt(place),
      null => const <ExerciseNeed>[],
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.exerciseTitle(exercise),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                  if (missing.isNotEmpty)
                    Text(
                      l10n.strengthMissing(l10n.needsList(missing)),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                ],
              ),
            ),
            IconButton(
              tooltip: l10n.strengthRemoveExercise,
              icon: const Icon(LucideIcons.x),
              onPressed: () => editor().removeExercise(block, index),
            ),
          ],
        ),
        for (final (s, set) in planned.sets.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                SizedBox(
                  width: 28,
                  child: Text('${s + 1}', style: theme.textTheme.labelLarge),
                ),
                Expanded(
                  child: _NumberField(
                    key: ValueKey('$block.$index.$s.count'),
                    label: exercise.timed
                        ? l10n.strengthSeconds
                        : l10n.strengthReps,
                    value: exercise.timed ? set.seconds : set.reps,
                    onChanged: (value) => editor().setSet(
                      block,
                      index,
                      s,
                      exercise.timed
                          ? StrengthSet(seconds: value, grams: set.grams)
                          : StrengthSet(reps: value, grams: set.grams),
                    ),
                  ),
                ),
                if (exercise.load.weighted) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: _KgField(
                      key: ValueKey('$block.$index.$s.kg'),
                      grams: set.grams,
                      onChanged: (grams) => editor().setSet(
                        block,
                        index,
                        s,
                        StrengthSet(
                          reps: set.reps,
                          seconds: set.seconds,
                          grams: grams,
                        ),
                      ),
                    ),
                  ),
                ],
                IconButton(
                  tooltip: l10n.strengthRemoveSet,
                  icon: const Icon(LucideIcons.minus),
                  onPressed: planned.sets.length > 1
                      ? () => editor().removeSet(block, index, s)
                      : null,
                ),
              ],
            ),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () => editor().addSet(block, index),
            icon: const Icon(LucideIcons.plus),
            label: Text(l10n.strengthAddSet),
          ),
        ),
      ],
    );
  }
}

/// A whole number above 0, kept as it is typed; empty is none.
class const _NumberField({
  required final String label,
  required final int? value,
  required final ValueChanged<int?> onChanged,
  super.key,
}) extends StatefulWidget {
  @override
  State<_NumberField> createState() => _NumberFieldState();
}

class _NumberFieldState() extends State<_NumberField> {
  late final _controller = TextEditingController(
    text: widget.value?.toString() ?? '',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _controller,
    keyboardType: TextInputType.number,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
    decoration: InputDecoration(labelText: widget.label, isDense: true),
    onChanged: (text) => widget.onChanged(switch (int.tryParse(text)) {
      final value? when value > 0 => value,
      _ => null,
    }),
  );
}

/// A weight in kilograms, kept in grams as it is typed; empty is none.
class const _KgField({
  required final int? grams,
  required final ValueChanged<int?> onChanged,
  super.key,
}) extends StatefulWidget {
  @override
  State<_KgField> createState() => _KgFieldState();
}

class _KgFieldState() extends State<_KgField> {
  TextEditingController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller ??= TextEditingController(
      text: switch (widget.grams) {
        final grams? => kilograms(
          grams,
          Localizations.localeOf(context).toString(),
        ),
        null => '',
      },
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _controller,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[0-9.,]'))],
    decoration: InputDecoration(
      labelText: AppLocalizations.of(context).strengthKg,
      isDense: true,
    ),
    onChanged: (text) => widget.onChanged(gramsOf(text)),
  );
}

/// A rest, in steps of 15 s.
class const _RestRow({
  required final String label,
  required final Duration rest,
  required final ValueChanged<Duration> onChanged,
}) extends StatelessWidget {
  static const _step = Duration(seconds: 15);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4, right: 8),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        SizedBox(
          width: 156,
          child: CountStepper(
            value: restText(rest),
            onFewer: rest > Duration.zero
                ? () => onChanged(rest - _step)
                : null,
            onMore: () => onChanged(rest + _step),
          ),
        ),
      ],
    ),
  );
}
