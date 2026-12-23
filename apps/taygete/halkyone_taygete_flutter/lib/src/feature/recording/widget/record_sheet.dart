import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_dependencies.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/music_downloads.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/recorder_music.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/bloc/plans_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/widget/plan_texts.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/bloc/recording_bloc.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/device_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/live_recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorder_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/widget/announce_speech.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/widget/device_sheet.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/widget/recording_texts.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/bloc/routes_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/widget/route_texts.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The activities a recording may be of: rowing indoors with the rower
/// (D28), a ride indoors with whatever sensors there are (D66).
const recordedActivities = [
  Activity.running,
  Activity.walking,
  Activity.hiking,
  Activity.cycling,
  Activity.indoorCycling,
  Activity.indoorRowing,
];

/// What a device without kept music keeps.
final _noMusic = ValueNotifier(const KeptMusic());

/// Whether auto-pause is on by default for [activity] (ADR 0030, D16, D28).
bool autoPausesByDefault(Activity activity) =>
    activity == Activity.running ||
    activity == Activity.cycling ||
    activity == Activity.indoorRowing;

/// The sheet a recording of [activity] starts from (D21), its card's Start
/// on the Record tab having chosen it (D60): auto-pause's switch, the heart-rate strap, chosen there
/// and switched off for one workout (D27), the Loop named where it gives the
/// heart rate (D41), for a row the rower, without which it doesn't start
/// (D28), the interval plan to run, none by default (D42), and the route
/// to follow, none by default, for an activity with GPS (D45), each of
/// those for [activity] or for any, and on foot
/// what it plays, as last chosen (D48), and whether it announces each
/// distance, as last switched for the activity (D49); true once
/// Start was pressed, the start asked of [bloc].
Future<bool> showRecordSheet(
  BuildContext context,
  RecordingBloc bloc,
  Activity activity,
) async =>
    await showAdaptiveSheet<bool>(
      context,
      builder: (context) => _RecordSheet(bloc: bloc, activity: activity),
    ) ??
    false;

class const _RecordSheet({
  required final RecordingBloc bloc,
  required final Activity activity,
}) extends StatefulWidget {
  @override
  State<_RecordSheet> createState() => _RecordSheetState();
}

class _RecordSheetState() extends State<_RecordSheet> {
  late final _activity = widget.activity;
  late var _autoPause = autoPausesByDefault(_activity);

  /// Whether this workout records with the strap, where there is one.
  var _useStrap = true;

  /// The plan it runs; none by default.
  PlanContent? _plan;

  /// The route it follows; none by default.
  RouteContent? _route;

  /// What it plays on foot (D48): as last chosen, Off at first.
  late var _music = switch (PersonScope.of<TaygetePerson>(
    context,
  ).music?.settings.value.inRecording) {
    final name? => MusicChoice.values.asNameMap()[name] ?? MusicChoice.off,
    null => MusicChoice.off,
  };

