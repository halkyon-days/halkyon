import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_dependencies.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_paths.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/bloc/places_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/equipment.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/plate_maths.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/widget/equipment_texts.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/bloc/strength_session_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/exercise.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/exercise_catalogue.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_session.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/weight_up.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/widget/strength_texts.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/widget/vest_chip.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Starts a session of [plan] at the place chosen (ADR 0035, D3, D4), or
/// carries on the one under way on this device.
Future<void> startStrengthSession(
  BuildContext context,
  StrengthPlanContent plan,
) {
  final place = context.read<PlacesCubit>().state.chosen?.content;
  final kept = PersonScope.of<TaygetePerson>(context).strengthSession.read();
  return openStrengthSession(
    context,
    kept ??
        StrengthSession(
          plan: plan,
          placeName: place?.name,
          startedAt: clock.now().toUtc(),
        ),
  );
}

/// Opens [session] over the tabs, at the place it was started at where it
/// is still there, else at the place chosen.
Future<void> openStrengthSession(
  BuildContext context,
  StrengthSession session,
) {
  final taygete = PersonScope.of<TaygetePerson>(context);
  final places = context.read<PlacesCubit>().state;
  final place =
      [
        for (final each in places.all)
          if (each.content case final content?
              when content.name == session.placeName)
            content,
      ].firstOrNull ??
      places.chosen?.content;
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      builder: (context) => BlocProvider(
        create: (context) => StrengthSessionCubit(
          taygete.strengthSession,
          taygete.workouts,
          session: session,
          place: place,
        )..open(),
        child: const StrengthSessionScreen(),
      ),
    ),
  );
}

