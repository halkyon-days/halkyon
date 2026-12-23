import 'package:flutter/painting.dart';
import 'package:latlong2/latlong.dart';

/// How high the round buttons over a workout's map stand (ADR 0030, D63):
/// the app bar's height, which they turn into.
const trackButtonsHeight = 56.0;

/// The margin kept around the track where it is fitted.
const trackFitMargin = 32.0;

/// How much of the map a track is fitted into at least, however far the
/// sheet is pulled up.
const minimumTrackRoom = 96.0;

/// From how far up the sheet is pulled (of the page's height) the round
/// buttons over the map fold into the app bar.
const trackBarFrom = 0.85;

/// Over how much of the page's height, below the highest it goes, the
/// sheet's top corners square off and its handle goes (D65).
const trackSquareOver = 0.06;

/// The room left around the track on a map [view] large (D63): below the
/// status bar ([top]) and the buttons, above the sheet covering [covered]
/// of its foot, with [trackFitMargin] around; never less than
/// [minimumTrackRoom] high, the sheet's side giving way.
EdgeInsets trackFitPadding({
  required Size view,
  required double top,
  required double covered,
}) {
  final above = top + trackButtonsHeight + trackFitMargin;
  final below = covered + trackFitMargin;
  final most = view.height - above - minimumTrackRoom;
  return EdgeInsets.fromLTRB(
    trackFitMargin,
    above,
    trackFitMargin,
    below.clamp(0, most < 0 ? 0 : most),
  );
}

/// A camera: where it looks and how close.
typedef CameraAt = ({LatLng center, double zoom});

/// The camera [t] (0 to 1) of the way from [from] to [to], as the map moves
/// to fit the track anew once the sheet settles.
CameraAt cameraBetween(CameraAt from, CameraAt to, double t) => switch (t) {
  <= 0 => from,
  >= 1 => to,
  _ => (
    center: LatLng(
      from.center.latitude + (to.center.latitude - from.center.latitude) * t,
      from.center.longitude + (to.center.longitude - from.center.longitude) * t,
    ),
    zoom: from.zoom + (to.zoom - from.zoom) * t,
  ),
};

/// How far the app bar has come in (0 to 1) with the sheet pulled up to
/// [extent] of the page: none below [trackBarFrom], all at the top.
double barShown(double extent) =>
    ((extent - trackBarFrom) / (1 - trackBarFrom)).clamp(0, 1).toDouble();

/// How far the sheet has squared off (0 to 1) pulled up to [extent] of the
/// page, [highest] the most it goes (D65): none until [trackSquareOver]
/// below it, all at it.
double sheetSquared(double extent, double highest) =>
    (1 + (extent - highest) / trackSquareOver).clamp(0, 1).toDouble();
