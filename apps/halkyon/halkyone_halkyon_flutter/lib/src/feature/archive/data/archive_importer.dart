import 'dart:convert';
import 'dart:developer';
import 'dart:typed_data';

import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/core/sync/archive_ids.dart';
import 'package:halkyone_halkyon_core/core/work/work_progress.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/explore/data/release_copier.dart';
import 'package:halkyone_halkyon_core/feature/explore/model/published_release.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/model/import_archive.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/dictionary_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/path_progress_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/review.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/data/studyset_deletions.dart';

/// The title of the studyset at the top of [archive]; empty when it has
/// none that this app can read.
String archiveTitle(ImportArchive archive) =>
    switch (archive.items['studyset.json']?['payload']) {
      final Map<String, Object?> payload => decodeStudysetPayload(
        ByteData.sublistView(utf8.encode(jsonEncode(payload))),
      ).title,
      _ => '',
    };

/// What an import brought: the top studyset made, how many cards and
/// reviews, how many cards were left out, naming dictionary entries the
/// instance doesn't hold (`missingEntries`), and how many were there already (an archive imported again, decided 5 Dec 2026).
typedef ArchiveImported = ({
  String studysetId,
  int cards,
  int reviews,
  int missingEntries,
  int cardsThere,
});

/// The steps of an archive's import (decided 9 Nov 2026): its files, its
/// content, then the progress.
enum ArchiveImportStage() {
  files,
  content,
  progress,
}

