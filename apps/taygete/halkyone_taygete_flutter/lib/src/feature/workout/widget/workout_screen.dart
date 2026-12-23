import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_dependencies.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_paths.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/data/track_camera.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/model/map_source.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/widget/map_tiles.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/widget/plan_texts.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/live_recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/widget/recording_texts.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/widget/workout_strength_view.dart';
import 'package:halkyone_taygete_flutter/src/feature/weather/widget/workout_weather_view.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/bloc/workout_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/bloc/workouts_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_analysis.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_export.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/widget/workout_chart.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/widget/workout_texts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Split;
import 'package:url_launcher/url_launcher.dart';

/// Opens the page of the workout [id], in Home (D60).
Future<void> openWorkoutScreen(BuildContext context, String id) =>
    context.push(TaygetePaths.workout(id));

/// The page of the workout [id], as the router builds it.
Widget workoutPage(BuildContext context, String id) {
  final taygete = PersonScope.of<TaygetePerson>(context);
  return BlocProvider(
    create: (context) =>
        WorkoutCubit(taygete.workouts, taygete.maps, taygete.weather, id)
          ..open(),
    child: const WorkoutScreen(),
  );
}

/// A workout's page (ADR 0030, D24, D63), over the tabs: with a track on the
/// instance's map, the map to the foot of the screen and the rest on a sheet
/// over it, as Strava's: pulled down, the map is larger; pulled up, the
/// round buttons over the map fold into an app bar; settled, the map fits the
/// track anew into what the sheet leaves of it. From expanded windows on,
/// the map and the rest side by side. Without a track, or without the map,
/// the rest alone. Below the name, when it was, its totals, its notes, its
/// splits and its charts; what the map's source sees one tap away. Edit
/// names it and writes its notes; Export hands it on as GPX, TCX or FIT
/// (D49), where the device hands files on; Delete asks first, goes back
/// home and offers to undo it there.
class const WorkoutScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<WorkoutCubit, WorkoutState>(
      builder: (context, state) {
        final content = state.content;
        final analysis = state.analysis;
        final title = content == null ? '' : workoutTitle(l10n, content);
        final actions = content == null
            ? const <_Action>[]
            : _actions(context, content, analysis);
        AppBar bar() => AppBar(
          title: Text(title),
          actions: [
            for (final action in actions)
              IconButton(
                tooltip: action.tooltip,
                icon: Icon(action.icon),
                onPressed: action.onPressed,
              ),
          ],
        );
        return switch ((state.phase, content, analysis, state.map)) {
          (
            WorkoutPhase.loaded,
            final content?,
            final analysis?,
            MapFrom(:final source),
          )
              when analysis.track.isNotEmpty =>
            context.windowSize.isAtLeastExpanded
                ? Scaffold(
                    appBar: bar(),
                    body: _SidePane(
                      content: content,
                      analysis: analysis,
                      source: source,
                    ),
                  )
                : _MapPage(
                    title: title,
                    // The bar names the activity, the sheet the workout
                    // (D65): its name once in sight.
                    barTitle: activityName(l10n, content.activity),
                    actions: actions,
                    content: content,
                    analysis: analysis,
                    source: source,
                  ),
          (WorkoutPhase.loaded, final content?, final analysis?, final map) =>
            Scaffold(
              appBar: bar(),
              body: _Plain(content: content, analysis: analysis, map: map),
            ),
          (WorkoutPhase.gone, _, _, _) => Scaffold(
            appBar: bar(),
            body: Center(child: Text(l10n.workoutNotFound)),
          ),
          _ => Scaffold(
            appBar: bar(),
            body: const Center(child: AppLoadingIndicator()),
          ),
        };
      },
    );
  }

  /// Edit, Export where the device hands files on, and Delete.
  List<_Action> _actions(
    BuildContext context,
    WorkoutContent content,
    WorkoutAnalysis? analysis,
  ) {
    final l10n = AppLocalizations.of(context);
    return [
      (
        tooltip: l10n.workoutEdit,
        icon: LucideIcons.pencil,
        onPressed: () => _edit(context, content),
      ),
      if (PersonScope.of<TaygetePerson>(context).routeFiles != null)
        (
          tooltip: l10n.workoutExport,
          icon: LucideIcons.share2,
          onPressed: () => _export(
            context,
            content,
            located: analysis?.track.isNotEmpty ?? false,
          ),
        ),
      (
        tooltip: l10n.workoutDelete,
        icon: LucideIcons.trash2,
        onPressed: () => _delete(context),
      ),
    ];
  }

  Future<void> _edit(BuildContext context, WorkoutContent content) async {
    final cubit = context.read<WorkoutCubit>();
    final edited =
        await showAdaptiveSheet<
          ({String name, String notes, Activity activity})
        >(context, builder: (context) => _EditSheet(content: content));
    if (edited != null) {
      await cubit.edit(
        name: edited.name,
        notes: edited.notes,
        activity: edited.activity,
      );
    }
  }

  Future<void> _export(
    BuildContext context,
    WorkoutContent content, {
    required bool located,
  }) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<WorkoutCubit>();
    final files = PersonScope.of<TaygetePerson>(context).routeFiles!;
    final name = workoutTitle(l10n, content);
    final format = await showAdaptiveSheet<ExportFormat>(
      context,
      builder: (context) => SheetScaffold(
        title: l10n.workoutExportTitle,
        body: Column(
          children: [
            for (final format in ExportFormat.values)
              if (format != ExportFormat.gpx || located)
                ListTile(
                  leading: const Icon(LucideIcons.fileDown),
                  title: Text(format.extension.toUpperCase()),
                  subtitle: Text(switch (format) {
                    ExportFormat.gpx => l10n.workoutExportGpxHint,
                    ExportFormat.tcx => l10n.workoutExportTcxHint,
                    ExportFormat.fit => l10n.workoutExportFitHint,
                  }),
                  onTap: () => Navigator.of(context).pop(format),
                ),
          ],
        ),
      ),
    );
    if (format == null) {
      return;
    }
    final bytes = await cubit.export(format, name: name);
    if (bytes != null) {
      await files.share(
        name: exportNameOf(content, format),
        bytes: bytes,
        mimeType: format.mimeType,
      );
    }
  }

  Future<void> _delete(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final workouts = context.read<WorkoutsCubit>();
    final id = context.read<WorkoutCubit>().id;
    final navigator = Navigator.of(context);
    if (!await confirmDestructiveAction(
      context,
      title: l10n.workoutDeleteTitle,
      message: l10n.workoutDeleteMessage,
      confirmLabel: l10n.workoutDelete,
    )) {
      return;
    }
    workouts.delete(id);
    navigator.pop();
    // The app's messenger, which shows it on home once the page is gone.
    if (context.mounted) {
      showUndoSnackBar(
        context,
        message: l10n.workoutDeleted,
        onUndo: () => workouts.undo(id),
      );
    }
  }
}