  /// The activities announced (D49), as the person last switched each.
  late var _announced = PersonScope.of<TaygetePerson>(
    context,
  ).recording!.announces.read();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SheetScaffold(
      title: activityName(l10n, _activity),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Indoors nothing tells a ride from a rest (D66).
          if (_activity != Activity.indoorCycling)
            SwitchListTile(
              value: _autoPause,
              onChanged: (value) => setState(() => _autoPause = value),
              title: Text(l10n.recordAutoPause),
              subtitle: Text(
                _activity == Activity.indoorRowing
                    ? l10n.recordAutoPauseRowingHint
                    : l10n.recordAutoPauseHint,
              ),
            ),
          if (announceEvery(_activity) != null)
            SwitchListTile(
              value: _announced.contains(_activity),
              onChanged: (value) {
                setState(
                  () => _announced = {
                    ..._announced.where((activity) => activity != _activity),
                    if (value) _activity,
                  },
                );
                PersonScope.of<TaygetePerson>(
                  context,
                ).recording!.announces.save(_announced);
              },
              title: Text(l10n.recordAnnounce),
              subtitle: Text(
                _activity == Activity.cycling
                    ? l10n.recordAnnounceBike
                    : l10n.recordAnnounceFoot,
              ),
            ),
          if (_activity == Activity.indoorRowing)
            BlocBuilder<RecordingBloc, RecordingState>(
              bloc: widget.bloc,
              buildWhen: (before, now) => before.rower != now.rower,
              builder: (context, state) => ListTile(
                leading: const Icon(LucideIcons.waves),
                title: Text(l10n.recordRower),
                subtitle: Text(
                  switch (state.rower) {
                    null => l10n.recordNoRower,
                    final rower => rower.name ?? l10n.rowerUnnamed,
                  },
                ),
                trailing: const Icon(LucideIcons.chevronRight),
                onTap: () => _chooseDevice(context, DeviceKind.rower),
              ),
            ),
          if (_activity.rides)
            for (final (kind, title, none, icon) in [
              (
                DeviceKind.speedSensor,
                l10n.recordSpeedSensor,
                l10n.recordNoSpeedSensor,
                LucideIcons.gauge,
              ),
              (
                DeviceKind.powerMeter,
                l10n.recordPowerMeter,
                l10n.recordNoPowerMeter,
                LucideIcons.zap,
              ),
            ])
              BlocBuilder<RecordingBloc, RecordingState>(
                bloc: widget.bloc,
                buildWhen: (before, now) =>
                    before.devices[kind] != now.devices[kind],
                builder: (context, state) => ListTile(
                  leading: Icon(icon),
                  title: Text(title),
                  subtitle: Text(switch (state.devices[kind]) {
                    null => none,
                    final device =>
                      device.name ??
                          (kind == DeviceKind.speedSensor
                              ? l10n.speedSensorUnnamed
                              : l10n.powerMeterUnnamed),
                  }),
                  trailing: const Icon(LucideIcons.chevronRight),
                  onTap: () => _chooseDevice(context, kind),
                ),
              ),
          if (_activity.rides)
            BlocBuilder<RecordingBloc, RecordingState>(
              bloc: widget.bloc,
              buildWhen: (before, now) => before.speedSensor != now.speedSensor,
              builder: (context, state) => switch (state.speedSensor) {
                null => const SizedBox.shrink(),
                final sensor => ListTile(
                  leading: const Icon(LucideIcons.circleDot),
                  title: Text(l10n.recordWheel),
                  subtitle: Text(switch (sensor) {
                    KnownDevice(:final wheelMm?, wheelTyped: true) =>
                      l10n.recordWheelTyped(wheelMm),
                    KnownDevice(:final wheelMm?) => l10n.recordWheelMeasured(
                      wheelMm,
                    ),
                    _ => l10n.recordWheelDefault(defaultWheelMm),
                  }),
                  trailing: const Icon(LucideIcons.pencil),
                  onTap: () => _typeWheel(context, sensor),
                ),
              },
            ),
          BlocBuilder<RecordingBloc, RecordingState>(
            bloc: widget.bloc,
            buildWhen: (before, now) => before.strap != now.strap,
            builder: (context, state) {
              final strap = state.strap;
              final loop =
                  PersonScope.of<TaygetePerson>(context).loop?.status.loop !=
                  null;
              final strapName = strap?.name ?? l10n.strapUnnamed;
              return ListTile(
                leading: const Icon(LucideIcons.heartPulse),
                title: Text(l10n.recordHeartRate),
                subtitle: Text(switch ((strap, loop)) {
                  (null, false) => l10n.recordNoStrap,
                  (null, true) => l10n.recordHeartLoop,
                  (_, true) when !_useStrap => l10n.recordHeartLoop,
                  (_, true) => l10n.recordHeartStrapThenLoop(strapName),
                  (_, false) => strapName,
                }),
                trailing: strap == null
                    ? const Icon(LucideIcons.chevronRight)
                    : Switch(
                        value: _useStrap,
                        onChanged: (value) => setState(() => _useStrap = value),
                      ),
                onTap: () => _chooseDevice(context, DeviceKind.strap),
              );
            },
          ),
          ListTile(
            leading: const Icon(LucideIcons.listOrdered),
            title: Text(l10n.recordPlan),
            subtitle: Text(_plan?.name ?? l10n.recordNoPlan),
            trailing: const Icon(LucideIcons.chevronRight),
            onTap: () async {
              final chosen = await _choosePlan(context, _activity, _plan);
              if (chosen != null) {
                setState(() => _plan = chosen.plan);
              }
            },
          ),
          if (usesGps(_activity))
            ListTile(
              leading: const Icon(LucideIcons.route),
              title: Text(l10n.recordRoute),
              subtitle: Text(_route?.name ?? l10n.recordNoRoute),
              trailing: const Icon(LucideIcons.chevronRight),
              onTap: () async {
                final chosen = await _chooseRoute(context, _activity, _route);
                if (chosen != null) {
                  setState(() => _route = chosen.route);
                }
              },
            ),
          if (playsMusic(_activity)) _musicChoice(context, l10n),
        ],
      ),
      footer: BlocBuilder<RecordingBloc, RecordingState>(
        bloc: widget.bloc,
        buildWhen: (before, now) => before.rower != now.rower,
        builder: (context, state) => FilledButton(
          // A row needs its rower.
          onPressed: _activity == Activity.indoorRowing && state.rower == null
              ? null
              : () {
                  widget.bloc.add(
                    RecordingEventStartRequested(
                      _activity,
                      autoPause: _autoPause,
                      useStrap: _useStrap,
                      plan: _plan,
                      route: usesGps(_activity) ? _route : null,
                      music: playsMusic(_activity) ? _music : MusicChoice.off,
                      announce:
                          announceEvery(_activity) != null &&
                          _announced.contains(_activity),
                    ),
                  );
                  PersonScope.of<TaygetePerson>(
                    context,
                  ).music?.playInRecording(_music.name);
                  Navigator.of(context).pop(true);
                },
          child: Text(l10n.recordStart),
        ),
      ),
    );
  }

  /// Music, the metronome or nothing; Music only once a kept track has a
  /// tempo.
  Widget _musicChoice(BuildContext context, AppLocalizations l10n) {
    final kept = PersonScope.of<TaygetePerson>(context).keptMusic;
    return ValueListenableBuilder(
      valueListenable: kept?.kept ?? _noMusic,
      builder: (context, music, _) {
        final hasMusic = music.withTempo > 0;
        final chosen = _music == MusicChoice.music && !hasMusic
            ? MusicChoice.off
            : _music;
        // The choice on a row of its own, as wide as the list, each label on
        // one line, smaller where it still doesn't fit: beside the icon, a
        // phone wrapped "Metronome" in two (D65).
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              leading: const Icon(LucideIcons.music),
              title: Text(l10n.recordMusic),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: SegmentedButton<MusicChoice>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: MusicChoice.music,
                    label: _OneLine(l10n.recordMusicOn),
                    enabled: hasMusic,
                  ),
                  ButtonSegment(
                    value: MusicChoice.metronome,
                    label: _OneLine(l10n.recordMetronome),
                  ),
                  ButtonSegment(
                    value: MusicChoice.off,
                    label: _OneLine(l10n.recordMusicOff),
                  ),
                ],
                selected: {chosen},
                onSelectionChanged: (choice) =>
                    setState(() => _music = choice.single),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Asks for the wheel's circumference (D49); empty has GPS measure it.
  Future<void> _typeWheel(BuildContext context, KnownDevice sensor) async {
    final l10n = AppLocalizations.of(context);
    final controller = TextEditingController(
      text: sensor.wheelTyped ? '${sensor.wheelMm}' : '',
    );
    final typed = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.recordWheel),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(helperText: l10n.recordWheelHint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: Text(l10n.recordWheelSave),
          ),
        ],
      ),
    );
    controller.dispose();
    if (typed == null) {
      return;
    }
    final mm = int.tryParse(typed.trim());
    widget.bloc.add(
      RecordingEventWheelSet(
        mm != null && mm >= 1000 && mm <= 3000 ? mm : null,
      ),
    );
  }

  Future<void> _chooseDevice(BuildContext context, DeviceKind kind) =>
      showDeviceSheet(
        context,
        widget.bloc,
        PersonScope.of<TaygetePerson>(context).recording!.platform,
        kind,
      );
}