/// Brings an archive ([ImportArchive]) into the person's library as their
/// own: its tags in their colours (a tag the person has keeps theirs); the
/// studysets, cards, notes, learning paths and PDFs through the copier, as
/// Explore's copy is written but linked to no publication; the cards naming
/// a dictionary entry made from the instance's dictionary as adding from it
/// makes them; then the progress, so every schedule and path goes on from
/// it (each is replayed from its log): the reviews, the answers to steps,
/// the pages read; and which studysets are archived and starred.
///
/// Aborted, or failing (11 Nov 2026), it deletes what it wrote (decided 9
/// Nov 2026): the top studyset
/// for good with everything inside it, as Delete now does, and the files'
/// rows it made. Tags it made stay, as a tag is a name the person may well
/// have used anyway.
///
/// Each item gets an id made of the archive's for it ([archiveItemId],
/// decided 5 Dec 2026), the same whenever the archive is imported, so
/// importing it again adds only what isn't there yet (an import cut off, or
/// the archive of a library that has grown since) and leaves what is as it
/// is; its reviews, answers and readings are recognised by what they record.
/// The top studyset is the archive's first ([archiveTopId]) while that is
/// anywhere but Recently deleted; once it is there, the archive is imported
/// afresh beside it. An import that found its top studyset there keeps what
/// it wrote where it is aborted or fails: importing again goes on.
class ArchiveImporter(
  final ReleaseCopier _copier,
  final DictionaryRepository _dictionaries,
  final ReviewRepository _reviews,
  final PathProgressRepository _progress,
  final StudysetRepository _studysets,
  final PdfSourceRepository _pdfs,
  final StudysetDeletions _deletions,
  final AssetRepository _assets,
) {
  /// What the archive's cards say they came from, as an Anki deck's say
  /// "anki": the dashboard doesn't count them as written here.
  static const cardOrigin = 'archive';

  static final _stages = WorkStages(
    ArchiveImportStage.values,
    weights: const {ArchiveImportStage.content: 2},
  );

  /// Imports [archive]; tells [onProgress] how far it has come. Throws
  /// `ReleaseUnreadable` before writing anything when this app can't read
  /// all of it. Once [abort] is asked, stops between items, deletes what it
  /// wrote and throws [WorkAborted].
  ///
  /// The top studyset gets the id [topId] where given; [moved], for a
  /// studyset moved by export and import as sharing moves one (Halkyon's
  /// ADR 0044, D28), keeps each card's own origin.
  Future<ArchiveImported> import(
    ImportArchive archive, {
    void Function(WorkProgress<ArchiveImportStage> progress)? onProgress,
    AbortSignal? abort,
    String? topId,
    bool moved = false,
  }) async {
    final (:items, :missing) = await _withEntries(archive.items);
    final trail = CopyTrail();
    final top = switch (archive.items['studyset.json']?['id']) {
      final String id when id.isNotEmpty => topId ?? await _topIdOf(id),
      _ => topId,
    };
    try {
      return await _import(
        archive,
        items: items,
        missing: missing,
        trail: trail,
        onProgress: onProgress,
        abort: abort,
        topId: top,
        idOf: top == null ? null : (id) => archiveItemId(top, id),
        moved: moved,
      );
    } on Object {
      // Aborted or failing, nothing of it stays half written; what can't be
      // taken back is logged, and the first failure is what the import
      // throws.
      try {
        await _discard(trail);
      } on Object catch (error, st) {
        log(
          "Taking back an import's writes failed",
          name: 'ArchiveImporter',
          error: error,
          stackTrace: st,
        );
      }
      rethrow;
    }
  }

  /// The id the top studyset of the archive whose top was [archiveTop] gets
  /// (see [ArchiveImporter]): the first generation's there and not deleted,
  /// else the first not there at all.
  Future<String> _topIdOf(String archiveTop) async {
    final there = {
      for (final studyset in await _studysets.withDeleted())
        studyset.id: studyset.isDeleted,
    };
    String? free;
    for (var generation = 0; generation < 64; generation++) {
      final id = archiveTopId(archiveTop, generation);
      switch (there[id]) {
        case false:
          return id;
        case null:
          free ??= id;
        case true:
      }
    }
    return free ?? archiveTopId(archiveTop, 64);
  }

  /// Deletes what [trail] says an import wrote.
  Future<void> _discard(CopyTrail trail) async {
    if (trail.top case final top?) {
      await _deletions.deleteForGood(top);
    }
    for (final id in trail.newFiles) {
      await _assets.delete(id);
    }
  }

  Future<ArchiveImported> _import(
    ImportArchive archive, {
    required Map<String, Map<String, Object?>> items,
    required int missing,
    required CopyTrail trail,
    required void Function(WorkProgress<ArchiveImportStage> progress)?
    onProgress,
    required AbortSignal? abort,
    required String? topId,
    required String Function(String id)? idOf,
    required bool moved,
  }) async {
    final (:top, :ids) = await _copier.write(
      PublishedRelease(publicId: '', version: 0, items: items),
      // one file at a time, read as it is written
      fileOf: archive.files.read,
      cardOrigin: cardOrigin,
      tags: {
        for (final tag in archive.tags)
          canonicalTagName(tag.name): (
            colorName: tag.colorName,
            fromJellyfin: tag.fromJellyfin,
          ),
      },
      onStage: (progress) => onProgress?.call(
        _stages.at(
          switch (progress.stage) {
            CopyStage.files => ArchiveImportStage.files,
            CopyStage.content => ArchiveImportStage.content,
          },
          done: progress.done,
          total: progress.total,
          unit: progress.unit,
          within: progress.within,
        ),
      ),
      abort: abort,
      trail: trail,
      topId: topId,
      idOf: idOf,
      moved: moved,
    );
    // The progress in four parts, each counted in its own items before
    // and after it is written, and checked for abort after it.
    var parts = 0;
    void at(WorkUnit unit, int done, int total) => onProgress?.call(
      _stages.at(
        ArchiveImportStage.progress,
        done: done,
        total: total,
        unit: unit,
        within: parts / 4,
      ),
    );
    void part(WorkUnit unit, int count) {
      parts++;
      at(unit, count, count);
      // Once all of it is written, it is done.
      if (parts < 4) {
        abort?.check();
      }
    }

    // Those recorded already, as an import before wrote them, passed over;
    // none where nothing was there.
    final again = trail.there.isNotEmpty;
    final reviewed = {
      if (again)
        for (final review in await _reviews.reviewsOf({...ids.values}))
          (
            review.cardId,
            review.reviewedAt.millisecondsSinceEpoch,
            review.rating.value,
            review.mode.value,
          ),
    };
    final reviews = [
      for (final review in archive.reviews)
        if (ids[review.card] case final cardId?
            when !reviewed.contains((
              cardId,
              review.reviewedAt.millisecondsSinceEpoch,
              review.rating,
              review.mode,
            )))
          (
            cardId: cardId,
            rating: Rating.values.firstWhere(
              (rating) => rating.value == review.rating,
            ),
            reviewedAt: review.reviewedAt,
            duration: Duration(milliseconds: review.durationMs),
            mode: StudyMode.values.firstWhere(
              (mode) => mode.value == review.mode,
              orElse: () => StudyMode.review,
            ),
          ),
    ];
    at(WorkUnit.reviews, 0, reviews.length);
    await _reviews.recordAll(reviews);
    part(WorkUnit.reviews, reviews.length);
    final answered = {
      if (again)
        for (final answer in await _progress.answersOf({...ids.values}))
          (answer.stepId, answer.answeredAt.millisecondsSinceEpoch),
    };
    final answers = [
      for (final answer in archive.answers)
        if (ids[answer.step] case final stepId?
            when !answered.contains((
              stepId,
              answer.answeredAt.millisecondsSinceEpoch,
            )))
          (
            stepId: stepId,
            answeredAt: answer.answeredAt,
            outcome: answer.outcome,
            answer: answer.answer,
          ),
    ];
    at(WorkUnit.answers, 0, answers.length);
    await _progress.recordAll(answers);
    part(WorkUnit.answers, answers.length);
    final read = {
      if (again)
        for (final reading in await _pdfs.readingsOf({...ids.values}))
          (
            reading.pdfId,
            reading.readAt.millisecondsSinceEpoch,
            reading.kind,
            reading.page,
          ),
    };
    final readings = [
      for (final reading in archive.readings)
        if (ids[reading.pdf] case final pdfId?
            when !read.contains((
              pdfId,
              reading.readAt.millisecondsSinceEpoch,
              reading.kind,
              reading.page,
            )))
          (
            pdfId: pdfId,
            readAt: reading.readAt,
            kind: reading.kind,
            page: reading.page,
          ),
    ];
    at(WorkUnit.readings, 0, readings.length);
    await _pdfs.recordReadings(readings);
    part(WorkUnit.readings, readings.length);
    final cardsThere = trail.there[WorkUnit.flashcards] ?? 0;
    // What the person did since with studysets there is theirs.
    final archived = [
      if (trail.top != null)
        for (final id in archive.archived) ?ids[id],
    ];
    final starred = [
      if (trail.top != null)
        for (final id in archive.starred) ?ids[id],
    ];
    final marked = {...archived, ...starred}.length;
    at(WorkUnit.studysets, 0, marked);
    for (final studysetId in archived) {
      await _studysets.archive(studysetId);
    }
    for (final studysetId in starred) {
      await _studysets.star(studysetId);
    }
    part(WorkUnit.studysets, marked);
    return (
      studysetId: top,
      cards: archive.cards - missing - cardsThere,
      reviews: reviews.length,
      missingEntries: missing,
      cardsThere: cardsThere,
    );
  }

  static Dictionary? _dictionaryOf(
    List<Dictionary> dictionaries,
    String source,
    String language,
  ) => dictionaries
      .where((d) => d.source == source && d.glossLanguage == language)
      .firstOrNull;

  /// The cards of [items] naming a dictionary entry in place of their
  /// payload: by the dictionary's source and meaning language, each card's
  /// path to the entry's id.
  static Map<({String source, String language}), Map<String, String>>
  _entriesNamed(Map<String, Map<String, Object?>> items) {
    final named = <({String source, String language}), Map<String, String>>{};
    for (final MapEntry(key: path, value: item) in items.entries) {
      if (item
          case {
            'entry': {
              'source': final String source,
              'language': final String language,
              'id': final String id,
            },
          }
          when !item.containsKey('payload')) {
        (named[(source: source, language: language)] ??= {})[path] = id;
      }
    }
    return named;
  }

  /// [items] with every card that names a dictionary entry made from it, as
  /// adding from the dictionary makes it, with the tags that brings beside
  /// its own; those naming an entry the instance doesn't hold left out and
  /// counted (`missing`).
  Future<({Map<String, Map<String, Object?>> items, int missing})> _withEntries(
    Map<String, Map<String, Object?>> items,
  ) async {
    final named = _entriesNamed(items);
    if (named.isEmpty) {
      return (items: items, missing: 0);
    }
    final completed = {...items};
    var missing = 0;
    final dictionaries = await _dictionaries.dictionaries();
    for (final MapEntry(key: (:source, :language), value: paths)
        in named.entries) {
      final dictionary = _dictionaryOf(dictionaries, source, language);
      final entries = dictionary == null
          ? const <DictionaryItem>[]
          : await _dictionaries.entries(
              dictionary,
              {...paths.values}.toList(),
            );
      final byId = {for (final entry in entries) entry.ref.id: entry};
      for (final MapEntry(key: path, value: id) in paths.entries) {
        final entry = byId[id];
        if (entry == null) {
          completed.remove(path);
          missing++;
          continue;
        }
        final item = items[path]!;
        completed[path] = {
          ...item,
          'payload': jsonDecode(
            utf8.decode(Uint8List.sublistView(encodeCardPayload(entry.card))),
          ),
          'tags': [
            ...{
              ...?(item['tags'] as List<Object?>?)?.whereType<String>(),
              ...entry.tagNames,
            },
          ],
        };
      }
    }
    return (items: completed, missing: missing);
  }
}
