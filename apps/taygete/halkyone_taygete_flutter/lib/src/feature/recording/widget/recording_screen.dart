import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_dependencies.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_paths.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/model/map_source.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/widget/map_tiles.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/widget/plan_texts.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/bloc/recording_bloc.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorded_workout.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/model/live_recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/model/recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/widget/recording_texts.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/widget/route_speech.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/widget/workout_texts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the recording screen over the tabs (D60), unless it shows
/// already.
Future<void> openRecordingScreen(BuildContext context) async {
  final router = GoRouter.of(context);
  if (router.routerDelegate.currentConfiguration.uri.path ==
      TaygetePaths.recording) {
    return;
  }
  await router.push<void>(TaygetePaths.recording);
}

/// A recording under way, or stopped (ADR 0030, D21): the moving time, the
/// distance and the pace now, GPS's state, the plan's step and Lap where it
/// runs one (D42), the route's next turn or the way back to it where it
/// follows one (D45), Pause or Resume and Stop held down, and swiped to, a
/// map of the track so far (D45); once stopped, Save or Discard. Saved, the
/// workout's page takes its place; discarded, it closes. Back leaves the
/// recording running.
class const RecordingScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      BlocConsumer<RecordingBloc, RecordingState>(
        listenWhen: (before, now) => now.phase == RecordingPhase.idle,
        // Saved, the workout opens in Home in its place, as Strava shows the
        // activity (D60); discarded, the screen closes.
        listener: (context, state) => switch (state.saved) {
          final id? => context.go(TaygetePaths.workout(id)),
          null => Navigator.of(context).maybePop(),
        },
        builder: (context, state) => Scaffold(
          appBar: AppBar(
            title: Text(
              activityName(
                AppLocalizations.of(context),
                state.live?.activity ??
                    state.recording?.activity ??
                    state.lastActivity,
              ),
            ),
          ),
          body: SafeArea(
            child: switch (state.phase) {
              RecordingPhase.stopped || RecordingPhase.cutOff => _Readable(
                child: _Stopped(state: state),
              ),
              _ => _Recording(live: state.live),
            },
          ),
        ),
      );
}

/// [child] no wider than reads well, in the middle.
class const _Readable({required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: readableContentMaxWidth),
      child: child,
    ),
  );
}

/// The recording's figures, and swiped to, its map (D45), with which of the
/// two shows marked above.
class const _Recording({required final LiveRecording? live})
    extends StatefulWidget {
  @override
  State<_Recording> createState() => _RecordingState();
}

class _RecordingState() extends State<_Recording> {
  final _pages = PageController();
  var _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final live = widget.live;
    if (live == null) {
      return const Center(child: AppLoadingIndicator());
    }
    return Column(
      children: [
        Semantics(
          label: _page == 0 ? l10n.recordingMapHint : l10n.recordingFiguresHint,
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (final page in [0, 1])
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: page == _page
                          ? theme.colorScheme.primary
                          : theme.colorScheme.outlineVariant,
                    ),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: PageView(
            controller: _pages,
            onPageChanged: (page) => setState(() => _page = page),
            children: [
              _Readable(child: _Figures(live: live)),
              _RecordingMap(live: live),
            ],
          ),
        ),
      ],
    );
  }
}

