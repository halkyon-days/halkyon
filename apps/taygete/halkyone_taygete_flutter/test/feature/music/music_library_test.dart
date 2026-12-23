import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/jellyfin_client.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/music_library.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/music_store.dart';

import '../../support/fake_jellyfin.dart';

/// The person's Jellyfin on this phone (ADR 0030, D47): signed in, the
/// token in the keyring and nothing else of it in the file, the playlists
/// marked, signed out.
void main() {
  late Directory folder;
  late File file;
  late FakeJellyfin jellyfin;
  late MemoryJellyfinTokenStore tokens;
  final address = Uri.parse('https://music.example.org');

  setUp(() {
    folder = Directory.systemTemp.createTempSync('music_');
    file = File('${folder.path}/music.json');
    jellyfin = FakeJellyfin();
    tokens = MemoryJellyfinTokenStore();
  });

  tearDown(() => folder.deleteSync(recursive: true));

  MusicLibrary open() => MusicLibrary(
    MusicStore(file),
    tokens,
    version: '0.1.0',
    client: jellyfin.client,
  );

  test('smaller copies by default, the choice kept, signed out and in '
      'again too (D52)', () async {
    final library = open();
    expect(library.settings.value.smaller, isTrue);

    library.keepSmaller(on: false);
    expect(open().settings.value.smaller, isFalse);

    await library.signInWithPassword(await library.find(address), 'Ada', 'pw');
    await library.signOut();
    expect(open().settings.value.smaller, isFalse);
  });

  test('a device ID is made once and kept, and Jellyfin is told it', () async {
    final first = open();
    final id = first.settings.value.deviceId;
    expect(id, hasLength(32));
    expect(open().settings.value.deviceId, id);

    await first.find(address);
    expect(
      jellyfin.requests.first.headers['authorization'],
      contains('DeviceId="$id"'),
    );
  });

  test('signed in with a password: the token in the keyring, never in the '
      'file; playlists marked and kept', () async {
    final library = open();
    final server = await library.find(address);
    await library.signInWithPassword(server, 'Ada', 'pw');

    expect(tokens.token, 'token-1');
    expect(file.readAsStringSync(), isNot(contains('token-1')));
    expect(library.settings.value.signedIn, isTrue);
    expect(library.settings.value.userName, 'Ada');
    expect(library.settings.value.serverName, 'Home');

    final playlists = await library.playlists();
    library.mark(playlists.first, on: true);
    expect(open().settings.value.playlists, {'p1': 'Tempo'});
    library.mark(playlists.first, on: false);
    expect(open().settings.value.playlists, isEmpty);
  });

  test('a wrong password is refused, and nothing is kept', () async {
    final library = open();
    final server = await library.find(address);
    await expectLater(
      library.signInWithPassword(server, 'Ada', 'wrong'),
      throwsA(isA<JellyfinException>()),
    );
    expect(tokens.token, isNull);
    expect(library.settings.value.signedIn, isFalse);
  });

  test('signing out ends the token on the server and forgets it and the '
      'playlists here', () async {
    final library = open();
    await library.signInWithPassword(await library.find(address), 'Ada', 'pw');
    library.mark(const JellyfinPlaylist(id: 'p1', name: 'Tempo'), on: true);

    await library.signOut();

    expect(jellyfin.valid, isEmpty);
    expect(tokens.token, isNull);
    expect(library.settings.value.signedIn, isFalse);
    expect(library.settings.value.playlists, isEmpty);
  });

  test('a token Jellyfin took back signs the person out here', () async {
    final library = open();
    await library.signInWithPassword(await library.find(address), 'Ada', 'pw');
    jellyfin.revoke();

    await expectLater(library.playlists(), throwsA(isA<JellyfinException>()));
    expect(tokens.token, isNull);
    expect(library.settings.value.signedIn, isFalse);
  });

  test(
    "opening forgets others' tokens, and a sign-in whose token is gone",
    () async {
      final library = open();
      await library.signInWithPassword(
        await library.find(address),
        'Ada',
        'pw',
      );
      tokens.token = null;

      final again = open();
      await again.open();

      expect(tokens.others, isEmpty);
      expect(again.settings.value.signedIn, isFalse);
    },
  );

  test("a file that can't be read is none", () {
    file.writeAsStringSync('{not json');
    expect(open().settings.value.signedIn, isFalse);
  });
}
