import 'dart:developer';

import 'package:crypto/crypto.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/core/work/work_progress.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_flutter/src/core/asset/data/media_type.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_field.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_package.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/model/anki_collection.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/review.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/data/studyset_deletions.dart';

/// How a package's decks become studysets.
enum AnkiImportMode() {
  /// Every card into the studyset imported into.
  flatten,

  /// Each deck below the package's top one a studyset inside it.
  subStudysets,

  /// Every card into the studyset imported into, tagged with each deck it
  /// came from below the top one.
  tagBySubdeck,
}

/// The steps of an Anki import (decided 9 Nov 2026).
enum AnkiImportStage() {
  files,
  cards,
  tags,
  reviews,
}

/// What an import brought: the cards made, the notes left out (nothing on
/// one side), the reviews brought over, and the files added and left out
/// (a kind the app doesn't show, missing or too large).
typedef AnkiImportResult = ({
  int cards,
  int skippedNotes,
  int reviews,
  int files,
  int skippedFiles,
});

/// Where imported cards say they came from.
const ankiOrigin = 'anki';

/// Brings an Anki package's notes into the person's studysets: one card per
/// note (its first field the front, the others the back; a cloze note's
/// deletions hidden on the front), its tags, its files, and, if wanted, its
/// review history, which the app's FSRS replays like its own.
///
/// Aborted, it deletes what it wrote (decided 9 Nov 2026): the cards, with
/// their reviews, the studysets it made for decks, and the files' rows it
/// made (not those the person had); the tags it made stay, as names the
/// person may well use anyway.
class AnkiImporter(
  final StudysetRepository _studysets,
  final CardRepository _cards,
  final TagRepository _tags,
  final ReviewRepository _reviews,
  final AssetRepository _assets,
  final StudysetDeletions _deletions,
) {
  static final _stages = WorkStages(
    AnkiImportStage.values,
    weights: const {AnkiImportStage.cards: 3},
  );

  /// Makes a studyset of its own at the top of the library for [package],
  /// named after the deck all its notes are in or below, or [fallbackTitle]
  /// for a package without one; returns its id, to import into.
  Future<String> newStudysetFor(
    AnkiPackage package, {
    required String fallbackTitle,
  }) {
    final top = _commonTop([
      for (final note in package.collection.notes) note.deckPath,
    ]);
    return _studysets.create(
      StudysetContent.titled(top.isEmpty ? fallbackTitle : top.last),
    );
  }

  /// Takes away the studyset [studysetId] made for an import that failed,
  /// if nothing came into it, so a failure leaves no empty studyset behind.
  /// One that holds cards stays: what was imported is there to see.
  Future<void> discardIfEmpty(String studysetId) async {
    if ((await _cards.cardsOf(studysetId)).isEmpty) {
      await _studysets.delete(studysetId);
    }
  }

  /// Imports [package] into the studyset [studysetId] as [mode] says, its
  /// review history if [keepProgress], its files if [includeMedia];
  /// [onProgress] hears how far it got.
  ///
  /// Once [abort] is asked, it stops between items, deletes what it wrote
  /// (the studyset [studysetId] itself for good where it was [madeForIt],
  /// `newStudysetFor`) and throws [WorkAborted].
  Future<AnkiImportResult> import(
    AnkiPackage package, {
    required String studysetId,
    required AnkiImportMode mode,
    required bool keepProgress,
    required bool includeMedia,
    void Function(WorkProgress<AnkiImportStage> progress)? onProgress,
    AbortSignal? abort,
    bool madeForIt = false,
  }) async {
    final trail = _AnkiTrail();
    try {
      return await _import(
        package,
        studysetId: studysetId,
        mode: mode,
        keepProgress: keepProgress,
        includeMedia: includeMedia,
        onProgress: onProgress,
        abort: abort,
        trail: trail,
      );
    } on WorkAborted {
      if (madeForIt) {
        await _deletions.deleteForGood(studysetId);
      } else {
        // A studyset made for a deck holds only what the import wrote.
        for (final id in trail.studysets) {
          await _deletions.deleteForGood(id);
        }
        for (final id in trail.cards) {
          await _cards.deleteById(id);
        }
      }
      for (final id in trail.files) {
        await _assets.delete(id);
      }
      rethrow;
    }
  }

  Future<AnkiImportResult> _import(
    AnkiPackage package, {
    required String studysetId,
    required AnkiImportMode mode,
    required bool keepProgress,
    required bool includeMedia,
    required void Function(WorkProgress<AnkiImportStage> progress)? onProgress,
    required AbortSignal? abort,
    required _AnkiTrail trail,
  }) async {
    final notes = package.collection.notes;
    final media = includeMedia
        ? referencedMedia(package.collection)
        : <String>[];
    // Tells how far [stage] got, then stops where abort was asked.
    void at(AnkiImportStage stage, int done, int total) {
      onProgress?.call(_stages.at(stage, done: done, total: total));
      abort?.check();
    }

    // The files first: the cards refer to them.
    final assetOf = <String, String>{};
    var skippedFiles = 0;
    at(AnkiImportStage.files, 0, media.length);
    for (final (i, name) in media.indexed) {
      final id = await _addFile(package, name, studysetId, trail);
      if (id == null) {
        skippedFiles++;
      } else {
        assetOf[name] = id;
      }
      at(AnkiImportStage.files, i + 1, media.length);
    }

    final top = _commonTop([for (final note in notes) note.deckPath]);
    List<String> below(AnkiNote note) =>
        note.deckPath.length > top.length && _startsWith(note.deckPath, top)
        ? note.deckPath.sublist(top.length)
        : const [];

    // The studyset of each note.
    final studysetOf = <String, String>{'': studysetId};
    Future<String> studysetFor(List<String> path) async {
      if (mode != AnkiImportMode.subStudysets || path.isEmpty) {
        return studysetId;
      }
      final key = path.join('\x1f');
      if (studysetOf[key] case final id?) {
        return id;
      }
      final parent = await studysetFor(path.sublist(0, path.length - 1));
      final made = studysetOf[key] = await _studysets.create(
        StudysetContent.titled(path.last),
        parentId: parent,
      );
      // Those inside it go with it.
      if (parent == studysetId) {
        trail.studysets.add(made);
      }
      return made;
    }

    final notesByStudyset = <String, List<(AnkiNote, CardContent)>>{};
    var skippedNotes = 0;
    for (final note in notes) {
      final content = _contentOf(note, assetOf);
      if (content == null) {
        skippedNotes++;
        continue;
      }
      (notesByStudyset[await studysetFor(below(note))] ??= []).add((
        note,
        content,
      ));
    }

    final cardOf = <int, String>{};
    var written = skippedNotes;
    at(AnkiImportStage.cards, written, notes.length);
    for (final MapEntry(key: studyset, value: entries)
        in notesByStudyset.entries) {
      for (var start = 0; start < entries.length; start += _batch) {
        final batch = entries.sublist(
          start,
          (start + _batch).clamp(0, entries.length),
        );
        final ids = await _cards.createAll(studyset, [
          for (final (_, content) in batch) content,
        ], origin: ankiOrigin);
        for (final (i, (note, _)) in batch.indexed) {
          cardOf[note.id] = ids[i];
        }
        if (studyset == studysetId) {
          trail.cards.addAll(ids);
        }
        written += batch.length;
        at(AnkiImportStage.cards, written, notes.length);
      }
    }

    // Tags: the note's own, and in tag mode the decks it came from.
    final tagIdOf = <String, String>{};
    final tagsByCard = <String, Set<String>>{};
    for (final note in notes) {
      final cardId = cardOf[note.id];
      if (cardId == null) {
        continue;
      }
      final names = {
        ...note.tags,
        if (mode == AnkiImportMode.tagBySubdeck) ...below(note),
      }.map(tidyTagName).where((name) => name.isNotEmpty);
      for (final name in names) {
        final tagId = tagIdOf[canonicalTagName(name)] ??= await _tags.create(
          name,
        );
        (tagsByCard[cardId] ??= {}).add(tagId);
      }
    }
    await _tags.addTags(tagsByCard);
    at(AnkiImportStage.tags, 1, 1);

    final reviews = keepProgress
        ? [
            for (final note in notes)
              if (cardOf[note.id] case final cardId?)
                for (final card in note.cards)
                  if (_modeOf(note, card) case final mode?)
                    for (final review in card.reviews)
                      if (_ratingOf(review) case final rating?)
                        (
                          cardId: cardId,
                          rating: rating,
                          reviewedAt: review.at,
                          duration: review.took,
                          mode: mode,
                        ),
          ]
        : <NewReview>[];
    await _reviews.recordAll(reviews);
    // Once all of it is written, it is done.
    onProgress?.call(_stages.at(AnkiImportStage.reviews, done: 1, total: 1));

    return (
      cards: cardOf.length,
      skippedNotes: skippedNotes,
      reviews: reviews.length,
      files: assetOf.length,
      skippedFiles: skippedFiles,
    );
  }

  /// Adds the media file [name] as a file of the person's in the studyset
  /// [studysetId] (sealed where it is private, ADR 0019); null when it can't
  /// be: a kind the app doesn't show, missing, or too large.
  Future<String?> _addFile(
    AnkiPackage package,
    String name,
    String studysetId,
    _AnkiTrail trail,
  ) async {
    final mimeType = mediaTypeOf(name);
    final bytes = mimeType == null ? null : package.mediaBytes(name);
    if (mimeType == null ||
        bytes == null ||
        bytes.isEmpty ||
        bytes.length > AssetRepository.maxBytes) {
      return null;
    }
    try {
      final had = await _assets.idOf(
        sha256.convert(bytes).toString(),
        studysetId: studysetId,
      );
      final id = await _assets.add(
        bytes,
        fileName: name,
        mimeType: mimeType,
        studysetId: studysetId,
      );
      if (had == null && !trail.files.contains(id)) {
        trail.files.add(id);
      }
      return id;
    } on Exception catch (error) {
      // The device couldn't keep it: the cards go without it.
      log('Left out the file $name', name: 'Anki', error: error);
      return null;
    }
  }
}