/// Asks Health Connect for the track of the imported workout on the page;
/// says so where none came.
Future<void> _bringInTrack(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final id = context.read<WorkoutCubit>().id;
  final health = PersonScope.of<TaygetePerson>(context).health!;
  if (!await health.bringInTrack(id)) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.workoutNoTrack)));
  }
}

/// A button of the page's: its tooltip, its icon and what it does.
typedef _Action = ({String tooltip, IconData icon, VoidCallback onPressed});

/// How far up the sheet starts and snaps back to, of the page's height
/// (D63): the map above it, as Strava's opens.
const _sheetStart = 0.55;

/// How far down the sheet goes: its name and when it was still showing.
const _sheetLowest = 0.15;

/// The workout's points on the map, a piece between each pause.
List<List<LatLng>> _piecesOf(WorkoutAnalysis analysis) => [
  for (final piece in analysis.track)
    [for (final fix in piece) LatLng(fix.latE7 / 1e7, fix.lonE7 / 1e7)],
];

/// The page on a phone or a tablet, with a track (D63): the map to the foot,
/// the sheet over it, the buttons over the map folding into an app bar as
/// the sheet comes up, the map fitting the track anew once it settles.
class const _MapPage({
  required final String title,
  required final String barTitle,
  required final List<_Action> actions,
  required final WorkoutContent content,
  required final WorkoutAnalysis analysis,
  required final MapSource source,
}) extends StatefulWidget {
  @override
  State<_MapPage> createState() => _MapPageState();
}

