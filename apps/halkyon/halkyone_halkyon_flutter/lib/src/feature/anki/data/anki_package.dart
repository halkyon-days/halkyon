import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_collection_opener.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_field.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/protobuf_fields.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/model/anki_collection.dart';
import 'package:pure_zstd/pure_zstd.dart';
import 'package:sqlite3/common.dart';

// An Anki package (`.apkg`, or a whole collection's `.colpkg`) is a zip file
// holding the collection as an SQLite database, the media files under
// numbered names, a list of those names (`media`) and, since Anki 2.1.50, its
// format version (`meta`). Three formats are read:
//
// - legacy 1: `collection.anki2` (schema 11), media and list as they are;
// - legacy 2: `collection.anki21` (schema 11), the same;
// - latest: `collection.anki21b` (schema 18), the collection, the media list
//   (a protocol buffer) and every media file zstd-compressed. Beside it, a
//   `collection.anki2` that only asks to update Anki.
//
// Schema 11 keeps note types and decks as JSON in the `col` row (deck paths
// joined by `::`); schema 18 has tables for them (paths joined by 0x1f).

/// Why an Anki package can't be read.
enum AnkiPackageProblem() {
  /// Not a zip file, or none with a collection in it.
  notAPackage,

  /// Made by an Anki newer than this app knows.
  newerFormat,

  /// The collection in it is damaged.
  unreadable,

  /// Read in a browser running the app's JavaScript build, whose numbers
  /// can't decode Anki's compression (Halkyon's ADR 0046, D7).
  needsWebAssembly,
}

/// An Anki package that can't be read, and why.
class const AnkiPackageException(
  /// Why.
  final AnkiPackageProblem problem, [

  /// What went wrong, for the log.
  final Object? cause,
]) implements Exception {
  @override
  String toString() => 'AnkiPackageException($problem, $cause)';
}

/// An Anki package, read: its collection, and its media files, decoded when
/// asked for.
class AnkiPackage._(
  /// The collection: notes, cards and reviews.
  final AnkiCollection collection,
  final Iterable<String> _names,
  final int? Function(String name) _sizeOf,
  final Uint8List? Function(String name) _bytesOf,
) {
  /// A package read elsewhere with its media decoded there: in a browser's
  /// worker, which sends them all at once (Halkyon's ADR 0046, D17).
  new decoded(AnkiCollection collection, Map<String, Uint8List> media)
    : this._(
        collection,
        media.keys,
        (name) => media[name]?.length,
        (name) => media[name],
      );

  /// The size of the media file [name] once decoded, in bytes; null if the
  /// package doesn't ship it.
  int? mediaSize(String name) => _sizeOf(name);

  /// The media file [name] as the notes refer to it; null if the package
  /// doesn't ship it or it is damaged.
  Uint8List? mediaBytes(String name) => _bytesOf(name);

  /// Every media file it ships, decoded, by name; a damaged one left out.
  Map<String, Uint8List> decodedMedia() => {
    for (final name in _names) name: ?mediaBytes(name),
  };
}

/// The size of the media file [name] of [archive] once decoded.
int? _mediaSize(Archive archive, Map<String, _MediaEntry> media, String name) {
  final entry = media[name];
  return entry == null
      ? null
      : entry.size ?? archive.findFile(entry.zipName)?.size;
}

/// The media file [name] of [archive], decoded; null where it is missing or
/// damaged.
Uint8List? _mediaBytes(
  Archive archive,
  Map<String, _MediaEntry> media,
  String name, {
  required bool compressed,
}) {
  final entry = media[name];
  final bytes = entry == null
      ? null
      : archive.findFile(entry.zipName)?.readBytes();
  if (entry == null || bytes == null) {
    return null;
  }
  if (!compressed) {
    return bytes;
  }
  try {
    return ZstdDecoder(
      maxOutputSize: _maxBytes,
    ).decode(bytes, expectedSize: entry.size);
  } on ZstdException {
    return null;
  }
}

/// Where a media file is in the zip, and its size when compressed.
typedef _MediaEntry = ({String zipName, int? size});

/// The largest collection or media file decoded: Anki's own collections stay
/// far below.
const _maxBytes = 1 << 30;