/// What an import wrote so far, for taking it back where it is aborted:
/// the studysets made right inside the one imported into (those deeper
/// go with them), the cards written into that one itself, and the files'
/// rows made.
final class _AnkiTrail() {
  final studysets = <String>[];
  final cards = <String>[];
  final files = <String>[];
}

/// How many cards are written at once.
const _batch = 200;

/// The media files the notes of [collection] refer to and the package
/// ships, in order: the ones an import would add.
List<String> referencedMedia(AnkiCollection collection) => [
  ...{
    for (final note in collection.notes)
      for (final field in note.fields) ...ankiMediaNames(field),
  }.where(collection.mediaNames.contains),
]..sort();

/// A card for [note]; null when one of its sides would hold nothing.
CardContent? _contentOf(AnkiNote note, Map<String, String> assetOf) {
  // Fields its templates show with furigana hold Anki's 漢字[かんじ].
  final fields = [
    for (final (place, field) in note.fields.indexed)
      if (note.furiganaFields.contains(place))
        ankiBracketsToRuby(field)
      else
        field,
  ];
  if (fields.isEmpty) {
    return null;
  }
  final cloze = note.kind == AnkiNoteKind.cloze;
  final front = ankiContent(
    [fields.first],
    assetOf: assetOf.get,
    cloze: cloze ? ClozeSide.front : ClozeSide.none,
  );
  final RichContent back = ankiContent(
    cloze ? fields : fields.skip(1),
    assetOf: assetOf.get,
    cloze: cloze ? ClozeSide.back : ClozeSide.none,
  );
  if (front.isBlank || back.isBlank) {
    return null;
  }
  return CardContent(front: front, back: back);
}