class _MapPageState()
    extends State<_MapPage>
    with SingleTickerProviderStateMixin {
  final _map = MapController();
  final _sheet = DraggableScrollableController();

  /// How far up the sheet is, of the page's height.
  final _extent = ValueNotifier(_sheetStart);

  /// The camera's way to the track fitted anew.
  late final AnimationController _move =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 450),
      )..addListener(() {
        final to = _to;
        final from = _from;
        if (to != null && from != null) {
          final at = cameraBetween(
            from,
            to,
            Curves.easeInOutCubic.transform(_move.value),
          );
          _map.move(at.center, at.zoom);
        }
      });
  CameraAt? _from;
  CameraAt? _to;

  /// Waits for the sheet to settle before the map moves.
  Timer? _settle;

  late final _pieces = _piecesOf(widget.analysis);
  late final _all = [for (final piece in _pieces) ...piece];

  @override
  void dispose() {
    _settle?.cancel();
    _move.dispose();
    _extent.dispose();
    _sheet.dispose();
    _map.dispose();
    super.dispose();
  }

  /// How high the sheet goes at most: to the app bar's foot.
  double _highest(Size view, double top) =>
      (view.height - top - trackButtonsHeight) / view.height;

  /// The track fitted into what the sheet at [extent] leaves of the map.
  EdgeInsets _padding(Size view, double top, double extent) =>
      trackFitPadding(view: view, top: top, covered: extent * view.height);

  bool _moved(DraggableScrollableNotification notification) {
    _extent.value = notification.extent;
    _settle?.cancel();
    _settle = Timer(const Duration(milliseconds: 200), _refit);
    return false;
  }

  /// Moves the camera, eased, to fit the track into the map left free.
  void _refit() {
    if (!mounted || _all.length < 2) {
      return;
    }
    final view = MediaQuery.sizeOf(context);
    final top = MediaQuery.paddingOf(context).top;
    if (_extent.value >= _highest(view, top) - 0.01) {
      // The sheet covers the map: nothing to see moving.
      return;
    }
    final camera = _map.camera;
    final fitted = CameraFit.coordinates(
      coordinates: _all,
      padding: _padding(view, top, _extent.value),
      maxZoom: 17,
    ).fit(camera);
    _from = (center: camera.center, zoom: camera.zoom);
    _to = (center: fitted.center, zoom: fitted.zoom);
    _move.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final view = MediaQuery.sizeOf(context);
    final top = MediaQuery.paddingOf(context).top;
    final highest = _highest(view, top);
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: _TrackMap(
              controller: _map,
              pieces: _pieces,
              source: widget.source,
              fit: _padding(view, top, _sheetStart),
              // The credit's button just above the sheet.
              creditClear: _extent,
            ),
          ),
          NotificationListener<DraggableScrollableNotification>(
            onNotification: _moved,
            child: DraggableScrollableSheet(
              controller: _sheet,
              initialChildSize: _sheetStart,
              minChildSize: _sheetLowest,
              maxChildSize: highest,
              snap: true,
              snapSizes: const [_sheetStart],
              builder: (context, scroll) => ValueListenableBuilder(
                valueListenable: _extent,
                // Pulled all the way up, as Strava's (D65): its top corners
                // square off and its handle goes, the bar above it opaque.
                builder: (context, extent, list) => Material(
                  color: theme.colorScheme.surface,
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(
                        28 * (1 - sheetSquared(extent, highest)),
                      ),
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: list,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: readableContentMaxWidth,
                    ),
                    child: ListView(
                      controller: scroll,
                      padding: EdgeInsets.fromLTRB(
                        16,
                        0,
                        16,
                        32 + MediaQuery.paddingOf(context).bottom,
                      ),
                      children: [
                        ValueListenableBuilder(
                          valueListenable: _extent,
                          builder: (context, extent, handle) {
                            final gone = sheetSquared(extent, highest);
                            return ClipRect(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                heightFactor: 1 - gone,
                                child: Opacity(
                                  opacity: 1 - gone,
                                  child: handle,
                                ),
                              ),
                            );
                          },
                          child: const _Handle(),
                        ),
                        // Its name on the sheet, as Strava's, the app bar
                        // naming the activity only pulled up.
                        Text(
                          widget.title,
                          style: theme.textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 8),
                        ..._details(
                          context,
                          widget.content,
                          widget.analysis,
                          shown: widget.source,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ValueListenableBuilder(
              valueListenable: _extent,
              builder: (context, extent, _) => _Header(
                shown: barShown(extent / highest),
                title: widget.barTitle,
                actions: widget.actions,
                onLower: () => _sheet.animateTo(
                  _sheetStart,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The sheet's grip, on top of it.
class const _Handle() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      width: 32,
      height: 4,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(
          alpha: 0.4,
        ),
        borderRadius: BorderRadius.circular(2),
      ),
    ),
  );
}

/// The buttons over the map, round on it, folding into an app bar as the
/// sheet comes up ([shown], 0 to 1): the bar's colour and its title come in,
/// the buttons' rounds go, and the back arrow turns into a chevron down that
/// lowers the sheet again.
class const _Header({
  required final double shown,
  required final String title,
  required final List<_Action> actions,
  required final VoidCallback onLower,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final lowers = shown > 0.5;
    Widget round(Widget button) => DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: scheme.surfaceContainerHigh.withValues(alpha: 1 - shown),
      ),
      child: button,
    );
    return ColoredBox(
      color: scheme.surface.withValues(alpha: shown),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: trackButtonsHeight,
          child: Row(
            children: [
              const SizedBox(width: 4),
              round(
                IconButton(
                  tooltip: lowers
                      ? AppLocalizations.of(context).workoutShowMap
                      : MaterialLocalizations.of(context).backButtonTooltip,
                  // A quarter turn: the arrow back points down.
                  icon: Transform.rotate(
                    angle: -math.pi / 2 * shown,
                    child: const Icon(LucideIcons.chevronLeft),
                  ),
                  onPressed: lowers
                      ? onLower
                      : () => Navigator.of(context).maybePop(),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Opacity(
                  opacity: shown,
                  child: Text(
                    title,
                    style: theme.textTheme.titleLarge,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              for (final action in actions) ...[
                round(
                  IconButton(
                    tooltip: action.tooltip,
                    icon: Icon(action.icon),
                    onPressed: action.onPressed,
                  ),
                ),
                const SizedBox(width: 4),
              ],
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }
}

/// The page from expanded windows on, with a track (D63): the map beside
/// the rest, as Material's supporting pane.
class const _SidePane({
  required final WorkoutContent content,
  required final WorkoutAnalysis analysis,
  required final MapSource source,
}) extends StatelessWidget {
  static const double _paneWidth = 400;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 0, 16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: _TrackMap(
                pieces: _piecesOf(analysis),
                source: source,
                fit: const EdgeInsets.all(trackFitMargin),
              ),
            ),
          ),
        ),
        SizedBox(
          width: _paneWidth,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            children: _details(context, content, analysis, shown: source),
          ),
        ),
      ],
    ),
  );
}

/// The page without a map: the rest alone, saying where the map couldn't be
/// loaded.
class const _Plain({
  required final WorkoutContent content,
  required final WorkoutAnalysis analysis,
  required final WorkoutMap? map,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: readableContentMaxWidth),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              32 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              if (map is MapUnavailable && analysis.track.isNotEmpty) ...[
                Text(
                  AppLocalizations.of(context).workoutMapUnavailable,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
              ],
              ..._details(context, content, analysis),
            ],
          ),
        ),
      ),
    );
  }
}