/// Reads [bytes], an Anki package, its collection opened for SQLite by
/// [open] for as long as that takes. Synchronous, so it can run on an
/// isolate of its own, or in a browser's worker.
///
/// Throws an [AnkiPackageException] for anything that isn't a package this
/// app can read.
AnkiPackage readAnkiPackage(
  Uint8List bytes, {
  required AnkiCollectionOpener open,
}) {
  final Archive archive;
  try {
    archive = ZipDecoder().decodeBytes(bytes);
  } on Object catch (error) {
    throw AnkiPackageException(AnkiPackageProblem.notAPackage, error);
  }
  final version = _versionOf(archive);
  final compressed = version == _latest;
  final collectionFile = archive.findFile(switch (version) {
    _legacy1 => 'collection.anki2',
    _legacy2 => 'collection.anki21',
    _ => 'collection.anki21b',
  });
  var collection = collectionFile?.readBytes();
  if (collection == null) {
    throw const AnkiPackageException(AnkiPackageProblem.notAPackage);
  }
  if (compressed) {
    try {
      collection = ZstdDecoder(maxOutputSize: _maxBytes).decode(collection);
    } on ZstdException catch (error) {
      throw AnkiPackageException(AnkiPackageProblem.unreadable, error);
    }
  }
  final media = _mediaOf(archive, compressed: compressed);
  return AnkiPackage._(
    _readCollection(collection, open, mediaNames: media.keys.toSet()),
    media.keys,
    (name) => _mediaSize(archive, media, name),
    (name) => _mediaBytes(archive, media, name, compressed: compressed),
  );
}

const _legacy1 = 1;
const _legacy2 = 2;
const _latest = 3;

/// The package's format: as `meta` says, else by the collection it holds.
int _versionOf(Archive archive) {
  final meta = archive.findFile('meta')?.readBytes();
  if (meta != null) {
    try {
      for (final (field, value) in protobufFields(meta)) {
        if (field == 1 && value is int) {
          if (value > _latest) {
            throw const AnkiPackageException(AnkiPackageProblem.newerFormat);
          }
          if (value >= _legacy1) {
            return value;
          }
        }
      }
    } on FormatException catch (error) {
      throw AnkiPackageException(AnkiPackageProblem.unreadable, error);
    }
  }
  return archive.findFile('collection.anki21b') != null
      ? _latest
      : archive.findFile('collection.anki21') != null
      ? _legacy2
      : _legacy1;
}

/// The media files by the names notes use: a protocol buffer list in the
/// latest format (an entry's position is its name in the zip, unless it
/// names another), a JSON map from zip name to name before.
Map<String, _MediaEntry> _mediaOf(Archive archive, {required bool compressed}) {
  final list = archive.findFile('media')?.readBytes();
  if (list == null) {
    return {};
  }
  try {
    if (!compressed) {
      return {
        for (final MapEntry(:key, :value)
            in (jsonDecode(utf8.decode(list)) as Map<String, Object?>).entries)
          if (value is String) value: (zipName: key, size: null),
      };
    }
    final media = <String, _MediaEntry>{};
    var index = 0;
    for (final (field, entry) in protobufFields(
      ZstdDecoder(maxOutputSize: _maxBytes).decode(list),
    )) {
      if (field != 1 || entry is! Uint8List) {
        continue;
      }
      String? name;
      int? size;
      int? zipName;
      for (final (field, value) in protobufFields(entry)) {
        switch (field) {
          case 1:
            name = protobufString(value);
          case 2 when value is int:
            size = value;
          case 255 when value is int:
            zipName = value;
        }
      }
      if (name != null && name.isNotEmpty) {
        media[name] = (zipName: '${zipName ?? index}', size: size);
      }
      index++;
    }
    return media;
  } on Object {
    // Without its list, no media file can be found; the notes still can.
    return {};
  }
}

