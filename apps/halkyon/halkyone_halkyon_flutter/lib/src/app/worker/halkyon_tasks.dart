import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_browser/worker_task.dart';
import 'package:halkyone_halkyon_core/core/asset/data/file_source.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_package.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/model/anki_collection.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_reader.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/model/import_archive.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/data/export_file.dart';

// Halkyon's worker's tasks (Halkyon's ADR 0046, D17): reading an archive,
// zipping an export and reading an Anki package, each with its argument and
// its result as plain values, an `ArchiveUnreadable` or an
// `AnkiPackageException` crossing as its problem's name. The page sends
// them (`task_parts.dart`), `web_worker/halkyon_worker.dart` runs them
// (`halkyon_handlers.dart`). Pure Dart, so every codec is tested on the VM.

/// [readArchives]: a studyset's archive, or each of a library's.
const readArchiveTask = WorkerTask<Uint8List, List<ImportArchive>>(
  name: 'readArchive',
  encodeArgument: _same,
  decodeArgument: _bytes,
  encodeResult: _encodeArchives,
  decodeResult: _decodeArchives,
  codeOf: _archiveCode,
  errorOf: _archiveError,
);

/// `zipExport`.
const zipExportTask = WorkerTask<List<ExportFile>, Uint8List>(
  name: 'zipExport',
  encodeArgument: _encodeFiles,
  decodeArgument: _decodeFiles,
  encodeResult: _same,
  decodeResult: _bytes,
);

/// [readAnkiPackage], its media decoded at once
/// ([AnkiPackage.decodedMedia]).
const readAnkiPackageTask = WorkerTask<Uint8List, AnkiPackage>(
  name: 'readAnkiPackage',
  encodeArgument: _same,
  decodeArgument: _bytes,
  encodeResult: _encodeAnkiPackage,
  decodeResult: _decodeAnkiPackage,
  codeOf: _ankiCode,
  errorOf: _ankiError,
);

Object? _same(Object? value) => value;
Uint8List _bytes(Object? value) => value! as Uint8List;
List<Object?> _list(Object? value) => value! as List<Object?>;
Map<String, Object?> _map(Object? value) => value! as Map<String, Object?>;
List<String> _strings(Object? value) => [
  for (final item in _list(value)) item! as String,
];

// Times cross as ISO 8601, which keeps their microseconds and whether they
// are UTC.
String _time(DateTime time) => time.toIso8601String();
DateTime _timeOf(Object? value) => DateTime.parse(value! as String);

Object? _encodeArchives(List<ImportArchive> archives) => [
  for (final archive in archives) _encodeArchive(archive),
];

List<ImportArchive> _decodeArchives(Object? plain) => [
  for (final archive in _list(plain)) _decodeArchive(archive),
];

/// An archive's items cross as their JSON text, so that the page reads
/// them as a device reads them: a number crosses a worker as JavaScript's,
/// a whole double coming back an int.
Object? _encodeArchive(ImportArchive archive) => {
  'items': {
    for (final MapEntry(:key, :value) in archive.items.entries)
      key: jsonEncode(value),
  },
  // a browser's archive, read whole in its worker
  'files': (archive.files as MemoryFileSource).files,
  'reviews': [
    for (final review in archive.reviews)
      {
        'card': review.card,
        'rating': review.rating,
        'reviewedAt': _time(review.reviewedAt),
        'durationMs': review.durationMs,
        'mode': review.mode,
      },
  ],
  'tags': [
    for (final tag in archive.tags)
      {
        'name': tag.name,
        'colorName': tag.colorName,
        'fromJellyfin': tag.fromJellyfin,
      },
  ],
  'answers': [
    for (final answer in archive.answers)
      {
        'step': answer.step,
        'answeredAt': _time(answer.answeredAt),
        'outcome': answer.outcome,
        'answer': answer.answer,
      },
  ],
  'readings': [
    for (final reading in archive.readings)
      {
        'pdf': reading.pdf,
        'readAt': _time(reading.readAt),
        'kind': reading.kind,
        'page': reading.page,
      },
  ],
  'archived': [...archive.archived],
  'starred': [...archive.starred],
};

