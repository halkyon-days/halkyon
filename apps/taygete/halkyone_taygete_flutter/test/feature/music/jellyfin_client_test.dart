import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/jellyfin_client.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/model/music_track.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Jellyfin as Taygete asks it (ADR 0030, D47): what the server is, signing in
/// with Quick Connect or a password, and the person's playlists.
void main() {
  final address = Uri.parse('https://music.example.org/jellyfin');

  /// A Jellyfin server answering [routes] by path, as JSON; every request it
  /// saw in [seen].
  JellyfinClient serving(
    Map<String, (int, Object?)> routes, {
    List<http.Request>? seen,
  }) => JellyfinClient(
    MockClient((request) async {
      seen?.add(request);
      final route = routes['${request.method} ${request.url.path}'];
      if (route == null) {
        return http.Response('', 404);
      }
      return http.Response(
        jsonEncode(route.$2),
        route.$1,
        headers: {'content-type': 'application/json'},
      );
    }),
    deviceId: 'device-1',
    version: '0.1.0',
  );

  group('an address as typed', () {
    test('becomes https without a scheme, keeps its path, drops a trailing '
        'slash', () {
      expect(
        jellyfinAddress(' music.example.org/jellyfin/ '),
        Uri.parse('https://music.example.org/jellyfin'),
      );
      expect(
        jellyfinAddress('http://192.168.1.4:8096'),
        Uri.parse('http://192.168.1.4:8096'),
      );
    });

    test('is none without a host or with another scheme', () {
      expect(jellyfinAddress(''), isNull);
      expect(jellyfinAddress('ftp://music.example.org'), isNull);
      expect(jellyfinAddress('https://'), isNull);
    });

    test('in clear is http to anywhere but this phone itself (D47)', () {
      bool inClear(String typed) => jellyfinInClear(jellyfinAddress(typed)!);
      expect(inClear('http://192.168.1.4:8096'), isTrue);
      expect(inClear('http://music.example.org'), isTrue);
      expect(inClear('http://127.0.0.2:8096'), isTrue);
      expect(inClear('https://192.168.1.4:8920'), isFalse);
      expect(inClear('music.example.org'), isFalse);
      expect(inClear('http://localhost:8096'), isFalse);
      expect(inClear('http://LocalHost:8096'), isFalse);
      expect(inClear('http://127.0.0.1:8096'), isFalse);
    });
  });

  test('a server says its name and whether Quick Connect is on', () async {
    final seen = <http.Request>[];
    final client = serving({
      'GET /jellyfin/System/Info/Public': (
        200,
        {'ServerName': 'Home', 'Id': 'server-1', 'Version': '10.10.7'},
      ),
      'GET /jellyfin/QuickConnect/Enabled': (200, true),
    }, seen: seen);

    final server = await client.server(address);

    expect(server.name, 'Home');
    expect(server.id, 'server-1');
    expect(server.quickConnect, isTrue);
    expect(
      seen.first.headers['authorization'],
      'MediaBrowser Client="Taygete", Device="Android", '
      'DeviceId="device-1", Version="0.1.0"',
    );
  });

  test("what answers without Jellyfin's basics is not Jellyfin, and what "
      "doesn't answer is unreachable", () async {
    await expectLater(
      serving({
        'GET /jellyfin/System/Info/Public': (200, {'hello': 'world'}),
      }).server(address),
      throwsA(
        isA<JellyfinException>().having(
          (e) => e.failure,
          'failure',
          JellyfinFailure.notJellyfin,
        ),
      ),
    );
    await expectLater(
      serving({}).server(address),
      throwsA(
        isA<JellyfinException>().having(
          (e) => e.failure,
          'failure',
          JellyfinFailure.notJellyfin,
        ),
      ),
    );
    final down = JellyfinClient(
      MockClient((request) => throw http.ClientException('down')),
      deviceId: 'device-1',
      version: '0.1.0',
    );
    await expectLater(
      down.server(address),
      throwsA(
        isA<JellyfinException>().having(
          (e) => e.failure,
          'failure',
          JellyfinFailure.unreachable,
        ),
      ),
    );
  });

  test(
    'Quick Connect: a code to show, approved, then a token of its own',
    () async {
      final seen = <http.Request>[];
      var approved = false;
      final client = JellyfinClient(
        MockClient((request) async {
          seen.add(request);
          final body = switch ('${request.method} ${request.url.path}') {
            'POST /jellyfin/QuickConnect/Initiate' => {
              'Secret': 'secret-1',
              'Code': '123456',
            },
            'GET /jellyfin/QuickConnect/Connect' => {'Authenticated': approved},
            'POST /jellyfin/Users/AuthenticateWithQuickConnect' => {
              'AccessToken': 'token-1',
              'User': {'Id': 'user-1', 'Name': 'Ada'},
            },
            _ => null,
          };
          return http.Response(jsonEncode(body), body == null ? 404 : 200);
        }),
        deviceId: 'device-1',
        version: '0.1.0',
      );

      final code = await client.initiateQuickConnect(address);
      expect(code.code, '123456');
      expect(await client.quickConnectApproved(address, code.secret), isFalse);
      approved = true;
      expect(await client.quickConnectApproved(address, code.secret), isTrue);
      final signedIn = await client.authenticateWithQuickConnect(
        address,
        code.secret,
      );

      expect(signedIn, (token: 'token-1', userId: 'user-1', userName: 'Ada'));
      expect(seen[1].url.queryParameters, {'Secret': 'secret-1'});
      expect(jsonDecode(seen.last.body), {'Secret': 'secret-1'});
    },
  );

  test('Quick Connect switched off is said so', () async {
    await expectLater(
      serving({
        'POST /jellyfin/QuickConnect/Initiate': (401, null),
      }).initiateQuickConnect(address),
      throwsA(
        isA<JellyfinException>().having(
          (e) => e.failure,
          'failure',
          JellyfinFailure.quickConnectOff,
        ),
      ),
    );
  });

  test('a password signs in; a wrong one is refused', () async {
    final seen = <http.Request>[];
    final client = serving({
      'POST /jellyfin/Users/AuthenticateByName': (
        200,
        {
          'AccessToken': 'token-2',
          'User': {'Id': 'user-2', 'Name': 'Grace'},
        },
      ),
    }, seen: seen);
    expect(
      await client.authenticateByName(address, 'Grace', 'pw'),
      (token: 'token-2', userId: 'user-2', userName: 'Grace'),
    );
    expect(jsonDecode(seen.single.body), {'Username': 'Grace', 'Pw': 'pw'});

    await expectLater(
      serving({
        'POST /jellyfin/Users/AuthenticateByName': (401, null),
      }).authenticateByName(address, 'Grace', 'wrong'),
      throwsA(
        isA<JellyfinException>().having(
          (e) => e.failure,
          'failure',
          JellyfinFailure.refused,
        ),
      ),
    );
  });

  test(
    "the person's playlists of music, with the token; videos' left out",
    () async {
      final seen = <http.Request>[];
      final client = serving({
        'GET /jellyfin/Items': (
          200,
          {
            'Items': [
              {
                'Id': 'p1',
                'Name': 'Tempo',
                'MediaType': 'Audio',
                'ChildCount': 42,
              },
              {'Id': 'p2', 'Name': 'Films', 'MediaType': 'Video'},
              {'Id': 'p3', 'Name': 'Old'},
            ],
          },
        ),
      }, seen: seen);
      const session = (token: 'token-1', userId: 'user-1');

      final playlists = await client.playlists(address, session);

      expect(playlists, const [
        JellyfinPlaylist(id: 'p1', name: 'Tempo', tracks: 42),
        JellyfinPlaylist(id: 'p3', name: 'Old'),
      ]);
      expect(seen.single.url.queryParameters, {
        'userId': 'user-1',
        'includeItemTypes': 'Playlist',
        'recursive': 'true',
        'sortBy': 'SortName',
        'fields': 'ChildCount',
      });
      expect(
        seen.single.headers['authorization'],
        endsWith(', Token="token-1"'),
      );
    },
  );

  test("a playlist's tracks in its order: their artist, album, length and "
      "file's bitrate; what isn't audio left out", () async {
    final seen = <http.Request>[];
    final client = serving({
      'GET /jellyfin/Playlists/p1/Items': (
        200,
        {
          'Items': [
            {
              'Id': 't1',
              'Name': 'One',
              'Type': 'Audio',
              'Artists': ['Singer', 'Guest'],
              'RunTimeTicks': 2100000000,
              'MediaSources': [
                {
                  'Bitrate': 912000,
                  'MediaStreams': [
                    {'Type': 'Video', 'Codec': 'mjpeg'},
                    {'Type': 'Audio', 'Codec': 'flac'},
                  ],
                },
              ],
            },
            {'Id': 'v1', 'Name': 'Clip', 'Type': 'MusicVideo'},
            {
              'Id': 't2',
              'Name': 'Two',
              'Type': 'Audio',
              'AlbumArtist': 'Band',
              'Album': 'Album',
            },
          ],
        },
      ),
    }, seen: seen);

    final tracks = await client.tracks(address, (
      token: 'token-1',
      userId: 'user-1',
    ), 'p1');

    expect(tracks.map((track) => track.id), ['t1', 't2']);
    expect(tracks.first.artist, 'Singer');
    expect(tracks.first.length, const Duration(seconds: 210));
    expect(tracks.first.bitrate, 912000);
    expect(tracks.first.codec, 'flac');
    expect(tracks.last.artist, 'Band');
    expect(tracks.last.album, 'Album');
    expect(tracks.last.bitrate, isNull);
    expect(seen.single.url.queryParameters, {
      'userId': 'user-1',
      'fields': 'MediaSources',
    });
  });

  test('a track comes as Jellyfin keeps it, or transcoded to Opus at '
      '128 kbps in WebM (D52)', () {
    expect(
      JellyfinClient.audioPath('t1', MusicCopy.original),
      '/Audio/t1/stream?static=true',
    );
    expect(
      JellyfinClient.audioPath('t1', MusicCopy.smaller),
      '/Audio/t1/stream.webm'
      '?audioCodec=opus&audioBitRate=128000&maxAudioChannels=2',
    );
  });

  test('a token Jellyfin no longer takes is refused', () async {
    await expectLater(
      serving({
        'GET /jellyfin/Items': (401, null),
      }).playlists(address, (token: 'old', userId: 'user-1')),
      throwsA(
        isA<JellyfinException>().having(
          (e) => e.failure,
          'failure',
          JellyfinFailure.refused,
        ),
      ),
    );
  });
}
