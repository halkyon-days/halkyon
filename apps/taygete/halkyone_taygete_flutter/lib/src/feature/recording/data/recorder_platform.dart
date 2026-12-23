import 'package:equatable/equatable.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// What a recording may ask the system for (ADR 0030, D19).
enum RecorderPermission() {
  /// Precise location, for GPS.
  location,

  /// Showing the recording's notification (Android 13 on).
  notifications,

  /// Physical activity, for the step detector's auto-pause on foot (D16).
  activity,

  /// Nearby devices, for finding and connecting to a strap or a rower (D27,
  /// D28; Android 12 on, location before).
  bluetooth,
}

/// A device seen nearby (D27, D28): its address, its name where it sends
/// one, and how strong its signal is, in dBm.
final class const FoundDevice({
  required final String address,
  final String? name,
  required final int rssi,
}) with Equatable {
  @override
  List<Object?> get props => [address, name, rssi];
}

/// Bluetooth is off, so nothing can be found.
final class BluetoothOff() implements Exception;

/// How a recording pauses by itself (D16), decided by the recorder.
enum AutoPauseBy() {
  /// On foot: by steps, or by GPS speed where steps aren't allowed (D19).
  steps,

  /// By bike: by GPS speed.
  bike,

  /// On the rower: by its strokes (D28).
  strokes,
}

/// What a recording connects to (D27, D28).
enum DeviceKind() {
  /// A heart-rate strap (the Heart Rate Service).
  strap,

  /// A rower (the Fitness Machine Service).
  rower,

  /// A bike's speed and cadence sensor (the Cycling Speed and Cadence
  /// Service, D49).
  speedSensor,

  /// A bike's power meter (the Cycling Power Service, D49).
  powerMeter,
}

/// What the recording's notification shows (D21), in the app's language.
final class const RecorderNotice({
  /// The activity, and whether it is paused: "Running", "Running · paused".
  required final String title,

  /// The distance so far, as "5.12 km"; empty without GPS.
  required final String text,

  /// How long it moved when the notice was made ([shownAt]), from which the
  /// notification counts on by itself; null while paused.
  required final Duration? moving,
  required final DateTime shownAt,

  /// The buttons' labels, and the notifications channel's name.
  required final String pause,
  required final String resume,
  required final String channelName,
}) with Equatable {
  @override
  List<Object?> get props => [
    title,
    text,
    moving,
    shownAt,
    pause,
    resume,
    channelName,
  ];
}

/// The system's side of recording (D13): a service that records into a file
/// (D18) while the app may be gone, and its notification.
abstract interface class RecorderPlatform() {
  /// Asks for the permissions [wanted] not granted yet, and answers those
  /// granted now.
  Future<Set<RecorderPermission>> ask(Set<RecorderPermission> wanted);

  /// Starts recording [activity] into the file at [path], pausing by itself
  /// by [autoPause] (null: never), with the heart-rate strap at [strap] and
  /// the rower at [rower] (null: none).
  Future<void> start({
    required String path,
    required Activity activity,
    required AutoPauseBy? autoPause,
    required RecorderNotice notice,
    String? strap,
    String? rower,

    /// The Loop whose heart rate is kept while no strap sends (D41).
    String? loop,

    /// The interval plan it runs, as the recorder takes it (D42,
    /// `recorderPlanOf`).
    Map<String, Object?>? plan,

    /// The route it follows, as the recorder takes it (D45,
    /// `recorderRouteOf`).
    Map<String, Object?>? route,

    /// What it plays, as the recorder takes it (D47, D48,
    /// `recorderMusicOf`).
    Map<String, Object?>? music,

    /// The words each distance passed is announced in (D49,
    /// `recorderAnnouncementsOf`); null: none is.
    Map<String, Object?>? announce,

    /// The bike's speed and cadence sensor and power meter it reads (D49).
    String? speedSensor,
    String? powerMeter,

    /// The speed sensor's wheel's circumference in millimetres (D49).
    int? wheelMm,
  });

  /// Pauses, or goes on, by hand.
  Future<void> pause();
  Future<void> resume();

  /// The person tapped Lap: the plan's step ends (D42).
  Future<void> lap();

  /// Ends the recording: its file is finished and closed when this completes.
  Future<void> stop();

  /// Shows [notice] in the recording's notification.
  Future<void> show(RecorderNotice notice);

  /// Whether a recording runs, as after the app was gone and came back.
  Future<bool> isRecording();

  /// Where the phone is, for a route's first waypoint (D44); null without
  /// the location permission ([ask] first) or a fix within 15 s.
  Future<({double lat, double lon})?> position();

  /// Where the phone was last known to be, by any of its ways of telling,
  /// at once and however long ago; null without the location permission
  /// (never asked for here) or where none is known (ADR 0030, D63: a new
  /// route's map opens there while [position] waits for a fix).
  Future<({double lat, double lon})?> lastPosition();

  /// Every line of the file written so far, then each new one as it is
  /// written, while a recording runs.
  Stream<String> lines();

  /// The devices of [kind] nearby, each as it is seen, until the stream is
  /// cancelled; [BluetoothOff] where it is off.
  Stream<FoundDevice> scan(DeviceKind kind);

  /// Each tap on the recording's notification, which asks for the
  /// recording's screen (D21), one that opened the app included.
  Stream<void> openings();
}
