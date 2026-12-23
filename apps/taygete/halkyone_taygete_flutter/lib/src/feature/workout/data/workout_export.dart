import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorded_workout.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/model/recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/fit_encoder.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_analysis.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/series_chunk.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';
import 'package:intl/intl.dart';
import 'package:xml/xml.dart';

/// The formats a workout goes out in (ADR 0030, D49), each with its file's
/// extension and media type.
enum ExportFormat(final String extension, final String mimeType) {
  gpx('gpx', 'application/gpx+xml'),
  tcx('tcx', 'application/vnd.garmin.tcx+xml'),
  fit('fit', 'application/vnd.ant.fit');

  /// Whether [track] can go out in it: GPX is a track's alone.
  bool takes(ExportTrack track) => this != gpx || track.located;
}

/// A sample as the formats write it: when, where (in 1e-7 degrees) and how
/// high (metres), how far it had gone (metres), the heart rate, the cadence
/// in turns a minute (a run's strides, half its steps; a row's strokes) and
/// the watts; [afterPause] where a pause came before it.
final class const ExportPoint({
  required final DateTime time,
  final int? latE7,
  final int? lonE7,
  final double? altitude,
  final double? metres,
  final int? bpm,
  final int? cadence,
  final int? watts,
  final bool afterPause = false,
});

/// A lap as the formats write it: a plan's step as run (D43), or the whole
/// workout without a plan.
final class const ExportLap({
  required final DateTime start,
  required final DateTime end,
  required final Duration movingTime,
  final int? metres,
  final StepKind? kind,
});

/// What a workout goes out as: its points, in order, its laps and its
/// pauses.
final class const ExportTrack({
  required final List<ExportPoint> points,
  required final List<ExportLap> laps,
  final List<PauseMark> pauses = const [],
}) {
  /// Whether it has a track on the map.
  bool get located => points.any((point) => point.latE7 != null);
}

/// [content] and its [series] as the formats write them: on a ride whose
/// distance is the wheel's (D49), the wheel's readings while moving with
/// its way, each with the precise fix taken since the one before, if any;
/// else the fixes precise enough taken while moving, as the saved distance
/// counts them; else the rower's frames; else the power meter's readings,
/// else the crank's; else the heart rates. Each with the heart rate of the
/// last 5 s, the cadence of the window it fell in (on foot, as strides),
/// a bike's crank cadence and watts of the last 5 s (D49), and the rower's
/// stroke rate and watts.
ExportTrack exportTrackOf(WorkoutContent content, List<SeriesChunk> series) {
  final recording = withBarometer(recordingOf(content, series));
  final heart = _Latest(
    [for (final rate in recording.heartRates) (rate.time, rate.bpm)],
    const Duration(seconds: 5),
  );
  final steps = _Next(
    [
      for (final chunk in series)
        if (chunk.kind == SeriesKind.cadence)
          for (final (i, time) in chunk.absoluteTimes.indexed)
            if (chunk.columns['spm']?[i] case final spm?) (time, spm),
    ]..sort((a, b) => a.$1.compareTo(b.$1)),
    cadenceWindow,
  );
  // A bike's crank and power meter (D49).
  final crank = _Latest(
    [for (final reading in recording.pedalling) (reading.time, reading.value)],
    const Duration(seconds: 5),
  );
  final power = _Latest(
    [for (final reading in recording.power) (reading.time, reading.value)],
    const Duration(seconds: 5),
  );
  int? cadenceAt(DateTime time) => switch (steps.at(time)) {
    final spm? => (spm / 2).round(),
    null => crank.at(time),
  };
  final points = <ExportPoint>[];
  if (rodeByWheel(recording)) {
    // The points' way the saved distance's: GPS's would fall short of it.
    final fixes = _movingFixes(recording);
    var nextFix = 0;
    for (final point in _wheelWay(recording)) {
      Fix? fix;
      while (nextFix < fixes.length &&
          !fixes[nextFix].fix.time.isAfter(point.time)) {
        fix = fixes[nextFix++].fix;
      }
      if (fix != null && point.time.difference(fix.time) > _freshFix) {
        fix = null;
      }
      points.add(
        ExportPoint(
          time: point.time,
          latE7: fix?.latE7,
          lonE7: fix?.lonE7,
          altitude: switch (fix?.altitudeCm) {
            final cm? => cm / 100,
            null => null,
          },
          metres: point.metres,
          bpm: heart.at(point.time),
          cadence: cadenceAt(point.time),
          watts: power.at(point.time),
          afterPause: point.afterPause,
        ),
      );
    }
  } else if (recording.fixes.isNotEmpty) {
    for (final point in _movingFixes(recording)) {
      final fix = point.fix;
      points.add(
        ExportPoint(
          time: fix.time,
          latE7: fix.latE7,
          lonE7: fix.lonE7,
          altitude: switch (fix.altitudeCm) {
            final cm? => cm / 100,
            null => null,
          },
          metres: point.metres,
          bpm: heart.at(fix.time),
          cadence: cadenceAt(fix.time),
          watts: power.at(fix.time),
          afterPause: point.afterPause,
        ),
      );
    }
  } else if (recording.rowing.isNotEmpty) {
    for (final sample in recording.rowing) {
      points.add(
        ExportPoint(
          time: sample.time,
          metres: sample.metres?.toDouble(),
          bpm: heart.at(sample.time),
          cadence: sample.strokeRate?.round(),
          watts: sample.watts,
        ),
      );
    }
  } else if (recording.power.isNotEmpty || recording.pedalling.isNotEmpty) {
    // A trainer without the wheel: the power meter's, else the crank's.
    final readings = recording.power.isNotEmpty
        ? recording.power
        : recording.pedalling;
    for (final reading in readings) {
      points.add(
        ExportPoint(
          time: reading.time,
          bpm: heart.at(reading.time),
          cadence: crank.at(reading.time),
          watts: power.at(reading.time),
        ),
      );
    }
  } else {
    for (final rate in recording.heartRates) {
      points.add(ExportPoint(time: rate.time, bpm: rate.bpm));
    }
  }
  final plan = content.plan;
  final laps = plan == null || plan.laps.isEmpty
      ? [
          ExportLap(
            start: content.startedAt,
            end: content.endedAt,
            movingTime:
                content.movingTime ??
                content.endedAt.difference(content.startedAt),
            metres: content.distanceMetres,
          ),
        ]
      : [
          for (final lap in plan.laps)
            ExportLap(
              start: lap.startedAt,
              end: lap.endedAt,
              movingTime: lap.movingTime,
              metres: lap.metres,
              kind: lap.step.kind,
            ),
        ];
  return ExportTrack(points: points, laps: laps, pauses: recording.pauses);
}

