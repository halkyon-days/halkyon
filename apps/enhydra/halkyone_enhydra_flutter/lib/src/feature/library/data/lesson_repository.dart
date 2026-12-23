import 'dart:typed_data';

import 'package:halkyone_enhydra_flutter/src/core/privacy/enhydra_keys.dart';
import 'package:halkyone_enhydra_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_enhydra_flutter/src/core/records/enhydra_records.dart';
import 'package:halkyone_enhydra_flutter/src/core/sealed/json_payload.dart';
import 'package:halkyone_enhydra_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:halkyone_enhydra_flutter/src/core/sealed/sealed_rows.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/model/library.dart';

/// The schema of a lesson done's payload this app writes and reads.
const lessonSchemaVersion = 1;

/// A lesson done as its row's payload, before sealing.
ByteData encodeLesson(({DoneLesson lesson, DateTime at}) done) =>
    encodeJson(lessonSchemaVersion, {
      'course': done.lesson.course,
      'item': done.lesson.item,
      'doneAt': done.at.toUtc().toIso8601String(),
    });

/// The lesson done [payload] holds, opened; null for a newer schema or one
/// it can't read.
({DoneLesson lesson, DateTime at})? decodeLesson(ByteData payload) =>
    decodeJson(
      payload,
      version: lessonSchemaVersion,
      name: 'Lesson',
      read: (json) => (
        lesson: (
          course: json['course']! as String,
          item: json['item']! as String,
        ),
        at: DateTime.parse(json['doneAt']! as String),
      ),
    );

/// The lessons done's records, as [LessonRepository] keeps them.
typedef LessonRecords = EnhydraRecords<({DoneLesson lesson, DateTime at})>;

/// The lessons of the library's courses the person did (ADR 0038, D16): a
/// record each ([EnhydraRecords]: sealed rows on Serverpod's sync), under an ID
/// every device of theirs writes alike
/// for the course and the item, so a lesson done on two devices is one
/// record. They name the operator's ids: a lesson whose course went from the
/// library stays kept, and counts again should it return.
class LessonRepository(final LessonRecords _records) {
  /// The lessons done sealed with [keys] on Serverpod's rows in [gateway],
  /// each under an ID keyed by the account, the course and the item.
  factory sealed(
    SealedRowGateway gateway,
    EnhydraKeys keys,
  ) => LessonRepository(
    SealedRows(
      gateway,
      keys,
      table: 'lesson_done',
      encode: encodeLesson,
      decode: decodeLesson,
      keyedAs: 'meditate/lesson',
    ),
  );

  /// Fires when they changed, here or on another device.
  Stream<void> get changes => _records.changes;

  /// Every lesson done that opens here.
  Future<Set<DoneLesson>> done() async => {
    for (final record in await _records.all())
      if (record.content case final done?) done.lesson,
  };

  /// Every lesson done that opens here with when it was done, by its
  /// record's ID: what an export holds (ADR 0075, D3).
  Future<List<({DoneLesson lesson, DateTime at})>> doneWhen() async => [
    for (final record in await _records.all()) ?record.content,
  ];

  /// How many lessons done are kept that don't open here.
  Future<int> locked() async =>
      (await _records.all()).where((record) => record.content == null).length;

  /// Keeps [lesson] as done [at]; once, so one kept stays as it is. Whether
  /// it was kept now. Throws [KeysMissing] where this device can't seal.
  Future<bool> markDone(DoneLesson lesson, DateTime at) async {
    final id = _records.idOf([lesson.course, lesson.item]);
    if (await _records.has(id)) {
      return false;
    }
    await _records.insert((lesson: lesson, at: at), id: id);
    return true;
  }

  /// Closes what it holds open.
  Future<void> dispose() => _records.dispose();
}
