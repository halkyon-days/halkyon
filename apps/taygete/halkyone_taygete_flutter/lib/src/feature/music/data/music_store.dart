import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'dart:math' show Random;

import 'package:equatable/equatable.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Music from Jellyfin on this phone, for one person (ADR 0030, D47): never
/// synced, nothing of it on Taygete's server.
final class const MusicSettings({
  /// The ID Jellyfin knows this phone's Taygete by, made once.
  required final String deviceId,

  /// The server signed in to; null before.
  final Uri? address,
  final String? serverName,
  final String? serverId,

  /// Who is signed in there; null before.
  final String? userId,
  final String? userName,

  /// The playlists marked for running: their names by their IDs.
  final Map<String, String> playlists = const {},

  /// What the Record sheet plays, as last chosen (D48): a `MusicChoice`'s
  /// name; null before.
  final String? inRecording,

  /// Whether files above [smallerAbove], but for [lossy] ones, are kept as
  /// smaller copies (D52).
  final bool smaller = true,
}) with Equatable {
  /// The bits a second above which a smaller copy is kept of a file whose
  /// codec isn't one of [lossy] (D52): FLAC, ALAC, WAV and their like.
  static const smallerAbove = 256000;

  /// The lossy codecs, as Jellyfin names them, whose files are kept as they
  /// are at any rate: transcoding them loses their quality twice.
  static const lossy = {'mp3', 'aac', 'vorbis', 'opus'};

  /// Whether someone is signed in (their token in the keyring).
  bool get signedIn => address != null && userId != null;

  /// Signed out of the server: the device's ID kept, as Jellyfin lists
  /// devices by it.
  MusicSettings signedOut() => MusicSettings(
    deviceId: deviceId,
    inRecording: inRecording,
    smaller: smaller,
  );

  MusicSettings copyWith({
    Map<String, String>? playlists,
    String? inRecording,
    bool? smaller,
  }) => MusicSettings(
    deviceId: deviceId,
    address: address,
    serverName: serverName,
    serverId: serverId,
    userId: userId,
    userName: userName,
    playlists: playlists ?? this.playlists,
    inRecording: inRecording ?? this.inRecording,
    smaller: smaller ?? this.smaller,
  );

  @override
  List<Object?> get props => [
    deviceId,
    address,
    serverName,
    serverId,
    userId,
    userName,
    playlists,
    inRecording,
    smaller,
  ];
}

/// Keeps [MusicSettings] in a file of the person's folder (`music.json`); a
/// file it can't read is none, so the person signs in again.
class MusicStore(final File _file) {
  MusicSettings read() {
    if (_file.existsSync()) {
      try {
        if (jsonDecode(_file.readAsStringSync())
            case {
                  'deviceId': final String deviceId,
                } &&
                final Map<String, Object?> json) {
          return MusicSettings(
            deviceId: deviceId,
            address: switch (json['address']) {
              final String address => Uri.tryParse(address),
              _ => null,
            },
            serverName: json['serverName'] as String?,
            serverId: json['serverId'] as String?,
            userId: json['userId'] as String?,
            userName: json['userName'] as String?,
            playlists: {
              ...(json['playlists'] as Map<String, Object?>? ?? const {})
                  .cast<String, String>(),
            },
            inRecording: json['inRecording'] as String?,
            smaller: json['smaller'] != false,
          );
        }
      } on Object catch (error) {
        log('Music settings not read: ${error.runtimeType}', name: 'Music');
      }
    }
    final settings = MusicSettings(deviceId: _newDeviceId());
    save(settings);
    return settings;
  }

  void save(MusicSettings settings) {
    _file.parent.createSync(recursive: true);
    _file.writeAsStringSync(
      jsonEncode({
        'deviceId': settings.deviceId,
        'address': settings.address?.toString(),
        'serverName': settings.serverName,
        'serverId': settings.serverId,
        'userId': settings.userId,
        'userName': settings.userName,
        'playlists': settings.playlists,
        'inRecording': settings.inRecording,
        'smaller': settings.smaller,
      }),
    );
  }

  static String _newDeviceId() {
    final random = Random.secure();
    return [
      for (var i = 0; i < 16; i++)
        random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
  }
}

/// Where the person's Jellyfin token is kept on this phone.
abstract interface class JellyfinTokenStore() {
  Future<String?> read();

  /// Keeps [token]; null forgets it.
  Future<void> keep(String? token);

  /// Forgets the tokens of everyone else, whose folders the device no
  /// longer keeps (one person at a time, as `PersonFolders.openOnly`).
  Future<void> forgetOthers();
}

/// [JellyfinTokenStore] in Taygete's own store on Android (ADR 0030, D52),
/// over `one.halky.taygete/music` (`JellyfinTokens.kt`: sealed under a key
/// of the Keystore's, where the music job reads it too). A token the system's
/// keyring kept before, under `taygete_jellyfin:` and the person's ID, is moved
/// over as it is first read, and leaves the keyring.
class AndroidJellyfinTokenStore(
  final String _person, {
  final MethodChannel _channel = const MethodChannel('one.halky.taygete/music'),
  final FlutterSecureStorage _keyring = const FlutterSecureStorage(),
}) implements JellyfinTokenStore {
  static const _keyringPrefix = 'taygete_jellyfin:';

  String get _keyringKey => '$_keyringPrefix$_person';

  @override
  Future<String?> read() async {
    final token = await _channel.invokeMethod<String>('tokenRead', {
      'person': _person,
    });
    if (token != null) {
      return token;
    }
    final before = await _keyring.read(key: _keyringKey);
    if (before != null) {
      await keep(before);
    }
    return before;
  }

  @override
  Future<void> keep(String? token) async {
    await _channel.invokeMethod<void>('tokenKeep', {
      'person': _person,
      'token': token,
    });
    await _keyring.delete(key: _keyringKey);
  }

  @override
  Future<void> forgetOthers() async {
    await _channel.invokeMethod<void>('tokenForgetOthers', {'person': _person});
    for (final key in [...(await _keyring.readAll()).keys]) {
      if (key.startsWith(_keyringPrefix) && key != _keyringKey) {
        await _keyring.delete(key: key);
      }
    }
  }
}
