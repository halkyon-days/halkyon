import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_payload.dart';
import 'package:halkyone_halkyon_core/core/asset/model/stored_file.dart';
import 'package:halkyone_halkyon_core/core/work/work_progress.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_step_payload.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_payload.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_payload.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/model/import_archive.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/data/export_file.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/model/export_stage.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/path_progress_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';

/// An archive this device can't make whole now: [count] of the files its
/// content names can't be had (no connection, or not uploaded yet from the
/// device that has them).
final class const ArchiveFilesMissing(final int count) implements Exception {
  @override
  String toString() => 'ArchiveFilesMissing($count)';
}

/// Writes a studyset with everything inside it as an archive (see
/// [ImportArchive]), to import again as the person's own: a backup, a move
/// to another instance (decided 2026-10-15). Laid out as a release, as the
/// instance publishes one (`lib/src/publish/release_files.dart` in the
/// server: each item its id, position, tags by name, a step's kind and its
/// payload, keys sorted and indented), and linked to no publication: a copy
/// from Explore comes back as the person's own, with no updates offered.
///
/// With the progress it holds everything the person had: their reviews,
/// the answers to the steps, the pages read, and what a release leaves out
/// as only its author's (the exam prepared for, a card's report, a PDF's
/// reading deadline); without, the content alone, as a release does. Stars,
/// the archive and the tags' colours come along either way.
class ArchiveExporter(
  final StudysetRepository _studysets,
  final CardRepository _cards,
  final NoteRepository _notes,
  final LearningPathRepository _paths,
  final PathProgressRepository _progress,
  final PdfSourceRepository _pdfs,
  final TagRepository _tags,
  final ReviewRepository _reviews,
  final Future<StoredFile?> Function(String assetId) _fileOf,
) {
  /// What a payload holds that is the person's own and goes only with the
  /// progress, by kind: as the instance leaves it out of a release.
  static const _personal = {
    'card': {'report'},
    'studyset': {'exam'},
    'pdf': {'deadline'},
  };

  /// The archive's files for the studyset [studysetId] and everything
  /// inside it but what waits in Recently deleted, `archive.json` first;
  /// [withProgress] as the class says; [moved] for a studyset moved by
  /// export and import, as sharing moves one (Halkyon's ADR 0044, D28),
  /// keeping each item's link to Explore (`published`) and each card's
  /// origin. Throws [ArchiveFilesMissing] when a
  /// file the content names can't be had now, rather than leaving it out of
  /// an archive that would look whole.
  ///
  /// Tells [onProgress] how far it got, studyset by studyset and file by
  /// file; once [abort] is asked, stops between them with [WorkAborted].
  Future<List<ExportFile>> export(
    String studysetId, {
    required bool withProgress,
    bool moved = false,
    ExportProgress? onProgress,
    AbortSignal? abort,
  }) async {
    final all = await _studysets.all();
    final root = all.where((each) => each.id == studysetId).firstOrNull;
    if (root == null) {
      throw ArgumentError.value(studysetId, 'studysetId', 'is no studyset');
    }
    // Each studyset's directory, the top one's empty; once each, so two
    // studysets inside each other (moved so on two devices offline) end
    // the walk.
    final directories = <String, String>{root.id: ''};
    final studysets = <Studyset>[root];
    for (var i = 0; i < studysets.length; i++) {
      for (final child in childrenOf(studysets[i].id, all)) {
        if (!directories.containsKey(child.id)) {
          directories[child.id] = '${directories[studysets[i].id]}${child.id}/';
          studysets.add(child);
        }
      }
    }

    final tagging = await _tags.read();
    final tags = <String, Tag>{};
    List<String> namesOf(List<Tag> its) {
      for (final tag in its) {
        tags[tag.id] = tag;
      }
      return [for (final tag in its) tag.name]..sort();
    }

    Map<String, Object?> payloadOf(ByteData payload, String kind) => {
      for (final MapEntry(:key, :value) in _decoded(payload).entries)
        if ((moved || key != 'published') &&
            (withProgress || !(_personal[kind]?.contains(key) ?? false)))
          key: value,
    };

    final items = <String, Map<String, Object?>>{};
    final steps = <String, Map<String, Object?>>{};
    final pdfs = <String, Map<String, Object?>>{};
    final cardIds = <String>{};
    for (final (read, studyset) in studysets.indexed) {
      onProgress?.call(ExportStage.reading, read, studysets.length);
      abort?.check();
      final directory = directories[studyset.id]!;
      items['${directory}studyset.json'] = {
        'id': studyset.id,
        if (studyset.id != root.id) 'position': studyset.position,
        'payload': payloadOf(
          encodeStudysetPayload(studyset.content),
          'studyset',
        ),
        if (studyset.isArchived) 'archived': true,
        if (studyset.isStarred) 'starred': true,
      };
      final cards = await _cards.cardsOf(studyset.id);
      // Moved, each card says where it came from, as its first revision.
      final origins = moved
          ? await _cards.originsOf({for (final card in cards) card.id})
          : const <String, String>{};
      for (final card in cards) {
        cardIds.add(card.id);
        items['${directory}cards/${card.id}.json'] = {
          'id': card.id,
          'position': card.position,
          'tags': namesOf(tagging.of(card.id)),
          'payload': payloadOf(
            encodeCardPayload(card.content, origin: origins[card.id]),
            'card',
          ),
        };
      }
      for (final note in await _notes.notesOf(studyset.id)) {
        items['${directory}notes/${note.id}.json'] = {
          'id': note.id,
          'position': note.position,
          'tags': namesOf(tagging.ofNote(note.id)),
          'payload': payloadOf(encodeNotePayload(note.content), 'note'),
        };
      }
      for (final path in await _paths.pathsOf(studyset.id)) {
        final pathDirectory = '${directory}paths/${path.id}/';
        items['${pathDirectory}path.json'] = {
          'id': path.id,
          'position': path.position,
          'tags': namesOf(tagging.ofPath(path.id)),
          'payload': payloadOf(encodeLearningPathPayload(path.content), 'path'),
        };
        for (final step in await _paths.stepsOf(path.id)) {
          items['${pathDirectory}steps/${step.id}.json'] = steps[step.id] = {
            'id': step.id,
            'position': step.position,
            'kind': step.kind.value,
            'payload': payloadOf(encodeStepPayload(step.content), 'step'),
          };
        }
      }
      for (final pdf in await _pdfs.sourcesOf(studyset.id)) {
        items['${directory}pdfs/${pdf.id}.json'] = pdfs[pdf.id] = {
          'id': pdf.id,
          'position': pdf.position,
          'payload': payloadOf(encodePdfSourcePayload(pdf.content), 'pdf'),
        };
      }
    }
    onProgress?.call(ExportStage.reading, studysets.length, studysets.length);

    final files = <ExportFile>[];
    if (withProgress) {
      for (final answer in await _progress.answersOf(steps.keys.toSet())) {
        ((steps[answer.stepId]!['answers'] ??= <Object?>[]) as List).add({
          'answeredAt': answer.answeredAt.toUtc().toIso8601String(),
          'outcome': answer.outcome,
          'answer': ?answer.answer,
        });
      }
      for (final reading in await _pdfs.readingsOf(pdfs.keys.toSet())) {
        ((pdfs[reading.pdfId]!['readings'] ??= <Object?>[]) as List).add({
          'readAt': reading.readAt.toUtc().toIso8601String(),
          'kind': reading.kind,
          'page': reading.page,
        });
      }
      final reviews = await _reviews.reviewsOf(cardIds);
      if (reviews.isNotEmpty) {
        files.add(
          _file('reviews.json', [
            for (final review in reviews)
              {
                'card': review.cardId,
                'rating': review.rating.value,
                'reviewedAt': review.reviewedAt.toUtc().toIso8601String(),
                'durationMs': review.duration.inMilliseconds,
                'mode': review.mode.value,
              },
          ]),
        );
      }
    }

    // The files the content names, and the PDFs'.
    final assetIds = {
      for (final item in items.values) ...assetIdsIn(item['payload']),
      for (final pdf in pdfs.values)
        if ((pdf['payload']! as Map)['asset'] case final String id) id,
    };
    final index = <String, Object?>{};
    final contents = <String, Uint8List>{};
    var missing = 0;
    for (final (gathered, id) in assetIds.indexed) {
      onProgress?.call(ExportStage.gathering, gathered, assetIds.length);
      abort?.check();
      final file = await _fileOf(id);
      if (file == null) {
        missing++;
        continue;
      }
      final hash = sha256.convert(file.bytes).toString();
      contents[hash] = file.bytes;
      index[id] = {
        'sha256': hash,
        'mimeType': file.mimeType,
        'size': file.bytes.length,
        'payload': _decoded(encodeAssetPayload(fileName: file.fileName)),
      };
    }
    if (missing > 0) {
      throw ArchiveFilesMissing(missing);
    }
    onProgress?.call(ExportStage.gathering, assetIds.length, assetIds.length);

    return [
      _file('archive.json', {
        'format': ImportArchive.format,
        if (tags.isNotEmpty)
          'tags': [
            for (final tag
                in tags.values.toList()
                  ..sort((a, b) => a.name.compareTo(b.name)))
              {
                'name': tag.name,
                'color': tag.colorName,
                if (tag.fromJellyfin) 'origin': 'jellyfin',
              },
          ],
      }),
      for (final MapEntry(key: path, value: item) in items.entries)
        _file(path, item),
      ...files,
      if (index.isNotEmpty) _file('files.json', index),
      for (final MapEntry(key: hash, value: bytes) in contents.entries)
        (path: 'files/$hash', bytes: bytes),
    ];
  }

  static Map<String, Object?> _decoded(ByteData payload) =>
      jsonDecode(utf8.decode(Uint8List.sublistView(payload)))
          as Map<String, Object?>;

  static const _encoder = JsonEncoder.withIndent('  ');

  /// [json] as the file at [path]: keys sorted at every level, indented,
  /// ending in a new line, as the instance writes a release's.
  static ExportFile _file(String path, Object? json) => (
    path: path,
    bytes: utf8.encode('${_encoder.convert(_sorted(json))}\n'),
  );

  static Object? _sorted(Object? json) => switch (json) {
    final Map<String, Object?> map => {
      for (final key in map.keys.toList()..sort()) key: _sorted(map[key]),
    },
    final List<Object?> list => [for (final value in list) _sorted(value)],
    _ => json,
  };
}
