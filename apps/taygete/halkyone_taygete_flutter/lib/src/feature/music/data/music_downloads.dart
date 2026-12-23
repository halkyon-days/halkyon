import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/jellyfin_client.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/music_library.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/music_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/music_store.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/model/music_track.dart';
import 'package:path/path.dart' as p;

/// What the phone keeps of the marked playlists (ADR 0030, D47).
final class const KeptMusic({
  /// Every track of the marked playlists, by its ID, downloaded or not.
  final Map<String, MusicTrack> tracks = const {},

  /// Whether the playlists are being read, or the music job fetches what
  /// they hold.
  final bool loading = false,

  /// Whether downloads wait for an unmetered network.
  final bool waiting = false,
}) with Equatable {
  int get downloaded => tracks.values.where((track) => track.downloaded).length;

  int get bytes =>
      tracks.values.fold(0, (sum, track) => sum + (track.bytes ?? 0));

  /// The tracks with a tempo, ready to be chosen by it.
  int get withTempo => tracks.values
      .where((track) => track.downloaded && track.tempo != null)
      .length;

  KeptMusic copyWith({
    Map<String, MusicTrack>? tracks,
    bool? loading,
    bool? waiting,
  }) => KeptMusic(
    tracks: tracks ?? this.tracks,
    loading: loading ?? this.loading,
    waiting: waiting ?? this.waiting,
  );

  @override
  List<Object?> get props => [tracks, loading, waiting];
}