/// Everything on the page but the map: what it was and when, where it came
/// from, its totals, weather, notes, sets, steps, splits and charts; what
/// the map [shown] sees behind a question mark (D63).
List<Widget> _details(
  BuildContext context,
  WorkoutContent content,
  WorkoutAnalysis analysis, {
  MapSource? shown,
}) {
  final l10n = AppLocalizations.of(context);
  final locale = Localizations.localeOf(context).toString();
  final theme = Theme.of(context);
  final started = content.startedAt.toLocal();
  final hasTrack = analysis.track.isNotEmpty;
  return [
    Row(
      children: [
        Icon(activityIcon(content.activity)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '${activityName(l10n, content.activity)} · '
            '${DateFormat.yMMMEd(locale).format(started)} · '
            '${DateFormat.Hm(locale).format(started)}',
            style: theme.textTheme.bodyLarge,
          ),
        ),
        if (shown != null)
          HelpButton(
            shown.tileKey == null
                ? l10n.workoutMapSource(shown.name)
                : l10n.workoutMapOwn(shown.name),
            title: l10n.workoutMapAbout,
            action: switch (shown.aboutUrl) {
              final url? => (
                label: l10n.workoutMapSourceAbout(shown.name),
                onPressed: () => launchUrl(
                  Uri.parse(url),
                  mode: LaunchMode.externalApplication,
                ),
              ),
              null => null,
            },
          ),
      ],
    ),
    if (content.origin case final origin?) ...[
      const SizedBox(height: 8),
      Text(
        l10n.workoutFrom(origin.appName ?? origin.app),
        style: theme.textTheme.bodyMedium,
      ),
      // Another app's route asks the person's consent for each session
      // (D31), so it comes only when asked for; what is done indoors has
      // none.
      if (!hasTrack &&
          origin.fromHealthConnect &&
          usesGps(content.activity) &&
          PersonScope.of<TaygetePerson>(context).health != null)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            icon: const Icon(LucideIcons.route),
            label: Text(l10n.workoutBringTrack),
            onPressed: () => _bringInTrack(context),
          ),
        ),
    ],
    const SizedBox(height: 16),
    _Totals(content: content, analysis: analysis),
    if (content.weather case final weather?) ...[
      const SizedBox(height: 16),
      WorkoutWeatherView(weather),
    ],
    if (content.notes case final notes?) ...[
      const SizedBox(height: 16),
      Text(notes, style: theme.textTheme.bodyLarge),
    ],
    if (content.strength case final strength?) ...[
      const SizedBox(height: 24),
      WorkoutStrengthView(strength),
    ],
    if (content.plan case final plan? when analysis.laps.isNotEmpty) ...[
      const SizedBox(height: 24),
      _Laps(activity: content.activity, name: plan.name, laps: analysis.laps),
    ],
    if (analysis.splits.isNotEmpty) ...[
      const SizedBox(height: 24),
      _Splits(activity: content.activity, splits: analysis.splits),
    ],
    if (analysis.chart.length > 1) ...[
      const SizedBox(height: 24),
      if (content.activity == Activity.indoorRowing)
        WorkoutChart(
          bands: analysis.workBands,
          title: l10n.workoutSplitChart,
          points: analysis.chart,
          inverted: true,
          label: (value) => l10n.workoutSplitValue(
            clockTime(Duration(seconds: value.round())),
          ),
        )
      else if (showsPace(content.activity))
        WorkoutChart(
          bands: analysis.workBands,
          title: l10n.workoutPaceChart,
          points: analysis.chart,
          inverted: true,
          label: (value) => l10n.recordingPaceValue(
            clockTime(Duration(seconds: value.round())),
          ),
        )
      else
        WorkoutChart(
          bands: analysis.workBands,
          title: l10n.workoutSpeedChart,
          points: analysis.chart,
          label: (value) => l10n.recordingSpeedValue(speed(locale, value)),
        ),
    ],
    if (analysis.strokeRate.length > 1) ...[
      const SizedBox(height: 24),
      WorkoutChart(
        bands: analysis.workBands,
        title: l10n.workoutStrokeRateChart,
        points: analysis.strokeRate,
        label: (value) =>
            l10n.workoutStrokeRateValue(strokeRateText(locale, value)),
      ),
    ],
    if (analysis.watts.length > 1) ...[
      const SizedBox(height: 24),
      WorkoutChart(
        bands: analysis.workBands,
        title: l10n.workoutPowerChart,
        points: analysis.watts,
        label: (value) => l10n.workoutWattsValue(value.round()),
      ),
    ],
    if (analysis.pedalling.length > 1) ...[
      const SizedBox(height: 24),
      WorkoutChart(
        bands: analysis.workBands,
        title: l10n.workoutPedalling,
        points: analysis.pedalling,
        label: (value) => l10n.workoutRpmValue(value.round()),
      ),
    ],
    if (analysis.heartRate.length > 1) ...[
      const SizedBox(height: 24),
      WorkoutChart(
        bands: analysis.workBands,
        title: l10n.workoutHeartRateChart,
        points: analysis.heartRate,
        label: (value) => l10n.workoutBpmValue(value.round()),
      ),
    ],
    if (analysis.elevation.length > 1) ...[
      const SizedBox(height: 24),
      WorkoutChart(
        bands: analysis.workBands,
        title: l10n.workoutElevationChart,
        points: analysis.elevation,
        label: (value) => l10n.workoutClimbValue(value.round()),
      ),
    ],
  ];
}

