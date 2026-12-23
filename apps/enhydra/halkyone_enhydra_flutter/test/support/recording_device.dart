import 'package:halkyone_enhydra_flutter/src/core/device/screen_awake.dart';
import 'package:halkyone_enhydra_flutter/src/core/sound/bell_player.dart';
import 'package:halkyone_enhydra_flutter/src/feature/settings/model/enhydra_settings.dart';

/// [BellPlayer] that notes the bells rung, playing none.
class RecordingBells() implements BellPlayer {
  /// The bells rung, in order.
  final rung = <Bell>[];

  @override
  Future<void> ring(Bell bell) async => rung.add(bell);

  @override
  Future<void> dispose() async {}
}

/// [ScreenAwake] that notes what it was asked.
class RecordingScreen() implements ScreenAwake {
  /// Every call, in order.
  final calls = <bool>[];

  /// Whether the screen is kept on now.
  bool get on => calls.lastOrNull ?? false;

  @override
  Future<void> keepOn({required bool on}) async => calls.add(on);
}
