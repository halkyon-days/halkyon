import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:halkyone_app/src/speech/speech_input.dart';

/// Where the words of one listen go in a text (Enhydra's ADR 0038,
/// D15): in place of what is selected, or where the cursor stands (at the
/// end where the field has none yet), set apart from the text on either
/// side by a space where it has none there.
final class DictationInsertion._(
  final String _before,
  final String _after,
) {
  /// Where words go in [value], as it stands when listening begins.
  factory at(TextEditingValue value) {
    final text = value.text;
    final selection = value.selection;
    final valid =
        selection.isValid &&
        selection.start >= 0 &&
        selection.end <= text.length;
    return DictationInsertion._(
      valid ? text.substring(0, selection.start) : text,
      valid ? text.substring(selection.end) : '',
    );
  }

  /// The text with [words] put in, the cursor after them; as it was where
  /// [words] is empty.
  TextEditingValue withWords(String words) {
    if (words.isEmpty) {
      final text = '$_before$_after';
      return TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: _before.length),
      );
    }
    final lead = _before.isEmpty || _endsInSpace(_before) ? '' : ' ';
    final trail = _after.isEmpty || _startsInSpace(_after) ? '' : ' ';
    final head = '$_before$lead$words';
    return TextEditingValue(
      text: '$head$trail$_after',
      selection: TextSelection.collapsed(offset: head.length),
    );
  }

  static bool _endsInSpace(String text) =>
      text.trimRight().length != text.length;

  static bool _startsInSpace(String text) =>
      text.trimLeft().length != text.length;
}

/// Dictation into [_text] (Enhydra's ADR 0038, D15): what is said
/// goes where the cursor stands ([DictationInsertion]) as it is heard, and
/// [heard] holds the listen's words so far, to show. A recogniser stops
/// after a pause, so while the person leaves it on, it listens again at
/// once, the next words after the last, until it has heard nothing
/// [silencesBeforeStopping] times running or the person stops it. Where
/// the device's voice input app listens instead (D18), it is on while that
/// app is open, and what it returns goes where the cursor stood, once.
class Dictation(
  final SpeechInput _speech,
  final TextEditingController _text,
) extends ChangeNotifier {
  /// How many listens running may hear nothing before it stops by itself:
  /// a dream remembered may need a moment, a phone left on the table not.
  static const silencesBeforeStopping = 3;

  var _on = false;
  var _heard = '';
  var _silences = 0;
  String? _language;
  String? _prompt;

  /// Counts the listens, so a listen ended late tells nothing.
  var _listen = 0;

  /// Whether this kind of device recognises speech at all.
  bool get supported => _speech.supported;

  /// Whether it is on: listening, or about to again after a pause.
  bool get listening => _on;

  /// The words of the listen under way so far.
  String get heard => _heard;

  /// Starts listening in [language] (the device's own where null); off
  /// again where the device can't listen, the answer saying why, or once
  /// a voice input app has listened ([SpeechStart.finished]), which shows
  /// [prompt] where it shows one.
  Future<SpeechStart> start({required String? language, String? prompt}) async {
    if (_on) {
      return SpeechStart.listening;
    }
    _on = true;
    _silences = 0;
    _language = language;
    _prompt = prompt;
    notifyListeners();
    return await _listenOnce();
  }

  Future<SpeechStart> _listenOnce() async {
    final listen = ++_listen;
    final insertion = DictationInsertion.at(_text.value);
    _heard = '';
    final listens = await _speech.listen(
      language: _language,
      prompt: _prompt,
      onWords: (words) {
        if (listen == _listen && _on) {
          _heard = words;
          _text.value = insertion.withWords(words);
          notifyListeners();
        }
      },
      onDone: () {
        if (listen == _listen && _on) {
          unawaited(_paused());
        }
      },
    );
    if (!listens.listens && listen == _listen) {
      _off();
    }
    return listens;
  }

  /// A listen ended by itself: again, unless it keeps hearing nothing.
  Future<void> _paused() async {
    _silences = _heard.isEmpty ? _silences + 1 : 0;
    if (_silences >= silencesBeforeStopping) {
      _off();
      return;
    }
    // Words heard stand as they are; the next go after them.
    await _listenOnce();
  }

  void _off() {
    _on = false;
    _heard = '';
    _listen++;
    notifyListeners();
  }

  /// Stops listening, keeping what was written.
  Future<void> stop() async {
    if (!_on) {
      return;
    }
    _off();
    await _speech.stop();
  }

  @override
  void dispose() {
    if (_on) {
      _on = false;
      _listen++;
      unawaited(_speech.stop());
    }
    super.dispose();
  }
}
