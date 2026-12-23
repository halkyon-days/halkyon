import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_client/migrations/migration_registry.dart';
import 'package:sqlite3/sqlite3.dart';

/// Every device keeps its content through every upgrade of its local database:
/// each client migration, applied to a database at the version before it that
/// holds a row in every synced table, loses none of them and breaks no foreign
/// key.
///
/// SQLite can't add a foreign key to a table, so a migration may rebuild one
/// (create a copy, move the rows, drop the original). Dropping it with foreign
/// keys enforced would delete its children through their cascades, or fail.
/// Serverpod's SQLite migration runner switches foreign keys off around
/// migrations for that reason (`sqlite_migration_runner.dart`), and so does
/// this test, which applies the SQL the same way.
void main() {
  final migrations = MigrationRegistry.migrations;
  for (var i = 1; i < migrations.length; i++) {
    final from = migrations[i - 1];
    final to = migrations[i];

    test('upgrading a device from ${from.version} to ${to.version} keeps every '
        'row', () {
      final db = sqlite3.openInMemory();
      addTearDown(db.close);
      db
        ..execute('PRAGMA foreign_keys = ON')
        ..execute(from.definitionSql);
      final rows = _fillSyncedTables(db);

      db
        ..execute('PRAGMA foreign_keys = OFF')
        ..execute(to.migrationSql)
        ..execute('PRAGMA foreign_keys = ON');

      expect({for (final table in rows.keys) table: _count(db, table)}, rows);
      expect(db.select('PRAGMA foreign_key_check'), isEmpty);
    });
  }
}

final _random = Random(1);

Uint8List _id() =>
    Uint8List.fromList(List.generate(16, (_) => _random.nextInt(256)));

