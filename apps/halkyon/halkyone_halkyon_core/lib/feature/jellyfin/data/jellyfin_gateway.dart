import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:http/http.dart' as http;

/// Why talking to a Jellyfin server failed.
enum JellyfinProblem() {
  /// Nothing answered at the address, or not in time.
  unreachable,

  /// The address is plain HTTP, which the app doesn't send a password or a
  /// token over.
  notEncrypted,

  /// Something answered, but not as a Jellyfin server does.
  notJellyfin,

  /// The name or password is wrong.
  wrongCredentials,

  /// The server no longer takes the token: signed out there.
  signedOut,

  /// The account may not download files (Jellyfin's *Allow media
  /// downloading*), which a book needs (Halkyon's ADR 0048, D5).
  downloadForbidden,

  /// The server refused or failed otherwise.
  failed,
}

/// A file coming from the server: its length in bytes where the server
/// says, and its bytes as they come.
typedef JellyfinDownload = ({int? length, Stream<List<int>> bytes});

/// Talking to a Jellyfin server failed, for [problem].
final class JellyfinException({required final JellyfinProblem problem})
    implements Exception {
  @override
  String toString() => 'JellyfinException(${problem.name})';
}

/// How the app names itself to Jellyfin servers, which list it among the
/// person's devices: this device's id, its name, and the app's version.
typedef JellyfinDevice = ({String id, String name, String version});

/// The boundary to Jellyfin servers. Tests replace it with a fake.
abstract interface class JellyfinGateway() {
  /// The server at [address].
  Future<JellyfinServer> server(Uri address);

  /// Whether [server] lets devices sign in with a code (Quick Connect).
  Future<bool> quickConnectEnabled(JellyfinServer server);

  /// The people [server] shows on its login screen.
  Future<List<JellyfinPublicUser>> publicUsers(JellyfinServer server);

  /// Signs in to [server] as [user] with [password].
  Future<JellyfinAccount> signIn(
    JellyfinServer server,
    String user,
    String password,
  );

  /// Asks [server] for a Quick Connect code to approve in another of the
  /// person's apps, and the secret this device then signs in with.
  Future<({String code, String secret})> startQuickConnect(
    JellyfinServer server,
  );

  /// Whether the code for [secret] was approved.
  Future<bool> quickConnectApproved(JellyfinServer server, String secret);

  /// Signs in to [server] with the approved [secret].
  Future<JellyfinAccount> finishQuickConnect(
    JellyfinServer server,
    String secret,
  );

  /// Ends [account]'s session on its server.
  Future<void> signOut(JellyfinAccount account);

  /// The libraries [account] sees, but those of books.
  Future<List<JellyfinItem>> libraries(JellyfinAccount account);

  /// What the library, show, season or folder [parentId] holds, in its
  /// order: seasons and episodes by number, the rest by name; no books.
  Future<List<JellyfinItem>> children(
    JellyfinAccount account,
    String parentId,
  );

  /// The libraries of books [account] sees (Halkyon's ADR 0048, D2).
  Future<List<JellyfinItem>> bookLibraries(JellyfinAccount account);

  /// The folders and books the books library or folder [parentId] holds,
  /// by name, each book with its format and size where the server says.
  Future<List<JellyfinItem>> books(JellyfinAccount account, String parentId);

  /// Every book within the library or folder [parentId], at any depth, by
  /// name; in every library of books without one.
  Future<List<JellyfinItem>> allBooks(
    JellyfinAccount account, {
    String? parentId,
  });

  /// The file of the book [itemId] as stored; throws
  /// [JellyfinProblem.downloadForbidden] where the account may not
  /// download.
  Future<JellyfinDownload> download(JellyfinAccount account, String itemId);

  /// Shows, films, episodes and videos whose name has [term].
  Future<List<JellyfinItem>> search(JellyfinAccount account, String term);

  /// The item [id].
  Future<JellyfinItem> item(JellyfinAccount account, String id);

  /// What watching the video [itemId] takes.
  Future<JellyfinPlayback> playback(JellyfinAccount account, String itemId);

  /// The video's stream, as it is stored: no server transcodes.
  Uri streamOf(JellyfinAccount account, JellyfinPlayback playback);

