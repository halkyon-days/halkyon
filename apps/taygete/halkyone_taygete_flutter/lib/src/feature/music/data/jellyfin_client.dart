import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/model/music_track.dart';
import 'package:http/http.dart' as http;

/// Why Jellyfin couldn't be asked (ADR 0030, D47).
enum JellyfinFailure() {
  /// Nothing answered at the address.
  unreachable,

  /// Something answered, but not Jellyfin.
  notJellyfin,

  /// Jellyfin refused: a wrong password, a token taken back.
  refused,

  /// The server has Quick Connect switched off.
  quickConnectOff,

  /// Jellyfin answered with an error of its own.
  failed,
}

/// Jellyfin couldn't be asked, for [failure].
final class const JellyfinException(final JellyfinFailure failure)
    implements Exception {
  @override
  String toString() => 'JellyfinException(${failure.name})';
}

/// A Jellyfin server as it describes itself.
final class const JellyfinServer({
  required final Uri address,
  required final String name,
  required final String id,

  /// Whether it signs in with Quick Connect.
  final bool quickConnect = false,
}) with Equatable {
  @override
  List<Object?> get props => [address, name, id, quickConnect];
}

/// A Quick Connect request: the code the person approves, the secret
/// Taygete keeps.
typedef QuickConnectCode = ({String code, String secret});

/// What signing in gives: Taygete's own token, and whose it is.
typedef JellyfinSignIn = ({String token, String userId, String userName});

/// What asking as the person takes.
typedef JellyfinSession = ({String token, String userId});

/// A playlist of the person's on Jellyfin.
final class const JellyfinPlaylist({
  required final String id,
  required final String name,

  /// How many items Jellyfin counts in it.
  final int tracks = 0,
}) with Equatable {
  @override
  List<Object?> get props => [id, name, tracks];
}

/// [typed] as a Jellyfin server's address: https where it names no scheme,
/// its path kept (a server under `/jellyfin`), no trailing slash; null where
/// it names no host or another scheme than http and https.
Uri? jellyfinAddress(String typed) {
  final trimmed = typed.trim();
  final withScheme = trimmed.contains('://') ? trimmed : 'https://$trimmed';
  final uri = Uri.tryParse(withScheme);
  if (uri == null ||
      uri.host.isEmpty ||
      !(uri.scheme == 'https' || uri.scheme == 'http')) {
    return null;
  }
  return Uri(
    scheme: uri.scheme,
    host: uri.host,
    port: uri.hasPort ? uri.port : null,
    path: uri.path.replaceAll(RegExp(r'/+$'), ''),
  );
}

/// Whether [address] would carry the password and the token in clear: http
/// to anywhere but this phone itself (D47). Taygete asks Jellyfin over https
/// alone, but for a server on the phone (`localhost`, `127.0.0.1`), which
/// the app's network security config lets the downloads reach too.
bool jellyfinInClear(Uri address) =>
    address.scheme == 'http' &&
    !const {'localhost', '127.0.0.1'}.contains(address.host.toLowerCase());