/// A strength session (ADR 0035, D3): the set to do, its weight made up at
/// the place (D7) with the plates to change, what was done typed over the
/// plan, Done; the rest after it counted down, ringing as it ends; a set
/// skipped, an exercise swapped (D4), the session saved or let go.
class const StrengthSessionScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<StrengthSessionCubit, StrengthSessionState>(
      listenWhen: (before, now) =>
          before.restsEnded != now.restsEnded || before.phase != now.phase,
      listener: (context, state) {
        switch (state.phase) {
          case SessionPhase.saved:
            final id = state.workoutId!;
            final router = GoRouter.of(context);
            Navigator.of(context).pop();
            router.go(TaygetePaths.workout(id));
          case SessionPhase.abandoned:
            Navigator.of(context).pop();
          case SessionPhase.running || SessionPhase.saving:
            // A rest ran out.
            unawaited(HapticFeedback.heavyImpact());
            unawaited(SystemSound.play(SystemSoundType.alert));
        }
      },
      builder: (context, state) {
        StrengthSessionCubit cubit() => context.read<StrengthSessionCubit>();
        final session = state.session;
        final next = session.next;
        final rest = state.restLeft;
        return Scaffold(
          appBar: AppBar(
            title: Text(
              session.plan.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              MenuAnchor(
                menuChildren: [
                  MenuItemButton(
                    leadingIcon: const Icon(LucideIcons.trash2),
                    onPressed: () => unawaited(_abandon(context)),
                    child: Text(l10n.strengthAbandon),
                  ),
                ],
                builder: (context, menu, _) => IconButton(
                  icon: const Icon(LucideIcons.ellipsisVertical),
                  onPressed: () => menu.isOpen ? menu.close() : menu.open(),
                ),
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
                  16,
                  8,
                  16,
                  24 + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  Text(
                    switch (state.place) {
                      final place? => l10n.strengthTrainsAt(place.name),
                      null => l10n.strengthNoPlace,
                    },
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  if (rest != null && next != null)
                    _Rest(
                      left: rest,
                      next: l10n.exerciseTitle(session.exerciseAt(next)),
                      onSkip: () => unawaited(cubit().skipRest()),
                    )
                  else if (next != null)
                    _NextSet(
                      // Fresh fields for every set and every swap.
                      key: ValueKey((next, session.exerciseAt(next))),
                      state: state,
                      at: next,
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      child: Text(
                        l10n.strengthAllDone,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  const SizedBox(height: 24),
                  if (session.done.isNotEmpty)
                    (next == null ? FilledButton.new : OutlinedButton.new)(
                      onPressed: state.phase == SessionPhase.running
                          ? () => unawaited(cubit().finish())
                          : null,
                      child: Text(l10n.strengthFinish),
                    ),
                  const SizedBox(height: 16),
                  for (final each in session.done.reversed)
                    ListTile(
                      dense: true,
                      leading: const Icon(LucideIcons.check),
                      title: Text(l10n.exerciseTitle(each.set.exercise)),
                      trailing: Text(
                        l10n.setTarget(
                          StrengthSet(
                            reps: each.set.reps,
                            seconds: each.set.seconds,
                            grams: each.set.grams,
                          ),
                          Localizations.localeOf(context).toString(),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _abandon(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<StrengthSessionCubit>();
    if (await confirmDestructiveAction(
      context,
      title: l10n.strengthAbandon,
      message: l10n.strengthAbandonMessage,
      confirmLabel: l10n.strengthAbandon,
    )) {
      await cubit.abandon();
    }
  }
}

/// The rest counting down, what comes next, and Skip rest.
class const _Rest({
  required final Duration left,
  required final String next,
  required final VoidCallback onSkip,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    // Shown as the seconds left, rounded up: 0:01 until it ends.
    final seconds = (left.inMilliseconds / 1000).ceil();
    return SectionCard(
      child: Column(
        children: [
          Text(l10n.strengthResting, style: theme.textTheme.titleMedium),
          Text(
            restText(Duration(seconds: seconds)),
            style: theme.textTheme.displayLarge?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(l10n.strengthNextUp(next), textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton.tonal(
            onPressed: onSkip,
            child: Text(l10n.strengthRestSkip),
          ),
        ],
      ),
    );
  }
}

/// The set to do: its exercise, where it is in the plan, how its weight is
/// made up and what changes on the bar, and what was done.
class const _NextSet({
  required final StrengthSessionState state,
  required final SetAt at,
  super.key,
}) extends StatefulWidget {
  @override
  State<_NextSet> createState() => _NextSetState();
}

class _NextSetState() extends State<_NextSet> {
  late final _count = TextEditingController();
  late final _kg = TextEditingController();
  var _started = false;

  StrengthSession get _session => widget.state.session;
  Exercise get _exercise => _session.exerciseAt(widget.at);
  StrengthSet get _planned => _session.plannedAt(widget.at);

  /// How the planned weight is made up at the place; null without either.
  WeightUp? get _weight => switch ((_planned.grams, widget.state.place)) {
    (final grams?, final place?) when _exercise.load.weighted => weightUp(
      _exercise.load,
      grams,
      place,
    ),
    _ => null,
  };

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) {
      return;
    }
    _started = true;
    final locale = Localizations.localeOf(context).toString();
    _count.text =
        (_exercise.timed ? _planned.seconds : _planned.reps)?.toString() ?? '';
    final grams = _weight?.grams ?? _planned.grams;
    _kg.text = grams == null ? '' : kilograms(grams, locale);
  }

  @override
  void dispose() {
    _count.dispose();
    _kg.dispose();
    super.dispose();
  }

  /// The plates to change since this exercise's set before: by the plate
  /// maths' series over its sets where the set before was done as
  /// planned, else from what was done then.
  PlateChange? _change() {
    final place = widget.state.place;
    if (place == null || _planned.grams == null) {
      return null;
    }
    final planned =
        _session.plan.blocks[widget.at.block].exercises[widget.at.exercise];
    final targets = [for (final set in planned.sets) set.grams ?? 0];
    final series = plateSeries(_exercise.load, targets, place);
    if (series == null) {
      return null;
    }
    final before = _session.doneBefore(widget.at);
    final previous = widget.at.set == 0 ? null : series[widget.at.set - 1].load;
    final now = series[widget.at.set].load;
    if (now == null) {
      return null;
    }
    if (before == null || previous == null || before.grams == previous.grams) {
      return series[widget.at.set].change;
    }
    // Done otherwise than planned: from the load it was done with.
    final done = weightUp(_exercise.load, before.grams ?? 0, place);
    return movesBetween(switch (done) {
      PlatedWeight(:final load) => load.side,
      _ => const [],
    }, now.side);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    StrengthSessionCubit cubit() => context.read<StrengthSessionCubit>();
    final block = _session.plan.blocks[widget.at.block];
    final planned = block.exercises[widget.at.exercise];
    final place = widget.state.place;
    final missing = place == null
        ? const <ExerciseNeed>[]
        : _exercise.missingAt(place);
    final weight = _weight;
    final change = _change();
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            block.exercises.length > 1
                ? '${l10n.strengthBlockKind(block.kind.name)} · '
                      '${l10n.strengthRoundOf(widget.at.set + 1, block.rounds)}'
                : l10n.strengthSetOf(widget.at.set + 1, planned.sets.length),
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.exerciseTitle(_exercise),
            style: theme.textTheme.headlineSmall,
          ),
          if (missing.isNotEmpty)
            Text(
              l10n.strengthMissing(l10n.needsList(missing)),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          const SizedBox(height: 4),
          Text(
            l10n.setTarget(_planned, locale),
            style: theme.textTheme.titleMedium,
          ),
          if (weight != null) ...[
            if (l10n.weightUpText(weight, locale) case final text?)
              Text(text, style: muted),
            if (weight is PlatedWeight && weight.load.short > 0 ||
                weight is FixedWeight && weight.short > 0)
              Text(
                l10n.strengthWeightShort(
                  kilograms(
                    switch (weight) {
                      PlatedWeight(:final load) => load.short,
                      FixedWeight(:final short) => short,
                      TypedWeight() => 0,
                    },
                    locale,
                  ),
                ),
                style: muted,
              ),
          ],
          if (change != null && change.count > 0) ...[
            if (change.off.isNotEmpty)
              Text(
                l10n.plateOff(l10n.plateList(change.off, locale)),
                style: muted,
              ),
            if (change.on.isNotEmpty)
              Text(
                l10n.plateOn(l10n.plateList(change.on, locale)),
                style: muted,
              ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _count,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: _exercise.timed
                        ? l10n.strengthSeconds
                        : l10n.strengthReps,
                  ),
                ),
              ),
              if (_exercise.load.weighted ||
                  _exercise.load == ExerciseLoad.body) ...[
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _kg,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
                    ],
                    decoration: InputDecoration(labelText: l10n.strengthKg),
                  ),
                ),
              ],
            ],
          ),
          if (vestAt(place) case final vest?
              when _exercise.load == ExerciseLoad.body) ...[
            const SizedBox(height: 8),
            VestChip(
              vest: vest,
              onWear: (grams) => _kg.text = kilograms(
                grams,
                Localizations.localeOf(context).toString(),
              ),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () {
              final count = int.tryParse(_count.text);
              final value = count != null && count > 0 ? count : null;
              unawaited(
                cubit().done(
                  reps: _exercise.timed ? null : value,
                  seconds: _exercise.timed ? value : null,
                  grams: gramsOf(_kg.text),
                ),
              );
            },
            child: Text(l10n.strengthSetDone),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextButton.icon(
                  onPressed: () => unawaited(cubit().skip()),
                  icon: const Icon(LucideIcons.skipForward),
                  label: Text(l10n.strengthSkip),
                ),
              ),
              Expanded(
                child: TextButton.icon(
                  onPressed: () => unawaited(_swap(context, place)),
                  icon: const Icon(LucideIcons.repeat),
                  label: Text(l10n.strengthSwap),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Offers the catalogue's exercises moving as this one does that the
  /// place allows (all of them without a place).
  Future<void> _swap(BuildContext context, PlaceContent? place) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<StrengthSessionCubit>();
    final swaps = swapsFor(
      _exercise,
      (exercise) => place == null || exercise.missingAt(place).isEmpty,
    );
    final chosen = await showAdaptiveSheet<Exercise>(
      context,
      builder: (context) => SheetScaffold(
        title: l10n.strengthSwapTitle,
        body: swaps.isEmpty
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: Text(l10n.strengthNoSwaps, textAlign: TextAlign.center),
              )
            : Column(
                children: [
                  for (final exercise in swaps)
                    ListTile(
                      title: Text(l10n.exerciseTitle(exercise)),
                      onTap: () => Navigator.of(context).pop(exercise),
                    ),
                ],
              ),
      ),
    );
    if (chosen != null) {
      await cubit.swap(chosen);
    }
  }
}