/// The track on the source's tiles, a gap at each pause, its start and end
/// marked, the source credited; the camera fits the track, [fit] around it,
/// and moves with [controller]. [creditClear], where given, is how far up
/// a sheet covers the map (of its height), the credit's button kept above
/// it.
class const _TrackMap({
  required final List<List<LatLng>> pieces,
  required final MapSource source,
  required final EdgeInsets fit,
  final MapController? controller,
  final ValueListenable<double>? creditClear,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final taygete = PersonScope.of<TaygetePerson>(context);
    final all = [for (final piece in pieces) ...piece];
    final (start, end) = (all.first, all.last);
    final credit = mapAttribution(context, source);
    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        maxZoom: mapMaxZoom,
        initialCameraFit: all.length > 1
            ? CameraFit.coordinates(
                coordinates: all,
                padding: fit,
                maxZoom: 17,
              )
            : null,
        initialCenter: start,
        initialZoom: 15,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
      ),
      children: [
        taygete.mapTiles(source),
        PolylineLayer(
          polylines: [
            for (final piece in pieces)
              Polyline(
                points: piece,
                // Cobalt in either theme: the map's colours are the
                // source's, not the app's.
                color: PaletteColor.cobalt.background,
                strokeWidth: 4,
              ),
          ],
        ),
        MarkerLayer(
          markers: [
            _marker(start, PaletteColor.forest.background),
            _marker(end, PaletteColor.cerise.background),
          ],
        ),
        if (creditClear case final clear?)
          ValueListenableBuilder(
            valueListenable: clear,
            builder: (context, extent, child) => Padding(
              padding: EdgeInsets.only(
                bottom: extent * MediaQuery.sizeOf(context).height,
              ),
              child: child,
            ),
            child: credit,
          )
        else
          credit,
      ],
    );
  }

  static Marker _marker(LatLng point, Color color) => Marker(
    point: point,
    width: 16,
    height: 16,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
    ),
  );
}

