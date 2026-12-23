import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:halkyone_app/src/speech/speech_input.dart';

/// A [SpeechInput] the test speaks into: [say] hands words on, [finish]
/// ends the listen; with [app], a voice input app listens instead, until
/// [answer] or [cancel].
class FakeSpeechInput() implements SpeechInput {
  @override
  bool supported = true;

  /// Whether the device can listen when asked: false as if the microphone
  /// were refused.
  bool listens = true;

  /// Whether a speech recogniser is installed: false as on a phone without
  /// Google's services.
  bool hasRecognizer = true;

  /// Whether a voice input app takes the listens, as on Android with one
  /// installed (Enhydra's ADR 0038, D18): open until [answer] or
  /// [cancel], nothing listening in line meanwhile.
  bool app = false;

  /// The languages asked to listen in, in order.
  final languages = <String?>[];

  /// The prompts asked to show, in order.
  final prompts = <String?>[];

  Completer<String>? _app;

  /// Whether the voice input app is open.
  bool get appOpen => _app != null;

  /// Closes the voice input app, returning [words].
  void answer(String words) {
    final open = _app;
    _app = null;
    open?.complete(words);
  }

  /// Closes the voice input app, cancelled: it returns nothing.
  void cancel() => answer('');

  ValueChanged<String>? _onWords;
  VoidCallback? _onDone;

  /// Whether a listen is under way.
  bool get listening => _onWords != null;

  /// Hands on [words], as all heard so far.
  void say(String words) => _onWords?.call(words);

  /// Ends the listen, as the recogniser does after a pause.
  void finish() {
    final done = _onDone;
    _onWords = null;
    _onDone = null;
    done?.call();
  }

  @override
  Future<SpeechStart> listen({
    required String? language,
    required ValueChanged<String> onWords,
    required VoidCallback onDone,
    String? prompt,
  }) async {
    languages.add(language);
    prompts.add(prompt);
    if (app) {
      final words = await (_app = Completer<String>()).future;
      if (words.isNotEmpty) {
        onWords(words);
      }
      return SpeechStart.finished;
    }
    if (!hasRecognizer) {
      return SpeechStart.noRecognizer;
    }
    if (!listens) {
      return SpeechStart.unavailable;
    }
    _onWords = onWords;
    _onDone = onDone;
    return SpeechStart.listening;
  }

  @override
  Future<void> stop() async => finish();
}