/// The file [content] goes out as in [format].
Uint8List exportOf(
  ExportFormat format,
  WorkoutContent content,
  ExportTrack track, {
  required String name,
}) => switch (format) {
  ExportFormat.gpx => utf8.encode(gpxOfWorkout(content, track, name: name)),
  ExportFormat.tcx => utf8.encode(tcxOf(content, track)),
  ExportFormat.fit => fitOf(content, track),
};

/// The file's name for [content] in [format]: `taygete-` and when it
/// started, in UTC.
String exportNameOf(WorkoutContent content, ExportFormat format) =>
    'taygete-'
    '${DateFormat('yyyyMMdd-HHmm').format(content.startedAt.toUtc())}'
    '.${format.extension}';

const _gpxTpx = 'http://www.garmin.com/xmlschemas/TrackPointExtension/v1';

/// [track] as GPX 1.1 named [name], a segment each piece between pauses,
/// the heart rate and the cadence in Garmin's TrackPointExtension.
String gpxOfWorkout(
  WorkoutContent content,
  ExportTrack track, {
  required String name,
}) {
  final builder = XmlBuilder()
    ..processing('xml', 'version="1.0" encoding="UTF-8"');
  void segment(List<ExportPoint> points) => builder.element(
    'trkseg',
    nest: () {
      for (final point in points) {
        builder.element(
          'trkpt',
          attributes: {
            'lat': (point.latE7! / 1e7).toStringAsFixed(7),
            'lon': (point.lonE7! / 1e7).toStringAsFixed(7),
          },
          nest: () {
            if (point.altitude case final altitude?) {
              builder.element('ele', nest: altitude.toStringAsFixed(1));
            }
            builder.element('time', nest: _time(point.time));
            if (point.bpm != null || point.cadence != null) {
              builder.element(
                'extensions',
                nest: () => builder.element(
                  'gpxtpx:TrackPointExtension',
                  nest: () {
                    if (point.bpm case final bpm?) {
                      builder.element('gpxtpx:hr', nest: '$bpm');
                    }
                    if (point.cadence case final cadence?) {
                      builder.element('gpxtpx:cad', nest: '$cadence');
                    }
                  },
                ),
              );
            }
          },
        );
      }
    },
  );

  builder.element(
    'gpx',
    attributes: {
      'version': '1.1',
      'creator': 'Taygete',
      'xmlns': 'http://www.topografix.com/GPX/1/1',
      'xmlns:gpxtpx': _gpxTpx,
    },
    nest: () {
      builder.element(
        'metadata',
        nest: () {
          builder
            ..element('name', nest: name)
            ..element('time', nest: _time(content.startedAt));
        },
      );
      builder.element(
        'trk',
        nest: () {
          // The schema's order: name, cmt, desc, src, link, number, type.
          builder.element('name', nest: name);
          if (content.notes case final notes?) {
            builder.element('desc', nest: notes);
          }
          builder.element('type', nest: content.activity.name);
          final located = [
            for (final point in track.points)
              if (point.latE7 != null && point.lonE7 != null) point,
          ];
          var piece = <ExportPoint>[];
          for (final point in located) {
            if (point.afterPause && piece.isNotEmpty) {
              segment(piece);
              piece = [];
            }
            piece.add(point);
          }
          if (piece.isNotEmpty) {
            segment(piece);
          }
        },
      );
    },
  );
  return builder.buildDocument().toXmlString(pretty: true);
}

