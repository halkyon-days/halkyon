import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/route_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/routing_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';
import 'package:latlong2/latlong.dart';

/// A route being planned or changed (ADR 0030, D44, D59): waypoints
/// tapped, dragged, pulled out of the line, taken off and the last undone, a new route's first where the phone is
/// (`here`, null where the device can't tell); the instance plans the way
/// through them after each change, an answer to an earlier change dropped
/// once a later one is asked. Kept once named and planned; [id] null for a
/// new one.
class RouteEditorCubit(
  final RouteRepository _routes,
  final RoutingGateway _routing, {
  required final RouteContent route,
  final String? id,
  final Future<LatLng?> Function()? _here,
}) extends Cubit<RouteEditorState> {
  this : super(RouteEditorState(route: route, id: id));

  /// Counts the plans asked, so that only the latest's answer counts.
  var _asked = 0;

  /// Asks whether the instance plans routes, and starts a new route where
  /// the phone is; a new one brought in with waypoints and no way (a GPX
  /// file to be planned along the paths, D45) is planned at once.
  Future<void> open() async {
    final offered = await _routing.offered();
    if (isClosed) {
      return;
    }
    emit(state._with(route: state.route, offered: offered));
    final route = state.route;
    if (offered &&
        state.id == null &&
        route.waypoints.length > 1 &&
        route.planned == null) {
      await _replan(route);
      return;
    }
    if (!offered || state.id != null || route.waypoints.isNotEmpty) {
      return;
    }
    final here = await _here?.call();
    if (here != null && !isClosed && state.route.waypoints.isEmpty) {
      emit(state._with(route: _route(waypoints: [here])));
    }
  }

  void rename(String name) => emit(state._with(route: _route(name: name)));

  /// Sets what the route is for, and the profile that goes with it.
  Future<void> setActivity(Activity? activity) => _replan(
    RouteContent(
      name: state.route.name,
      activity: activity,
      profile: RouteProfile.of(activity),
      waypoints: state.route.waypoints,
    ),
  );

  Future<void> setProfile(RouteProfile profile) =>
      _replan(_route(profile: profile));

  /// Adds a waypoint at the end.
  Future<void> add(LatLng point) =>
      _replan(_route(waypoints: [...state.route.waypoints, point]));

  /// Moves waypoint [index] to [point] (dragged).
  Future<void> move(int index, LatLng point) =>
      _replan(_route(waypoints: [...state.route.waypoints]..[index] = point));

  /// Inserts a waypoint at [index], pulled out of the line between the two
  /// around it (D59).
  Future<void> insert(int index, LatLng point) => _replan(
    _route(waypoints: [...state.route.waypoints]..insert(index, point)),
  );

  /// Takes waypoint [index] off (D59).
  Future<void> remove(int index) =>
      _replan(_route(waypoints: [...state.route.waypoints]..removeAt(index)));

  /// Takes the last waypoint off.
  Future<void> undo() async {
    final waypoints = state.route.waypoints;
    if (waypoints.isNotEmpty) {
      await _replan(
        _route(waypoints: waypoints.sublist(0, waypoints.length - 1)),
      );
    }
  }

  /// Keeps the route; false where it can't be (no name, no way planned, or
  /// this device can't seal).
  Future<bool> save() async {
    if (!state.canSave) {
      return false;
    }
    final named = _route(name: state.route.name.trim(), keepPlanned: true);
    try {
      if (state.id case final id?) {
        await _routes.update(id, named);
      } else {
        final id = await _routes.save(named);
        if (!isClosed) {
          emit(RouteEditorState(route: named, id: id, offered: state.offered));
        }
      }
    } on KeysMissing {
      return false;
    }
    return true;
  }

  /// [route], its way planned anew where it has two waypoints at least.
  Future<void> _replan(RouteContent route) async {
    final asked = ++_asked;
    if (route.waypoints.length < 2) {
      emit(state._with(route: route, planning: false));
      return;
    }
    emit(state._with(route: route, planning: true));
    RouteGeometry? planned;
    RoutingRefusal? refusal;
    try {
      planned = await _routing.plan(route.waypoints, route.profile);
    } on RoutingRefused catch (refused) {
      refusal = refused.reason;
    }
    if (asked != _asked || isClosed) {
      return;
    }
    emit(
      RouteEditorState(
        route: RouteContent(
          name: state.route.name,
          activity: route.activity,
          profile: route.profile,
          waypoints: route.waypoints,
          planned: planned,
        ),
        id: state.id,
        offered: state.offered,
        refusal: refusal,
      ),
    );
  }

  /// The route with what is given changed; its way planned dropped unless
  /// [keepPlanned] or only the name changes, as it is planned again.
  RouteContent _route({
    String? name,
    RouteProfile? profile,
    List<LatLng>? waypoints,
    bool keepPlanned = false,
  }) {
    final route = state.route;
    return RouteContent(
      name: name ?? route.name,
      activity: route.activity,
      profile: profile ?? route.profile,
      waypoints: waypoints ?? route.waypoints,
      planned: keepPlanned || (profile == null && waypoints == null)
          ? route.planned
          : null,
    );
  }
}

final class const RouteEditorState({
  required final RouteContent route,
  final String? id,

  /// Whether the instance plans routes; null until asked.
  final bool? offered,

  /// Whether the instance is planning the way after a change.
  final bool planning = false,

  /// Why the instance planned no way after the last change; null: it did,
  /// or nothing was asked.
  final RoutingRefusal? refusal,
}) with Equatable {
  /// Whether it has what a route needs: a name and a way planned.
  bool get canSave =>
      route.name.trim().isNotEmpty && route.planned != null && !planning;

  /// A refusal stays only until the next change is planned.
  RouteEditorState _with({
    required RouteContent route,
    bool? planning,
    bool? offered,
  }) => RouteEditorState(
    route: route,
    id: id,
    offered: offered ?? this.offered,
    planning: planning ?? this.planning,
    refusal: (planning ?? false) || route.waypoints.length < 2 ? null : refusal,
  );

  @override
  List<Object?> get props => [route, id, offered, planning, refusal];
}
