import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:halkyone_core/halkyone_core.dart' show StoredDocument;

/// What a task done feels like (decided by the developer, 10 Nov 2026): a
/// light haptic tick on a phone, a short quiet chime of Todo's own on a
/// desktop ([sounds]), which Settings turns off there. The device's matter,
/// whoever is signed in, kept in [_document] where there is one; neither
/// sealed nor synced.
class CompletionFeedback({
  final StoredDocument? _document,

  /// Whether this device chimes rather than ticks: a desktop's.
  final bool sounds = false,

  /// The tick; nothing in tests that don't say.
  final Future<void> Function() _tick = _nothing,

  /// The chime; nothing in tests that don't say.
  final Future<void> Function() _chime = _nothing,
}) extends ChangeNotifier {
  var _soundOn = true;

  /// Opens what [document] holds; the sound on where it can't be read.
  static Future<CompletionFeedback> open(
    StoredDocument document, {
    required bool sounds,
    Future<void> Function() tick = _nothing,
    Future<void> Function() chime = _nothing,
  }) async {
    final feedback = CompletionFeedback(
      document: document,
      sounds: sounds,
      tick: tick,
      chime: chime,
    );
    try {
      if (await document.read() case final text?) {
        final json = jsonDecode(text);
        if (json is Map<String, Object?> && json['sound'] is bool) {
          feedback._soundOn = json['sound']! as bool;
        }
      }
    } on Object catch (error) {
      log('Completion sound not read: ${error.runtimeType}', name: 'Tasks');
    }
    return feedback;
  }

  /// The device's own: a tick on Android and iOS, else the chime from
  /// `assets/sounds/task_done.wav`, in a browser too (whose page has no
  /// haptics, and where `Platform` can't be read).
  static Future<CompletionFeedback> forDevice(StoredDocument document) {
    final phone = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
    return open(
      document,
      sounds: !phone,
      tick: HapticFeedback.lightImpact,
      chime: phone ? _nothing : _AssetChime().play,
    );
  }

  /// Whether Settings offers turning the sound off: on a desktop alone.
  bool get offersSound => sounds;

  /// Whether a desktop chimes; on at first.
  bool get soundOn => _soundOn;

  /// Turns the chime [on] or off, and keeps it.
  Future<void> setSoundOn({required bool on}) async {
    if (_soundOn == on) {
      return;
    }
    _soundOn = on;
    notifyListeners();
    try {
      await _document?.write(jsonEncode({'sound': on}));
    } on Object catch (error) {
      log('Completion sound not kept: ${error.runtimeType}', name: 'Tasks');
    }
  }

  /// A task, or several at once, was just marked done: once whatever their
  /// number. Never throws: a device that can't play loses only the sound.
  Future<void> completed() async {
    try {
      if (!sounds) {
        await _tick();
      } else if (_soundOn) {
        await _chime();
      }
    } on Object catch (error) {
      log('No completion feedback: ${error.runtimeType}', name: 'Tasks');
    }
  }
}

Future<void> _nothing() async {}

/// The chime on `audioplayers`, one player made at the first, kept for the
/// app's life.
class _AssetChime() {
  late final _player = AudioPlayer();

  Future<void> play() async {
    await _player.stop();
    await _player.play(AssetSource('sounds/task_done.wav'));
  }
}