AnkiCollection _readCollection(
  Uint8List bytes,
  AnkiCollectionOpener open, {
  required Set<String> mediaNames,
}) {
  if (bytes.length < 100 ||
      ascii.decode(bytes.sublist(0, 15), allowInvalid: true) !=
          'SQLite format 3') {
    throw const AnkiPackageException(AnkiPackageProblem.unreadable);
  }
  // A collection in WAL mode (header bytes 18 and 19 set to 2, as the latest
  // format writes it) can't be opened read-only without its -wal and -shm
  // files; as a rollback-journal database it needs none.
  final copy = Uint8List.fromList(bytes);
  if (copy[18] == 2 || copy[19] == 2) {
    copy[18] = 1;
    copy[19] = 1;
  }
  try {
    return open.read(copy, (db) {
      // Anki's own collation (case folded, Unicode-aware) on the names of
      // its note types' fields and templates; SQLite needs it to read those
      // tables at all.
      db.createCollation(
        name: 'unicase',
        function: (a, b) =>
            (a ?? '').toLowerCase().compareTo((b ?? '').toLowerCase()),
      );
      return _collectionIn(db, mediaNames);
    });
  } on SqliteException catch (error) {
    throw AnkiPackageException(AnkiPackageProblem.unreadable, error);
  }
}

AnkiCollection _collectionIn(CommonDatabase db, Set<String> mediaNames) {
  final tables = {
    for (final row in db.select(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    ))
      row['name'] as String,
  };
  if (!tables.contains('notes')) {
    throw const AnkiPackageException(AnkiPackageProblem.unreadable);
  }
  final noteTypes = _noteTypes(db, tables);
  final decks = _decks(db, tables);

  final reviews = <int, List<AnkiReview>>{};
  if (tables.contains('revlog')) {
    for (final row in db.select(
      'SELECT id, cid, ease, time, type FROM revlog ORDER BY id',
    )) {
      final kind = AnkiReviewKind.of(row['type'] as int? ?? -1);
      if (kind == null) {
        continue;
      }
      (reviews[row['cid'] as int] ??= []).add(
        AnkiReview(
          at: DateTime.fromMillisecondsSinceEpoch(
            row['id'] as int,
            isUtc: true,
          ),
          ease: row['ease'] as int? ?? 0,
          took: Duration(milliseconds: max(0, row['time'] as int? ?? 0)),
          kind: kind,
        ),
      );
    }
  }

  final cardsByNote = <int, List<AnkiCard>>{};
  final deckByNote = <int, int>{};
  if (tables.contains('cards')) {
    for (final row in db.select(
      'SELECT id, nid, did, odid, ord FROM cards ORDER BY nid, ord, id',
    )) {
      final note = row['nid'] as int;
      final id = row['id'] as int;
      final originalDeck = row['odid'] as int? ?? 0;
      // A card in a filtered deck keeps its own deck as its original.
      deckByNote.putIfAbsent(
        note,
        () => originalDeck != 0 ? originalDeck : row['did'] as int,
      );
      (cardsByNote[note] ??= []).add(
        AnkiCard(
          id: id,
          ord: row['ord'] as int? ?? 0,
          reviews: reviews[id] ?? const [],
        ),
      );
    }
  }

  return AnkiCollection(
    notes: [
      for (final row in db.select(
        'SELECT id, mid, tags, flds FROM notes ORDER BY id',
      ))
        AnkiNote(
          id: row['id'] as int,
          fields: (row['flds'] as String? ?? '').split('\x1f'),
          tags: [
            for (final tag in (row['tags'] as String? ?? '').split(
              RegExp(r'\s+'),
            ))
              if (tag.isNotEmpty) tag,
          ],
          kind: noteTypes[row['mid']]?.kind ?? AnkiNoteKind.standard,
          templateCount: noteTypes[row['mid']]?.templates ?? 1,
          furiganaFields: noteTypes[row['mid']]?.furigana ?? const {},
          deckPath: decks[deckByNote[row['id']]] ?? const [],
          cards: cardsByNote[row['id']] ?? const [],
        ),
    ],
    mediaNames: mediaNames,
  );
}

typedef _NoteType = ({AnkiNoteKind kind, int templates, Set<int> furigana});