/// Keeps the marked playlists' tracks on this phone (D47, D52): their list
/// read from Jellyfin as the app opens and resumes, the missing ones handed
/// to the music job ([MusicPlatform.schedule]), which downloads them as
/// Jellyfin keeps them on unmetered networks, the app open or not, and
/// works out their tempo once; what it fetched taken in from [_folder]'s
/// `fetched.txt` as the app opens and as each comes. The tracks no marked
/// playlist holds any more are deleted, offline too. Files in [_folder] by
/// their IDs, the list in its `tracks.json`.
class MusicDownloads(
  final MusicLibrary _library,
  final Directory _folder,
  final MusicPlatform _platform, {

  /// Whose music it is, as the job finds their token by it.
  required final String person,
}) {
  late final ValueNotifier<KeptMusic> kept = ValueNotifier(
    KeptMusic(tracks: _read()),
  );

  late final _runner = CoalescingRunner(
    _sync,
    onError: (error, _) =>
        log('Music not kept: ${error.runtimeType}', name: 'Music'),
  );

  var _closed = false;
  StreamSubscription<void>? _fetched;

  File get _list => File(p.join(_folder.path, 'tracks.json'));

  /// The file of the track [id]; null where the ID isn't one Taygete keeps.
  File? fileOf(String id) => RegExp(r'^[A-Za-z0-9-]+$').hasMatch(id)
      ? File(p.join(_folder.path, id))
      : null;

  /// Follows the marks and keeps the music up with them; [sync] again
  /// whenever a network may have come (the app resumed).
  void open() {
    _library.settings.addListener(_marksChanged);
    _fetched = _platform.fetched.listen((_) => _takeIn());
    unawaited(sync());
  }

  /// Keeps the music up with the marked playlists now.
  Future<void> sync() => _runner.run();

  Future<void> dispose() async {
    _closed = true;
    _library.settings.removeListener(_marksChanged);
    await _fetched?.cancel();
    kept.dispose();
  }

  var _marked = <String>{};
  bool? _smaller;

  void _marksChanged() {
    final settings = _library.settings.value;
    if (!setEquals({...settings.playlists.keys}, _marked) ||
        settings.smaller != _smaller) {
      unawaited(sync());
    }
  }

  Future<void> _sync() async {
    _takeIn();
    final settings = _library.settings.value;
    _marked = {...settings.playlists.keys};
    _smaller = settings.smaller;
    // What no marked playlist holds goes first, with or without a network.
    _keepOnly((track) => track.playlists.any(_marked.contains));
    if (!settings.signedIn || _marked.isEmpty || _closed) {
      await _schedule();
      return;
    }
    if (!await _platform.unmetered()) {
      await _schedule();
      return;
    }
    _set(kept.value.copyWith(loading: true));
    try {
      await _readPlaylists();
    } finally {
      await _schedule();
    }
  }

  /// Reads the marked playlists, keeping what a playlist that can't be
  /// read had.
  Future<void> _readPlaylists() async {
    final listed = <String, MusicTrack>{};
    final unread = <String>{};
    for (final playlist in _marked) {
      try {
        for (final track in await _library.tracks(playlist)) {
          final known = listed[track.id] ?? kept.value.tracks[track.id];
          listed[track.id] = (known ?? track).copyWith(
            name: track.name,
            artist: () => track.artist,
            album: () => track.album,
            length: () => track.length,
            bitrate: () => track.bitrate,
            codec: () => track.codec,
            playlists: {
              if (listed[track.id] case final seen?) ...seen.playlists,
              playlist,
            },
          );
        }
      } on JellyfinException catch (error) {
        if (error.failure == JellyfinFailure.unreachable ||
            error.failure == JellyfinFailure.refused) {
          return;
        }
        // A playlist that can't be read keeps what it had.
        unread.add(playlist);
      }
    }
    for (final track in kept.value.tracks.values) {
      final holding = track.playlists.where(unread.contains);
      if (holding.isNotEmpty) {
        listed[track.id] = switch (listed[track.id]) {
          final read? => read.copyWith(
            playlists: {...read.playlists, ...holding},
          ),
          null => track,
        };
      }
    }
    // The files of what the playlists no longer hold go before the list
    // forgets them.
    _keepOnly((track) => listed.containsKey(track.id));
    _set(kept.value.copyWith(tracks: listed));
  }

  /// What [track]'s file is to be (D52): a smaller copy where the settings
  /// say so and its file is above [MusicSettings.smallerAbove], but for a
  /// lossy codec's.
  MusicCopy _wanted(MusicTrack track) =>
      _library.settings.value.smaller &&
          (track.bitrate ?? 0) > MusicSettings.smallerAbove &&
          !MusicSettings.lossy.contains(track.codec?.toLowerCase())
      ? MusicCopy.smaller
      : MusicCopy.original;

  /// The tracks the job is to fetch: those missing, without a tempo, or
  /// kept as another copy than wanted, which stays until the new one is
  /// whole.
  List<MusicJobTrack> get _missing => [
    for (final track in kept.value.tracks.values)
      if (_wanted(track) case final copy
          when !track.downloaded || !track.analysed || track.copy != copy)
        (
          id: track.id,
          copy: copy,
          path: JellyfinClient.audioPath(track.id, copy),
          analyse: !track.analysed,
        ),
  ];

  /// Hands the job the missing tracks, and says whether they wait for an
  /// unmetered network.
  Future<void> _schedule() async {
    if (_closed) {
      return;
    }
    final settings = _library.settings.value;
    final missing = _missing;
    final address = settings.address;
    if (!settings.signedIn || address == null || missing.isEmpty) {
      await _platform.schedule(null);
      _set(kept.value.copyWith(loading: false, waiting: false));
      return;
    }
    await _platform.schedule(
      MusicJob(
        person: person,
        folder: _folder.path,
        address: address,
        client: _library.jellyfin.clientAuthorization,
        tracks: missing,
      ),
    );
    final unmetered = await _platform.unmetered();
    _set(kept.value.copyWith(loading: unmetered, waiting: !unmetered));
  }

  /// Takes in what the job fetched: each line of `fetched.txt` for a track
  /// still kept, the file of one no longer kept deleted.
  void _takeIn() {
    if (_closed) {
      return;
    }
    final lines = File(p.join(_folder.path, 'fetched.txt'));
    final taking = File(p.join(_folder.path, 'fetched.taking'));
    try {
      if (lines.existsSync() && !taking.existsSync()) {
        lines.renameSync(taking.path);
      }
      if (!taking.existsSync()) {
        return;
      }
      for (final line in taking.readAsLinesSync()) {
        final Object? json;
        try {
          json = jsonDecode(line);
        } on FormatException {
          continue;
        }
        if (json
            case {
                  'id': final String id,
                  'bytes': final int bytes,
                } &&
                final Map<String, Object?> fetched) {
          final copy =
              MusicCopy.values.asNameMap()[fetched['copy']] ??
              MusicCopy.original;
          if (kept.value.tracks.containsKey(id)) {
            _update(
              id,
              (track) => fetched['analysed'] == true
                  ? track.copyWith(
                      bytes: () => bytes,
                      copy: copy,
                      tempo: () => (fetched['tempo'] as num?)?.toDouble(),
                      analysed: true,
                    )
                  : track.copyWith(bytes: () => bytes, copy: copy),
            );
          } else {
            _deleteFile(id);
          }
        }
      }
      taking.deleteSync();
    } on FileSystemException catch (error) {
      log('Fetched music not taken in: ${error.runtimeType}', name: 'Music');
    }
    if (_missing.isEmpty && kept.value.loading) {
      _set(kept.value.copyWith(loading: false));
    }
  }

  void _update(String id, MusicTrack Function(MusicTrack) change) {
    if (kept.value.tracks[id] case final track?) {
      _set(
        kept.value.copyWith(tracks: {...kept.value.tracks, id: change(track)}),
      );
    }
  }

  /// Deletes the tracks [keep] doesn't keep, and their files.
  void _keepOnly(bool Function(MusicTrack) keep) {
    final tracks = kept.value.tracks;
    final gone = [
      for (final track in tracks.values)
        if (!keep(track)) track.id,
    ];
    if (gone.isEmpty) {
      return;
    }
    gone.forEach(_deleteFile);
    _set(
      kept.value.copyWith(
        tracks: {
          for (final MapEntry(:key, :value) in tracks.entries)
            if (!gone.contains(key)) key: value,
        },
      ),
    );
  }

  void _deleteFile(String id) {
    try {
      fileOf(id)?.deleteSync();
    } on PathNotFoundException {
      // Never downloaded.
    }
  }

  Map<String, MusicTrack> _read() {
    try {
      final json = jsonDecode(_list.readAsStringSync());
      return {
        if (json case final List<Object?> tracks)
          for (final track in tracks.map(MusicTrack.fromJson).nonNulls)
            track.id: track,
      };
    } on PathNotFoundException {
      return const {};
    } on Object catch (error) {
      log('Kept music not read: ${error.runtimeType}', name: 'Music');
      return const {};
    }
  }

  void _set(KeptMusic value) {
    if (_closed) {
      return;
    }
    if (!mapEquals(value.tracks, kept.value.tracks)) {
      _folder.createSync(recursive: true);
      File('${_list.path}.part')
        ..writeAsStringSync(
          jsonEncode([for (final track in value.tracks.values) track.toJson()]),
        )
        ..renameSync(_list.path);
    }
    kept.value = value;
  }
}