ImportArchive _decodeArchive(Object? plain) {
  final archive = _map(plain);
  return ImportArchive(
    items: {
      for (final MapEntry(:key, :value) in _map(archive['items']).entries)
        key: jsonDecode(value! as String) as Map<String, Object?>,
    },
    files: MemoryFileSource({
      for (final MapEntry(:key, :value) in _map(archive['files']).entries)
        key: _bytes(value),
    }),
    reviews: [
      for (final review in _list(archive['reviews']).map(_map))
        (
          card: review['card']! as String,
          rating: review['rating']! as int,
          reviewedAt: _timeOf(review['reviewedAt']),
          durationMs: review['durationMs']! as int,
          mode: review['mode']! as String,
        ),
    ],
    tags: [
      for (final tag in _list(archive['tags']).map(_map))
        (
          name: tag['name']! as String,
          colorName: tag['colorName']! as String,
          fromJellyfin: tag['fromJellyfin']! as bool,
        ),
    ],
    answers: [
      for (final answer in _list(archive['answers']).map(_map))
        (
          step: answer['step']! as String,
          answeredAt: _timeOf(answer['answeredAt']),
          outcome: answer['outcome']! as String,
          answer: answer['answer'] as String?,
        ),
    ],
    readings: [
      for (final reading in _list(archive['readings']).map(_map))
        (
          pdf: reading['pdf']! as String,
          readAt: _timeOf(reading['readAt']),
          kind: reading['kind']! as String,
          page: reading['page']! as int,
        ),
    ],
    archived: {..._strings(archive['archived'])},
    starred: {..._strings(archive['starred'])},
  );
}

String? _archiveCode(Object error) =>
    error is ArchiveUnreadable ? error.problem.name : null;

Exception _archiveError(String code) {
  for (final problem in ArchiveProblem.values) {
    if (problem.name == code) {
      return ArchiveUnreadable(problem);
    }
  }
  return WorkerFailed('error $code');
}

Object? _encodeFiles(List<ExportFile> files) => [
  for (final file in files) {'path': file.path, 'bytes': file.bytes},
];

List<ExportFile> _decodeFiles(Object? plain) => [
  for (final file in _list(plain).map(_map))
    (path: file['path']! as String, bytes: _bytes(file['bytes'])),
];

Object? _encodeAnkiPackage(AnkiPackage package) => {
  'notes': [
    for (final note in package.collection.notes)
      {
        'id': note.id,
        'fields': note.fields,
        'tags': note.tags,
        'kind': note.kind.name,
        'templateCount': note.templateCount,
        'furiganaFields': [...note.furiganaFields],
        'deckPath': note.deckPath,
        'cards': [
          for (final card in note.cards)
            {
              'id': card.id,
              'ord': card.ord,
              'reviews': [
                for (final review in card.reviews)
                  {
                    'at': _time(review.at),
                    'ease': review.ease,
                    'took': review.took.inMicroseconds,
                    'kind': review.kind.name,
                  },
              ],
            },
        ],
      },
  ],
  'mediaNames': [...package.collection.mediaNames],
  'media': package.decodedMedia(),
};

AnkiPackage _decodeAnkiPackage(Object? plain) {
  final package = _map(plain);
  return AnkiPackage.decoded(
    AnkiCollection(
      notes: [
        for (final note in _list(package['notes']).map(_map))
          AnkiNote(
            id: note['id']! as int,
            fields: _strings(note['fields']),
            tags: _strings(note['tags']),
            kind: AnkiNoteKind.values.byName(note['kind']! as String),
            templateCount: note['templateCount']! as int,
            furiganaFields: {
              for (final field in _list(note['furiganaFields'])) field! as int,
            },
            deckPath: _strings(note['deckPath']),
            cards: [
              for (final card in _list(note['cards']).map(_map))
                AnkiCard(
                  id: card['id']! as int,
                  ord: card['ord']! as int,
                  reviews: [
                    for (final review in _list(card['reviews']).map(_map))
                      AnkiReview(
                        at: _timeOf(review['at']),
                        ease: review['ease']! as int,
                        took: Duration(microseconds: review['took']! as int),
                        kind: AnkiReviewKind.values.byName(
                          review['kind']! as String,
                        ),
                      ),
                  ],
                ),
            ],
          ),
      ],
      mediaNames: {..._strings(package['mediaNames'])},
    ),
    {
      for (final MapEntry(:key, :value) in _map(package['media']).entries)
        key: _bytes(value),
    },
  );
}

String? _ankiCode(Object error) =>
    error is AnkiPackageException ? error.problem.name : null;

Exception _ankiError(String code) {
  for (final problem in AnkiPackageProblem.values) {
    if (problem.name == code) {
      return AnkiPackageException(problem);
    }
  }
  return WorkerFailed('error $code');
}
