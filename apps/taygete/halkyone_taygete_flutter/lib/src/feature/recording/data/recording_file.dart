import 'dart:convert';
import 'dart:developer';
import 'dart:typed_data';

import 'package:halkyone_taygete_flutter/src/feature/plan/data/plan_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/model/recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/route_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// The version of the recording file this app writes and reads.
const recordingFileVersion = 1;

/// The recording file's first word, which says what it is.
const recordingFileMagic = 'taygete-recording';

/// The recording [text] holds (ADR 0030, D18), as the recorder appends it, a
/// line each, its fields apart by spaces, times in UTC milliseconds:
///
/// ```text
/// taygete-recording 1 <activity> <started>
/// p <time> <lat e7> <lon e7> <accuracy cm> <altitude cm or ->
/// h <time> <bpm>
/// s <time>
/// b <time> <the air's pressure, in tenths of a pascal>
/// pause <time> auto|manual
/// resume <time> auto|manual
/// strap <time> connecting|connected|lost
/// r <time> <stroke rate or -> <strokes or -> <metres or -> <watts or ->
/// rower <time> connecting|connected|lost
/// w <time> <the wheel's revolutions since its first frame>
/// c <time> <the crank's turns a minute>
/// pw <time> <watts>
/// csc <time> connecting|connected|lost
/// power <time> connecting|connected|lost
/// wheelsize <time> <the wheel's circumference, mm>
/// loop <time> connecting|connected|lost
/// plan <time> <the plan's payload, JSON>
/// step <time> <its index in the plan's run>|done
/// route <time> <the route's payload, base64>
/// guide <time> next|turn <the route's hint>
/// guide <time> off <metres> <bearing>
/// guide <time> on|arrived
/// end <time>
/// ```
///
/// A last line without its line break was cut short as it was written, and
/// is dropped; a line it can't read is skipped. Null where the header is
/// missing, of a newer version or names an activity this app doesn't know.
Recording? readRecording(String text) {
  // What follows the last line break is a line cut short, or nothing.
  final lines = text.split('\n')..removeLast();
  final reader = RecordingReader();
  lines.forEach(reader.add);
  return reader.recording;
}

/// A recording file read a line at a time as the recorder appends it, as
/// [readRecording] reads it whole: what shows while it records takes in
/// only the lines new since it last looked.
final class RecordingReader() {
  /// The file's activity and start once its header was read; null before,
  /// or where it can't be read.
  (Activity, DateTime)? _header;

  /// Whether its first line was read.
  var _started = false;

  /// The lines taken in while the header is missing, kept for [recover]:
  /// an app listening before the recorder began may have been handed none
  /// (ADR 0030, D65).
  final _headless = <String>[];

  final _fixes = <Fix>[];
  final _heartRates = <HeartRate>[];
  final _steps = <DateTime>[];
  final _pauses = <PauseMark>[];
  final _pressures = <Pressure>[];
  final _straps = <LinkMark>[];
  final _loops = <LinkMark>[];
  final _rowing = <RowingSample>[];
  final _rowers = <LinkMark>[];
  final _wheel = <Reading>[];
  final _pedalling = <Reading>[];
  final _power = <Reading>[];
  final _speedSensors = <LinkMark>[];
  final _powerMeters = <LinkMark>[];
  int? _wheelMm;
  PlanContent? _plan;
  int? _planMaxHeartRate;
  final _planSteps = <StepMark>[];
  RouteContent? _route;
  final _guidance = <GuideMark>[];
  DateTime? _endedAt;

