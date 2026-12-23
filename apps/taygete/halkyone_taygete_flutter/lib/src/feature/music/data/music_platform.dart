import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter/services.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/model/music_track.dart';

/// A track for the music job to fetch (ADR 0030, D52): its ID, the copy
/// wanted and the path and query under the server's address it comes from,
/// and whether its tempo is wanted.
typedef MusicJobTrack = ({
  String id,
  MusicCopy copy,
  String path,
  bool analyse,
});

/// What the music job fetches (D52): the person's missing tracks from their
/// server into their music folder, signed in with the token Taygete keeps for
/// them.
final class const MusicJob({
  required final String person,
  required final String folder,
  required final Uri address,

  /// Jellyfin's `Authorization` header as Taygete makes it, without the
  /// token, which the job adds.
  required final String client,
  required final List<MusicJobTrack> tracks,
}) with Equatable {
  Map<String, Object?> toJson() => {
    'person': person,
    'folder': folder,
    'address': address.toString(),
    'client': client,
    'tracks': [
      for (final track in tracks)
        {
          'id': track.id,
          'copy': track.copy.name,
          'path': track.path,
          'analyse': track.analyse,
        },
    ],
  };

  @override
  List<Object?> get props => [person, folder, address, client, tracks];
}

/// The phone's side of music (ADR 0030, D47, D52).
abstract interface class MusicPlatform() {
  /// Whether the network is unmetered, as downloads wait for one.
  Future<bool> unmetered();

  /// Has the music job fetch [job]'s tracks, now and every few hours while
  /// some are missing; nothing more where it is null.
  Future<void> schedule(MusicJob? job);

  /// Each track the job fetched, while the app is open: a line more in the
  /// music folder's `fetched.txt`.
  Stream<void> get fetched;
}

/// [MusicPlatform] on Android, over `one.halky.taygete/music` and
/// `…/music/fetched` (`MusicBridge.kt`, `MusicWorker.kt`: a WorkManager job
/// on unmetered networks, its tempo the tag `BpmTag.kt` reads, else
/// `Tempo.kt`'s own analysis of a minute from the track's middle).
class AndroidMusicPlatform({
  final MethodChannel _channel = const MethodChannel('one.halky.taygete/music'),
  final EventChannel _fetched = const EventChannel(
    'one.halky.taygete/music/fetched',
  ),
}) implements MusicPlatform {
  @override
  Future<bool> unmetered() async =>
      await _channel.invokeMethod<bool>('unmetered') ?? false;

  @override
  Future<void> schedule(MusicJob? job) => _channel.invokeMethod<void>(
    'schedule',
    {'job': job == null ? null : jsonEncode(job.toJson())},
  );

  @override
  Stream<void> get fetched => _fetched.receiveBroadcastStream();
}
