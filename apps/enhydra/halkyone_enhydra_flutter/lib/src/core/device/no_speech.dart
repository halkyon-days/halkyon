import 'package:flutter/foundation.dart';
import 'package:halkyone_app/halkyone_app.dart';

/// A device that recognises no speech, as tests have that don't say: no
/// microphone button shows.
class const NoSpeechInput() implements SpeechInput {
  @override
  bool get supported => false;

  @override
  Future<SpeechStart> listen({
    required String? language,
    required ValueChanged<String> onWords,
    required VoidCallback onDone,
    String? prompt,
  }) async => SpeechStart.unavailable;

  @override
  Future<void> stop() async {}
}