class const _Figures({required final LiveRecording live})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final theme = Theme.of(context);
    final gps = switch (live) {
      LiveRecording(waitingForGps: true, :final accuracyMetres?) =>
        l10n.recordingWaitingForGpsAccuracy(accuracyMetres),
      LiveRecording(waitingForGps: true) => l10n.recordingWaitingForGps,
      LiveRecording(:final accuracyMetres?) => l10n.recordingGpsAccuracy(
        accuracyMetres,
      ),
      _ => null,
    };
    final paused = switch (live) {
      LiveRecording(autoPaused: true) => l10n.recordingPausedAuto,
      LiveRecording(paused: true) => l10n.recordingPausedByHand,
      _ => null,
    };
    final pace = showsPace(live.activity);
    // The rower's state, and the strap lost, say so where GPS's state shows
    // (D27, D28).
    final rows = live.activity == Activity.indoorRowing;
    final (status, warning) = switch (live) {
      LiveRecording(rower: LinkState.lost) => (
        l10n.recordingRowerLost,
        true,
      ),
      LiveRecording(rower: LinkState.connecting) => (
        l10n.recordingRowerConnecting,
        false,
      ),
      // The Loop sending in its place, the heart rate goes on (D41).
      LiveRecording(strap: LinkState.lost, :final loop)
          when loop != LinkState.connected =>
        (l10n.recordingStrapLost, true),
      LiveRecording(gpsSilent: true) => (l10n.recordingGpsSilent, true),
      _ => (gps, false),
    };
    // Scrolled where a plan's and a route's panels leave too little room.
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: IntrinsicHeight(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  if (status != null)
                    Text(
                      status,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: warning
                            ? theme.colorScheme.tertiary
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  if (live.route case final route?) ...[
                    const SizedBox(height: 16),
                    _RoutePanel(route: route),
                  ],
                  if (live.plan case final plan?) ...[
                    const SizedBox(height: 16),
                    _PlanPanel(plan: plan),
                  ],
                  const Spacer(),
                  _Figure(
                    value: clockTime(live.movingTime),
                    label: l10n.recordingMovingTime,
                    large: true,
                  ),
                  if (paused != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      paused,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.tertiary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 32),
                  if (rows) ...[
                    Row(
                      children: [
                        Expanded(
                          child: _Figure(
                            value: '${live.distanceMetres ?? 0}',
                            label: l10n.recordingMetres,
                          ),
                        ),
                        Expanded(
                          child: _Figure(
                            value: switch (live.split) {
                              final split? => clockTime(split),
                              null => '–',
                            },
                            label: l10n.recordingSplit,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: _Figure(
                            value: switch (live.strokeRate) {
                              final rate? => strokeRateText(locale, rate),
                              null => '–',
                            },
                            label: l10n.recordingStrokeRate,
                          ),
                        ),
                        Expanded(
                          child: _Figure(
                            value: live.watts?.toString() ?? '–',
                            label: l10n.recordingWatts,
                          ),
                        ),
                      ],
                    ),
                  ] else if (live.distanceMetres case final metres?)
                    Row(
                      children: [
                        Expanded(
                          child: _Figure(
                            value: kilometres(locale, metres),
                            label: l10n.recordingDistance,
                          ),
                        ),
                        Expanded(
                          child: _Figure(
                            value: switch ((pace, live.pace, live.kmh)) {
                              (true, final pace?, _) => l10n.recordingPaceValue(
                                clockTime(pace),
                              ),
                              (false, _, final kmh?) =>
                                l10n.recordingSpeedValue(
                                  speed(locale, kmh),
                                ),
                              _ => '–',
                            },
                            label: pace
                                ? l10n.recordingPace
                                : l10n.recordingSpeed,
                          ),
                        ),
                      ],
                    ),
                  if (live.bikeSensors) ...[
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: _Figure(
                            value: live.cadence?.toString() ?? '–',
                            label: l10n.recordingCadence,
                          ),
                        ),
                        Expanded(
                          child: _Figure(
                            value: live.watts?.toString() ?? '–',
                            label: l10n.recordingWatts,
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (live.strap != null || live.loop != null) ...[
                    const SizedBox(height: 24),
                    _Figure(
                      value: live.bpm?.toString() ?? '–',
                      label: l10n.recordingHeartRate,
                    ),
                  ],
                  const Spacer(),
                  if (live.plan case LivePlan(done: false)) ...[
                    OutlinedButton.icon(
                      onPressed: () => context.read<RecordingBloc>().add(
                        const RecordingEventLapRequested(),
                      ),
                      icon: const Icon(LucideIcons.flag),
                      label: Text(l10n.recordingLap),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Row(
                    // Level with Stop, whose hint shows above it.
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: live.paused
                            ? FilledButton.icon(
                                onPressed: () =>
                                    context.read<RecordingBloc>().add(
                                      const RecordingEventResumeRequested(),
                                    ),
                                icon: const Icon(LucideIcons.play),
                                label: Text(l10n.recordingResume),
                              )
                            : FilledButton.tonalIcon(
                                onPressed: () =>
                                    context.read<RecordingBloc>().add(
                                      const RecordingEventPauseRequested(),
                                    ),
                                icon: const Icon(LucideIcons.pause),
                                label: Text(l10n.recordingPause),
                              ),
                      ),
                      const SizedBox(width: 16),
                      const Expanded(child: _StopButton()),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Following the route (D45): the way back while off it, its end once
/// reached, else the next turn and how far it is.
class const _RoutePanel({required final LiveRoute route})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final theme = Theme.of(context);
    final (icon, title, detail, warning) = switch (route) {
      LiveRoute(:final offMetres?, :final offBearing) => (
        LucideIcons.triangleAlert,
        l10n.recordingOffRoute(
          _near(l10n, locale, offMetres),
          directionName(l10n, offBearing ?? 0),
        ),
        null,
        true,
      ),
      LiveRoute(arrived: true) => (
        LucideIcons.flag,
        l10n.recordingRouteEnd,
        null,
        false,
      ),
      LiveRoute(:final next?, :final metresToNext) => (
        _turnIcon(next.kind),
        turnText(l10n, next) ?? '',
        switch (metresToNext) {
          final metres? => l10n.recordingNextTurn(
            _near(l10n, locale, metres),
          ),
          null => null,
        },
        false,
      ),
      _ => (
        LucideIcons.route,
        l10n.recordingFollowRoute(route.route.name),
        null,
        false,
      ),
    };
    final color = warning
        ? theme.colorScheme.tertiary
        : theme.colorScheme.onSurface;
    return Card.outlined(
      child: ListTile(
        leading: Icon(icon, color: color, size: 32),
        title: Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(color: color),
        ),
        subtitle: detail == null
            ? null
            : Text(
                detail,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
      ),
    );
  }
}

/// [metres] as metres below a kilometre, else as kilometres.
String _near(AppLocalizations l10n, String locale, int metres) => metres < 1000
    ? l10n.stepMetres(metres)
    : distanceText(l10n, locale, metres);

IconData _turnIcon(TurnKind kind) => switch (kind) {
  TurnKind.left || TurnKind.sharpLeft => LucideIcons.cornerUpLeft,
  TurnKind.right || TurnKind.sharpRight => LucideIcons.cornerUpRight,
  TurnKind.slightLeft ||
  TurnKind.keepLeft ||
  TurnKind.exitLeft => LucideIcons.arrowUpLeft,
  TurnKind.slightRight ||
  TurnKind.keepRight ||
  TurnKind.exitRight => LucideIcons.arrowUpRight,
  TurnKind.uTurnLeft ||
  TurnKind.uTurnRight ||
  TurnKind.uTurn => LucideIcons.undo2,
  TurnKind.roundabout || TurnKind.roundaboutLeft => LucideIcons.rotateCw,
  TurnKind.straight ||
  TurnKind.offRoute ||
  TurnKind.beeline => LucideIcons.arrowUp,
};

/// The map of the recording (D45): the route where it follows one, the
/// track so far and where the person is, the map following them, north or
/// the heading up as tapped; zoomed with two fingers, as a swipe goes back
/// to the figures.
class const _RecordingMap({required final LiveRecording live})
    extends StatefulWidget {
  @override
  State<_RecordingMap> createState() => _RecordingMapState();
}

class _RecordingMapState() extends State<_RecordingMap> {
  final _map = MapController();
  Future<MapSource?>? _source;
  var _ready = false;
  var _headingUp = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _source ??= PersonScope.of<TaygetePerson>(context).maps.source();
  }

  @override
  void didUpdateWidget(_RecordingMap old) {
    super.didUpdateWidget(old);
    if (old.live.track.lastOrNull != widget.live.track.lastOrNull ||
        old.live.heading != widget.live.heading) {
      _follow();
    }
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  /// Where the map centres: where the person is, else the route's start.
  LatLng? get _here =>
      widget.live.track.lastOrNull ??
      widget.live.route?.route.planned?.points.firstOrNull;

  void _follow() {
    final here = _here;
    if (!_ready || here == null) {
      return;
    }
    _map.moveAndRotate(
      here,
      _map.camera.zoom,
      _headingUp ? -(widget.live.heading ?? 0) : 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final taygete = PersonScope.of<TaygetePerson>(context);
    final live = widget.live;
    final here = live.track.lastOrNull;
    return FutureBuilder(
      future: _source,
      builder: (context, snapshot) => Stack(
        children: [
          FlutterMap(
            mapController: _map,
            options: MapOptions(
              maxZoom: mapMaxZoom,
              initialCenter: _here ?? const LatLng(50, 10),
              initialZoom: _here == null ? 4 : 16,
              interactionOptions: const InteractionOptions(
                flags:
                    InteractiveFlag.pinchZoom | InteractiveFlag.doubleTapZoom,
              ),
              onMapReady: () {
                _ready = true;
                _follow();
              },
            ),
            children: [
              if (snapshot.data case final source?) taygete.mapTiles(source),
              PolylineLayer(
                polylines: [
                  if (live.route?.route.planned case final planned?)
                    Polyline(
                      points: planned.points,
                      // The map's colours are the source's, not the app's.
                      color: PaletteColor.cobalt.background.withValues(
                        alpha: 0.6,
                      ),
                      strokeWidth: 6,
                    ),
                  if (live.track.length > 1)
                    Polyline(
                      points: live.track,
                      color: PaletteColor.copper.background,
                      strokeWidth: 4,
                    ),
                ],
              ),
              if (here != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: here,
                      width: 24,
                      height: 24,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: PaletteColor.copper.background,
                          border: Border.all(color: Colors.white, width: 3),
                        ),
                      ),
                    ),
                  ],
                ),
              if (snapshot.data case final source?)
                mapAttribution(context, source),
            ],
          ),
          if (live.route case final route?)
            Positioned(
              left: 8,
              right: 8,
              top: 8,
              child: _RoutePanel(route: route),
            ),
          Positioned(
            right: 8,
            bottom: 40,
            child: FilledButton.tonalIcon(
              onPressed: () {
                setState(() => _headingUp = !_headingUp);
                _follow();
              },
              icon: Icon(
                _headingUp ? LucideIcons.navigation2 : LucideIcons.compass,
              ),
              label: Text(
                _headingUp ? l10n.recordingHeadingUp : l10n.recordingNorthUp,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The plan's step: its kind and round, what is left of it, its target,
/// and the step after it; once done, that it is.
class const _PlanPanel({required final LivePlan plan}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    String name(RunStep run) => [
      stepKindName(l10n, run.step.kind),
      if (run.rounds > 1) l10n.planSayRound(run.round, run.rounds),
    ].join(' · ');
    final run = plan.step;
    return Card.outlined(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: run == null
            ? Text(
                l10n.recordingPlanDone,
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              )
            : Column(
                children: [
                  Text(
                    '${plan.name} · '
                    '${l10n.recordingStepOf(plan.index + 1, plan.count)}',
                    style: muted,
                  ),
                  const SizedBox(height: 4),
                  Text(name(run), style: theme.textTheme.titleLarge),
                  Text(
                    switch (plan) {
                      LivePlan(:final timeLeft?) => clockTime(timeLeft),
                      LivePlan(:final metresLeft?) => l10n.stepMetres(
                        metresLeft,
                      ),
                      _ => l10n.recordingStepTapLap,
                    },
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (run.step.target case final target?)
                    Text(
                      targetText(l10n, target),
                      style: theme.textTheme.titleMedium,
                    ),
                  if (plan.next case final next?) ...[
                    const SizedBox(height: 8),
                    Text(
                      l10n.recordingNextStep(
                        '${name(next)}, '
                        '${stepLength(l10n, locale, next.step.end)}',
                      ),
                      style: muted,
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

/// Stop, held down so that no pocket ends a run (D21); a tap says so above
/// it for a few seconds, where nothing covers the button.
class const _StopButton() extends StatefulWidget {
  @override
  State<_StopButton> createState() => _StopButtonState();
}

class _StopButtonState() extends State<_StopButton> {
  Timer? _hint;

  @override
  void dispose() {
    _hint?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedOpacity(
          opacity: _hint == null ? 0 : 1,
          duration: const Duration(milliseconds: 150),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              l10n.recordingHoldToStop,
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ),
        ),
        GestureDetector(
          onLongPress: () => context.read<RecordingBloc>().add(
            const RecordingEventStopRequested(),
          ),
          child: OutlinedButton.icon(
            onPressed: () {
              _hint?.cancel();
              setState(() {
                _hint = Timer(
                  const Duration(seconds: 3),
                  () => setState(() => _hint = null),
                );
              });
            },
            icon: const Icon(LucideIcons.square),
            label: Text(l10n.recordingStop),
          ),
        ),
      ],
    );
  }
}

/// A recording stopped, or found cut off: its totals, Save, and Discard,
/// which asks first.
class const _Stopped({required final RecordingState state})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final theme = Theme.of(context);
    final recording = state.recording!;
    final (content, _) = recordedWorkout(recording);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.recordingStoppedTitle,
            style: theme.textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const Spacer(),
          _Figure(
            value: clockTime(content.movingTime ?? Duration.zero),
            label: l10n.recordingMovingTime,
            large: true,
          ),
          if (content.distanceMetres case final metres?) ...[
            const SizedBox(height: 32),
            _Figure(
              value: kilometres(locale, metres),
              label: l10n.recordingDistance,
            ),
          ],
          const Spacer(),
          if (state.saveFailed) ...[
            Text(
              l10n.recordingSaveFailed,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
            const SizedBox(height: 16),
          ],
          FilledButton(
            onPressed: () => context.read<RecordingBloc>().add(
              const RecordingEventSaveRequested(),
            ),
            child: Text(l10n.recordingSave),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () async {
              final bloc = context.read<RecordingBloc>();
              if (await confirmDestructiveAction(
                context,
                title: l10n.recordingDiscardTitle,
                message: l10n.recordingDiscardMessage,
                confirmLabel: l10n.recordingDiscard,
              )) {
                bloc.add(const RecordingEventDiscardRequested());
              }
            },
            child: Text(l10n.recordingDiscard),
          ),
        ],
      ),
    );
  }
}

/// A figure with its label beneath.
class const _Figure({
  required final String value,
  required final String label,
  final bool large = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          value,
          style:
              (large
                      ? theme.textTheme.displayLarge
                      : theme.textTheme.headlineMedium)
                  ?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
        ),
        Text(
          label,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
