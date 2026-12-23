import 'package:equatable/equatable.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/model/day.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/model/loop_figures.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorder_platform.dart';

/// What a Loop tells of itself as it connects (ADR 0030, D34).
sealed class LoopEvent(
  /// The band's ID, as Polar's SDK names it.
  final String id,
);

/// Connecting, as the band came in reach.
final class LoopConnecting(super.id) extends LoopEvent;

/// Connected, under [name].
final class LoopConnected(super.id, {final String? name}) extends LoopEvent;

/// Ready for its clock and its first-time use.
final class LoopReady(super.id) extends LoopEvent;

/// Gone out of reach, or let go.
final class LoopDisconnected(super.id) extends LoopEvent;

/// Its battery, in per cent.
final class LoopBattery(super.id, final int level) extends LoopEvent;

/// Whether it is charging.
final class LoopCharging(super.id, {required final bool charging})
    extends LoopEvent;

/// Its firmware's version.
final class LoopFirmware(super.id, final String version) extends LoopEvent;

/// How far a firmware update is (D40): `fetching`, `preparing`, `writing`,
/// `finalizing`, `done`.
final class LoopFirmwareStage(super.id, final String stage) extends LoopEvent;

/// What Polar's firmware service is asked with (D10): Polar's UUID of the
/// band, its firmware's version and its hardware code.
typedef LoopFirmwareInfo = ({String uuid, String version, String hardwareCode});

/// The band's own detection of training (ADR 0037, D2): whether it is on,
/// the shortest session it keeps, and its sensitivity, which Taygete leaves as
/// the band has it (the SDK documents no range); each null where the band
/// didn't say.
final class const LoopTrainingDetection({
  final bool? on,
  final int? minimumSeconds,
  final int? sensitivity,
}) with Equatable {
  /// The shortest sessions offered, in minutes.
  static const minimumChoices = [10, 15, 20, 30];

  @override
  List<Object?> get props => [on, minimumSeconds, sensitivity];
}

/// The Loop through Polar's SDK on this phone (D34); each call throws a
/// [LoopFailed] where the band refused or wasn't there.
abstract interface class LoopPlatform() {
  /// Asks for nearby devices where not granted (D19); whether they are now.
  Future<bool> askBluetooth();

  /// Loops nearby, each as seen again with its signal, until cancelled; its
  /// [FoundDevice.address] is the band's ID.
  Stream<FoundDevice> search();

  /// What the bands connected tell.
  Stream<LoopEvent> get events;

  /// Connects to the band [id] whenever it is in reach, until [disconnect].
  Future<void> connect(String id);

  Future<void> disconnect(String id);

  /// Sets the band up with [figures] (its first-time use), and its clock.
  Future<void> setUp(String id, LoopFigures figures);

  /// Sets the band's clock to the phone's.
  Future<void> setClock(String id);

  /// Resets the band to the factory's state, so that it pairs anew.
  Future<void> reset(String id);

  /// Reads the band's days from [from] to today (ADR 0030, D37), then
  /// deletes on it what the app kept up to [keptUntil], never today (D38):
  /// `LoopDays.kt`'s lines, a `read` line first.
  Future<List<Object?>> readDays(
    String id, {
    required DateTime from,
    DateTime? keptUntil,
  });

  /// What the band's firmware is, for the instance to ask Polar with (D40).
  Future<LoopFirmwareInfo> firmwareInfo(String id);

  /// Asks Polar directly for an update of the band's firmware; its version,
  /// null where there is none.
  Future<String?> checkFirmware(String id);

  /// Updates the band's firmware, which erases it: fetched from Polar, or
  /// from [file] (a package the instance relayed); its stages as
  /// [LoopFirmwareStage]s. Throws [LoopFailed] where it failed.
  Future<void> updateFirmware(String id, {String? file});

  /// The band's detection of training as it is set (ADR 0037, D2).
  Future<LoopTrainingDetection> trainingDetection(String id);

  /// Switches the band's detection of training [on] or off, keeping
  /// sessions of [minimumSeconds] or longer, its sensitivity as it was.
  Future<void> setTrainingDetection(
    String id, {
    required bool on,
    required int minimumSeconds,
  });

  /// Has the band read every few hours while the app is closed, into
  /// `loop_days.txt` in the person's folder, with what the app kept; or no longer,
  /// where [config] is null.
  Future<void> background(LoopBackground? config);
}

/// What the background job reads (D37): the band [id] from [from], into the
/// person's [folder], deleting what the app kept up to [keptUntil] (D38).
final class const LoopBackground({
  required final String folder,
  required final String id,
  required final DateTime from,
  final DateTime? keptUntil,
}) {
  Map<String, Object?> toMap() => {
    'folder': folder,
    'id': id,
    'from': dayKey(from),
    'keptUntil': ?switch (keptUntil) {
      final date? => dayKey(date),
      null => null,
    },
  };
}

/// The band refused, or wasn't there.
final class const LoopFailed(final String? message) implements Exception {
  @override
  String toString() => 'LoopFailed: $message';
}