/// The workout's figures, each with its label beneath.
class const _Totals({
  required final WorkoutContent content,
  required final WorkoutAnalysis analysis,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final metres = content.distanceMetres;
    final moving = content.movingTime;
    final pace = switch ((metres, moving)) {
      (final metres?, final moving?) => paceText(
        l10n,
        locale,
        content.activity,
        metres,
        moving,
      ),
      _ => null,
    };
    return Wrap(
      spacing: 32,
      runSpacing: 16,
      children: [
        if (metres != null)
          _Figure(
            value: distanceText(l10n, locale, metres),
            label: l10n.workoutDistance,
          ),
        if (moving != null)
          _Figure(value: clockTime(moving), label: l10n.workoutMovingTime),
        if (pace != null)
          _Figure(
            value: pace,
            label: switch (content.activity) {
              Activity.indoorRowing => l10n.workoutAverageSplit,
              Activity.cycling || Activity.indoorCycling => l10n.workoutSpeed,
              _ => l10n.workoutPace,
            },
          ),
        _Figure(
          value: clockTime(content.endedAt.difference(content.startedAt)),
          label: l10n.workoutTotalTime,
        ),
        if (analysis.elevationGainMetres case final gain?)
          _Figure(
            value: l10n.workoutClimbValue(gain),
            label: l10n.workoutClimb,
          ),
        if (analysis.averageStrokeRate case final rate?)
          _Figure(
            value: l10n.workoutStrokeRateValue(strokeRateText(locale, rate)),
            label: l10n.workoutAverageStrokeRate,
          ),
        if (analysis.averageWatts case final watts?)
          _Figure(
            value: l10n.workoutWattsValue(watts),
            label: l10n.workoutAveragePower,
          ),
        if (analysis.maxWatts case final watts?)
          _Figure(
            value: l10n.workoutWattsValue(watts),
            label: l10n.workoutMaxPower,
          ),
        if (analysis.normalisedPower case final watts?)
          _Figure(
            value: l10n.workoutWattsValue(watts),
            label: l10n.workoutNormalisedPower,
          ),
        if (analysis.averageCadence case final rpm?)
          _Figure(
            value: l10n.workoutRpmValue(rpm),
            label: l10n.workoutAverageCadence,
          ),
        if (analysis.strokes case final strokes?)
          _Figure(value: '$strokes', label: l10n.workoutStrokes),
        if (analysis.averageBpm case final bpm?)
          _Figure(
            value: l10n.workoutBpmValue(bpm),
            label: l10n.workoutAverageHeartRate,
          ),
        if (analysis.maxBpm case final bpm?)
          _Figure(
            value: l10n.workoutBpmValue(bpm),
            label: l10n.workoutMaxHeartRate,
          ),
      ],
    );
  }
}