  /// Takes in [line], whole and without its line break.
  void add(String line) {
    if (!_started) {
      _started = true;
      _header = _headerOf(line);
      if (_header == null) {
        _headless.add(line);
      }
      return;
    }
    if (_header == null) {
      _headless.add(line);
      return;
    }
    final fields = line.split(' ');
    final time = fields.length > 1 ? _time(fields[1]) : null;
    if (time == null) {
      return;
    }
    if (fields.first == 'plan' && fields.length > 2) {
      // Its JSON may hold spaces: all after the time.
      final json = line.substring('plan '.length + fields[1].length + 1);
      _plan = decodePlan(ByteData.sublistView(utf8.encode(json)));
      _planMaxHeartRate = switch (_jsonOf(json)) {
        {'maxHeartRate': final int max} => max,
        _ => null,
      };
      return;
    }
    switch (fields) {
      case ['route', _, final payload]:
        _route = _routeOf(payload);
      case ['guide', _, final kind, final index]
          when kind == 'next' || kind == 'turn':
        if (int.tryParse(index) case final index? when index >= 0) {
          _guidance.add(
            GuideMark(
              time: time,
              kind: kind == 'next' ? GuideKind.next : GuideKind.turn,
              index: index,
            ),
          );
        }
      case ['guide', _, 'off', final metres, final bearing]:
        if ((int.tryParse(metres), int.tryParse(bearing)) case (
          final metres?,
          final bearing?,
        )) {
          _guidance.add(
            GuideMark(
              time: time,
              kind: GuideKind.off,
              metres: metres,
              bearing: bearing,
            ),
          );
        }
      case ['guide', _, 'on']:
        _guidance.add(GuideMark(time: time, kind: GuideKind.on));
      case ['guide', _, 'arrived']:
        _guidance.add(GuideMark(time: time, kind: GuideKind.arrived));
      case ['step', _, 'done']:
        _planSteps.add(StepMark(time: time));
      case ['step', _, final index]:
        if (int.tryParse(index) case final index? when index >= 0) {
          _planSteps.add(StepMark(time: time, index: index));
        }
      case ['p', _, final lat, final lon, final accuracy, final altitude]:
        final (latE7, lonE7, accuracyCm) = (
          int.tryParse(lat),
          int.tryParse(lon),
          int.tryParse(accuracy),
        );
        if (latE7 != null && lonE7 != null && accuracyCm != null) {
          _fixes.add(
            Fix(
              time: time,
              latE7: latE7,
              lonE7: lonE7,
              accuracyCm: accuracyCm,
              altitudeCm: int.tryParse(altitude),
            ),
          );
        }
      case ['h', _, final bpm]:
        if (int.tryParse(bpm) case final bpm?) {
          _heartRates.add(HeartRate(time: time, bpm: bpm));
        }
      case ['s', _]:
        _steps.add(time);
      case ['b', _, final decipascals]:
        if (int.tryParse(decipascals) case final decipascals?) {
          _pressures.add(Pressure(time: time, decipascals: decipascals));
        }
      case [final mark, _, final by]
          when (mark == 'pause' || mark == 'resume') &&
              (by == 'auto' || by == 'manual'):
        _pauses.add(
          PauseMark(time: time, paused: mark == 'pause', auto: by == 'auto'),
        );
      case [final link, _, final name]
          when const {'strap', 'rower', 'loop', 'csc', 'power'}.contains(
            link,
          ):
        if (LinkState.values.asNameMap()[name] case final state?) {
          (switch (link) {
            'strap' => _straps,
            'loop' => _loops,
            'csc' => _speedSensors,
            'power' => _powerMeters,
            _ => _rowers,
          }).add(LinkMark(time: time, state: state));
        }
      case ['wheelsize', _, final mm]:
        _wheelMm = int.tryParse(mm) ?? _wheelMm;
      case [final kind, _, final value]
          when kind == 'w' || kind == 'c' || kind == 'pw':
        if (int.tryParse(value) case final value?) {
          (switch (kind) {
            'w' => _wheel,
            'c' => _pedalling,
            _ => _power,
          }).add(Reading(time: time, value: value));
        }
      case ['r', _, final rate, final strokes, final metres, final watts]:
        _rowing.add(
          RowingSample(
            time: time,
            strokeRate: double.tryParse(rate),
            strokes: int.tryParse(strokes),
            metres: int.tryParse(metres),
            watts: int.tryParse(watts),
          ),
        );
      case ['end', _]:
        _endedAt = time;
    }
  }

  /// Whether lines came but no header before them, which [recover] may
  /// take from the file.
  bool get headless => _header == null && _headless.isNotEmpty;

  /// Takes [header], the file's first line, where the lines came without it
  /// (D65), and reads the lines kept since as following it; nothing where it
  /// has its header, or [header] is none it reads.
  void recover(String header) {
    if (_header != null) {
      return;
    }
    final read = _headerOf(header);
    if (read == null) {
      return;
    }
    _header = read;
    final kept = [..._headless];
    _headless.clear();
    for (final line in kept) {
      // A header it couldn't read came first; the file's own is the one.
      if (!line.startsWith(recordingFileMagic)) {
        add(line);
      }
    }
  }

  /// The recording read so far: null where the header is missing, of a
  /// newer version or names an activity this app doesn't know.
  Recording? get recording {
    final header = _header;
    if (header == null) {
      return null;
    }
    final (activity, startedAt) = header;
    // Copies: the reader goes on taking lines in.
    return Recording(
      activity: activity,
      startedAt: startedAt,
      fixes: [..._fixes],
      heartRates: [..._heartRates],
      steps: [..._steps],
      pauses: [..._pauses],
      pressures: [..._pressures],
      straps: [..._straps],
      loops: [..._loops],
      rowing: [..._rowing],
      rowers: [..._rowers],
      wheel: [..._wheel],
      pedalling: [..._pedalling],
      power: [..._power],
      speedSensors: [..._speedSensors],
      powerMeters: [..._powerMeters],
      wheelMm: _wheelMm,
      plan: _plan,
      planSteps: [..._planSteps],
      planMaxHeartRate: _planMaxHeartRate,
      route: _route,
      guidance: [..._guidance],
      endedAt: _endedAt,
    );
  }

  static (Activity, DateTime)? _headerOf(String line) {
    if (line.split(' ') case [
      recordingFileMagic,
      final version,
      final activityName,
      final started,
    ]) {
      final activity = Activity.values.asNameMap()[activityName];
      final startedAt = _time(started);
      if (int.tryParse(version) != recordingFileVersion ||
          activity == null ||
          startedAt == null) {
        log('A recording not read: $version, $activityName', name: 'Recording');
        return null;
      }
      return (activity, startedAt);
    }
    return null;
  }
}

RouteContent? _routeOf(String payload) {
  try {
    return decodeRoute(ByteData.sublistView(base64Decode(payload)));
  } on FormatException {
    return null;
  }
}

Object? _jsonOf(String text) {
  try {
    return jsonDecode(text);
  } on FormatException {
    return null;
  }
}

DateTime? _time(String field) => switch (int.tryParse(field)) {
  final ms? => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true),
  null => null,
};
