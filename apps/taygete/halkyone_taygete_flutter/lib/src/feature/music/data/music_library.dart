import 'package:flutter/foundation.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/jellyfin_client.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/music_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/model/music_track.dart';
import 'package:http/http.dart' as http;

/// The person's music on Jellyfin, on this phone (ADR 0030, D47): the
/// server signed in to, with Quick Connect or a password, and the
/// playlists marked for running.
class MusicLibrary(
  final MusicStore _store,
  final JellyfinTokenStore _tokens, {
  required final String version,
  final http.Client? client,
}) {
  late final ValueNotifier<MusicSettings> settings = ValueNotifier(
    _store.read(),
  );

  late final jellyfin = JellyfinClient(
    client ?? http.Client(),
    deviceId: settings.value.deviceId,
    version: version,
  );

  /// Forgets the tokens of people the device no longer keeps, and who is
  /// signed in where their token is gone.
  Future<void> open() async {
    await _tokens.forgetOthers();
    if (settings.value.signedIn && await _tokens.read() == null) {
      _set(settings.value.signedOut());
    }
  }

  /// What the server at [address] is.
  Future<JellyfinServer> find(Uri address) => jellyfin.server(address);

  /// Signs in to [server] with the Quick Connect request [secret] belongs
  /// to, once approved.
  Future<void> signInWithQuickConnect(
    JellyfinServer server,
    String secret,
  ) async {
    await _signedIn(
      server,
      await jellyfin.authenticateWithQuickConnect(server.address, secret),
    );
  }

  /// Signs in to [server] with [name] and [password].
  Future<void> signInWithPassword(
    JellyfinServer server,
    String name,
    String password,
  ) async {
    await _signedIn(
      server,
      await jellyfin.authenticateByName(server.address, name, password),
    );
  }

  /// The person's playlists of music; a token Jellyfin took back signs the
  /// person out here too.
  Future<List<JellyfinPlaylist>> playlists() => _asking(jellyfin.playlists);

  /// The tracks of the playlist [playlist].
  Future<List<MusicTrack>> tracks(String playlist) => _asking(
    (address, session) => jellyfin.tracks(address, session, playlist),
  );

  /// What [ask] answers as the person signed in.
  Future<T> _asking<T>(
    Future<T> Function(Uri address, JellyfinSession session) ask,
  ) async {
    final current = settings.value;
    final token = await _tokens.read();
    if (!current.signedIn || token == null) {
      throw const JellyfinException(JellyfinFailure.refused);
    }
    try {
      return await ask(current.address!, (
        token: token,
        userId: current.userId!,
      ));
    } on JellyfinException catch (error) {
      if (error.failure == JellyfinFailure.refused) {
        await _tokens.keep(null);
        _set(settings.value.signedOut());
      }
      rethrow;
    }
  }

  /// Marks [playlist] for running, or no longer.
  void mark(JellyfinPlaylist playlist, {required bool on}) {
    final playlists = {...settings.value.playlists};
    if (on) {
      playlists[playlist.id] = playlist.name;
    } else {
      playlists.remove(playlist.id);
    }
    _set(settings.value.copyWith(playlists: playlists));
  }

  /// Remembers what the Record sheet plays, by its name (D48).
  void playInRecording(String choice) =>
      _set(settings.value.copyWith(inRecording: choice));

  /// Keeps smaller copies of files above [MusicSettings.smallerAbove], or
  /// the files as they are (D52).
  void keepSmaller({required bool on}) =>
      _set(settings.value.copyWith(smaller: on));

  /// Unmarks every playlist, which deletes their music on this phone.
  void unmarkAll() => _set(settings.value.copyWith(playlists: const {}));

  /// Signs out: the token ended on the server where it can be, forgotten
  /// here, and the marked playlists with it.
  Future<void> signOut() async {
    final current = settings.value;
    final token = await _tokens.read();
    if (current.signedIn && token != null) {
      await jellyfin.signOut(current.address!, (
        token: token,
        userId: current.userId!,
      ));
    }
    await _tokens.keep(null);
    _set(current.signedOut());
  }

  void dispose() => settings.dispose();

  Future<void> _signedIn(JellyfinServer server, JellyfinSignIn signedIn) async {
    await _tokens.keep(signedIn.token);
    _set(
      MusicSettings(
        deviceId: settings.value.deviceId,
        inRecording: settings.value.inRecording,
        smaller: settings.value.smaller,
        address: server.address,
        serverName: server.name,
        serverId: server.id,
        userId: signedIn.userId,
        userName: signedIn.userName,
      ),
    );
  }

  void _set(MusicSettings value) {
    _store.save(value);
    settings.value = value;
  }
}
