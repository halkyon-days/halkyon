import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/bloc/route_editor_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/route_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/routing_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';
import 'package:latlong2/latlong.dart';

import '../../support/fake_routing_gateway.dart';
import '../../support/memory_content_key_gateway.dart';
import '../../support/memory_sealed_rows.dart';

/// Planning a route (ADR 0030, D44): waypoints tapped, dragged and undone,
/// the first where the phone is, the way planned by the instance after
/// each change, kept once named.
void main() {
  late FakeRoutingGateway routing;
  late MemorySealedRows rows;
  late TaygeteKeys keys;
  late RouteRepository routes;

  const home = LatLng(48.137, 11.575);
  const park = LatLng(48.15, 11.59);
  const river = LatLng(48.12, 11.58);
  const fresh = RouteContent(
    name: '',
    profile: RouteProfile.run,
    waypoints: [],
  );

  setUp(() async {
    routing = FakeRoutingGateway();
    rows = MemorySealedRows();
    keys = TaygeteKeys(
      MemoryContentKeyGateway(),
      FakeContentCipher(),
      () async => FakeAccountCrypto().keysNumbered(1),
    );
    await keys.refresh();
    routes = RouteRepository.sealed(rows, keys);
  });

  tearDown(() async {
    await routes.dispose();
    keys.dispose();
  });

  RouteEditorCubit editor({
    RouteContent route = fresh,
    String? id,
    Future<LatLng?> Function()? here,
  }) => RouteEditorCubit(routes, routing, route: route, id: id, here: here);

  test('a new route starts where the phone is', () async {
    final cubit = editor(here: () async => home);
    await cubit.open();

    expect(cubit.state.offered, isTrue);
    expect(cubit.state.route.waypoints, [home]);
    expect(cubit.state.route.planned, isNull);
    expect(routing.asked, isEmpty);
    await cubit.close();
  });

  test('an instance that plans no routes says so, and the phone is not '
      'asked where it is', () async {
    routing.isOffered = false;
    var asked = false;
    final cubit = editor(
      here: () async {
        asked = true;
        return home;
      },
    );
    expect(cubit.state.offered, isNull);

    await cubit.open();

    expect(cubit.state.offered, isFalse);
    expect(asked, isFalse);
    expect(cubit.state.route.waypoints, isEmpty);
    await cubit.close();
  });

  test('a new route starts empty where the phone has no fix, or none '
      'is asked', () async {
    for (final here in [Future<LatLng?>.value, null]) {
      final cubit = editor(here: here);
      await cubit.open();
      expect(cubit.state.route.waypoints, isEmpty);
      await cubit.close();
    }
  });

  test('a route opened to be changed keeps its waypoints and plans nothing '
      'until changed', () async {
    final kept = RouteContent(
      name: 'Park',
      profile: RouteProfile.run,
      waypoints: const [home, park],
      planned: straightRoute(const [home, park]),
    );
    final cubit = editor(route: kept, id: 'r1', here: () async => river);
    await cubit.open();

    expect(cubit.state.route, kept);
    expect(routing.asked, isEmpty);
    await cubit.close();
  });

  test('a new route brought in with waypoints and no way is planned as it '
      'opens; one brought in as drawn is not planned again (D45)', () async {
    const brought = RouteContent(
      name: 'From a file',
      profile: RouteProfile.run,
      waypoints: [home, park, river],
    );
    final cubit = editor(route: brought, here: () async => river);
    await cubit.open();
    expect(routing.asked.single.waypoints, brought.waypoints);
    expect(cubit.state.route.planned, isNotNull);
    expect(cubit.state.route.name, 'From a file');
    await cubit.close();

    routing.asked.clear();
    final drawn = RouteContent(
      name: 'Drawn',
      profile: RouteProfile.run,
      waypoints: const [home, river],
      planned: straightRoute(const [home, park, river]),
    );
    final kept = editor(route: drawn);
    await kept.open();
    expect(routing.asked, isEmpty);
    expect(kept.state.route, drawn);
    await kept.close();
  });

  test('a second waypoint plans the way, each change plans it again', () async {
    final cubit = editor();
    await cubit.open();

    await cubit.add(home);
    expect(routing.asked, isEmpty);
    await cubit.add(park);
    expect(routing.asked.last.waypoints, [home, park]);
    expect(cubit.state.route.planned, straightRoute(const [home, park]));

    await cubit.add(river);
    await cubit.move(1, const LatLng(48.16, 11.6));
    expect(routing.asked.last.waypoints, [
      home,
      const LatLng(48.16, 11.6),
      river,
    ]);

    await cubit.undo();
    expect(cubit.state.route.waypoints, [home, const LatLng(48.16, 11.6)]);
    expect(routing.asked, hasLength(4));

    await cubit.undo();
    expect(cubit.state.offered, isTrue);
    expect(cubit.state.route.waypoints, [home]);
    expect(cubit.state.route.planned, isNull);
    expect(routing.asked, hasLength(4));
    await cubit.close();
  });

  test('a waypoint pulled out of the line goes between the two around it, '
      'and any one is taken off (D59)', () async {
    final cubit = editor();
    await cubit.open();
    await cubit.add(home);
    await cubit.add(river);

    await cubit.insert(1, park);
    expect(cubit.state.route.waypoints, [home, park, river]);
    expect(routing.asked.last.waypoints, [home, park, river]);
    expect(cubit.state.route.planned, straightRoute(const [home, park, river]));

    await cubit.remove(0);
    expect(cubit.state.route.waypoints, [park, river]);
    expect(routing.asked.last.waypoints, [park, river]);

    await cubit.remove(1);
    expect(cubit.state.route.waypoints, [park]);
    expect(cubit.state.route.planned, isNull);
    expect(routing.asked, hasLength(3));
    await cubit.close();
  });

  test('the activity picks its profile, which the person can change and '
      'which plans again', () async {
    final cubit = editor();
    await cubit.open();
    await cubit.add(home);
    await cubit.add(park);

    await cubit.setActivity(Activity.cycling);
    expect(cubit.state.route.profile, RouteProfile.trekkingBike);
    expect(routing.asked.last.profile, RouteProfile.trekkingBike);

    await cubit.setProfile(RouteProfile.gravel);
    expect(cubit.state.route.activity, Activity.cycling);
    expect(routing.asked.last.profile, RouteProfile.gravel);
    await cubit.close();
  });

  test(
    'an answer to an earlier change is dropped once a later one is asked',
    () async {
      final cubit = editor(route: fresh.copyWithWaypoints(const [home]));
      await cubit.open();
      routing.held = true;

      final first = cubit.add(park);
      final second = cubit.add(river);
      routing.release();
      await Future.wait([first, second]);

      expect(cubit.state.planning, isFalse);
      expect(
        cubit.state.route.planned,
        straightRoute(const [home, park, river]),
      );
      await cubit.close();
    },
  );

  test('a refusal says why, and leaves no way planned to be kept', () async {
    final cubit = editor(route: fresh.copyWithWaypoints(const [home]));
    await cubit.open();
    cubit.rename('Into the lake');
    routing.refusal = RoutingRefusal.noRoute;

    await cubit.add(park);

    expect(cubit.state.refusal, RoutingRefusal.noRoute);
    expect(cubit.state.route.planned, isNull);
    expect(cubit.state.canSave, isFalse);

    routing.refusal = null;
    await cubit.move(1, river);
    expect(cubit.state.refusal, isNull);
    expect(cubit.state.canSave, isTrue);
    await cubit.close();
  });

  test('a route is kept once named and planned, and changed in place '
      'after', () async {
    final cubit = editor();
    await cubit.open();
    await cubit.add(home);
    await cubit.add(park);
    expect(cubit.state.canSave, isFalse);
    cubit.rename('  Park  ');

    expect(await cubit.save(), isTrue);
    final id = cubit.state.id!;
    expect((await routes.all()).single.content!.name, 'Park');

    await cubit.add(river);
    expect(await cubit.save(), isTrue);
    final kept = (await routes.all()).single;
    expect(kept.id, id);
    expect(kept.content!.waypoints, [home, park, river]);
    await cubit.close();
  });

  test('nothing is kept on a device that cannot seal', () async {
    final locked = TaygeteKeys(
      MemoryContentKeyGateway(),
      FakeContentCipher(),
      () async => null,
    );
    await locked.refresh();
    final cubit = RouteEditorCubit(
      RouteRepository.sealed(rows, locked),
      routing,
      route: RouteContent(
        name: 'Park',
        profile: RouteProfile.run,
        waypoints: const [home, park],
        planned: straightRoute(const [home, park]),
      ),
    );

    expect(await cubit.save(), isFalse);
    expect(rows.kept, isEmpty);
    await cubit.close();
    locked.dispose();
  });
}

extension on RouteContent {
  RouteContent copyWithWaypoints(List<LatLng> waypoints) => RouteContent(
    name: name,
    activity: activity,
    profile: profile,
    waypoints: waypoints,
  );
}