/// The note types by id: from their tables (schema 18), else the JSON in
/// `col` (schema 11). Each with its kind, how many templates it has, and
/// the fields its templates show through Anki's furigana filters.
Map<int, _NoteType> _noteTypes(CommonDatabase db, Set<String> tables) {
  if (tables.contains('notetypes')) {
    // A template's config holds its question format (field 1) and its
    // answer format (field 2).
    final formats = <int, List<String>>{};
    final templates = <int, int>{};
    if (tables.contains('templates')) {
      for (final row in db.select('SELECT ntid, config FROM templates')) {
        final ntid = row['ntid'] as int;
        templates[ntid] = (templates[ntid] ?? 0) + 1;
        final list = formats[ntid] ??= [];
        if (row['config'] case final Uint8List config) {
          try {
            for (final (field, value) in protobufFields(config)) {
              if ((field == 1 || field == 2) && value is Uint8List) {
                list.add(protobufString(value));
              }
            }
          } on FormatException {
            // A template it can't read shows no furigana.
          }
        }
      }
    }
    final fieldOrds = <int, Map<String, int>>{};
    if (tables.contains('fields')) {
      for (final row in db.select('SELECT ntid, ord, name FROM fields')) {
        (fieldOrds[row['ntid'] as int] ??= {})[row['name'] as String] =
            row['ord'] as int;
      }
    }
    return {
      for (final row in db.select('SELECT id, config FROM notetypes'))
        if (row['id'] case final int id)
          id: (
            kind: _isCloze(row['config']) ? AnkiNoteKind.cloze : .standard,
            templates: templates[id] ?? 1,
            furigana: {
              for (final name in ankiFuriganaFieldNames(formats[id] ?? []))
                ?fieldOrds[id]?[name],
            },
          ),
    };
  }
  final models = _colJson(db, 'models');
  return {
    for (final MapEntry(:key, :value) in models.entries)
      if (int.tryParse(key) case final id? when value is Map<String, Object?>)
        id: (
          kind: value['type'] == 1 ? AnkiNoteKind.cloze : .standard,
          templates: switch (value['tmpls']) {
            final List<Object?> list => list.length,
            _ => 1,
          },
          furigana: _schema11Furigana(value),
        ),
  };
}

/// The fields (by place) a schema-11 note type's templates show through
/// Anki's furigana filters.
Set<int> _schema11Furigana(Map<String, Object?> model) {
  final names = ankiFuriganaFieldNames([
    if (model['tmpls'] case final List<Object?> templates)
      for (final template in templates.whereType<Map<String, Object?>>())
        for (final key in const ['qfmt', 'afmt'])
          if (template[key] case final String format) format,
  ]);
  return {
    if (model['flds'] case final List<Object?> fields)
      for (final (place, field) in fields.indexed)
        if (field case {'name': final String name} when names.contains(name))
          switch (field) {
            {'ord': final int ord} => ord,
            _ => place,
          },
  };
}

/// Whether a note type's configuration (a protocol buffer) says cloze: its
/// field 1, the kind, is 1.
bool _isCloze(Object? config) {
  if (config is! Uint8List) {
    return false;
  }
  try {
    return protobufFields(config).any((field) => field == (1, 1));
  } on FormatException {
    return false;
  }
}

/// The decks by id, each as a path from the top: from their table (schema
/// 18, joined by 0x1f), else the JSON in `col` (schema 11, joined by `::`).
Map<int, List<String>> _decks(CommonDatabase db, Set<String> tables) {
  if (tables.contains('decks')) {
    return {
      for (final row in db.select('SELECT id, name FROM decks'))
        row['id'] as int: _path((row['name'] as String).split('\x1f')),
    };
  }
  return {
    for (final MapEntry(:key, :value) in _colJson(db, 'decks').entries)
      if ((int.tryParse(key), value) case (
        final id?,
        {'name': final String name},
      ))
        id: _path(name.split('::')),
  };
}

List<String> _path(List<String> parts) => [
  for (final part in parts)
    if (part.trim().isNotEmpty) part.trim(),
];

/// The JSON object in the `col` row's [column]; empty if there is none.
Map<String, Object?> _colJson(CommonDatabase db, String column) {
  try {
    final rows = db.select('SELECT $column AS json FROM col LIMIT 1');
    final json = rows.isEmpty ? null : rows.first['json'];
    return json is String && json.isNotEmpty
        ? jsonDecode(json) as Map<String, Object?>
        : const {};
  } on Object {
    return const {};
  }
}
