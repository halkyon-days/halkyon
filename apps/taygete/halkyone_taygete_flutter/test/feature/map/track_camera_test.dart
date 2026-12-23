import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/data/track_camera.dart';
import 'package:latlong2/latlong.dart';

/// Where a workout's track is fitted on its page (ADR 0030, D63): into the
/// map left free above the sheet and below the buttons, and how the camera
/// moves there.
void main() {
  group('the room the track is fitted into', () {
    test('clear of the buttons on top and of the sheet below, a margin '
        'around', () {
      final padding = trackFitPadding(
        view: const Size(400, 800),
        top: 24,
        covered: 440,
      );
      expect(padding.top, 24 + 56 + 32);
      expect(padding.bottom, 440 + 32);
      expect(padding.left, 32);
      expect(padding.right, 32);
    });

    test(
      'the sheet pulled down: the map is larger, the track fitted lower',
      () {
        final up = trackFitPadding(
          view: const Size(400, 800),
          top: 24,
          covered: 440,
        );
        final down = trackFitPadding(
          view: const Size(400, 800),
          top: 24,
          covered: 120,
        );
        expect(down.bottom, lessThan(up.bottom));
        expect(down.top, up.top);
      },
    );

    test(
      'a sheet covering nearly all of it still leaves the track a strip',
      () {
        final padding = trackFitPadding(
          view: const Size(400, 800),
          top: 24,
          covered: 780,
        );
        expect(
          800 - padding.top - padding.bottom,
          greaterThanOrEqualTo(minimumTrackRoom),
        );
        expect(padding.bottom, greaterThanOrEqualTo(0));
      },
    );
  });

  group('the camera on its way', () {
    const from = (center: LatLng(47.5, 9.6), zoom: 12.0);
    const to = (center: LatLng(47.6, 9.8), zoom: 14.0);

    test('starts where it was and ends where it goes', () {
      expect(cameraBetween(from, to, 0), from);
      expect(cameraBetween(from, to, 1), to);
    });

    test('halfway, halfway in place and zoom', () {
      final half = cameraBetween(from, to, 0.5);
      expect(half.center.latitude, closeTo(47.55, 1e-9));
      expect(half.center.longitude, closeTo(9.7, 1e-9));
      expect(half.zoom, 13);
    });
  });

  group('the sheet', () {
    test('folds the round button into the bar over its last stretch', () {
      expect(barShown(0.55), 0);
      expect(barShown(trackBarFrom), 0);
      expect(barShown(1), 1);
      expect(barShown((trackBarFrom + 1) / 2), closeTo(0.5, 1e-9));
    });

    test('squares off over the last 6 % below the highest it goes (D65)', () {
      expect(sheetSquared(0.55, 0.9), 0);
      expect(sheetSquared(0.84, 0.9), 0);
      expect(sheetSquared(0.87, 0.9), closeTo(0.5, 1e-9));
      expect(sheetSquared(0.9, 0.9), 1);
      expect(sheetSquared(0.95, 0.9), 1);
    });
  });
}
