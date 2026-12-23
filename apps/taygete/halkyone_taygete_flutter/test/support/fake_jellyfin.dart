import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:halkyone_taygete_flutter/src/feature/music/data/music_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/music_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// A Jellyfin server for tests (ADR 0030, D47), at
/// `https://music.example.org`: Ada signs in with the password `pw` or with
/// Quick Connect once [approve]d; her token `token-<n>` holds until
/// [revoke]d.
class FakeJellyfin({
  /// Whether it signs in with Quick Connect.
  final bool quickConnect = true,
}) {
  final requests = <http.Request>[];
  var _approved = false;
  var _tokens = 0;
  final _valid = <String>{};
  List<Map<String, Object?>> playlists = [
    {'Id': 'p1', 'Name': 'Tempo', 'MediaType': 'Audio', 'ChildCount': 42},
    {'Id': 'p2', 'Name': 'Easy', 'MediaType': 'Audio', 'ChildCount': 1},
  ];

  /// The tracks of each playlist, by its ID; one missing is a 404.
  Map<String, List<Map<String, Object?>>> tracks = {
    'p1': [track('t1', 'One'), track('t2', 'Two')],
    'p2': [track('t2', 'Two'), track('t3', 'Three')],
  };

  /// The tracks whose download fails with a server error.
  final broken = <String>{};

  /// The tracks downloaded, in order.
  final downloads = <String>[];

  /// A track as Jellyfin lists it, its file of [codec] at [bitrate] bits a
  /// second.
  static Map<String, Object?> track(
    String id,
    String name, {
    String codec = 'mp3',
    int bitrate = 320000,
  }) => {
    'Id': id,
    'Name': name,
    'Type': 'Audio',
    'AlbumArtist': 'Band',
    'Album': 'Album',
    'RunTimeTicks': 1800000000,
    'MediaSources': [
      {
        'Bitrate': bitrate,
        'MediaStreams': [
          {'Type': 'Audio', 'Codec': codec},
        ],
      },
    ],
  };

  void approve() => _approved = true;

  void revoke() => _valid.clear();

  /// Tokens given and still valid.
  Set<String> get valid => {..._valid};

  late final http.Client client = MockClient((request) async {
    requests.add(request);
    final token = RegExp(
      'Token="([^"]+)"',
    ).firstMatch(request.headers['authorization'] ?? '')?.group(1);
    http.Response json(Object? body, [int status = 200]) =>
        http.Response(jsonEncode(body), status);
    String signIn() {
      final token = 'token-${++_tokens}';
      _valid.add(token);
      return token;
    }

    switch ('${request.method} ${request.url.path}') {
      case 'GET /System/Info/Public':
        return json({
          'ServerName': 'Home',
          'Id': 'server-1',
          'Version': '10.10.7',
        });
      case 'GET /QuickConnect/Enabled':
        return json(quickConnect);
      case 'POST /QuickConnect/Initiate':
        return quickConnect
            ? json({'Code': '123456', 'Secret': 'secret-1'})
            : json(null, 401);
      case 'GET /QuickConnect/Connect':
        return json({'Authenticated': _approved});
      case 'POST /Users/AuthenticateWithQuickConnect':
        return _approved
            ? json({
                'AccessToken': signIn(),
                'User': {'Id': 'user-1', 'Name': 'Ada'},
              })
            : json(null, 401);
      case 'POST /Users/AuthenticateByName':
        final body = jsonDecode(request.body) as Map<String, Object?>;
        return body['Username'] == 'Ada' && body['Pw'] == 'pw'
            ? json({
                'AccessToken': signIn(),
                'User': {'Id': 'user-1', 'Name': 'Ada'},
              })
            : json(null, 401);
      case 'GET /Items':
        return _valid.contains(token)
            ? json({'Items': playlists})
            : json(null, 401);
      case _ when request.url.path.startsWith('/Playlists/'):
        final id = request.url.pathSegments[1];
        if (!_valid.contains(token)) {
          return json(null, 401);
        }
        return tracks[id] == null
            ? json(null, 404)
            : json({'Items': tracks[id]});
      case _ when request.url.path.startsWith('/Audio/'):
        final id = request.url.pathSegments[1];
        if (!_valid.contains(token)) {
          return json(null, 401);
        }
        if (broken.contains(id)) {
          return http.Response('', 500);
        }
        downloads.add(id);
        return http.Response(
          request.url.path.endsWith('.webm') ? 'opus of $id' : 'audio of $id',
          200,
        );
      case 'POST /Sessions/Logout':
        _valid.remove(token);
        return http.Response('', 204);
    }
    return http.Response('', 404);
  });
}

/// A [MusicPlatform] whose music job runs when a test says ([run]), as
/// `MusicFetcher.kt` does: each track from [jellyfin] into the folder, a
/// line each in `fetched.txt`, its tempo from [tempos] by its ID.
class FakeMusicPlatform([final FakeJellyfin? jellyfin])
    implements MusicPlatform {
  bool unmeteredNow = true;
  final tempos = <String, double>{'t1': 128, 't2': 172.5};
  final analysed = <String>[];

  /// The job as last scheduled; null where none is.
  MusicJob? job;
  final _fetched = StreamController<void>.broadcast();

  @override
  Future<bool> unmetered() async => unmeteredNow;

  @override
  Future<void> schedule(MusicJob? job) async => this.job = job;

  @override
  Stream<void> get fetched => _fetched.stream;

  /// Runs the job as scheduled, with the token [token].
  Future<void> run(String token) async {
    final job = this.job;
    if (job == null || !unmeteredNow) {
      return;
    }
    final lines = File('${job.folder}/fetched.txt');
    final done = {
      if (lines.existsSync())
        for (final line in lines.readAsLinesSync())
          if (jsonDecode(line) case {
            'id': final String id,
            'copy': final String copy,
          })
            '$id/$copy',
    };
    for (final track in job.tracks) {
      if (done.contains('${track.id}/${track.copy.name}')) {
        continue;
      }
      final response = await jellyfin!.client.get(
        Uri.parse('${job.address}${track.path}'),
        headers: {'authorization': '${job.client}, Token="$token"'},
      );
      if (response.statusCode >= 300) {
        continue;
      }
      final file = File('${job.folder}/${track.id}')
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync(response.bodyBytes);
      if (track.analyse) {
        analysed.add(track.id);
      }
      lines.writeAsStringSync(
        '${jsonEncode({
          'id': track.id,
          'copy': track.copy.name,
          'bytes': file.lengthSync(),
          if (track.analyse) ...{'tempo': tempos[track.id], 'analysed': true},
        })}\n',
        mode: FileMode.append,
      );
      _fetched.add(null);
    }
  }
}

/// A [JellyfinTokenStore] in memory, with others' tokens in [others].
class MemoryJellyfinTokenStore() implements JellyfinTokenStore {
  String? token;
  final others = <String>{'someone-else'};

  @override
  Future<String?> read() async => token;

  @override
  Future<void> keep(String? token) async => this.token = token;

  @override
  Future<void> forgetOthers() async => others.clear();
}
