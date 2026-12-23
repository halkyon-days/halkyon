import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:halkyone_enhydra_flutter/src/feature/archive/model/enhydra_archive.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/data/dream_payload.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/data/lesson_repository.dart';
import 'package:halkyone_enhydra_flutter/src/feature/settings/data/settings_payload.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/data/sitting_payload.dart';

/// What an archive's `enhydra.json` names itself.
const enhydraArchiveFormat = 'enhydra.all';

/// The version of the archive this app writes and reads (ADR 0075, D3).
/// Each record in it is its synced payload's JSON, which names its own
/// schema, so a record changing its schema needs no new version here.
const enhydraArchiveVersion = 1;

/// The one file of an archive.
const _index = 'enhydra.json';

/// [archive] as a `.zip` (ADR 0075, D3), laid out as Myrmex's (ADR 0052,
/// D17): `enhydra.json`, each record as its synced payload's JSON, the
/// sittings and dreams under their IDs.
Uint8List zipEnhydraArchive(EnhydraArchive archive) {
  Map<String, Object?> json(ByteData payload) =>
      jsonDecode(utf8.decode(Uint8List.sublistView(payload)))
          as Map<String, Object?>;
  final index = {
    'format': enhydraArchiveFormat,
    'version': enhydraArchiveVersion,
    if (archive.settings case final settings?)
      'settings': json(encodeSettings(settings)),
    'sittings': [
      for (final (:id, :sitting) in archive.sittings)
        {'id': id, 'payload': json(encodeSitting(sitting))},
    ],
    'dreams': [
      for (final (:id, :dream) in archive.dreams)
        {'id': id, 'payload': json(encodeDream(dream))},
    ],
    'lessons': [
      for (final done in archive.lessons) {'payload': json(encodeLesson(done))},
    ],
  };
  return ZipEncoder().encodeBytes(
    Archive()..add(
      ArchiveFile.bytes(
        _index,
        utf8.encode(const JsonEncoder.withIndent('  ').convert(index)),
      ),
    ),
  );
}

/// The archive [bytes] hold, read whole (ADR 0075, D5); throws
/// [ArchiveRefused] where it isn't one or doesn't read here in every part.
EnhydraArchive readEnhydraArchive(Uint8List bytes) {
  final Map<String, Object?> index;
  try {
    final file = ZipDecoder().decodeBytes(bytes).findFile(_index);
    index = jsonDecode(utf8.decode(file!.content)) as Map<String, Object?>;
  } on Object {
    throw const ArchiveRefused(ArchiveRefusal.notAnArchive);
  }
  if (index['format'] != enhydraArchiveFormat) {
    throw const ArchiveRefused(ArchiveRefusal.notAnArchive);
  }
  if (index['version'] case final int version
      when version > enhydraArchiveVersion) {
    throw const ArchiveRefused(ArchiveRefusal.unreadable);
  }

  // What its app's decoder makes of a payload's JSON: of a newer schema, or
  // not read, and the archive is refused.
  T read<T>(Object? payload, T? Function(ByteData) decode) => switch (payload) {
    final Map<String, Object?> json =>
      decode(
            ByteData.sublistView(
              Uint8List.fromList(utf8.encode(jsonEncode(json))),
            ),
          ) ??
          (throw const ArchiveRefused(ArchiveRefusal.unreadable)),
    _ => throw const ArchiveRefused(ArchiveRefusal.unreadable),
  };
  List<Map<String, Object?>> rows(String key) => switch (index[key]) {
    null => const [],
    final List<Object?> rows => [
      for (final row in rows)
        if (row case final Map<String, Object?> row)
          row
        else
          throw const ArchiveRefused(ArchiveRefusal.unreadable),
    ],
    _ => throw const ArchiveRefused(ArchiveRefusal.unreadable),
  };
  String idOf(Map<String, Object?> row) => switch (row['id']) {
    final String id when id.isNotEmpty => id,
    _ => throw const ArchiveRefused(ArchiveRefusal.unreadable),
  };

  return (
    settings: switch (index['settings']) {
      null => null,
      final payload => read(payload, decodeSettings),
    },
    sittings: [
      for (final row in rows('sittings'))
        (id: idOf(row), sitting: read(row['payload'], decodeSitting)),
    ],
    dreams: [
      for (final row in rows('dreams'))
        (id: idOf(row), dream: read(row['payload'], decodeDream)),
    ],
    lessons: [
      for (final row in rows('lessons')) read(row['payload'], decodeLesson),
    ],
  );
}
