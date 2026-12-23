import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/route_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';
import 'package:latlong2/latlong.dart';

/// A route's payload (ADR 0030, D44): versioned JSON, its points to a
/// micro-degree and its elevations to a decimetre, delta-coded, gzipped.
void main() {
  const route = RouteContent(
    name: 'Along the Isar',
    activity: Activity.running,
    profile: RouteProfile.run,
    waypoints: [LatLng(48.137154, 11.576124), LatLng(48.1201, 11.5832)],
    planned: RouteGeometry(
      points: [
        LatLng(48.137154, 11.576124),
        LatLng(48.13, 11.58),
        LatLng(48.1201, 11.5832),
      ],
      elevations: [519.5, 517.25, 512],
      distanceMetres: 2050,
      ascentMetres: 3,
      descentMetres: 10,
      hints: [
        TurnHint(index: 1, kind: TurnKind.slightRight, metres: 1200, angle: 20),
        TurnHint(
          index: 2,
          kind: TurnKind.roundabout,
          exit: 2,
          metres: 0,
          angle: -90,
        ),
      ],
      stretches: [
        RouteStretch(metres: 1200, surface: 'asphalt', highway: 'cycleway'),
        RouteStretch(metres: 850, highway: 'path'),
      ],
    ),
  );

  test('a route comes back as it went, to a micro-degree and a decimetre', () {
    final back = decodeRoute(encodeRoute(route))!;

    expect(back.name, route.name);
    expect(back.activity, Activity.running);
    expect(back.profile, RouteProfile.run);
    expect(back.waypoints, route.waypoints);
    expect(back.planned!.points, route.planned!.points);
    expect(back.planned!.elevations, [519.5, 517.3, 512]);
    expect(back.planned!.distanceMetres, 2050);
    expect(back.planned!.ascentMetres, 3);
    expect(back.planned!.descentMetres, 10);
    expect(back.planned!.hints, route.planned!.hints);
    expect(back.planned!.stretches, route.planned!.stretches);
  });

  test('a route not planned yet keeps its waypoints alone', () {
    const drawn = RouteContent(
      name: 'Loop',
      profile: RouteProfile.gravel,
      waypoints: [LatLng(48, 11)],
    );

    expect(decodeRoute(encodeRoute(drawn)), drawn);
  });

  test('a payload is gzipped JSON with its schema', () {
    final json = jsonDecode(
      utf8.decode(
        GZipCodec().decode(
          Uint8List.sublistView(encodeRoute(route)),
        ),
      ),
    ) as Map<String, Object?>;

    expect(json['schemaVersion'], routeSchemaVersion);
  });

  ByteData payloadOf(Map<String, Object?> json) => ByteData.sublistView(
    Uint8List.fromList(GZipCodec().encode(utf8.encode(jsonEncode(json)))),
  );

  test(
    'one of a newer schema, a blank one or one unreadable reads as none',
    () {
      expect(
        decodeRoute(payloadOf({'schemaVersion': routeSchemaVersion + 1})),
        isNull,
      );
      expect(decodeRoute(ByteData(0)), isNull);
      expect(
        decodeRoute(ByteData.sublistView(Uint8List.fromList([1, 2]))),
        isNull,
      );
    },
  );

  test('an unknown profile is the activity’s, an unknown turn left out', () {
    final back = decodeRoute(
      payloadOf({
        'schemaVersion': 1,
        'name': 'Ride',
        'activity': 'cycling',
        'profile': 'tandem',
        'waypoints': {
          'lat': [48000000, 1000],
          'lon': [11000000, 1000],
        },
        'planned': {
          'lat': [48000000, 1000],
          'lon': [11000000, 1000],
          'ele': <int>[],
          'distance': 150,
          'hints': [
            {'index': 1, 'kind': 'teleport', 'metres': 0},
            {'index': 1, 'kind': 'left', 'metres': 0},
          ],
        },
      }),
    )!;

    expect(back.profile, RouteProfile.trekkingBike);
    expect(back.planned!.hints, [
      const TurnHint(index: 1, kind: TurnKind.left, metres: 0),
    ]);
    expect(back.planned!.points.last, const LatLng(48.001, 11.001));
  });
}