/// Jellyfin's API as Taygete asks it (D47), over plain HTTP: as the client
/// "Taygete" on the device `deviceId`, to which Jellyfin ties the
/// tokens it gives.
class JellyfinClient(
  final http.Client _http, {
  required final String deviceId,
  required final String version,
  final String device = 'Android',
}) {
  static const _timeout = Duration(seconds: 15);

  /// What [address] is; [JellyfinFailure.notJellyfin] where it isn't
  /// Jellyfin.
  Future<JellyfinServer> server(Uri address) async {
    final Object? info;
    try {
      info = await _send('GET', address, '/System/Info/Public');
    } on JellyfinException catch (error) {
      if (error.failure == JellyfinFailure.unreachable) {
        rethrow;
      }
      throw const JellyfinException(JellyfinFailure.notJellyfin);
    }
    if (info case {
      'Id': final String id,
      'ServerName': final String name,
      'Version': String _,
    }) {
      var quickConnect = false;
      try {
        quickConnect =
            await _send('GET', address, '/QuickConnect/Enabled') == true;
      } on JellyfinException {
        // A server that doesn't say has it off.
      }
      return JellyfinServer(
        address: address,
        name: name,
        id: id,
        quickConnect: quickConnect,
      );
    }
    throw const JellyfinException(JellyfinFailure.notJellyfin);
  }

  /// Starts a Quick Connect request (Jellyfin 10.9 and later).
  Future<QuickConnectCode> initiateQuickConnect(Uri address) async {
    try {
      if (await _send('POST', address, '/QuickConnect/Initiate') case {
        'Code': final String code,
        'Secret': final String secret,
      }) {
        return (code: code, secret: secret);
      }
    } on JellyfinException catch (error) {
      if (error.failure == JellyfinFailure.refused) {
        throw const JellyfinException(JellyfinFailure.quickConnectOff);
      }
      rethrow;
    }
    throw const JellyfinException(JellyfinFailure.failed);
  }

  /// Whether the person approved the request [secret] belongs to.
  Future<bool> quickConnectApproved(Uri address, String secret) async =>
      switch (await _send(
        'GET',
        address,
        '/QuickConnect/Connect',
        query: {'Secret': secret},
      )) {
        {'Authenticated': true} => true,
        _ => false,
      };

  /// Signs in with the approved request [secret] belongs to.
  Future<JellyfinSignIn> authenticateWithQuickConnect(
    Uri address,
    String secret,
  ) async => _signedIn(
    await _send(
      'POST',
      address,
      '/Users/AuthenticateWithQuickConnect',
      body: {'Secret': secret},
    ),
  );

  /// Signs in with [name] and [password].
  Future<JellyfinSignIn> authenticateByName(
    Uri address,
    String name,
    String password,
  ) async => _signedIn(
    await _send(
      'POST',
      address,
      '/Users/AuthenticateByName',
      body: {'Username': name, 'Pw': password},
    ),
  );

  /// The person's playlists of music, by name; a playlist that names no
  /// type counts as music, one of videos doesn't.
  Future<List<JellyfinPlaylist>> playlists(
    Uri address,
    JellyfinSession session,
  ) async {
    final answer = await _send(
      'GET',
      address,
      '/Items',
      token: session.token,
      query: {
        'userId': session.userId,
        'includeItemTypes': 'Playlist',
        'recursive': 'true',
        'sortBy': 'SortName',
        'fields': 'ChildCount',
      },
    );
    return [
      if (answer case {'Items': final List<Object?> items})
        for (final item in items)
          if (item
              case {
                'Id': final String id,
                'Name': final String name,
              }
              when item['MediaType'] == null || item['MediaType'] == 'Audio')
            JellyfinPlaylist(
              id: id,
              name: name,
              tracks: item['ChildCount'] as int? ?? 0,
            ),
    ];
  }

  /// The tracks of the playlist [playlist], in its order; what isn't
  /// audio left out.
  Future<List<MusicTrack>> tracks(
    Uri address,
    JellyfinSession session,
    String playlist,
  ) async {
    final answer = await _send(
      'GET',
      address,
      '/Playlists/$playlist/Items',
      token: session.token,
      query: {'userId': session.userId, 'fields': 'MediaSources'},
    );
    return [
      if (answer case {'Items': final List<Object?> items})
        for (final item in items)
          if (item case {
            'Id': final String id,
            'Name': final String name,
            'Type': 'Audio',
          })
            MusicTrack(
              id: id,
              name: name,
              artist: switch (item) {
                {'AlbumArtist': final String artist} => artist,
                {'Artists': [final String artist, ...]} => artist,
                _ => null,
              },
              album: item['Album'] as String?,
              // Jellyfin counts in ticks of 100 ns.
              length: switch (item['RunTimeTicks']) {
                final int ticks => Duration(microseconds: ticks ~/ 10),
                _ => null,
              },
              bitrate: switch (item['MediaSources']) {
                [{'Bitrate': final int bitrate}, ...] => bitrate,
                _ => null,
              },
              codec: switch (item['MediaSources']) {
                [{'MediaStreams': final List<Object?> streams}, ...] =>
                  streams.whereType<Map<String, Object?>>().firstWhere(
                        (stream) => stream['Type'] == 'Audio',
                        orElse: () => const {},
                      )['Codec']
                      as String?,
                _ => null,
              },
            ),
    ];
  }

  /// The path and query under the server's address the track [id] is
  /// downloaded from as [copy] (D47, D52): as Jellyfin keeps it, or
  /// transcoded to Opus at 128 kbps in WebM.
  static String audioPath(String id, MusicCopy copy) => switch (copy) {
    MusicCopy.original => '/Audio/$id/stream?static=true',
    MusicCopy.smaller =>
      '/Audio/$id/stream.webm'
          '?audioCodec=opus&audioBitRate=128000&maxAudioChannels=2',
  };

  /// The `Authorization` header Taygete asks with, without a token: the
  /// music job adds the token it keeps (D52).
  String get clientAuthorization => _authorization(null);

  /// Ends [session]'s token on the server; what fails is left, as the
  /// device forgets the token anyway.
  Future<void> signOut(Uri address, JellyfinSession session) async {
    try {
      await _send('POST', address, '/Sessions/Logout', token: session.token);
    } on JellyfinException {
      // The server keeps it until its operator ends it.
    }
  }

  static bool _unreachable(Object error) =>
      error is http.ClientException ||
      error is SocketException ||
      error is TimeoutException ||
      error is HandshakeException;

  JellyfinSignIn _signedIn(Object? answer) {
    if (answer case {
      'AccessToken': final String token,
      'User': {'Id': final String userId, 'Name': final String userName},
    }) {
      return (token: token, userId: userId, userName: userName);
    }
    throw const JellyfinException(JellyfinFailure.failed);
  }

  String _authorization(String? token) =>
      'MediaBrowser Client="Taygete", Device="$device", '
      'DeviceId="$deviceId", Version="$version"'
      '${token == null ? '' : ', Token="$token"'}';

  Future<Object?> _send(
    String method,
    Uri address,
    String path, {
    String? token,
    Map<String, String>? query,
    Map<String, Object?>? body,
  }) async {
    final request =
        http.Request(
            method,
            address.replace(
              path: '${address.path}$path',
              queryParameters: query,
            ),
          )
          ..headers['authorization'] = _authorization(token)
          ..headers['accept'] = 'application/json';
    if (body != null) {
      request
        ..headers['content-type'] = 'application/json'
        ..body = jsonEncode(body);
    }
    final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _http.send(request).timeout(_timeout),
      ).timeout(_timeout);
    } on Object catch (error) {
      if (_unreachable(error)) {
        throw const JellyfinException(JellyfinFailure.unreachable);
      }
      rethrow;
    }
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw const JellyfinException(JellyfinFailure.refused);
    }
    if (response.statusCode >= 300) {
      throw const JellyfinException(JellyfinFailure.failed);
    }
    if (response.body.isEmpty) {
      return null;
    }
    try {
      return jsonDecode(response.body);
    } on FormatException {
      throw const JellyfinException(JellyfinFailure.notJellyfin);
    }
  }
}
