import 'dart:convert';
import 'dart:io';

import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:sqlite3/sqlite3.dart';

// A dictionary of the instance on the device (ADR 0012): built from the
// export the instance serves (`device_dictionaries.dart` in the server), a
// SQLite database the device looks words up in as the instance would
// (`DictionaryEndpoint.withKeys`), so the text looked up never leaves it.

/// The format of the instance's export this app reads, its header's
/// `format`.
const deviceExportFormat = 1;

/// What an export says of its dictionary.
typedef DeviceDictionaryInfo = ({
  String source,
  DictionaryKind kind,
  String language,
  String glossLanguage,
  String sourceVersion,
});

/// The most entries a key gives, as the instance's `withKeys` gives.
const _perKey = 8;

/// Builds the database [database] from the instance's [export] (gzipped
/// JSON lines: a header, then a line per entry with its keys), read as it
/// streams, so the whole export is never in memory; written beside its
/// place first, then renamed into it. Returns what the export says of its
/// dictionary. Throws a [FormatException] for an export of another format
/// or kind, or one that ends early, leaving nothing behind. Run it on an
/// isolate: it takes seconds.
Future<DeviceDictionaryInfo> buildDeviceDictionary(
  File export,
  File database,
) async {
  final part = File('${database.path}.part');
  if (part.existsSync()) {
    part.deleteSync();
  }
  final db = sqlite3.open(part.path);
  DeviceDictionaryInfo? info;
  try {
    db
      ..execute('PRAGMA journal_mode = OFF')
      ..execute('PRAGMA synchronous = OFF')
      ..execute(
        'CREATE TABLE meta (name TEXT PRIMARY KEY, value TEXT NOT NULL)',
      )
      // An entry as cards take it, in the export's order.
      ..execute(
        'CREATE TABLE entry (id INTEGER PRIMARY KEY, source_id TEXT NOT NULL, '
        'headword TEXT NOT NULL, reading TEXT, labels TEXT NOT NULL, '
        'entry TEXT NOT NULL, version TEXT)',
      )
      // Each key of each entry, ordered as the instance orders them: by the
      // entry's rank, then its id.
      ..execute(
        'CREATE TABLE entry_key (key TEXT NOT NULL, rank INTEGER NOT NULL, '
        'source_id TEXT NOT NULL, entry INTEGER NOT NULL, '
        'PRIMARY KEY (key, rank, source_id)) WITHOUT ROWID',
      )
      ..execute('BEGIN');
    final insertEntry = db.prepare(
      'INSERT INTO entry (id, source_id, headword, reading, labels, entry, '
      'version) VALUES (?, ?, ?, ?, ?, ?, ?)',
    );
    final insertKey = db.prepare(
      'INSERT OR IGNORE INTO entry_key (key, rank, source_id, entry) '
      'VALUES (?, ?, ?, ?)',
    );
    try {
      var row = 0;
      await for (final line
          in export
              .openRead()
              .transform(gzip.decoder)
              .transform(utf8.decoder)
              .transform(const LineSplitter())) {
        if (line.isEmpty) {
          continue;
        }
        final json = jsonDecode(line);
        if (json is! Map<String, Object?>) {
          throw const FormatException('An export line is no object');
        }
        if (info == null) {
          info = _infoOf(json);
          db.prepare('INSERT INTO meta (name, value) VALUES (?, ?)')
            ..execute(['header', line])
            ..close();
          continue;
        }
        if (json case {
          'id': final String id,
          'headword': final String headword,
          'rank': final int rank,
          'entry': final String entry,
        }) {
          row++;
          insertEntry.execute([
            row,
            id,
            headword,
            json['reading'] as String?,
            [
              if (json['labels'] case final List<Object?> labels)
                for (final label in labels)
                  if (label is String) label,
            ].join('|'),
            entry,
            // None until the instance loaded the source again.
            switch (json['version']) {
              final String version when version.isNotEmpty => version,
              _ => null,
            },
          ]);
          for (final key in {
            if (json['keys'] case final List<Object?> keys)
              for (final key in keys)
                if (key is String && _isKey(key)) key.toLowerCase(),
          }) {
            insertKey.execute([key, rank, id, row]);
          }
        }
      }
    } finally {
      insertEntry.close();
      insertKey.close();
    }
    if (info == null) {
      throw const FormatException('The export is empty');
    }
    db.execute('COMMIT');
  } on Object {
    db.close();
    part.deleteSync();
    rethrow;
  }
  db.close();
  part.renameSync(database.path);
  return info;
}

