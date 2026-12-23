import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/jellyfin_client.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/music_downloads.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/music_library.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/music_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/model/music_track.dart';

import '../../support/fake_jellyfin.dart';

/// The marked playlists kept on this phone (ADR 0030, D47, D52): the
/// missing tracks handed to the music job, which downloads them on
/// unmetered networks only, each track once, its tempo worked out once;
/// what it fetched taken in; what no marked playlist holds deleted, offline
/// too.
void main() {
  late Directory folder;
  late FakeJellyfin jellyfin;
  late FakeMusicPlatform platform;
  late MusicLibrary library;
  late MemoryJellyfinTokenStore tokens;
  late MusicDownloads downloads;

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('music_');
    jellyfin = FakeJellyfin();
    platform = FakeMusicPlatform(jellyfin);
    tokens = MemoryJellyfinTokenStore();
    library = MusicLibrary(
      MusicStore(File('${folder.path}/music.json')),
      tokens,
      version: '0.1.0',
      client: jellyfin.client,
    );
    await library.signInWithPassword(
      await library.find(Uri.parse('https://music.example.org')),
      'Ada',
      'pw',
    );
    downloads = MusicDownloads(
      library,
      Directory('${folder.path}/music'),
      platform,
      person: 'ada',
    );
  });

  tearDown(() async {
    await downloads.dispose();
    folder.deleteSync(recursive: true);
  });

  File fileOf(String id) => downloads.fileOf(id)!;

  /// Syncs, has the job run, and takes in what it fetched.
  Future<void> syncAndFetch([MusicDownloads? of]) async {
    final each = of ?? downloads;
    await each.sync();
    await platform.run(tokens.token!);
    await each.sync();
  }

  test("a marked playlist's tracks are downloaded and their tempo worked "
      'out, a track in two playlists once', () async {
    library
      ..mark(const JellyfinPlaylist(id: 'p1', name: 'Tempo'), on: true)
      ..mark(const JellyfinPlaylist(id: 'p2', name: 'Easy'), on: true);
    await downloads.sync();
    final job = platform.job!;
    expect(job.person, 'ada');
    expect(job.folder, '${folder.path}/music');
    expect(job.address, Uri.parse('https://music.example.org'));
    expect(job.client, contains('Client="Taygete"'));
    expect(job.client, isNot(contains('Token')));
    expect(
      job.tracks.map((track) => track.path),
      unorderedEquals([
        for (final id in ['t1', 't2', 't3']) '/Audio/$id/stream?static=true',
      ]),
    );
    expect(downloads.kept.value.loading, isTrue);

    await platform.run(tokens.token!);
    await downloads.sync();
    final kept = downloads.kept.value;
    expect(kept.tracks.keys, unorderedEquals(['t1', 't2', 't3']));
    expect(jellyfin.downloads, unorderedEquals(['t1', 't2', 't3']));
    expect(fileOf('t1').readAsStringSync(), 'audio of t1');
    expect(kept.tracks['t1']!.tempo, 128);
    expect(kept.tracks['t2']!.playlists, {'p1', 'p2'});
    expect(kept.tracks['t3']!.tempo, isNull);
    expect(kept.tracks['t3']!.analysed, isTrue);
    expect(kept.tracks['t1']!.artist, 'Band');
    expect(kept.tracks['t1']!.length, const Duration(minutes: 3));
    expect(kept.downloaded, 3);
    expect(kept.withTempo, 2);
    expect(kept.bytes, 'audio of t1'.length * 3);

    expect(kept.loading, isFalse);
    expect(platform.job, isNull);
    expect(File('${folder.path}/music/fetched.txt').existsSync(), isFalse);

    // Kept: nothing is downloaded or worked out twice, here or after a
    // restart.
    await syncAndFetch();
    final again = MusicDownloads(
      library,
      Directory('${folder.path}/music'),
      platform,
      person: 'ada',
    );
    await syncAndFetch(again);
    await again.dispose();
    expect(jellyfin.downloads, hasLength(3));
    expect(platform.analysed, hasLength(3));
  });

  test('nothing is downloaded on a metered network, and the wait is '
      'said', () async {
    library.mark(const JellyfinPlaylist(id: 'p1', name: 'Tempo'), on: true);
    await downloads.sync();
    platform.unmeteredNow = false;
    await syncAndFetch();

    expect(jellyfin.downloads, isEmpty);
    expect(platform.job!.tracks, hasLength(2));
    expect(downloads.kept.value.waiting, isTrue);

    platform.unmeteredNow = true;
    await syncAndFetch();
    expect(jellyfin.downloads, hasLength(2));
    expect(downloads.kept.value.waiting, isFalse);
  });

  test('a playlist unmarked loses the tracks no other marked one holds, '
      'offline too; signing out deletes all', () async {
    library
      ..mark(const JellyfinPlaylist(id: 'p1', name: 'Tempo'), on: true)
      ..mark(const JellyfinPlaylist(id: 'p2', name: 'Easy'), on: true);
    await syncAndFetch();

    platform.unmeteredNow = false;
    library.mark(const JellyfinPlaylist(id: 'p1', name: 'Tempo'), on: false);
    await downloads.sync();
    expect(downloads.kept.value.tracks.keys, unorderedEquals(['t2', 't3']));
    expect(fileOf('t1').existsSync(), isFalse);
    expect(fileOf('t2').existsSync(), isTrue);

    await library.signOut();
    await downloads.sync();
    expect(platform.job, isNull);
    expect(downloads.kept.value.tracks, isEmpty);
    expect(fileOf('t2').existsSync(), isFalse);
    expect(fileOf('t3').existsSync(), isFalse);
  });

  test('a track taken out of its playlist on the server goes; a playlist '
      "that can't be read keeps its tracks", () async {
    library.mark(const JellyfinPlaylist(id: 'p1', name: 'Tempo'), on: true);
    await syncAndFetch();

    jellyfin.tracks['p1'] = [FakeJellyfin.track('t1', 'One')];
    await downloads.sync();
    expect(downloads.kept.value.tracks.keys, ['t1']);
    expect(fileOf('t2').existsSync(), isFalse);

    jellyfin.tracks.remove('p1');
    await downloads.sync();
    expect(downloads.kept.value.tracks.keys, ['t1']);
  });

  test("a track also held by a playlist that can't be read stays when "
      'the other is unmarked', () async {
    library
      ..mark(const JellyfinPlaylist(id: 'p1', name: 'Tempo'), on: true)
      ..mark(const JellyfinPlaylist(id: 'p2', name: 'Easy'), on: true);
    await syncAndFetch();

    jellyfin.tracks.remove('p2');
    await downloads.sync();
    expect(downloads.kept.value.tracks['t2']!.playlists, {'p1', 'p2'});

    library.mark(const JellyfinPlaylist(id: 'p1', name: 'Tempo'), on: false);
    await downloads.sync();
    expect(downloads.kept.value.tracks.keys, unorderedEquals(['t2', 't3']));
  });

  test('a track that fails to download is left for the job, the others '
      'downloaded', () async {
    jellyfin.broken.add('t1');
    library.mark(const JellyfinPlaylist(id: 'p1', name: 'Tempo'), on: true);
    await syncAndFetch();

    expect(downloads.kept.value.tracks['t1']!.downloaded, isFalse);
    expect(downloads.kept.value.tracks['t2']!.downloaded, isTrue);
    expect(platform.job!.tracks.map((track) => track.id), ['t1']);

    jellyfin.broken.clear();
    await syncAndFetch();
    expect(downloads.kept.value.tracks['t1']!.downloaded, isTrue);
  });

  test('marking a playlist syncs by itself once followed, and each track '
      'fetched is taken in as it comes', () async {
    downloads.open();
    library.mark(const JellyfinPlaylist(id: 'p2', name: 'Easy'), on: true);
    await downloads.sync();
    expect(downloads.kept.value.tracks.keys, unorderedEquals(['t2', 't3']));

    await platform.run(tokens.token!);
    await pumpEventQueue();
    expect(downloads.kept.value.downloaded, 2);
    expect(downloads.kept.value.loading, isFalse);
  });

  test('a track the job fetched after its playlist was unmarked is '
      'deleted as it is taken in', () async {
    library.mark(const JellyfinPlaylist(id: 'p2', name: 'Easy'), on: true);
    await downloads.sync();
    library.mark(const JellyfinPlaylist(id: 'p2', name: 'Easy'), on: false);
    final job = platform.job;
    await downloads.sync();
    platform.job = job;
    await platform.run(tokens.token!);
    await downloads.sync();

    expect(downloads.kept.value.tracks, isEmpty);
    expect(fileOf('t2').existsSync(), isFalse);
  });

  test('a track kept before its tempo was worked out is fetched for it '
      'again; one with its tempo is not', () async {
    library.mark(const JellyfinPlaylist(id: 'p2', name: 'Easy'), on: true);
    await syncAndFetch();
    File('${folder.path}/music/tracks.json').writeAsStringSync(
      File(
        '${folder.path}/music/tracks.json',
      ).readAsStringSync().replaceFirst('"analysed":true', '"analysed":false'),
    );
    final again = MusicDownloads(
      library,
      Directory('${folder.path}/music'),
      platform,
      person: 'ada',
    );
    await again.sync();
    expect(platform.job!.tracks, hasLength(1));
    expect(platform.job!.tracks.single.analyse, isTrue);
    await again.dispose();
  });

  group('smaller copies (D52)', () {
    setUp(() {
      jellyfin.tracks = {
        'p1': [
          FakeJellyfin.track('t1', 'Lossless', codec: 'flac', bitrate: 912000),
          FakeJellyfin.track('t2', 'MP3'),
          FakeJellyfin.track('t3', 'Small', codec: 'alac', bitrate: 256000),
        ],
      };
      library.mark(const JellyfinPlaylist(id: 'p1', name: 'Tempo'), on: true);
    });

    test(
      'by default, a lossless file above 256 kbps comes transcoded; a '
      'lossy one at 320 kbps, and one at 256 or below, as they are',
      () async {
        await syncAndFetch();

        final tracks = downloads.kept.value.tracks;
        expect(tracks['t1']!.copy, MusicCopy.smaller);
        expect(fileOf('t1').readAsStringSync(), 'opus of t1');
        expect(tracks['t2']!.copy, MusicCopy.original);
        expect(fileOf('t2').readAsStringSync(), 'audio of t2');
        expect(tracks['t3']!.copy, MusicCopy.original);
        expect(tracks['t1']!.tempo, 128);
        expect(platform.job, isNull);
      },
    );

    test('switched off, the smaller copy is fetched again as it is, its '
        'tempo kept and not worked out again; switched on, back', () async {
      await syncAndFetch();
      expect(platform.analysed, hasLength(3));

      library.keepSmaller(on: false);
      await downloads.sync();
      final job = platform.job!;
      expect(job.tracks.map((track) => track.id), ['t1']);
      expect(job.tracks.single.copy, MusicCopy.original);
      expect(job.tracks.single.analyse, isFalse);
      // Kept until the new one is whole.
      expect(fileOf('t1').readAsStringSync(), 'opus of t1');

      await platform.run(tokens.token!);
      await downloads.sync();
      final t1 = downloads.kept.value.tracks['t1']!;
      expect(t1.copy, MusicCopy.original);
      expect(fileOf('t1').readAsStringSync(), 'audio of t1');
      expect(t1.tempo, 128);
      expect(platform.analysed, hasLength(3));
      expect(platform.job, isNull);

      library.keepSmaller(on: true);
      await syncAndFetch();
      expect(downloads.kept.value.tracks['t1']!.copy, MusicCopy.smaller);
    });

    test('a track kept before D52 counts as kept as it is', () {
      expect(
        MusicTrack.fromJson({'id': 't1', 'name': 'One', 'bytes': 3})!.copy,
        MusicCopy.original,
      );
    });
  });

  test('an ID that could name another file is never one', () {
    expect(downloads.fileOf('../music.json'), isNull);
    expect(downloads.fileOf('tracks.json'), isNull);
  });
}
