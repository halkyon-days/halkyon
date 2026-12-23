import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/route_analysis.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/routing_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/widget/workout_texts.dart';

/// A profile, as the app names it.
String profileName(AppLocalizations l10n, RouteProfile profile) =>
    switch (profile) {
      RouteProfile.run => l10n.routeProfileRun,
      RouteProfile.hike => l10n.routeProfileHike,
      RouteProfile.roadBike => l10n.routeProfileRoadBike,
      RouteProfile.trekkingBike => l10n.routeProfileTrekkingBike,
      RouteProfile.gravel => l10n.routeProfileGravel,
      RouteProfile.mtb => l10n.routeProfileMtb,
    };

/// A kind of surface, as the app names it.
String surfaceName(AppLocalizations l10n, SurfaceKind kind) => switch (kind) {
  SurfaceKind.paved => l10n.surfacePaved,
  SurfaceKind.compacted => l10n.surfaceCompacted,
  SurfaceKind.gravel => l10n.surfaceGravel,
  SurfaceKind.natural => l10n.surfaceNatural,
  SurfaceKind.unknown => l10n.surfaceUnknown,
};

/// Why no way was planned, as the planner says it.
String refusalText(AppLocalizations l10n, RoutingRefusal refusal) =>
    switch (refusal) {
      RoutingRefusal.off => l10n.routeNotOffered,
      RoutingRefusal.invalid => l10n.routeRefusedInvalid,
      RoutingRefusal.tooOften => l10n.routeRefusedTooOften,
      RoutingRefusal.noRoute => l10n.routeRefusedNoRoute,
      RoutingRefusal.unreachable => l10n.routeRefusedUnreachable,
    };

/// A route in the list: its distance and climb, or its profile while it has
/// no way planned.
String routeSummary(AppLocalizations l10n, String locale, RouteContent route) =>
    switch (route.planned) {
      final planned? => l10n.routeSummary(
        distanceText(l10n, locale, planned.distanceMetres),
        l10n.routeAscent(planned.ascentMetres),
      ),
      null => profileName(l10n, route.profile),
    };