  /// The headers every request to [account]'s server carries, the
  /// stream's too.
  Map<String, String> headersOf(JellyfinAccount account);

  /// The subtitle track [track] of [playback], as WebVTT: Jellyfin
  /// converts text subtitles of any format (ASS, SubRip, embedded).
  Future<String> subtitles(
    JellyfinAccount account,
    JellyfinPlayback playback,
    JellyfinSubtitleTrack track,
  );

  /// The lyrics of the song [itemId], line by line, each with when it is
  /// sung if they are timed; empty without lyrics.
  Future<List<({String text, Duration? start})>> lyrics(
    JellyfinAccount account,
    String itemId,
  );

  /// The picture of [item], [height] pixels high.
  Uri imageOf(JellyfinAccount account, JellyfinItem item, {int height});

  /// Tells the server [playback] started, went on to [position], or ended
  /// there ([stopped]): it keeps where to resume, and what was watched.
  Future<void> report(
    JellyfinAccount account,
    JellyfinPlayback playback,
    Duration position, {
    bool paused = false,
    bool started = false,
    bool stopped = false,
  });
}

/// [JellyfinGateway] over HTTP, with Jellyfin's API (checked with
/// Jellyfin v12.2.0; v10.9 and later answer the same requests). Field names
/// are read whatever their case: Jellyfin moves from PascalCase to
/// camelCase, endpoint by endpoint.
class HttpJellyfinGateway(
  final http.Client _client, {
  required final JellyfinDevice device,
}) implements JellyfinGateway {
  static const _clientName = 'Halkyon';
  static const _timeout = Duration(seconds: 20);

  String _authorization([String? token]) => [
    'MediaBrowser Client="$_clientName"',
    'Device="${_quoted(device.name)}"',
    'DeviceId="${_quoted(device.id)}"',
    'Version="${_quoted(device.version)}"',
    if (token != null) 'Token="$token"',
  ].join(', ');

  @override
  Map<String, String> headersOf(JellyfinAccount account) => {
    'Authorization': _authorization(account.token),
  };

  Uri _at(Uri address, String path, [Map<String, String>? query]) {
    final base = address.path.endsWith('/')
        ? address.path.substring(0, address.path.length - 1)
        : address.path;
    return address.replace(
      path: '$base$path',
      queryParameters: query == null || query.isEmpty ? null : query,
    );
  }

  Future<Object?> _send(
    String method,
    Uri url, {
    String? token,
    Object? body,
    bool signingIn = false,
  }) async {
    final request = http.Request(method, url)
      ..headers['Authorization'] = _authorization(token)
      ..headers['Accept'] = 'application/json';
    if (body != null) {
      request
        ..headers['Content-Type'] = 'application/json'
        ..body = jsonEncode(body);
    }
    final http.Response response;
    try {
      response = await http.Response.fromStream(
        await _client.send(request).timeout(_timeout),
      ).timeout(_timeout);
    } on SocketException {
      throw JellyfinException(problem: JellyfinProblem.unreachable);
    } on TimeoutException {
      throw JellyfinException(problem: JellyfinProblem.unreachable);
    } on HandshakeException {
      throw JellyfinException(problem: JellyfinProblem.unreachable);
    } on http.ClientException {
      throw JellyfinException(problem: JellyfinProblem.unreachable);
    }
    if (response.statusCode == 401) {
      throw JellyfinException(
        problem: signingIn
            ? JellyfinProblem.wrongCredentials
            : JellyfinProblem.signedOut,
      );
    }
    if (response.statusCode >= 400) {
      throw JellyfinException(problem: JellyfinProblem.failed);
    }
    if (response.body.isEmpty) {
      return null;
    }
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw JellyfinException(problem: JellyfinProblem.notJellyfin);
    }
  }

  @override
  Future<JellyfinServer> server(Uri address) async {
    final json = _map(await _send('GET', _at(address, '/System/Info/Public')));
    final id = _string(json, 'Id');
    if (id == null || _string(json, 'Version') == null) {
      throw JellyfinException(problem: JellyfinProblem.notJellyfin);
    }
    return JellyfinServer(
      address: address,
      id: id,
      name: _string(json, 'ServerName') ?? address.host,
      version: _string(json, 'Version')!,
    );
  }

  @override
  Future<bool> quickConnectEnabled(JellyfinServer server) async =>
      await _send('GET', _at(server.address, '/QuickConnect/Enabled')) == true;

  @override
  Future<List<JellyfinPublicUser>> publicUsers(JellyfinServer server) async => [
    for (final user in _list(
      await _send('GET', _at(server.address, '/Users/Public')),
    ))
      if (user case final Map<String, Object?> json)
        if ((_string(json, 'Id'), _string(json, 'Name')) case (
          final id?,
          final name?,
        ))
          JellyfinPublicUser(id: id, name: name),
  ];

  @override
  Future<JellyfinAccount> signIn(
    JellyfinServer server,
    String user,
    String password,
  ) async => _account(
    server,
    await _send(
      'POST',
      _at(server.address, '/Users/AuthenticateByName'),
      body: {'Username': user, 'Pw': password},
      signingIn: true,
    ),
  );

  @override
  Future<({String code, String secret})> startQuickConnect(
    JellyfinServer server,
  ) async {
    final json = _map(
      await _send('POST', _at(server.address, '/QuickConnect/Initiate')),
    );
    final code = _string(json, 'Code');
    final secret = _string(json, 'Secret');
    if (code == null || secret == null) {
      throw JellyfinException(problem: JellyfinProblem.notJellyfin);
    }
    return (code: code, secret: secret);
  }

  @override
  Future<bool> quickConnectApproved(
    JellyfinServer server,
    String secret,
  ) async {
    final json = _map(
      await _send(
        'GET',
        _at(server.address, '/QuickConnect/Connect', {'secret': secret}),
      ),
    );
    return json[_key(json, 'Authenticated')] == true;
  }

  @override
  Future<JellyfinAccount> finishQuickConnect(
    JellyfinServer server,
    String secret,
  ) async => _account(
    server,
    await _send(
      'POST',
      _at(server.address, '/Users/AuthenticateWithQuickConnect'),
      body: {'Secret': secret},
      signingIn: true,
    ),
  );

  JellyfinAccount _account(JellyfinServer server, Object? answer) {
    final json = _map(answer);
    final user = _map(json[_key(json, 'User')]);
    final token = _string(json, 'AccessToken');
    final userId = _string(user, 'Id');
    if (token == null || userId == null) {
      throw JellyfinException(problem: JellyfinProblem.notJellyfin);
    }
    return JellyfinAccount(
      server: server,
      userId: userId,
      userName: _string(user, 'Name') ?? '',
      token: token,
    );
  }

  @override
  Future<void> signOut(JellyfinAccount account) async {
    await _send(
      'POST',
      _at(account.server.address, '/Sessions/Logout'),
      token: account.token,
    );
  }

  /// What lists show of an item, asked for with every list.
  static const _fields = 'PrimaryImageAspectRatio,ProductionYear,Overview';

  /// What lists of books show of an item: its path, for its format, its
  /// media sources, for its size, and what they are found and narrowed by.
  static const _bookFields = '$_fields,Path,MediaSources,People,Studios,Genres';

  Future<List<JellyfinItem>> _items(
    JellyfinAccount account,
    String path,
    Map<String, String> query, {
    String fields = _fields,
    bool Function(JellyfinItem item) keep = _videosAndMusic,
  }) async {
    final json = _map(
      await _send(
        'GET',
        _at(account.server.address, path, {
          'userId': account.userId,
          'fields': fields,
          ...query,
        }),
        token: account.token,
      ),
    );
    return [
      for (final item in _list(json[_key(json, 'Items')]))
        if (_item(_map(item)) case final item? when keep(item)) item,
    ];
  }

  static bool _videosAndMusic(JellyfinItem item) =>
      item.kind != JellyfinItemKind.other &&
      item.kind != JellyfinItemKind.book &&
      !item.isBookLibrary;

  static bool _booksAndFolders(JellyfinItem item) =>
      item.kind == JellyfinItemKind.book ||
      item.kind == JellyfinItemKind.folder;

  @override
  Future<List<JellyfinItem>> libraries(JellyfinAccount account) =>
      _items(account, '/UserViews', const {});

  @override
  Future<List<JellyfinItem>> children(
    JellyfinAccount account,
    String parentId,
  ) => _items(account, '/Items', {
    'parentId': parentId,
    'sortBy': 'ParentIndexNumber,IndexNumber,SortName',
    'sortOrder': 'Ascending',
  });

  @override
  Future<List<JellyfinItem>> bookLibraries(JellyfinAccount account) => _items(
    account,
    '/UserViews',
    const {},
    keep: (item) => item.isBookLibrary,
  );

  @override
  Future<List<JellyfinItem>> books(JellyfinAccount account, String parentId) =>
      _items(
        account,
        '/Items',
        {'parentId': parentId, 'sortBy': 'SortName', 'sortOrder': 'Ascending'},
        fields: _bookFields,
        keep: _booksAndFolders,
      );

  @override
  Future<List<JellyfinItem>> allBooks(
    JellyfinAccount account, {
    String? parentId,
  }) => _items(
    account,
    '/Items',
    {
      'parentId': ?parentId,
      'recursive': 'true',
      'includeItemTypes': 'Book',
      'sortBy': 'SortName',
      'sortOrder': 'Ascending',
    },
    fields: _bookFields,
    keep: (item) => item.kind == JellyfinItemKind.book,
  );

  @override
  Future<JellyfinDownload> download(
    JellyfinAccount account,
    String itemId,
  ) async {
    final request = http.Request(
      'GET',
      _at(account.server.address, '/Items/$itemId/Download'),
    )..headers['Authorization'] = _authorization(account.token);
    final http.StreamedResponse response;
    try {
      response = await _client.send(request).timeout(_timeout);
    } on SocketException {
      throw JellyfinException(problem: JellyfinProblem.unreachable);
    } on TimeoutException {
      throw JellyfinException(problem: JellyfinProblem.unreachable);
    } on HandshakeException {
      throw JellyfinException(problem: JellyfinProblem.unreachable);
    } on http.ClientException {
      throw JellyfinException(problem: JellyfinProblem.unreachable);
    }
    if (response.statusCode >= 400) {
      // What isn't read is drained, so the connection is freed.
      unawaited(_drain(response.stream));
      throw JellyfinException(
        problem: switch (response.statusCode) {
          401 => JellyfinProblem.signedOut,
          403 => JellyfinProblem.downloadForbidden,
          _ => JellyfinProblem.failed,
        },
      );
    }
    return (length: response.contentLength, bytes: response.stream);
  }

  @override
  Future<List<JellyfinItem>> search(JellyfinAccount account, String term) =>
      _items(account, '/Items', {
        'searchTerm': term,
        'recursive': 'true',
        'includeItemTypes': 'Series,Movie,Episode,Video',
        'limit': '40',
      });

  @override
  Future<JellyfinItem> item(JellyfinAccount account, String id) async {
    final item = _item(
      _map(
        await _send(
          'GET',
          _at(account.server.address, '/Items/$id', {
            'userId': account.userId,
            // A book's path and media source: its format and size.
            'fields': 'Path,MediaSources',
          }),
          token: account.token,
        ),
      ),
    );
    if (item == null) {
      throw JellyfinException(problem: JellyfinProblem.notJellyfin);
    }
    return item;
  }

  @override
  Future<JellyfinPlayback> playback(
    JellyfinAccount account,
    String itemId,
  ) async {
    final item = await this.item(account, itemId);
    final json = _map(
      await _send(
        'POST',
        _at(account.server.address, '/Items/$itemId/PlaybackInfo', {
          'userId': account.userId,
        }),
        token: account.token,
        body: const <String, Object?>{},
      ),
    );
    final source = _map(_list(json[_key(json, 'MediaSources')]).firstOrNull);
    final sourceId = _string(source, 'Id');
    if (sourceId == null) {
      throw JellyfinException(problem: JellyfinProblem.failed);
    }
    final ticks = _int(source, 'RunTimeTicks');
    return JellyfinPlayback(
      itemId: itemId,
      mediaSourceId: sourceId,
      playSessionId: _string(json, 'PlaySessionId') ?? '',
      // Sound alone: a song, whose cover is an image, no video.
      audioOnly: item.kind == JellyfinItemKind.audio,
      runTime: ticks == null ? item.runTime : _duration(ticks),
      resumeAt: item.progress == null || item.runTime == null
          ? Duration.zero
          : item.runTime! * item.progress!,
      subtitles: [
        for (final stream in _list(source[_key(source, 'MediaStreams')]))
          if (_map(stream) case final stream
              when _string(stream, 'Type') == 'Subtitle')
            JellyfinSubtitleTrack(
              index: _int(stream, 'Index') ?? 0,
              title: _titleOf(stream),
              language: _string(stream, 'Language'),
              isText: stream[_key(stream, 'IsTextSubtitleStream')] == true,
              isDefault: stream[_key(stream, 'IsDefault')] == true,
              isForced:
                  stream[_key(stream, 'IsForced')] == true ||
                  _named(stream, _forcedTitle),
              isHearingImpaired:
                  stream[_key(stream, 'IsHearingImpaired')] == true ||
                  _named(stream, _hearingImpairedTitle),
            ),
      ],
      container: _string(source, 'Container'),
      videoCodec: [
        for (final stream in _list(source[_key(source, 'MediaStreams')]))
          if (_map(stream) case final stream
              when _string(stream, 'Type') == 'Video')
            _string(stream, 'Codec'),
      ].nonNulls.firstOrNull,
      audio: [
        for (final stream in _list(source[_key(source, 'MediaStreams')]))
          if (_map(stream) case final stream
              when _string(stream, 'Type') == 'Audio')
            JellyfinAudioTrack(
              index: _int(stream, 'Index') ?? 0,
              title: _titleOf(stream),
              language: _string(stream, 'Language'),
              isDefault: stream[_key(stream, 'IsDefault')] == true,
            ),
      ],
    );
  }

  /// A stream's name as Jellyfin shows it.
  static String _titleOf(Map<String, Object?> stream) =>
      _string(stream, 'DisplayTitle') ??
      _string(stream, 'Title') ??
      _string(stream, 'Language') ??
      '';

  /// Whether a stream's title says it is [what]: files often mark a forced
  /// track or one for the hard of hearing by its name alone, which Jellyfin
  /// (checked with v12.2.0) doesn't read as its flag.
  static bool _named(Map<String, Object?> stream, RegExp what) => [
    _string(stream, 'Title'),
    _string(stream, 'DisplayTitle'),
  ].any((title) => title != null && what.hasMatch(title.toLowerCase()));

  static final _forcedTitle = RegExp(r'\bforced\b');
  static final _hearingImpairedTitle = RegExp(
    r'\bsdh\b|closed ?captions?|\bcc\b|hearing.impaired',
  );

  @override
  Uri streamOf(JellyfinAccount account, JellyfinPlayback playback) => _at(
    account.server.address,
    playback.audioOnly
        ? '/Audio/${playback.itemId}/stream'
        : '/Videos/${playback.itemId}/stream',
    {
      'static': 'true',
      'mediaSourceId': playback.mediaSourceId,
      'playSessionId': playback.playSessionId,
      'deviceId': device.id,
    },
  );

  @override
  Future<List<({String text, Duration? start})>> lyrics(
    JellyfinAccount account,
    String itemId,
  ) async {
    final Object? json;
    try {
      json = await _send(
        'GET',
        _at(account.server.address, '/Audio/$itemId/Lyrics'),
        token: account.token,
      );
    } on JellyfinException catch (error) {
      // A song without lyrics answers 404: none.
      if (error.problem == JellyfinProblem.failed) {
        return const [];
      }
      rethrow;
    }
    final lyrics = _map(json);
    return [
      for (final line in _list(lyrics[_key(lyrics, 'Lyrics')]))
        if (_map(line) case final line)
          (
            text: _string(line, 'Text') ?? '',
            start: switch (_int(line, 'Start')) {
              final ticks? => _duration(ticks),
              null => null,
            },
          ),
    ];
  }

  @override
  Future<String> subtitles(
    JellyfinAccount account,
    JellyfinPlayback playback,
    JellyfinSubtitleTrack track,
  ) async {
    final request = http.Request(
      'GET',
      _at(
        account.server.address,
        '/Videos/${playback.itemId}/${playback.mediaSourceId}'
        '/Subtitles/${track.index}/0/Stream.vtt',
      ),
    )..headers.addAll(headersOf(account));
    try {
      final response = await http.Response.fromStream(
        await _client.send(request).timeout(_timeout),
      ).timeout(const Duration(seconds: 60));
      if (response.statusCode == 401) {
        throw JellyfinException(problem: JellyfinProblem.signedOut);
      }
      if (response.statusCode >= 400) {
        throw JellyfinException(problem: JellyfinProblem.failed);
      }
      return utf8.decode(response.bodyBytes, allowMalformed: true);
    } on SocketException {
      throw JellyfinException(problem: JellyfinProblem.unreachable);
    } on TimeoutException {
      throw JellyfinException(problem: JellyfinProblem.unreachable);
    } on http.ClientException {
      throw JellyfinException(problem: JellyfinProblem.unreachable);
    }
  }

  @override
  Uri imageOf(
    JellyfinAccount account,
    JellyfinItem item, {
    int height = 360,
  }) => _at(account.server.address, '/Items/${item.id}/Images/Primary', {
    'fillHeight': '$height',
    'quality': '90',
  });

  @override
  Future<void> report(
    JellyfinAccount account,
    JellyfinPlayback playback,
    Duration position, {
    bool paused = false,
    bool started = false,
    bool stopped = false,
  }) async {
    await _send(
      'POST',
      _at(
        account.server.address,
        stopped
            ? '/Sessions/Playing/Stopped'
            : started
            ? '/Sessions/Playing'
            : '/Sessions/Playing/Progress',
      ),
      token: account.token,
      body: {
        'ItemId': playback.itemId,
        'MediaSourceId': playback.mediaSourceId,
        'PlaySessionId': playback.playSessionId,
        'PositionTicks': position.inMicroseconds * 10,
        'IsPaused': paused,
        'PlayMethod': 'DirectPlay',
        'CanSeek': true,
      },
    );
  }

  JellyfinItem? _item(Map<String, Object?> json) {
    final id = _string(json, 'Id');
    if (id == null) {
      return null;
    }
    final ticks = _int(json, 'RunTimeTicks');
    final userData = _map(json[_key(json, 'UserData')]);
    final position = _int(userData, 'PlaybackPositionTicks');
    final runTime = ticks == null ? null : _duration(ticks);
    return JellyfinItem(
      id: id,
      name: _string(json, 'Name') ?? '',
      kind: switch (_string(json, 'Type')) {
        'CollectionFolder' || 'UserView' => JellyfinItemKind.library,
        'Folder' => JellyfinItemKind.folder,
        'Series' => JellyfinItemKind.series,
        'Season' => JellyfinItemKind.season,
        'Episode' => JellyfinItemKind.episode,
        'Movie' => JellyfinItemKind.movie,
        'Video' || 'MusicVideo' => JellyfinItemKind.video,
        'MusicArtist' => JellyfinItemKind.artist,
        'MusicAlbum' => JellyfinItemKind.album,
        'Audio' => JellyfinItemKind.audio,
        'Book' => JellyfinItemKind.book,
        _ => JellyfinItemKind.other,
      },
      seriesName: _string(json, 'SeriesName'),
      // A song's are its disc's: no season.
      seasonNumber: switch (_string(json, 'Type')) {
        'Season' =>
          _int(json, 'ParentIndexNumber') ?? _int(json, 'IndexNumber'),
        'Episode' => _int(json, 'ParentIndexNumber'),
        _ => null,
      },
      episodeNumber: _string(json, 'Type') == 'Episode'
          ? _int(json, 'IndexNumber')
          : null,
      year: _int(json, 'ProductionYear'),
      runTime: runTime,
      progress: position == null || position <= 0 || ticks == null || ticks <= 0
          ? null
          : (position / ticks).clamp(0, 1).toDouble(),
      played: userData[_key(userData, 'Played')] == true,
      hasImage: _map(json[_key(json, 'ImageTags')]).isNotEmpty,
      artist: _string(json, 'AlbumArtist'),
      hasLyrics: json[_key(json, 'HasLyrics')] == true,
      providerIds: {
        for (final MapEntry(:key, :value) in _map(
          json[_key(json, 'ProviderIds')],
        ).entries)
          if (value is String && value.isNotEmpty) key.toLowerCase(): value,
      },
      seriesId: _string(json, 'SeriesId'),
      artistId: switch ([
        ..._list(json[_key(json, 'AlbumArtists')]),
        ..._list(json[_key(json, 'ArtistItems')]),
      ]) {
        [final first, ...] => _string(_map(first), 'Id'),
        _ => null,
      },
      collectionType: _string(json, 'CollectionType'),
      format: _string(json, 'Type') == 'Book' ? _formatOf(json) : null,
      fileName: switch (_string(json, 'Path')) {
        final path? when _string(json, 'Type') == 'Book' =>
          path.split(RegExp(r'[/\\]')).last,
        _ => null,
      },
      size: switch (_list(json[_key(json, 'MediaSources')])) {
        [final first, ...] => _int(_map(first), 'Size'),
        _ => null,
      },
      authors: [
        for (final person in _list(json[_key(json, 'People')]))
          if (_map(person) case final person
              when _string(person, 'Type') == 'Author')
            ?_string(person, 'Name'),
      ],
      publishers: [
        if (_string(json, 'Type') == 'Book')
          for (final studio in _list(json[_key(json, 'Studios')]))
            ?_string(_map(studio), 'Name'),
      ],
      genres: [
        if (_string(json, 'Type') == 'Book')
          for (final genre in _list(json[_key(json, 'Genres')]))
            if (genre is String && genre.isNotEmpty) genre,
      ],
      overview: switch (_string(json, 'Overview')) {
        final overview? => _plain(overview),
        null => null,
      },
    );
  }

  /// Reads [stream] to its end, failing quietly: what a refused download
  /// sent is let go so the connection is freed.
  static Future<void> _drain(Stream<List<int>> stream) async {
    try {
      await stream.drain<void>();
    } on Object {
      // Nothing of it is wanted.
    }
  }

  /// A book's format: its path's extension, else its media source's
  /// container, in lowercase.
  static String? _formatOf(Map<String, Object?> json) {
    final path = _string(json, 'Path');
    if (path != null) {
      final name = path.split(RegExp(r'[/\\]')).last;
      final dot = name.lastIndexOf('.');
      if (dot > 0 && dot < name.length - 1) {
        return name.substring(dot + 1).toLowerCase();
      }
    }
    return switch (_list(json[_key(json, 'MediaSources')])) {
      [final first, ...] => _string(_map(first), 'Container')?.toLowerCase(),
      _ => null,
    };
  }
}