/// What the export's [header] says of its dictionary; a [FormatException]
/// for one of another format, or of a kind this app doesn't know.
DeviceDictionaryInfo _infoOf(Map<String, Object?> header) {
  if (header case {
    'format': deviceExportFormat,
    'source': final String source,
    'kind': final String kind,
    'language': final String language,
    'glossLanguage': final String glossLanguage,
  }) {
    if (DictionaryKind.values.asNameMap()[kind] case final kind?) {
      return (
        source: source,
        kind: kind,
        language: language,
        glossLanguage: glossLanguage,
        sourceVersion: header['sourceVersion'] as String? ?? '',
      );
    }
  }
  throw FormatException('An export this app can’t read: ${header['format']}');
}

/// Whether [key] is one the instance would look up.
bool _isKey(String key) => key.trim().isNotEmpty && !key.contains('|');

/// A dictionary built by [buildDeviceDictionary], open to look words up in;
/// [info] is what the export said of it.
final class DeviceDictionaryStore._(
  final Database _db,
  final DeviceDictionaryInfo info,
) {
  /// Opens [database] to read; a [FormatException] when it isn't one
  /// [buildDeviceDictionary] built.
  factory open(File database) {
    final db = sqlite3.open(database.path, mode: OpenMode.readOnly);
    try {
      final header = db.select(
        "SELECT value FROM meta WHERE name = 'header'",
      );
      final json = header.isEmpty
          ? null
          : jsonDecode(header.single.columnAt(0) as String);
      if (json is! Map<String, Object?>) {
        throw const FormatException('No dictionary of the instance');
      }
      return DeviceDictionaryStore._(db, _infoOf(json));
    } on Object {
      db.close();
      rethrow;
    }
  }

  late final PreparedStatement _byKey = _db.prepare(
    'SELECT e.source_id, e.headword, e.reading, e.labels, e.entry, '
    'e.version FROM entry_key k JOIN entry e ON e.id = k.entry '
    'WHERE k.key = ? ORDER BY k.rank, k.source_id LIMIT $_perKey',
  );

  /// The entries with a key that is one of [keys], by that key, each key's
  /// first eight by rank, then id, as the instance gives them; keys are
  /// compared in lower case, and keys without entries left out.
  Map<String, List<DictionaryItem>> withKeys(Iterable<String> keys) {
    final found = <String, List<DictionaryItem>>{};
    final made = <String, DictionaryItem>{};
    for (final key in {
      for (final key in keys)
        if (_isKey(key)) key.toLowerCase(),
    }) {
      final rows = _byKey.select([key]);
      if (rows.isEmpty) {
        continue;
      }
      found[key] = [
        for (final row in rows)
          made[row.columnAt(0) as String] ??= _item(
            id: row.columnAt(0) as String,
            headword: row.columnAt(1) as String,
            reading: row.columnAt(2) as String?,
            labels: row.columnAt(3) as String,
            entry: row.columnAt(4) as String,
            version: row.columnAt(5) as String?,
          ),
      ];
    }
    return found;
  }

  DictionaryItem _item({
    required String id,
    required String headword,
    required String? reading,
    required String labels,
    required String entry,
    required String? version,
  }) {
    final ref = (source: info.source, id: id);
    final labelList = [
      for (final label in labels.split('|'))
        if (label.isNotEmpty) label,
    ];
    return switch (info.kind) {
      DictionaryKind.words => DictionaryWord.fromEntry(
        ref: ref,
        headword: headword,
        reading: reading,
        labels: labelList,
        entry: entry,
        version: version,
        language: info.language,
        glossLanguage: info.glossLanguage,
      ),
      DictionaryKind.characters => DictionaryCharacter.fromEntry(
        ref: ref,
        headword: headword,
        labels: labelList,
        entry: entry,
        version: version,
        language: info.language,
      ),
    };
  }

  void close() {
    _byKey.close();
    _db.close();
  }
}
