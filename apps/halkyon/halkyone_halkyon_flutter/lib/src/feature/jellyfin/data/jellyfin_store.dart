import 'dart:convert';

import 'package:halkyone_app/halkyone_app.dart' show KeptText, keyringStorage;
import 'package:halkyone_halkyon_core/feature/jellyfin/data/jellyfin_state.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';

/// Where the device keeps its [JellyfinState].
abstract interface class JellyfinStore() {
  /// What was kept; a new device id and nothing else when nothing was, or
  /// it can't be read.
  Future<JellyfinState> read();

  /// Keeps [state] in place of what was kept.
  Future<void> write(JellyfinState state);
}

/// Keeps it in the system's keyring (`flutter_secure_storage`): the token
/// signs in to the person's server.
class SecureJellyfinStore() implements JellyfinStore {
  static const _key = 'jellyfin';
  final _storage = keyringStorage;

  @override
  Future<JellyfinState> read() async {
    try {
      final text = await _storage.read(key: _key);
      if (text != null) {
        return jellyfinStateFromJson(jsonDecode(text));
      }
    } on Object {
      // A keyring that can't be read, or what isn't JSON: start afresh.
    }
    return JellyfinState(deviceId: newJellyfinDeviceId());
  }

  @override
  Future<void> write(JellyfinState state) =>
      _storage.write(key: _key, value: jsonEncode(jellyfinStateToJson(state)));
}

/// Keeps it in a browser (Halkyon's ADR 0046, D16) as the session is
/// kept: [_text] is the keeping's (`BrowserSignInKeeping.text`), in memory,
/// and sealed while the person keeps their sign-in.
class KeptJellyfinStore(final KeptText _text) implements JellyfinStore {
  @override
  Future<JellyfinState> read() async {
    try {
      if (await _text.read() case final text?) {
        return jellyfinStateFromJson(jsonDecode(text));
      }
    } on Object {
      // What isn't JSON: start afresh.
    }
    return JellyfinState(deviceId: newJellyfinDeviceId());
  }

  @override
  Future<void> write(JellyfinState state) =>
      _text.write(jsonEncode(jellyfinStateToJson(state)));
}