/// A description as plain text: a book's details often hold it as HTML.
String _plain(String text) => text
    .replaceAll(
      RegExp('<(?:br|/p|/div|/li)[^>]*>', caseSensitive: false),
      '\n',
    )
    .replaceAll(RegExp('</?[a-zA-Z][^>]*>'), '')
    .replaceAll('&nbsp;', ' ')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&amp;', '&')
    .replaceAll(RegExp(r'\s*\n\s*'), '\n')
    .trim();

/// Ticks are 100 ns.
Duration _duration(int ticks) => Duration(microseconds: ticks ~/ 10);

String _quoted(String text) => text.replaceAll('"', "'");

/// The key [json] holds [name] under: as written, or with a lower-case
/// first letter.
String _key(Map<String, Object?> json, String name) => json.containsKey(name)
    ? name
    : name.replaceRange(0, 1, name[0].toLowerCase());

String? _string(Map<String, Object?> json, String name) =>
    switch (json[_key(json, name)]) {
      final String value when value.isNotEmpty => value,
      _ => null,
    };

int? _int(Map<String, Object?> json, String name) =>
    switch (json[_key(json, name)]) {
      final int value => value,
      final num value => value.toInt(),
      _ => null,
    };

Map<String, Object?> _map(Object? value) =>
    value is Map<String, Object?> ? value : const {};

List<Object?> _list(Object? value) => value is List<Object?> ? value : const [];
