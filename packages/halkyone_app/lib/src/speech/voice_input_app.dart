import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The device's voice input app (Enhydra's ADR 0038, D18): on
/// Android, whichever app handles `RecognizerIntent.ACTION_RECOGNIZE_SPEECH`
/// (FUTO Voice Input, Google's), the person choosing the default in
/// Android itself. It opens over the app, records and recognises on its
/// own, and returns text alone, once; no sound reaches the app.
///
/// One listen, not a stream of words as `SpeechInput`'s in-line recogniser
/// gives: hence its own shape, which `DeviceSpeechInput` asks first.
abstract interface class VoiceInputApp() {
  /// Whether one is installed. Never throws.
  Future<bool> installed();

  /// Opens it, listening in [language] (a BCP 47 tag; its own where null)
  /// with [prompt] shown where it shows one, and answers once it is closed
  /// again: what it heard, empty where the person cancelled it or it heard
  /// nothing, null where it couldn't be opened. Never throws.
  Future<String?> listen({required String? language, String? prompt});
}

/// [VoiceInputApp] through each app's `VoiceInput.kt` on Android
/// (`one.halky/voice_input`), which starts the intent for its result;
/// none elsewhere.
class const ChannelVoiceInputApp() implements VoiceInputApp {
  /// The channel each app's Android activity answers.
  static const channel = MethodChannel('one.halky/voice_input');

  @override
  Future<bool> installed() async {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }
    try {
      return await channel.invokeMethod<bool>('installed') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<String?> listen({required String? language, String? prompt}) async {
    try {
      return await channel.invokeMethod<String>('listen', {
            'language': language,
            'prompt': prompt,
          }) ??
          '';
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