/// Puts one row into each of our synced tables the database has, and returns how
/// many rows each then holds. A synced table this doesn't know fails the test:
/// it needs a row here, so its upgrades are checked too.
Map<String, int> _fillSyncedTables(Database db) {
  final studyset = _id();
  final card = _id();
  final tag = _id();
  final note = _id();
  final path = _id();
  final step = _id();
  final pdf = _id();
  final conversation = _id();
  final course = _id();
  final courseStep = _id();
  final practice = _id();
  final rows = <String, (String, List<Object?>)>{
    'studyset': (
      "INSERT INTO studyset (id, spaceId, payload) VALUES (?, 1, x'00')",
      [studyset],
    ),
    'card': (
      'INSERT INTO card (id, spaceId, studysetId, position) '
          "VALUES (?, 1, ?, 'a0')",
      [card, studyset],
    ),
    'card_revision': (
      'INSERT INTO card_revision (id, spaceId, cardId, parents, authorId, '
          "payload) VALUES (?, 1, ?, '[]', ?, x'00')",
      [_id(), card, _id()],
    ),
    'review_log': (
      'INSERT INTO review_log (id, spaceId, cardId, rating, reviewedAt, '
          'durationMs) VALUES (?, 1, ?, 3, 0, 1000)',
      [_id(), card],
    ),
    'tag': (
      "INSERT INTO tag (id, spaceId, payload) VALUES (?, 1, x'00')",
      [tag],
    ),
    'card_tag': (
      'INSERT INTO card_tag (id, spaceId, cardId, tagId) VALUES (?, 1, ?, ?)',
      [_id(), card, tag],
    ),
    'person_settings': (
      "INSERT INTO person_settings (id, spaceId, payload) VALUES (?, 1, x'00')",
      [_id()],
    ),
    'asset': (
      'INSERT INTO asset (id, spaceId, sha256, mimeType, byteSize, payload) '
          "VALUES (?, 1, 'ab', 'image/png', 1, x'00')",
      [_id()],
    ),
    'note': (
      'INSERT INTO note (id, spaceId, studysetId, position) '
          "VALUES (?, 1, ?, 'a0')",
      [note, studyset],
    ),
    'note_revision': (
      'INSERT INTO note_revision (id, spaceId, noteId, parents, authorId, '
          "payload) VALUES (?, 1, ?, '[]', ?, x'00')",
      [_id(), note, _id()],
    ),
    'note_tag': (
      'INSERT INTO note_tag (id, spaceId, noteId, tagId) VALUES (?, 1, ?, ?)',
      [_id(), note, tag],
    ),
    'learning_path': (
      'INSERT INTO learning_path (id, spaceId, studysetId, position, payload) '
          "VALUES (?, 1, ?, 'a0', x'00')",
      [path, studyset],
    ),
    'learning_path_step': (
      'INSERT INTO learning_path_step (id, spaceId, pathId, position, kind) '
          "VALUES (?, 1, ?, 'a0', 'info')",
      [step, path],
    ),
    'learning_path_step_revision': (
      'INSERT INTO learning_path_step_revision (id, spaceId, stepId, parents, '
          "authorId, payload) VALUES (?, 1, ?, '[]', ?, x'00')",
      [_id(), step, _id()],
    ),
    'learning_path_answer': (
      'INSERT INTO learning_path_answer (id, spaceId, stepId, answeredAt, '
          "outcome) VALUES (?, 1, ?, 0, 'continued')",
      [_id(), step],
    ),
    'learning_path_tag': (
      'INSERT INTO learning_path_tag (id, spaceId, pathId, tagId) '
          'VALUES (?, 1, ?, ?)',
      [_id(), path, tag],
    ),
    'pdf_source': (
      'INSERT INTO pdf_source (id, spaceId, studysetId, payload) '
          "VALUES (?, 1, ?, x'00')",
      [pdf, studyset],
    ),
    'pdf_reading': (
      'INSERT INTO pdf_reading (id, spaceId, pdfSourceId, readAt, kind, page) '
          "VALUES (?, 1, ?, 0, 'reached', 1)",
      [_id(), pdf],
    ),
    'feedback_thread': (
      'INSERT INTO feedback_thread (id, spaceId, publicationId, kind, '
          "payload) VALUES (?, 1, ?, 'report', x'00')",
      [_id(), _id()],
    ),
    'feedback_message': (
      'INSERT INTO feedback_message (id, spaceId, threadId, payload) '
          "VALUES (?, 1, ?, x'00')",
      [_id(), _id()],
    ),
    'feedback_decision': (
      'INSERT INTO feedback_decision (id, spaceId, threadId, decision) '
          "VALUES (?, 1, ?, 'closed')",
      [_id(), _id()],
    ),
    'content_key': (
      'INSERT INTO content_key (id, spaceId, dataKeyId, kind, studysetId, '
          "sealedKey, createdAt) VALUES (?, 1, 'key', 'studyset', ?, x'00', 0)",
      [_id(), studyset],
    ),
    'assistant_conversation': (
      'INSERT INTO assistant_conversation (id, spaceId, payload) '
          "VALUES (?, 1, x'00')",
      [conversation],
    ),
    'assistant_turn': (
      'INSERT INTO assistant_turn (id, spaceId, conversationId, payload) '
          "VALUES (?, 1, ?, x'00')",
      [_id(), conversation],
    ),
    'card_burial': (
      'INSERT INTO card_burial (id, spaceId, cardId, buriedAt) '
          'VALUES (?, 1, ?, 0)',
      [_id(), card],
    ),
    'course': (
      "INSERT INTO course (id, spaceId, payload) VALUES (?, 1, x'00')",
      [course],
    ),
    'course_step': (
      'INSERT INTO course_step (id, spaceId, courseId, position, payload) '
          "VALUES (?, 1, ?, 'a0', x'00')",
      [courseStep, course],
    ),
    'course_favourite': (
      'INSERT INTO course_favourite (id, spaceId, courseId, starredAt) '
          'VALUES (?, 1, ?, 0)',
      [_id(), course],
    ),
    'course_archived': (
      'INSERT INTO course_archived (id, spaceId, courseId, archivedAt) '
          'VALUES (?, 1, ?, 0)',
      [_id(), course],
    ),
    'course_step_done': (
      'INSERT INTO course_step_done (id, spaceId, stepId, day) '
          'VALUES (?, 1, ?, 0)',
      [_id(), courseStep],
    ),
    'practice_item': (
      'INSERT INTO practice_item (id, spaceId, studysetId, kind, position) '
          "VALUES (?, 1, ?, 'exercise', 'a0')",
      [practice, studyset],
    ),
    'practice_item_revision': (
      'INSERT INTO practice_item_revision (id, spaceId, itemId, parents, '
          "authorId, payload) VALUES (?, 1, ?, '[]', ?, x'00')",
      [_id(), practice, _id()],
    ),
  };

  final synced = {
    for (final table in db.select(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    ))
      // Ours: synced (a spaceId), not the sync engine's own bookkeeping, which
      // only the engine's migrations change.
      if (!RegExp('^(crdt|offline_sync)_').hasMatch(table['name'] as String) &&
          db
              .select('PRAGMA table_info("${table['name']}")')
              .any((column) => column['name'] == 'spaceId'))
        table['name'] as String,
  };
  expect(
    synced.difference(rows.keys.toSet()),
    isEmpty,
    reason: 'every synced table needs a row in this test',
  );

  db.execute(
    'INSERT INTO offline_sync_spaces (id, uuidSpaceId) VALUES (1, ?)',
    [_id()],
  );
  for (final MapEntry(key: table, value: (sql, parameters)) in rows.entries) {
    if (synced.contains(table)) {
      db.execute(sql, parameters);
    }
  }
  return {for (final table in synced) table: _count(db, table)};
}

int _count(Database db, String table) =>
    db.select('SELECT count(*) AS n FROM "$table"').single['n'] as int;
