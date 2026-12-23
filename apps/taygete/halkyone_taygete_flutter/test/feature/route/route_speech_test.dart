import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations_de.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations_en.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/route_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/widget/route_speech.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';
import 'package:latlong2/latlong.dart';

/// What the recorder is handed to follow a route (ADR 0030, D45): its
/// points, its turns with what is said, how far ahead, and the words off it.
void main() {
  final en = AppLocalizationsEn();
  const route = RouteContent(
    name: 'Park',
    profile: RouteProfile.run,
    waypoints: [LatLng(50, 10), LatLng(50.01, 10.01)],
    planned: RouteGeometry(
      points: [
        LatLng(50, 10),
        LatLng(50.005, 10),
        LatLng(50.005, 10.005),
        LatLng(50.01, 10.01),
      ],
      distanceMetres: 1700,
      hints: [
        TurnHint(index: 1, kind: TurnKind.right, metres: 360),
        TurnHint(index: 2, kind: TurnKind.beeline, metres: 600),
        TurnHint(index: 3, kind: TurnKind.roundabout, exit: 2, metres: 0),
      ],
    ),
  );

  test('on foot, its points in turn, its turns told 50 m ahead, a beeline '
      'not told; the route itself kept for the file', () {
    final json = recorderRouteOf(en, 'en', route, Activity.running);

    expect(json['points'], [50, 10, 50.005, 10, 50.005, 10.005, 50.01, 10.01]);
    expect(json['lead'], 50);
    expect(json['turns'], [
      {'index': 1, 'say': 'In 50 metres: Turn right'},
      {'index': 3, 'say': 'In 50 metres: At the roundabout, take exit 2'},
    ]);
    expect(json['locale'], 'en');
    expect(
      decodeRoute(
        ByteData.sublistView(base64Decode(json['route']! as String)),
      ),
      route,
    );
  });

  test('by bike, 100 m ahead; the words off the route keep their places '
      'for the recorder, in the app language', () {
    final json = recorderRouteOf(
      AppLocalizationsDe(),
      'de',
      route,
      Activity.cycling,
    );

    expect(json['lead'], 100);
    expect(
      (json['turns']! as List).first,
      {'index': 1, 'say': 'In 100 Metern: Rechts abbiegen'},
    );
    final say = json['say']! as Map<String, Object?>;
    expect(say['off'], contains('{metres}'));
    expect(say['off'], contains('{direction}'));
    expect(say['directions'], hasLength(8));
  });
}