const _tcx = 'http://www.garmin.com/xmlschemas/TrainingCenterDatabase/v2';
const _tcxExtension = 'http://www.garmin.com/xmlschemas/ActivityExtension/v2';

/// [track] as TCX (Garmin's TrainingCenterDatabase v2): a lap each, its
/// points those taken while it ran, with the elements in the schema's
/// order; a run's cadence as `RunCadence`, a ride's and a row's as
/// `Cadence`, the watts in the activity extension.
String tcxOf(WorkoutContent content, ExportTrack track) {
  final builder = XmlBuilder()
    ..processing('xml', 'version="1.0" encoding="UTF-8"');
  final onFoot = switch (content.activity) {
    Activity.running || Activity.walking || Activity.hiking => true,
    _ => false,
  };
  void trackpoint(ExportPoint point) => builder.element(
    'Trackpoint',
    nest: () {
      builder.element('Time', nest: _time(point.time));
      if ((point.latE7, point.lonE7) case (final lat?, final lon?)) {
        builder.element(
          'Position',
          nest: () {
            builder
              ..element('LatitudeDegrees', nest: (lat / 1e7).toStringAsFixed(7))
              ..element(
                'LongitudeDegrees',
                nest: (lon / 1e7).toStringAsFixed(7),
              );
          },
        );
      }
      if (point.altitude case final altitude?) {
        builder.element('AltitudeMeters', nest: altitude.toStringAsFixed(1));
      }
      if (point.metres case final metres?) {
        builder.element('DistanceMeters', nest: metres.toStringAsFixed(1));
      }
      if (point.bpm case final bpm?) {
        builder.element(
          'HeartRateBpm',
          nest: () => builder.element('Value', nest: '$bpm'),
        );
      }
      if (point.cadence case final cadence? when !onFoot) {
        builder.element('Cadence', nest: '${cadence.clamp(0, 254)}');
      }
      final runCadence = onFoot ? point.cadence : null;
      if (runCadence != null || point.watts != null) {
        builder.element(
          'Extensions',
          nest: () => builder.element(
            'TPX',
            attributes: {'xmlns': _tcxExtension},
            nest: () {
              // The schema's order: Speed, RunCadence, Watts.
              if (runCadence != null) {
                builder.element(
                  'RunCadence',
                  nest: '${runCadence.clamp(0, 254)}',
                );
              }
              if (point.watts case final watts?) {
                builder.element('Watts', nest: '$watts');
              }
            },
          ),
        );
      }
    },
  );

  builder.element(
    'TrainingCenterDatabase',
    attributes: {'xmlns': _tcx},
    nest: () => builder.element(
      'Activities',
      nest: () => builder.element(
        'Activity',
        attributes: {
          'Sport': switch (content.activity) {
            Activity.running => 'Running',
            Activity.cycling || Activity.indoorCycling => 'Biking',
            _ => 'Other',
          },
        },
        nest: () {
          builder.element('Id', nest: _time(content.startedAt));
          for (final (index, lap) in track.laps.indexed) {
            final last = index == track.laps.length - 1;
            final points = [
              for (final point in track.points)
                if (!point.time.isBefore(lap.start) &&
                    (last
                        ? !point.time.isAfter(lap.end)
                        : point.time.isBefore(lap.end)))
                  point,
            ];
            final rates = [for (final point in points) ?point.bpm];
            builder.element(
              'Lap',
              attributes: {'StartTime': _time(lap.start)},
              nest: () {
                builder
                  ..element(
                    'TotalTimeSeconds',
                    nest: (lap.movingTime.inMilliseconds / 1000)
                        .toStringAsFixed(1),
                  )
                  ..element('DistanceMeters', nest: '${lap.metres ?? 0}')
                  ..element('Calories', nest: '0');
                if (rates.isNotEmpty) {
                  builder
                    ..element(
                      'AverageHeartRateBpm',
                      nest: () => builder.element(
                        'Value',
                        nest:
                            '${(rates.reduce((a, b) => a + b) / rates.length).round()}',
                      ),
                    )
                    ..element(
                      'MaximumHeartRateBpm',
                      nest: () => builder.element(
                        'Value',
                        nest: '${rates.reduce((a, b) => a > b ? a : b)}',
                      ),
                    );
                }
                builder
                  ..element(
                    'Intensity',
                    nest: lap.kind == StepKind.recovery ? 'Resting' : 'Active',
                  )
                  ..element('TriggerMethod', nest: 'Manual');
                if (points.isNotEmpty) {
                  builder.element(
                    'Track',
                    nest: () => points.forEach(trackpoint),
                  );
                }
              },
            );
          }
          if (content.notes case final notes?) {
            builder.element('Notes', nest: notes);
          }
          builder.element(
            'Creator',
            attributes: {
              'xsi:type': 'Device_t',
              'xmlns:xsi': 'http://www.w3.org/2001/XMLSchema-instance',
            },
            nest: () {
              builder
                ..element('Name', nest: 'Taygete')
                ..element('UnitId', nest: '0')
                ..element('ProductID', nest: '0')
                ..element(
                  'Version',
                  nest: () {
                    builder
                      ..element('VersionMajor', nest: '0')
                      ..element('VersionMinor', nest: '0');
                  },
                );
            },
          );
        },
      ),
    ),
  );
  return builder.buildDocument().toXmlString(pretty: true);
}

