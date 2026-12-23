import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:halkyone_app/src/speech/voice_input_app.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// How asking a [SpeechInput] to listen went.
enum SpeechStart() {
  /// It listens.
  listening,

  /// No speech recognition is installed, as on a phone without Google's
  /// services (GrapheneOS, LineageOS): the person can install one.
  noRecognizer,

  /// It can't listen now, as with the microphone refused.
  unavailable,

  /// Another app listened, the device's voice input app (Enhydra's
  /// ADR 0038, D18), and what it heard is handed on: the listen is over,
  /// and isn't begun again.
  finished;

  /// Whether it listens on.
  bool get listens => this == listening;
}

/// Turns what the person says into words (Halkyon's ADR 0021, D67;
/// Enhydra's ADR 0038, D15 and D18), through the device's own
/// speech recognition: on Android its voice input app where one is
/// installed (FUTO Voice Input, Google's), else Android's recogniser (which
/// may send the sound to Google or the phone's maker); Apple's, Windows'.
/// The instance never hears it.
abstract interface class SpeechInput() {
  /// Whether this kind of device recognises speech at all; Linux doesn't.
  /// Asks nothing, so the microphone's permission is only asked for once
  /// the person taps it.
  bool get supported;

  /// Listens in [language] (a BCP 47 tag; the device's own language where
  /// it has none of that language), handing on all it heard so far to
  /// [onWords] as it hears it, until it stops hearing anything or [stop]
  /// is called, then calls [onDone]. Where the device can't listen now,
  /// nothing is heard and [onDone] isn't called, and the answer says why:
  /// no recogniser installed, or another reason, as the microphone refused.
  /// Where another app listens instead ([SpeechStart.finished]), the answer
  /// comes once it is closed again, having handed on to [onWords] what it
  /// heard, if anything, and [onDone] isn't called; [prompt] is what that
  /// app shows, where it shows one. Never throws.
  Future<SpeechStart> listen({
    required String? language,
    required ValueChanged<String> onWords,
    required VoidCallback onDone,
    String? prompt,
  });

  /// Stops listening, keeping what was heard.
  Future<void> stop();
}

/// [SpeechInput] through the device's voice input app where one is
/// installed (D18: the person picks it in Android's settings, and it
/// records, so this app asks for no microphone), else `speech_to_text`.
class DeviceSpeechInput({
  /// The voice input app, asked first at every listen, as one may have been
  /// installed or removed since.
  final VoiceInputApp voiceInputApp = const ChannelVoiceInputApp(),

  /// Whether Android is asked to recognise on the device (Android 12 on,
  /// where it can; offline before), the sound leaving it no more: where that
  /// fails before a word is heard, it listens as Android otherwise does
  /// from then on. Apple's and Windows' recognisers choose for themselves.
  final bool preferOnDevice = false,

  /// How long a pause may last before the recogniser stops; the platform's
  /// own where null, and Android's is shorter whatever is asked.
  final Duration? pauseFor,

  /// How long one listen may last at most; the platform's own where null.
  final Duration? listenFor,
}) implements SpeechInput {
  final _speech = SpeechToText();

  /// Called once listening ends, for the listen under way.
  VoidCallback? _onDone;

  /// Whether the listen under way heard a word.
  var _heard = false;

  /// Whether recognising on the device failed here, so it is asked no more.
  var _onDeviceFailed = false;

  /// Whether the listen under way asked for recognition on the device.
  var _onDevice = false;

  /// Never in a browser, whose recognition sends the sound to its maker
  /// (Halkyon's ADR 0046, D6), so the microphone hides there.
  @override
  bool get supported =>
      !kIsWeb &&
      switch (defaultTargetPlatform) {
        TargetPlatform.android ||
        TargetPlatform.iOS ||
        TargetPlatform.macOS ||
        TargetPlatform.windows => true,
        TargetPlatform.linux || TargetPlatform.fuchsia => false,
      };

  @override
  Future<SpeechStart> listen({
    required String? language,
    required ValueChanged<String> onWords,
    required VoidCallback onDone,
    String? prompt,
  }) async {
    if (!supported) {
      return SpeechStart.unavailable;
    }
    if (await voiceInputApp.installed()) {
      final words = await voiceInputApp.listen(
        language: language,
        prompt: prompt,
      );
      if (words != null) {
        if (words.isNotEmpty) {
          onWords(words);
        }
        return SpeechStart.finished;
      }
      // It couldn't be opened: listened to in line, as without one.
    }
    final bool initialized;
    try {
      initialized = await _speech.initialize(
        onStatus: (status) {
          if (status == SpeechToText.doneStatus ||
              status == SpeechToText.notListeningStatus) {
            _done();
          }
        },
        onError: (error) {
          // A pause isn't a failure of the device's recogniser.
          if (_onDevice &&
              !_heard &&
              !const {
                'error_no_match',
                'error_speech_timeout',
              }.contains(error.errorMsg)) {
            _onDeviceFailed = true;
          }
          _done();
        },
        // Learn's and Enhydra's apps declare no Bluetooth permission, which
        // the plugin would otherwise ask for beside the microphone's.
        options: [SpeechToText.androidNoBluetooth],
      );
    } on PlatformException catch (error) {
      // Android without a recogniser installed (GrapheneOS has none) throws
      // rather than answering false (found on 4 Nov 2026: the microphone did
      // nothing, and stayed listening).
      return error.code == _recognizerNotAvailable
          ? SpeechStart.noRecognizer
          : SpeechStart.unavailable;
    }
    if (!initialized) {
      return SpeechStart.unavailable;
    }
    _onDone = onDone;
    _heard = false;
    _onDevice =
        preferOnDevice &&
        !_onDeviceFailed &&
        defaultTargetPlatform == TargetPlatform.android;
    try {
      await _speech.listen(
        onResult: (result) {
          _heard = _heard || result.recognizedWords.isNotEmpty;
          onWords(result.recognizedWords);
          if (result.finalResult) {
            _done();
          }
        },
        listenOptions: SpeechListenOptions(
          localeId: language == null ? null : await _localeOf(language),
          listenMode: ListenMode.dictation,
          cancelOnError: true,
          onDevice: _onDevice,
          pauseFor: pauseFor,
          listenFor: listenFor,
        ),
      );
    } on Exception {
      // `ListenFailedException`, or the locales' PlatformException.
      _onDone = null;
      return SpeechStart.unavailable;
    }
    return SpeechStart.listening;
  }

  /// The code `speech_to_text` fails with where Android has no recogniser.
  static const _recognizerNotAvailable = 'recognizerNotAvailable';

  void _done() {
    final done = _onDone;
    _onDone = null;
    done?.call();
  }

  /// The recogniser's locale for [language]: the same tag, else the first
  /// of its language; null where it has none, for the device's own.
  Future<String?> _localeOf(String language) async {
    String tag(String id) => id.replaceAll('_', '-').toLowerCase();
    final wanted = tag(language);
    final primary = wanted.split('-').first;
    final locales = [
      for (final locale in await _speech.locales()) locale.localeId,
    ];
    return locales.where((id) => tag(id) == wanted).firstOrNull ??
        locales.where((id) => tag(id).split('-').first == primary).firstOrNull;
  }

  @override
  Future<void> stop() async {
    if (_speech.isListening) {
      await _speech.stop();
    }
  }
}
