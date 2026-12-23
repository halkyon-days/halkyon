import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:halkyone_taygete_flutter/src/feature/movement/data/movement_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/movement/model/movement_settings.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorder_platform.dart';

/// A person's reminders to move and suggested workouts on this phone (ADR
/// 0037): their settings in `movement.json` (never synced; without a file,
/// in memory), the job configured with them, and the permissions the job
/// needs asked for as either is turned on.
class MovingMore(
  /// The phone's side.
  final MovementPlatform platform,
  final RecorderPlatform _recorder, [
  final File? _file,
]) {
  MovementSettings? _memory;

  /// The person's settings; the defaults where none were kept.
  MovementSettings read() {
    final file = _file;
    if (file == null) {
      return _memory ?? const MovementSettings();
    }
    try {
      return file.existsSync()
          ? MovementSettings.of(jsonDecode(file.readAsStringSync()))
          : const MovementSettings();
    } on Object catch (error) {
      log('Movement settings not read: ${error.runtimeType}', name: 'Movement');
      return const MovementSettings();
    }
  }

  /// Keeps [settings] and configures the job with them and [texts]; turning
  /// either on asks for the activity and notification permissions first,
  /// and keeps both off where they are refused. The settings kept.
  Future<MovementSettings> write(
    MovementSettings settings,
    MovementTexts texts,
  ) async {
    var kept = settings;
    if (settings.on && !read().on) {
      const wanted = {
        RecorderPermission.activity,
        RecorderPermission.notifications,
      };
      final granted = await _recorder.ask(wanted);
      if (!granted.containsAll(wanted)) {
        kept = settings.copyWith(remind: false, suggest: false);
      }
    }
    final file = _file;
    if (file == null) {
      _memory = kept;
    } else {
      await file.writeAsString(jsonEncode(kept.toJson()));
    }
    await apply(texts, kept);
    return kept;
  }

  /// Configures the job with the kept settings (or [settings]) and [texts]:
  /// as the person's app opens, so the job follows whoever was last open
  /// and speaks their language.
  Future<void> apply(MovementTexts texts, [MovementSettings? settings]) {
    final kept = settings ?? read();
    return platform.configure(
      kept.on ? {'settings': kept.toJson(), 'texts': texts.toJson()} : null,
    );
  }
}