String _time(DateTime time) =>
    '${time.toUtc().toIso8601String().split('.').first}Z';

/// The fixes precise enough taken while moving, with the distance up to
/// each, as the saved distance counts it, and whether a pause came before.
List<({Fix fix, double metres, bool afterPause})> _movingFixes(
  Recording recording,
) {
  final pauses = recording.pauses;
  final points = <({Fix fix, double metres, bool afterPause})>[];
  var next = 0;
  var paused = false;
  var broken = false;
  var metres = 0.0;
  for (final fix in recording.fixes) {
    while (next < pauses.length && !pauses[next].time.isAfter(fix.time)) {
      paused = pauses[next++].paused;
      broken = true;
    }
    if (paused || fix.accuracyCm > maxAccuracyCm) {
      continue;
    }
    final last = points.lastOrNull;
    if (last != null && !broken) {
      metres += metresBetween(last.fix, fix);
    }
    points.add((fix: fix, metres: metres, afterPause: broken && last != null));
    broken = false;
  }
  return points;
}

/// How old a fix may be to place a reading of the wheel.
const _freshFix = Duration(seconds: 5);

/// The wheel's readings while moving (D49), with its metres up to each, as
/// the saved distance counts them (`wheelMetresOf`: its growth while not
/// paused, by its circumference), and whether a pause came before.
List<({DateTime time, double metres, bool afterPause})> _wheelWay(
  Recording recording,
) {
  final mm = recording.wheelMm ?? 0;
  final pauses = recording.pauses;
  final points = <({DateTime time, double metres, bool afterPause})>[];
  var next = 0;
  var paused = false;
  var broken = false;
  int? before;
  var turns = 0;
  for (final reading in recording.wheel) {
    while (next < pauses.length && !pauses[next].time.isAfter(reading.time)) {
      paused = pauses[next++].paused;
      broken = true;
    }
    if (before != null && !paused && reading.value > before) {
      turns += reading.value - before;
    }
    before = reading.value;
    if (paused) {
      continue;
    }
    points.add((
      time: reading.time,
      metres: turns * mm / 1000,
      afterPause: broken && points.isNotEmpty,
    ));
    broken = false;
  }
  return points;
}

/// The latest of timed values at or before a time, no older than [_fresh];
/// asked in time order.
class _Latest(final List<(DateTime, int)> _values, final Duration _fresh) {
  var _next = 0;

  int? at(DateTime time) {
    while (_next < _values.length && !_values[_next].$1.isAfter(time)) {
      _next++;
    }
    if (_next == 0) {
      return null;
    }
    final (at, value) = _values[_next - 1];
    return time.difference(at) <= _fresh ? value : null;
  }
}

/// The first of timed values at or after a time, no further than [_window]:
/// a cadence counts the steps of the window before its time; asked in time
/// order.
class _Next(final List<(DateTime, int)> _values, final Duration _window) {
  var _next = 0;

  int? at(DateTime time) {
    while (_next < _values.length && _values[_next].$1.isBefore(time)) {
      _next++;
    }
    if (_next == _values.length) {
      return null;
    }
    final (at, value) = _values[_next];
    return at.difference(time) <= _window ? value : null;
  }
}
