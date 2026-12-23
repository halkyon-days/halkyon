import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_dependencies.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_paths.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/data/offline_maps.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/model/map_source.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/widget/map_tiles.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorder_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/widget/recording_texts.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/bloc/place_search_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/bloc/route_editor_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/bloc/routes_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/place_search_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/route_analysis.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route_legs.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/widget/route_import.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/widget/route_texts.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_analysis.dart'
    show ChartPoint;
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_start.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/widget/workout_chart.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/widget/workout_texts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// What a route is planned for: those on foot or by bike.
const routeActivities = [
  Activity.running,
  Activity.walking,
  Activity.hiking,
  Activity.cycling,
];

/// Opens [route] to be changed, or planned where [id] is null, over the tabs
/// (D60).
Future<void> openRouteScreen(
  BuildContext context,
  RouteContent route, {
  String? id,
}) => context.push(TaygetePaths.route(id), extra: route);

/// The planner of [route], stored as [id] or new, as the router builds it; a
/// new one starts where the phone is, where the device can tell (D44).
Widget routePage(BuildContext context, RouteContent route, {String? id}) {
  final taygete = PersonScope.of<TaygetePerson>(context);
  final platform = taygete.recording?.platform;
  return MultiBlocProvider(
    providers: [
      BlocProvider(
        create: (context) => RouteEditorCubit(
          taygete.routes,
          taygete.routing,
          route: route,
          id: id,
          here: platform == null ? null : () => _here(platform),
        )..open(),
      ),
      BlocProvider(
        create: (context) => PlaceSearchCubit(taygete.placeSearch)..open(),
      ),
    ],
    child: RouteScreen(
      maps: taygete.maps.source(),
      // Only a new route's map opens near the person; a stored one fits it.
      near: route.waypoints.isEmpty
          ? _near(platform, taygete.workouts)
          : Future.value(),
    ),
  );
}

/// Where a new route's map opens at once (ADR 0030, D63): where the phone
/// was last known to be, else where the newest workout with a track
/// started; null where neither is known, the map then showing the region.
Future<LatLng?> _near(
  RecorderPlatform? platform,
  WorkoutRepository workouts,
) async {
  if (await platform?.lastPosition() case (:final lat, :final lon)) {
    return LatLng(lat, lon);
  }
  return await lastWorkoutStart(workouts);
}

/// Where the phone is, the location permission asked for first.
Future<LatLng?> _here(RecorderPlatform platform) async {
  if (!(await platform.ask({
    RecorderPermission.location,
  })).contains(RecorderPermission.location)) {
    return null;
  }
  return switch (await platform.position()) {
    (:final lat, :final lon) => LatLng(lat, lon),
    null => null,
  };
}

