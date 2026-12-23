import 'dart:convert';

import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/route_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';
import 'package:latlong2/latlong.dart';

/// How far before a turn it is told (D45): on a bike sooner, as it comes
/// faster.
int turnLeadMetres(Activity activity) =>
    activity == Activity.cycling ? 100 : 50;

/// [route] as the recorder follows it (ADR 0030, D45) while recording
/// [activity], in the app's language [locale] (a BCP 47 tag): `route`, its
/// payload (base64), which the recording file keeps; `points`, its way's
/// latitudes and longitudes in turn; `turns`, each with its point's index
/// and what is said ahead of it, those that aren't turns (BRouter's
/// beelines and off-route marks) left out; `lead`, how far ahead; `say`,
/// the words off the route, `{metres}` and `{direction}` for the recorder
/// to fill in (one of `directions`, from north on, clockwise), back on it
/// and at its end.
Map<String, Object?> recorderRouteOf(
  AppLocalizations l10n,
  String locale,
  RouteContent route,
  Activity activity,
) {
  final planned = route.planned;
  final lead = turnLeadMetres(activity);
  return {
    'route': base64Encode(encodeRoute(route).buffer.asUint8List()),
    'points': [
      for (final point in planned?.points ?? const <LatLng>[]) ...[
        point.latitude,
        point.longitude,
      ],
    ],
    'turns': [
      for (final hint in planned?.hints ?? const <TurnHint>[])
        if (turnText(l10n, hint) case final turn?)
          {'index': hint.index, 'say': l10n.routeSayIn(lead, turn)},
    ],
    'lead': lead,
    'locale': locale,
    'say': {
      'off': l10n.routeSayOff('{metres}', '{direction}'),
      'on': l10n.routeSayOn,
      'arrived': l10n.routeSayArrived,
      'directions': directionNames(l10n),
    },
  };
}

/// The eight directions, from north on, clockwise: "to the north-east".
List<String> directionNames(AppLocalizations l10n) => [
  l10n.directionNorth,
  l10n.directionNorthEast,
  l10n.directionEast,
  l10n.directionSouthEast,
  l10n.directionSouth,
  l10n.directionSouthWest,
  l10n.directionWest,
  l10n.directionNorthWest,
];

/// The direction of [bearing], in degrees from north.
String directionName(AppLocalizations l10n, int bearing) =>
    directionNames(l10n)[((bearing % 360 + 22) ~/ 45) % 8];

/// What [hint] says to do: "Turn left"; null for what isn't a turn.
String? turnText(AppLocalizations l10n, TurnHint hint) => switch (hint.kind) {
  TurnKind.straight => l10n.turnStraight,
  TurnKind.left => l10n.turnLeft,
  TurnKind.slightLeft => l10n.turnSlightLeft,
  TurnKind.sharpLeft => l10n.turnSharpLeft,
  TurnKind.right => l10n.turnRight,
  TurnKind.slightRight => l10n.turnSlightRight,
  TurnKind.sharpRight => l10n.turnSharpRight,
  TurnKind.keepLeft => l10n.turnKeepLeft,
  TurnKind.keepRight => l10n.turnKeepRight,
  TurnKind.uTurnLeft ||
  TurnKind.uTurnRight ||
  TurnKind.uTurn => l10n.turnAround,
  TurnKind.roundabout ||
  TurnKind.roundaboutLeft => l10n.turnRoundabout(hint.exit),
  TurnKind.exitLeft => l10n.turnExitLeft,
  TurnKind.exitRight => l10n.turnExitRight,
  TurnKind.offRoute || TurnKind.beeline => null,
};
