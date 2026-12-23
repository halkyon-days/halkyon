import 'dart:async';
import 'dart:io';

import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorder_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// [RecorderPlatform] without a system: a recording's file written as the
/// service would, its lines brought by hand ([write]).
class FakeRecorderPlatform({
  /// What the person allows when asked.
  var Set<RecorderPermission> allows = const {
    RecorderPermission.location,
    RecorderPermission.notifications,
    RecorderPermission.activity,
    RecorderPermission.bluetooth,
  },
}) implements RecorderPlatform {
  /// What was asked for, each time.
  final asked = <Set<RecorderPermission>>[];

  /// How each recording was started.
  final started =
      <
        ({
          String path,
          Activity activity,
          AutoPauseBy? autoPause,
          String? strap,
          String? rower,
          String? loop,
          Map<String, Object?>? plan,
          Map<String, Object?>? route,
          Map<String, Object?>? music,
          Map<String, Object?>? announce,
          String? speedSensor,
          String? powerMeter,
          int? wheelMm,
        })
      >[];

  /// How often Lap was tapped.
  int laps = 0;

  /// The straps and the rowers nearby, seen as soon as a scan starts, and
  /// whether Bluetooth is on.
  List<FoundDevice> nearby = [];
  List<FoundDevice> nearbyRowers = [];

  /// The bike's sensors nearby (D49).
  List<FoundDevice> nearbyBike = [];
  bool bluetoothOn = true;

  /// The scans started, of which kind.
  final scanned = <DeviceKind>[];

  /// The notices shown, the first one the start's.
  final notices = <RecorderNotice>[];

  /// Pauses and resumes by hand, in order.
  final byHand = <bool>[];

  /// Whether the service begins only when told ([begin]), after the app
  /// listened, and then writes its header to the file alone, unstreamed:
  /// what Taygete up to 0.3.0 did on a fresh install (ADR 0030, D65).
  bool beginsLate = false;

  File? _file;
  StreamController<String>? _lines;
  String? _header;

  /// The time the next line is written at.
  DateTime now = DateTime.utc(2026, 10, 28, 7, 30);

  /// Writes [line] as the service would, after its time ([now]).
  void write(String line) {
    final written = line.replaceFirst(
      '@',
      '${now.millisecondsSinceEpoch}',
    );
    _file!.writeAsStringSync('$written\n', mode: FileMode.append, flush: true);
    _lines?.add(written);
  }

  @override
  Future<Set<RecorderPermission>> ask(Set<RecorderPermission> wanted) async {
    asked.add(wanted);
    return wanted.intersection(allows);
  }

  @override
  Future<void> start({
    required String path,
    required Activity activity,
    required AutoPauseBy? autoPause,
    required RecorderNotice notice,
    String? strap,
    String? rower,
    String? loop,
    Map<String, Object?>? plan,
    Map<String, Object?>? route,
    Map<String, Object?>? music,
    Map<String, Object?>? announce,
    String? speedSensor,
    String? powerMeter,
    int? wheelMm,
  }) async {
    started.add((
      path: path,
      activity: activity,
      autoPause: autoPause,
      strap: strap,
      rower: rower,
      loop: loop,
      plan: plan,
      route: route,
      music: music,
      announce: announce,
      speedSensor: speedSensor,
      powerMeter: powerMeter,
      wheelMm: wheelMm,
    ));
    notices.add(notice);
    _header =
        'taygete-recording 1 ${activity.name} '
        '${now.millisecondsSinceEpoch}';
    _file = File(path);
    if (!beginsLate) {
      begin();
    }
  }

  /// The service begins: its header written to the file, not to the lines.
  void begin() => _file!.writeAsStringSync('$_header\n');

  @override
  Future<void> pause() async {
    byHand.add(true);
    write('pause @ manual');
  }

  @override
  Future<void> resume() async {
    byHand.add(false);
    write('resume @ manual');
  }

  @override
  Future<void> lap() async => laps++;

  @override
  Future<void> stop() async {
    write('end @');
    _file = null;
    // As the service's: done once the file is, not once the app has read
    // the end of its lines.
    unawaited(_lines?.close());
    _lines = null;
  }

  @override
  Future<void> show(RecorderNotice notice) async => notices.add(notice);

  @override
  Future<bool> isRecording() async => _file != null;

  /// Where the phone is; null: no fix.
  ({double lat, double lon})? at;

  @override
  Future<({double lat, double lon})?> position() async =>
      allows.contains(RecorderPermission.location) ? at : null;

  /// Where the phone was last known to be; null: nowhere.
  ({double lat, double lon})? lastAt;

  @override
  Future<({double lat, double lon})?> lastPosition() async =>
      allows.contains(RecorderPermission.location) ? lastAt : null;

  final _openings = StreamController<void>.broadcast();

  @override
  Stream<void> openings() => _openings.stream;

  /// The recording's notification tapped.
  void openNotification() => _openings.add(null);

  /// A recording that runs on, as when the app comes back to one.
  void runOn(String path) => _file = File(path);

  @override
  Stream<String> lines() {
    final controller = _lines = StreamController<String>();
    final file = _file!;
    if (file.existsSync()) {
      file.readAsLinesSync().forEach(controller.add);
    }
    return controller.stream;
  }

  @override
  Stream<FoundDevice> scan(DeviceKind kind) {
    scanned.add(kind);
    if (!bluetoothOn) {
      return Stream.error(BluetoothOff());
    }
    final found = switch (kind) {
      DeviceKind.strap => nearby,
      DeviceKind.rower => nearbyRowers,
      DeviceKind.speedSensor || DeviceKind.powerMeter => nearbyBike,
    };
    // Open until cancelled, as a scan is.
    return Stream.multi((listener) => found.forEach(listener.add));
  }
}
