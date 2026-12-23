import 'package:equatable/equatable.dart';

/// What a track's file on the phone is (ADR 0030, D52).
enum MusicCopy() {
  /// The file as Jellyfin keeps it.
  original,

  /// Transcoded by Jellyfin to Opus at 128 kbps in WebM.
  smaller,
}

/// A track of a marked playlist (ADR 0030, D47), as Jellyfin names it and
/// as this phone keeps it.
final class const MusicTrack({
  required final String id,
  required final String name,
  final String? artist,
  final String? album,

  /// Its length as Jellyfin gives it.
  final Duration? length,

  /// Its file's bits a second on the server, as Jellyfin gives them.
  final int? bitrate,

  /// Its audio's codec on the server, as Jellyfin names it (`flac`, `mp3`).
  final String? codec,

  /// The marked playlists holding it, by their IDs.
  final Set<String> playlists = const {},

  /// Its file's size once downloaded; null before.
  final int? bytes,

  /// What the downloaded file is (D52).
  final MusicCopy copy = MusicCopy.original,

  /// Its beats per minute; null where none was found or before it was
  /// worked out ([analysed]).
  final double? tempo,

  /// Whether its tempo was worked out (found or not).
  final bool analysed = false,
}) with Equatable {
  bool get downloaded => bytes != null;

  MusicTrack copyWith({
    String? name,
    String? Function()? artist,
    String? Function()? album,
    Duration? Function()? length,
    int? Function()? bitrate,
    String? Function()? codec,
    Set<String>? playlists,
    int? Function()? bytes,
    MusicCopy? copy,
    double? Function()? tempo,
    bool? analysed,
  }) => MusicTrack(
    id: id,
    name: name ?? this.name,
    artist: artist == null ? this.artist : artist(),
    album: album == null ? this.album : album(),
    length: length == null ? this.length : length(),
    bitrate: bitrate == null ? this.bitrate : bitrate(),
    codec: codec == null ? this.codec : codec(),
    playlists: playlists ?? this.playlists,
    bytes: bytes == null ? this.bytes : bytes(),
    copy: copy ?? this.copy,
    tempo: tempo == null ? this.tempo : tempo(),
    analysed: analysed ?? this.analysed,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'artist': artist,
    'album': album,
    'ms': length?.inMilliseconds,
    'bitrate': bitrate,
    'codec': codec,
    'playlists': [...playlists],
    'bytes': bytes,
    'copy': copy.name,
    'tempo': tempo,
    'analysed': analysed,
  };

  static MusicTrack? fromJson(Object? json) => switch (json) {
    {'id': final String id, 'name': final String name} &&
        final Map<String, Object?> json =>
      MusicTrack(
        id: id,
        name: name,
        artist: json['artist'] as String?,
        album: json['album'] as String?,
        length: switch (json['ms']) {
          final int ms => Duration(milliseconds: ms),
          _ => null,
        },
        bitrate: json['bitrate'] as int?,
        codec: json['codec'] as String?,
        playlists: {
          ...(json['playlists'] as List<Object?>? ?? const []).cast<String>(),
        },
        bytes: json['bytes'] as int?,
        // Kept before D52: as Jellyfin keeps it.
        copy: MusicCopy.values.asNameMap()[json['copy']] ?? MusicCopy.original,
        tempo: (json['tempo'] as num?)?.toDouble(),
        analysed: json['analysed'] == true,
      ),
    _ => null,
  };

  @override
  List<Object?> get props => [
    id,
    name,
    artist,
    album,
    length,
    bitrate,
    codec,
    playlists,
    bytes,
    copy,
    tempo,
    analysed,
  ];
}