/// A route being planned or changed (ADR 0030, D44, D59): the map, tapped
/// for waypoints, a waypoint held and dragged to move it, the line held and
/// dragged to pull one out, one tapped to take it off, the last undone;
/// under it the route's name, what it is for and its profile, and the way
/// planned: its distance, climb and descent, its elevation and its
/// surfaces. Saved with the button, deleted after asking.
class const RouteScreen({
  required final Future<MapSource?> maps,
  final Future<LatLng?>? near,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<RouteEditorCubit, RouteEditorState>(
      buildWhen: (before, now) =>
          before.id != now.id ||
          before.canSave != now.canSave ||
          (before.route.planned == null) != (now.route.planned == null),
      builder: (context, state) => Scaffold(
        appBar: AppBar(
          title: Text(state.id == null ? l10n.routeNewTitle : l10n.routeTitle),
          actions: [
            if (PersonScope.of<TaygetePerson>(context).routeFiles
                case final files?)
              IconButton(
                tooltip: files.shares ? l10n.routeShareGpx : l10n.routeSaveGpx,
                icon: Icon(
                  files.shares ? LucideIcons.share2 : LucideIcons.download,
                ),
                onPressed: state.route.planned == null
                    ? null
                    : () => shareRoute(
                        context,
                        context.read<RouteEditorCubit>().state.route,
                      ),
              ),
            if (state.id != null)
              IconButton(
                tooltip: l10n.routeDelete,
                icon: const Icon(LucideIcons.trash2),
                onPressed: () => _delete(context),
              ),
            TextButton(
              onPressed: state.canSave ? () => _save(context) : null,
              child: Text(l10n.routeSave),
            ),
          ],
        ),
        body: SafeArea(
          child: Builder(
            builder: (context) {
              final map = FutureBuilder(
                future: maps,
                builder: (context, snapshot) => switch (snapshot) {
                  AsyncSnapshot(:final MapSource data) => _RouteMap(
                    source: data,
                    near: near,
                  ),
                  AsyncSnapshot(connectionState: ConnectionState.done) =>
                    Center(child: Text(l10n.workoutMapUnavailable)),
                  _ => const Center(child: AppLoadingIndicator()),
                },
              );
              // From expanded windows on, the details beside the map, as
              // Material's supporting pane (D63).
              return context.windowSize.isAtLeastExpanded
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: map),
                        const SizedBox(width: 400, child: _Details()),
                      ],
                    )
                  : Column(
                      children: [
                        Expanded(flex: 3, child: map),
                        const Expanded(flex: 2, child: _Details()),
                      ],
                    );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _save(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (await context.read<RouteEditorCubit>().save()) {
      navigator.pop();
    } else {
      messenger.showSnackBar(SnackBar(content: Text(l10n.routeNotSaved)));
    }
  }

  Future<void> _delete(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final routes = context.read<RoutesCubit>();
    final id = context.read<RouteEditorCubit>().state.id!;
    final navigator = Navigator.of(context);
    if (!await confirmDestructiveAction(
      context,
      title: l10n.routeDeleteTitle,
      message: l10n.routeDeleteMessage,
      confirmLabel: l10n.routeDelete,
    )) {
      return;
    }
    routes.delete(id);
    navigator.pop();
    if (context.mounted) {
      showUndoSnackBar(
        context,
        message: l10n.routeDeleted,
        onUndo: () => routes.undo(id),
      );
    }
  }
}

/// The map: the way planned as a line (straight lines between the
/// waypoints until it is), the waypoints numbered, the first green and the
/// last red; a tap adds one, one held and dragged moves it, the line held
/// and dragged pulls one out between the two around it (D59), one tapped
/// offers to take it off, the button above takes the last off, and a place searched for and chosen is the
/// next (D50). The camera fits the route as it opens, and
/// goes to a new route's first waypoint once it is known.
class const _RouteMap({
  required final MapSource source,
  final Future<LatLng?>? near,
}) extends StatefulWidget {
  @override
  State<_RouteMap> createState() => _RouteMapState();
}

class _RouteMapState() extends State<_RouteMap> {
  final _map = MapController();
  final _area = GlobalKey();

  /// The waypoint being dragged and where it is now.
  (int, LatLng)? _dragged;

  /// The waypoint being pulled out of the line: where it goes among the
  /// waypoints and where it is now (D59).
  (int, LatLng)? _pulled;

  /// Where the line was last hit, so that a hold on it knows where.
  final _lineHit = LayerHitNotifier<Object>(null);

  /// What the camera fits as the map opens: the route as it was opened.
  late final List<LatLng> _fit;

  /// Whether the map is drawn, so that its camera can be moved.
  var _ready = false;

  /// Where a new route's map goes as it opens, once known (D63).
  LatLng? _near;

  @override
  void initState() {
    super.initState();
    final route = context.read<RouteEditorCubit>().state.route;
    _fit = [...?route.planned?.points, ...route.waypoints];
    unawaited(
      widget.near?.then((near) {
        if (mounted) {
          _near = near;
          _goNear();
        }
      }),
    );
  }

  /// Closer, near the person, while the map still shows the region and no
  /// waypoint is set: zoom 14, a town's district, as a map app opens on
  /// where one is.
  void _goNear() {
    final near = _near;
    if (_ready &&
        near != null &&
        context.read<RouteEditorCubit>().state.route.waypoints.isEmpty &&
        _map.camera.zoom < 10) {
      _map.move(near, 14);
    }
  }

  @override
  void dispose() {
    _lineHit.dispose();
    _map.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final taygete = PersonScope.of<TaygetePerson>(context);
    RouteEditorCubit cubit() => context.read<RouteEditorCubit>();
    return BlocConsumer<RouteEditorCubit, RouteEditorState>(
      listenWhen: (before, now) =>
          before.route.waypoints.isEmpty && now.route.waypoints.length == 1,
      listener: (context, state) {
        // A new route's first waypoint, from the phone's position or a tap
        // on the whole of Europe: closer.
        if (_map.camera.zoom < 10) {
          _map.move(state.route.waypoints.single, 14);
        }
      },
      builder: (context, state) {
        final route = state.route;
        final waypoints = [
          for (final (index, point) in route.waypoints.indexed) ...[
            if (_pulled case (final pulled, final at) when pulled == index) at,
            if (_dragged case (final dragged, final at) when dragged == index)
              at
            else
              point,
          ],
        ];
        return Stack(
          key: _area,
          children: [
            FlutterMap(
              mapController: _map,
              options: MapOptions(
                maxZoom: mapMaxZoom,
                initialCameraFit: _fit.length > 1
                    ? CameraFit.coordinates(
                        coordinates: _fit,
                        padding: const EdgeInsets.all(48),
                        maxZoom: 16,
                      )
                    : null,
                initialCenter: _fit.firstOrNull ?? const LatLng(50, 10),
                initialZoom: _fit.isEmpty ? 4 : 14,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
                onTap: (_, point) => cubit().add(point),
                onMapReady: () {
                  _ready = true;
                  _goNear();
                },
              ),
              children: [
                taygete.mapTiles(widget.source),
                GestureDetector(
                  // Held first, as a waypoint is, so that dragging the map
                  // never pulls the line.
                  onLongPressStart: (_) => _pull(),
                  onLongPressMoveUpdate: (details) {
                    if (_pulled case (final index, _)) {
                      setState(
                        () => _pulled = (index, _at(details.globalPosition)),
                      );
                    }
                  },
                  onLongPressEnd: (_) {
                    final pulled = _pulled;
                    setState(() => _pulled = null);
                    if (pulled != null) {
                      cubit().insert(pulled.$1, pulled.$2);
                    }
                  },
                  child: PolylineLayer(
                    hitNotifier: _lineHit,
                    // A finger's width: the line is 5 wide.
                    minimumHitbox: 20,
                    polylines: [
                      if (route.planned case final planned?
                          when _dragged == null && _pulled == null)
                        Polyline(
                          points: planned.points,
                          // Cobalt in either theme: the map's colours are the
                          // source's, not the app's.
                          color: PaletteColor.cobalt.background,
                          strokeWidth: 5,
                        )
                      else if (waypoints.length > 1)
                        Polyline(
                          points: waypoints,
                          color: PaletteColor.cobalt.background.withValues(
                            alpha: 0.5,
                          ),
                          strokeWidth: 3,
                        ),
                    ],
                  ),
                ),
                MarkerLayer(
                  markers: [
                    for (final (index, point) in waypoints.indexed)
                      _waypoint(
                        index,
                        point,
                        last: index == waypoints.length - 1,
                      ),
                  ],
                ),
                mapAttribution(context, widget.source),
              ],
            ),
            if (state.planning)
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: LinearProgressIndicator(),
              ),
            Positioned(
              top: 8,
              right: 8,
              child: Column(
                children: [
                  IconButton.filledTonal(
                    tooltip: l10n.routeUndo,
                    icon: const Icon(LucideIcons.undo2),
                    onPressed: route.waypoints.isEmpty
                        ? null
                        : () => cubit().undo(),
                  ),
                  // How the map is used, one tap away rather than over it
                  // (D63).
                  DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Theme.of(context).colorScheme.secondaryContainer,
                    ),
                    child: HelpButton(
                      l10n.routeTapHint,
                      title: l10n.routeHelpTitle,
                    ),
                  ),
                ],
              ),
            ),
            // Last, so that the places found lie over the map's buttons.
            Positioned(
              left: 8,
              right: 64,
              top: 8,
              child: _PlaceSearch(map: _map),
            ),
          ],
        );
      },
    );
  }

  /// Starts pulling a waypoint out of the line where it was held.
  void _pull() {
    final hit = _lineHit.value;
    final route = context.read<RouteEditorCubit>().state.route;
    if (hit == null || route.waypoints.length < 2) {
      return;
    }
    final line = route.planned?.points ?? route.waypoints;
    setState(
      () => _pulled = (
        insertionIndex(route.waypoints, line, hit.coordinate),
        hit.coordinate,
      ),
    );
  }

  /// Where on the map a pointer at [global] is.
  LatLng _at(Offset global) {
    final area = _area.currentContext!.findRenderObject()! as RenderBox;
    return _map.camera.screenOffsetToLatLng(area.globalToLocal(global));
  }

  /// The menu of waypoint [index], tapped at [at]: Take it off (D59).
  Future<void> _waypointMenu(int index, Offset at) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<RouteEditorCubit>();
    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final remove = await showMenu<bool>(
      context: context,
      position: RelativeRect.fromRect(
        at & Size.zero,
        Offset.zero & overlay.size,
      ),
      items: [
        PopupMenuItem(value: true, child: Text(l10n.routeWaypointRemove)),
      ],
    );
    if (remove ?? false) {
      await cubit.remove(index);
    }
  }

  Marker _waypoint(int index, LatLng point, {required bool last}) {
    final color = switch (index) {
      0 => PaletteColor.forest.background,
      _ when last => PaletteColor.cerise.background,
      _ => PaletteColor.cobalt.background,
    };
    return Marker(
      point: point,
      width: 28,
      height: 28,
      child: Builder(
        builder: (context) => GestureDetector(
          onTapUp: (details) => _waypointMenu(index, details.globalPosition),
          // Held first, so that dragging the map never moves a waypoint.
          onLongPressMoveUpdate: (details) {
            final area = _area.currentContext?.findRenderObject();
            if (area is! RenderBox) {
              return;
            }
            final at = MapCamera.of(
              context,
            ).screenOffsetToLatLng(area.globalToLocal(details.globalPosition));
            setState(() => _dragged = (index, at));
          },
          onLongPressEnd: (_) {
            final dragged = _dragged;
            setState(() => _dragged = null);
            if (dragged != null) {
              context.read<RouteEditorCubit>().move(dragged.$1, dragged.$2);
            }
          },
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: Center(
              child: Text(
                '${index + 1}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The search over the map (D50): a field, and under it while there is a
/// query the places found, nearest the map's centre first; one chosen is
/// the next waypoint, and the map goes to it. Nothing where the instance
/// doesn't search.
class const _PlaceSearch({required final MapController map})
    extends StatefulWidget {
  @override
  State<_PlaceSearch> createState() => _PlaceSearchState();
}

class _PlaceSearchState() extends State<_PlaceSearch> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _choose(FoundPlace place) {
    final camera = widget.map.camera;
    context.read<RouteEditorCubit>().add(place.point);
    widget.map.move(place.point, camera.zoom < 14 ? 14 : camera.zoom);
    _text.clear();
    context.read<PlaceSearchCubit>().clear();
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    return BlocBuilder<PlaceSearchCubit, PlaceSearchState>(
      builder: (context, state) {
        if (state.offered != true) {
          return const SizedBox.shrink();
        }
        final why = switch (state.refusal) {
          SearchRefusal.tooOften => l10n.routeSearchTooOften,
          SearchRefusal.unreachable ||
          SearchRefusal.off => l10n.routeSearchUnreachable,
          SearchRefusal.invalid || null =>
            state.places.isEmpty && !state.searching && state.query.isNotEmpty
                ? l10n.routeSearchNothing
                : null,
        };
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: TextField(
                controller: _text,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: l10n.routeSearchHint,
                  prefixIcon: const Icon(LucideIcons.search),
                  suffixIcon: state.query.isEmpty
                      ? null
                      : IconButton(
                          tooltip: l10n.routeSearchClear,
                          icon: const Icon(LucideIcons.x),
                          onPressed: () {
                            _text.clear();
                            context.read<PlaceSearchCubit>().clear();
                          },
                        ),
                  border: InputBorder.none,
                ),
                onChanged: (query) => context.read<PlaceSearchCubit>().typed(
                  query,
                  near: widget.map.camera.center,
                  language: language,
                ),
              ),
            ),
            if (state.query.isNotEmpty)
              Card(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 240),
                  child: switch ((state.places, why)) {
                    (_, final why?) => Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(why),
                    ),
                    ([], null) => const LinearProgressIndicator(),
                    (final places, null) => ListView(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      children: [
                        for (final place in places)
                          ListTile(
                            leading: const Icon(LucideIcons.mapPin),
                            title: Text(place.name),
                            subtitle: switch (place.detail) {
                              final detail? => Text(detail),
                              null => null,
                            },
                            onTap: () => _choose(place),
                          ),
                      ],
                    ),
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Under the map: why no way was planned, the way's figures, the route's
/// name, activity and profile, its elevation and its surfaces.
class const _Details() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final theme = Theme.of(context);
    RouteEditorCubit cubit() => context.read<RouteEditorCubit>();
    return BlocBuilder<RouteEditorCubit, RouteEditorState>(
      builder: (context, state) {
        final route = state.route;
        final planned = route.planned;
        final why = state.offered == false
            ? l10n.routeNotOffered
            : switch (state.refusal) {
                final refusal? => refusalText(l10n, refusal),
                null => null,
              };
        final elevation = planned == null
            ? const <ChartPoint>[]
            : elevationProfile(planned);
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: readableContentMaxWidth,
            ),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (why != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      why,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                if (planned != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Wrap(
                      spacing: 24,
                      runSpacing: 8,
                      children: [
                        Text(
                          distanceText(l10n, locale, planned.distanceMetres),
                          style: theme.textTheme.titleLarge,
                        ),
                        Text(
                          l10n.routeAscent(planned.ascentMetres),
                          style: theme.textTheme.titleLarge,
                        ),
                        Text(
                          l10n.routeDescent(planned.descentMetres),
                          style: theme.textTheme.titleLarge,
                        ),
                      ],
                    ),
                  ),
                TextFormField(
                  initialValue: route.name,
                  decoration: InputDecoration(labelText: l10n.routeName),
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (name) => cubit().rename(name),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<Activity?>(
                  initialValue: route.activity,
                  decoration: InputDecoration(labelText: l10n.routeActivity),
                  items: [
                    DropdownMenuItem(child: Text(l10n.routeActivityAny)),
                    for (final activity in routeActivities)
                      DropdownMenuItem(
                        value: activity,
                        child: Text(activityName(l10n, activity)),
                      ),
                  ],
                  onChanged: (activity) => cubit().setActivity(activity),
                ),
                const SizedBox(height: 16),
                // Keyed by the profile, as the activity changes it.
                DropdownButtonFormField<RouteProfile>(
                  key: ValueKey(route.profile),
                  initialValue: route.profile,
                  decoration: InputDecoration(labelText: l10n.routeProfile),
                  items: [
                    for (final profile in RouteProfile.values)
                      DropdownMenuItem(
                        value: profile,
                        child: Text(profileName(l10n, profile)),
                      ),
                  ],
                  onChanged: (profile) {
                    if (profile != null) {
                      cubit().setProfile(profile);
                    }
                  },
                ),
                if (elevation.length > 1) ...[
                  const SizedBox(height: 24),
                  WorkoutChart(
                    title: l10n.workoutElevationChart,
                    points: elevation,
                    label: (metres) => l10n.workoutClimbValue(metres.round()),
                  ),
                ],
                if (planned != null && planned.stretches.isNotEmpty)
                  _Surfaces(planned),
                if (planned != null) _KeepOffline(id: state.id),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Whether this device keeps the route's map offline (D45), and how far it
/// got; for a saved route alone, as the map follows the route saved.
class const _KeepOffline({required final String? id}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final taygete = PersonScope.of<TaygetePerson>(context);
    final offline = taygete.offlineMaps;
    if (offline == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: ValueListenableBuilder(
        valueListenable: offline.kept,
        builder: (context, kept, _) {
          final map = id == null ? null : kept[id];
          return SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(LucideIcons.hardDriveDownload),
            title: Text(l10n.routeOffline),
            subtitle: Text(switch (map) {
              _ when id == null => l10n.routeOfflineSaveFirst,
              null => l10n.routeOfflineOff,
              KeptMap(loading: true, :final done, :final total) =>
                l10n.routeOfflineLoading(done, total),
              KeptMap(:final missing, :final total) when missing > 0 =>
                l10n.routeOfflineMissing(missing, total),
              KeptMap(:final bytes) => l10n.routeOfflineKept(
                NumberFormat('0.0', locale).format(bytes / 1000000),
              ),
            }),
            value: map != null,
            onChanged: switch (id) {
              final id? =>
                (on) => on
                    ? _keep(context, offline, taygete, id)
                    : offline.release(id),
              null => null,
            },
          );
        },
      ),
    );
  }

  Future<void> _keep(
    BuildContext context,
    OfflineMaps offline,
    TaygetePerson taygete,
    String id,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final route = context.read<RouteEditorCubit>().state.route;
    final source = await taygete.maps.source();
    if (source == null || !await offline.keep(id, route, source)) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.routeOfflineNoMap)));
    }
  }
}

/// How much of the way runs on each kind of surface, the most first.
class const _Surfaces(final RouteGeometry _route) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final theme = Theme.of(context);
    final shares = surfaceShares(_route);
    final total = shares.fold(0, (sum, share) => sum + share.$2);
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.routeSurfaces, style: theme.textTheme.titleMedium),
          for (final (kind, metres) in shares)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(surfaceName(l10n, kind))),
                      Text(distanceText(l10n, locale, metres)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  LinearProgressIndicator(value: metres / total),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