/// The plans for [activity] or for any to choose from, with None; null
/// where the sheet was left without a choice.
Future<({PlanContent? plan})?> _choosePlan(
  BuildContext context,
  Activity activity,
  PlanContent? current,
) {
  final l10n = AppLocalizations.of(context);
  final locale = Localizations.localeOf(context).toString();
  return showAdaptiveSheet<({PlanContent? plan})>(
    context,
    builder: (context) => SheetScaffold(
      title: l10n.recordPlan,
      // Read as it opens, where the plans tab wasn't yet.
      body: BlocBuilder<PlansCubit, PlansState>(
        builder: (context, state) => RadioGroup<PlanContent?>(
          groupValue: current,
          onChanged: (plan) => Navigator.of(context).pop((plan: plan)),
          child: Column(
            children: [
              RadioListTile<PlanContent?>(
                value: null,
                title: Text(l10n.recordNoPlan),
              ),
              for (final stored in state.visible)
                if (stored.content case final plan?
                    when plan.activity == null || plan.activity == activity)
                  RadioListTile<PlanContent?>(
                    value: plan,
                    title: Text(plan.name),
                    subtitle: Text(planSummary(l10n, locale, plan)),
                  ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The routes with a way planned, for [activity] or for any, to choose
/// from, with None; null where the sheet was left without a choice.
Future<({RouteContent? route})?> _chooseRoute(
  BuildContext context,
  Activity activity,
  RouteContent? current,
) {
  final l10n = AppLocalizations.of(context);
  final locale = Localizations.localeOf(context).toString();
  return showAdaptiveSheet<({RouteContent? route})>(
    context,
    builder: (context) => SheetScaffold(
      title: l10n.recordRoute,
      body: BlocBuilder<RoutesCubit, RoutesState>(
        builder: (context, state) => RadioGroup<RouteContent?>(
          groupValue: current,
          onChanged: (route) => Navigator.of(context).pop((route: route)),
          child: Column(
            children: [
              RadioListTile<RouteContent?>(
                value: null,
                title: Text(l10n.recordNoRoute),
              ),
              for (final stored in state.visible)
                if (stored.content case final route?
                    when route.planned != null &&
                        (route.activity == null || route.activity == activity))
                  RadioListTile<RouteContent?>(
                    value: route,
                    title: Text(route.name),
                    subtitle: Text(routeSummary(l10n, locale, route)),
                  ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// [bloc] where its start ended: recording, refused location, nearby
/// devices or the activity's permission, or without a rower.
Future<RecordingState> startedOrRefused(RecordingBloc bloc) =>
    bloc.stream.firstWhere(
      (state) =>
          state.phase == RecordingPhase.recording ||
          state.locationRefused ||
          state.bluetoothRefused ||
          state.activityRefused ||
          state.rowerMissing,
    );

/// A segment's label on one line, scaled down where it doesn't fit.
class const _OneLine(final String text) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(text, maxLines: 1, softWrap: false),
  );
}