/// The splits: each one's name, moving time, pace, speed or split, the
/// rower's stroke rate and watts (D28), and the heart's average rate where a
/// strap recorded it (D27).
class const _Splits({
  required final Activity activity,
  required final List<Split> splits,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final theme = Theme.of(context);
    final length = splitMetresOf(activity);
    final figures = theme.textTheme.bodyLarge?.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final heart = splits.any((split) => split.averageBpm != null);
    final strokes = splits.any((split) => split.strokeRate != null);
    final power = splits.any((split) => split.watts != null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.workoutSplits, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final (i, split) in splits.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    // A last split shorter than the others ends where it
                    // ended.
                    switch (length) {
                      1000 => l10n.workoutSplitKm(i + 1),
                      500 => l10n.workoutSplitMetres(
                        i * 500,
                        i * 500 + split.metres,
                      ),
                      _ => l10n.workoutSplitFiveKm(
                        i * 5,
                        ((i * 5000 + split.metres) / 1000).round(),
                      ),
                    },
                    style: theme.textTheme.bodyLarge,
                  ),
                ),
                Expanded(
                  child: Text(clockTime(split.movingTime), style: figures),
                ),
                Expanded(
                  child: Text(
                    paceText(
                          l10n,
                          locale,
                          activity,
                          split.metres,
                          split.movingTime,
                        ) ??
                        '–',
                    style: figures,
                    textAlign: TextAlign.end,
                  ),
                ),
                if (strokes)
                  Expanded(
                    child: Text(
                      switch (split.strokeRate) {
                        final rate? => l10n.workoutStrokeRateValue(
                          strokeRateText(locale, rate),
                        ),
                        null => '–',
                      },
                      style: figures,
                      textAlign: TextAlign.end,
                    ),
                  ),
                if (power)
                  Expanded(
                    child: Text(
                      switch (split.watts) {
                        final watts? => l10n.workoutWattsValue(watts),
                        null => '–',
                      },
                      style: figures,
                      textAlign: TextAlign.end,
                    ),
                  ),
                if (heart)
                  Expanded(
                    child: Text(
                      switch (split.averageBpm) {
                        final bpm? => l10n.workoutBpmValue(bpm),
                        null => '–',
                      },
                      style: figures,
                      textAlign: TextAlign.end,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// A plan's steps as run (D43): each with its target, moving time, pace,
/// speed or split, on the rower its stroke rate and watts, the heart's
/// average rate, and whether it held its target.
class const _Laps({
  required final Activity activity,
  required final String name,
  required final List<LapFigures> laps,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final theme = Theme.of(context);
    final figures = theme.textTheme.bodyLarge?.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final distance = laps.any((l) => (l.lap.metres ?? 0) > 0);
    final heart = laps.any((l) => l.averageBpm != null);
    final strokes = laps.any((l) => l.strokeRate != null);
    final power = laps.any((l) => l.watts != null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.workoutSteps(name), style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        for (final figure in laps)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        [
                          stepKindName(l10n, figure.lap.step.kind),
                          if (figure.lap.rounds > 1)
                            l10n.planSayRound(
                              figure.lap.round,
                              figure.lap.rounds,
                            ),
                        ].join(' · '),
                        style: theme.textTheme.bodyLarge,
                      ),
                      if (figure.lap.step.target case final target?)
                        Text(targetText(l10n, target), style: muted),
                    ],
                  ),
                ),
                Expanded(
                  child: Text(
                    clockTime(figure.lap.movingTime),
                    style: figures,
                  ),
                ),
                if (distance)
                  Expanded(
                    child: Text(
                      paceText(
                            l10n,
                            locale,
                            activity,
                            figure.lap.metres ?? 0,
                            figure.lap.movingTime,
                          ) ??
                          '–',
                      style: figures,
                      textAlign: TextAlign.end,
                    ),
                  ),
                if (strokes)
                  Expanded(
                    child: Text(
                      switch (figure.strokeRate) {
                        final rate? => l10n.workoutStrokeRateValue(
                          strokeRateText(locale, rate),
                        ),
                        null => '–',
                      },
                      style: figures,
                      textAlign: TextAlign.end,
                    ),
                  ),
                if (power)
                  Expanded(
                    child: Text(
                      switch (figure.watts) {
                        final watts? => l10n.workoutWattsValue(watts),
                        null => '–',
                      },
                      style: figures,
                      textAlign: TextAlign.end,
                    ),
                  ),
                if (heart)
                  Expanded(
                    child: Text(
                      switch (figure.averageBpm) {
                        final bpm? => l10n.workoutBpmValue(bpm),
                        null => '–',
                      },
                      style: figures,
                      textAlign: TextAlign.end,
                    ),
                  ),
                SizedBox(
                  width: 32,
                  child: switch (figure.held) {
                    true => Icon(
                      LucideIcons.circleCheck,
                      size: 20,
                      color: theme.colorScheme.primary,
                      semanticLabel: l10n.workoutOnTarget,
                    ),
                    false => Icon(
                      LucideIcons.circleAlert,
                      size: 20,
                      color: theme.colorScheme.tertiary,
                      semanticLabel: l10n.workoutOffTarget,
                    ),
                    null => null,
                  },
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// A figure with its label beneath.
class const _Figure({required final String value, required final String label})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: theme.textTheme.headlineSmall?.copyWith(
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

/// Names the workout, writes its notes and says what it was.
class const _EditSheet({required final WorkoutContent content})
    extends StatefulWidget {
  @override
  State<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState() extends State<_EditSheet> {
  late final _name = TextEditingController(text: widget.content.name);
  late final _notes = TextEditingController(text: widget.content.notes);
  late var _activity = widget.content.activity;

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SheetScaffold(
      title: l10n.workoutEditTitle,
      body: Column(
        children: [
          TextField(
            controller: _name,
            decoration: InputDecoration(
              labelText: l10n.workoutNameLabel,
              // The name it has while it has none of its own.
              hintText: workoutTitle(
                l10n,
                widget.content.withText(activity: _activity),
              ),
            ),
            textCapitalization: TextCapitalization.sentences,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<Activity>(
            initialValue: _activity,
            decoration: InputDecoration(labelText: l10n.workoutActivityLabel),
            items: [
              for (final activity in Activity.values)
                // Strength holds its sets, which no other activity has
                // (ADR 0035, D3).
                if ((activity == Activity.strength) ==
                    (widget.content.activity == Activity.strength))
                  DropdownMenuItem(
                    value: activity,
                    child: Text(activityName(l10n, activity)),
                  ),
            ],
            onChanged: (activity) {
              if (activity != null) {
                setState(() => _activity = activity);
              }
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _notes,
            decoration: InputDecoration(labelText: l10n.workoutNotesLabel),
            textCapitalization: TextCapitalization.sentences,
            minLines: 3,
            maxLines: 8,
          ),
        ],
      ),
      footer: FilledButton(
        onPressed: () => Navigator.of(
          context,
        ).pop((name: _name.text, notes: _notes.text, activity: _activity)),
        child: Text(l10n.workoutSave),
      ),
    );
  }
}