/// What a card of [note]'s reviews go to: its first template's to the
/// card's own schedule, the second template of a note type with two or more
/// (Anki's "and reversed card") to the reverse one; others aren't brought
/// over, nor any but the first of a cloze note's.
StudyMode? _modeOf(AnkiNote note, AnkiCard card) => switch ((
  note.kind,
  card.ord,
)) {
  (_, 0) => StudyMode.review,
  (AnkiNoteKind.standard, 1) when note.templateCount >= 2 => StudyMode.reverse,
  _ => null,
};

/// The rating an Anki answer was: its ease, again to easy. Entries without
/// an answer (rescheduled, by hand or by the scheduler) have none.
Rating? _ratingOf(AnkiReview review) {
  if (review.kind == AnkiReviewKind.manual ||
      review.kind == AnkiReviewKind.rescheduled) {
    return null;
  }
  for (final rating in Rating.values) {
    if (rating.value == review.ease) {
      return rating;
    }
  }
  return null;
}

/// The longest path every non-empty one of [paths] starts with.
List<String> _commonTop(List<List<String>> paths) {
  final nonEmpty = paths.where((path) => path.isNotEmpty).toList();
  if (nonEmpty.isEmpty) {
    return const [];
  }
  var top = nonEmpty.first;
  for (final path in nonEmpty.skip(1)) {
    var length = 0;
    while (length < top.length &&
        length < path.length &&
        top[length] == path[length]) {
      length++;
    }
    top = top.sublist(0, length);
  }
  return top;
}

bool _startsWith(List<String> path, List<String> prefix) {
  for (var i = 0; i < prefix.length; i++) {
    if (path[i] != prefix[i]) {
      return false;
    }
  }
  return true;
}

extension on Map<String, String> {
  String? get(String key) => this[key];
}
