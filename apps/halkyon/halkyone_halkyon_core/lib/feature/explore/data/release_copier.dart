import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/core/work/work_progress.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/explore/model/published_release.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_step_payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_payload.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_payload.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';

/// How a tag looks: its colour (a `PaletteColor`'s name), and whether it was
/// made for Jellyfin.
typedef TagLook = ({String colorName, bool fromJellyfin});

/// A release this app can't make a copy of: one of its items is in a
/// schema newer than this app knows, or not what a release holds.
final class ReleaseUnreadable() implements Exception {
  @override
  String toString() => 'ReleaseUnreadable';
}

/// The stages of writing a release into the library: its files, then its
/// studysets, cards, notes, paths and PDFs.
enum CopyStage() {
  files,
  content,
}

/// How far a copy has come: in its stage, how many items are done of all
/// of the kind its unit names (the files, then the studysets, PDFs,
/// flashcards, notes, learning paths and steps in turn), and the stage's
/// share done (`within`) of all it writes, from 0 to 1.
typedef CopyProgress = ({
  CopyStage stage,
  WorkUnit unit,
  int done,
  int total,
  double within,
});

/// What a copy wrote so far, for taking it back where it is aborted
/// (decided 9 Nov 2026): its top studyset, once made, with everything else
/// inside it, and the files' rows it made (not those the person had).
final class CopyTrail() {
  /// The top studyset, once made; null for one that was there already
  /// (`ReleaseCopier.write`'s `idOf`), which is kept.
  String? top;

  /// The asset rows made for the release's files.
  final newFiles = <String>[];

  /// What was there already of the release, by the unit it is counted in,
  /// and so not written again (an archive imported again, decided 5 Dec
  /// 2026).
  final there = <WorkUnit, int>{};
}

/// Makes a copy of a published studyset's release in the person's library
/// (ADR 0005, rule 4): their own studysets, cards, notes, learning paths and
/// PDFs, with the files the content names among their own files and the
/// tags by name among their own tags, each item knowing where it came from
/// (`published`, see published_ref.dart) so that a later release can be
/// taken into it. Progress, reviews and anything else of the author's never
/// travel: a release holds none.
///
/// The copy is written through the person's repositories, as anything they
/// make, and syncs with the rest; nothing of it is written on the instance
/// in their name.
class ReleaseCopier(
  final StudysetRepository _studysets,
  final CardRepository _cards,
  final NoteRepository _notes,
  final LearningPathRepository _paths,
  final PdfSourceRepository _pdfs,
  final TagRepository _tags,
  final AssetRepository _assets,
) {
  /// Copies [release] of the published studyset at [location] into the
  /// library, the files its content names read through [fileOf]; returns
  /// the copy's top studyset. Tells [onProgress] how much is done, from 0
  /// to 1.
  ///
  /// Throws [ReleaseUnreadable] before writing anything when this app can't
  /// read all of it.
  Future<String> copy(
    PublishedRelease release, {
    required String location,
    required Future<Uint8List> Function(String sha256) fileOf,
    void Function(double done)? onProgress,
  }) async => (await _copy(
    release,
    fileOf: fileOf,
    onProgress: onProgress,
    origin: (id) => PublishedRef(
      publication: release.publicId,
      item: id,
      version: release.version,
    ),
    location: location,
  )).top;

  /// Writes [release]'s items into the library as the person's own, linked
  /// to no publication: an archive's, as a backup or a move brings them
  /// (`feature/archive/`). Returns the top studyset and, by each item's id
  /// in the release, the id it has now (an archive's progress names its
  /// items by theirs). Otherwise as [copy].
  /// Its cards say they came from [cardOrigin] ("archive"), as imported
  /// ones do; a tag it makes looks as [tags] says (by its
  /// `canonicalTagName`), an archive keeping its colour and whether it was
  /// made for Jellyfin.
  ///
  /// Tells [onStage] each kind's count as it goes, and stops between
  /// items with [WorkAborted] once [abort] is asked, [trail] holding what
  /// it wrote by then. The top studyset gets the id [topId] where given;
  /// [moved], for a studyset moved by export and import (Halkyon's ADR
  /// 0044, D28), keeps each card's own origin, none for a card written
  /// by the person, in place of [cardOrigin].
  ///
  /// With [idOf], each item gets the id it gives for the item's in the
  /// release, and what is there already of it is left as it is (decided 5
  /// Dec 2026: an archive imported again adds only what it lacks, as after
  /// an import that was cut off): the top studyset, [topId], where it is
  /// there, is kept, aborted too, [trail] then naming nothing of it to take
  /// back; each studyset, PDF, card, note, path and step there is passed
  /// over, its id still the release's item's in what this returns; one
  /// deleted for good before is written again.
  Future<({String top, Map<String, String> ids})> write(
    PublishedRelease release, {
    required Future<Uint8List> Function(String sha256) fileOf,
    required String cardOrigin,
    Map<String, TagLook> tags = const {},
    void Function(CopyProgress progress)? onStage,
    AbortSignal? abort,
    CopyTrail? trail,
    String? topId,
    bool moved = false,
    String Function(String id)? idOf,
  }) => _copy(
    release,
    fileOf: fileOf,
    onProgress: null,
    onStage: onStage,
    abort: abort,
    trail: trail,
    origin: null,
    cardOrigin: cardOrigin,
    tags: tags,
    topId: topId,
    moved: moved,
    idOf: idOf,
  );

  Future<({String top, Map<String, String> ids})> _copy(
    PublishedRelease release, {
    required Future<Uint8List> Function(String sha256) fileOf,
    required void Function(double done)? onProgress,
    required PublishedRef Function(String id)? origin,
    void Function(CopyProgress progress)? onStage,
    AbortSignal? abort,
    CopyTrail? trail,
    String? location,
    String? cardOrigin,
    Map<String, TagLook> tags = const {},
    String? topId,
    bool moved = false,
    String Function(String id)? idOf,
  }) async {
    // Read all of it first: a copy is whole or not made.
    final unnamed = _read(release, const {});
    final files = switch (release.items['files.json']) {
      final Map<String, Object?> index => index,
      null => const <String, Object?>{},
    };
    // Every file, and every item but the files' index.
    final total =
        files.length +
        release.items.length -
        (release.items.containsKey('files.json') ? 1 : 0);
    final contentTotal = total - files.length;
    // Each kind's count, by the unit it is counted in.
    final totals = <WorkUnit, int>{
      WorkUnit.studysets: unnamed.studysets.length,
      WorkUnit.pdfs: _count(unnamed.pdfs),
      WorkUnit.flashcards: _count(unnamed.cards),
      WorkUnit.notes: _count(unnamed.notes),
      WorkUnit.paths: _count(unnamed.paths),
      WorkUnit.steps: _count(unnamed.steps),
    };
    final done = <WorkUnit, int>{};
    var filesDone = 0;
    var contentDone = 0;
    void report(CopyStage stage, WorkUnit unit) {
      onProgress?.call((filesDone + contentDone) / total);
      onStage?.call((
        stage: stage,
        unit: unit,
        done: stage == CopyStage.files ? filesDone : done[unit] ?? 0,
        total: stage == CopyStage.files ? files.length : totals[unit] ?? 0,
        within: stage == CopyStage.files
            ? (files.isEmpty ? 1 : filesDone / files.length)
            : (contentTotal == 0 ? 1 : contentDone / contentTotal),
      ));
    }

    // Each counts what was written, then stops before the next where
    // abort was asked.
    void step(WorkUnit unit, [int items = 1]) {
      contentDone += items;
      done[unit] = (done[unit] ?? 0) + items;
      report(CopyStage.content, unit);
      abort?.check();
    }

    void fileStep() {
      filesDone++;
      report(CopyStage.files, WorkUnit.files);
      abort?.check();
    }

    abort?.check();

    // Each item's id in the release, and the id it has now.
    final ids = <String, String>{};
    // The top studyset first: its files are kept in its space (ADR 0071,
    // A38).
    final studysetIds = <String, String>{};
    final rootItem = unnamed.studysets['']!;
    StudysetContent rootContent(StudysetContent content) => origin == null
        ? content
        : _withOrigin(content, origin(rootItem.id), location: location);
    // Those there already, where the release's items keep their ids.
    final studysetsThere = idOf == null
        ? const <String>{}
        : await _studysets.allIds();
    void there(WorkUnit unit, [int items = 1]) {
      trail?.there.update(unit, (n) => n + items, ifAbsent: () => items);
    }

    final topThere = topId != null && studysetsThere.contains(topId);
    final String root;
    if (topThere) {
      root = studysetIds[''] = ids[rootItem.id] = topId;
      there(WorkUnit.studysets);
    } else {
      root = studysetIds[''] = ids[rootItem.id] = await _studysets.create(
        rootContent(rootItem.content),
        id: topId,
      );
      trail?.top = root;
    }
    // A top there is kept, aborted too: nothing new of it is taken back.
    final newFiles = topThere ? null : trail?.newFiles;
    // The studysets made now, whose content is the release's whole.
    final made = {if (!topThere) ''};
    contentDone++;
    done[WorkUnit.studysets] = 1;
    report(CopyStage.files, WorkUnit.files);
    abort?.check();

    // The files, as the person's own in it: the content then names them.
    final assetIds = <String, String>{};
    for (final MapEntry(key: id, value: file) in files.entries) {
      if (file case {
        'sha256': final String sha256,
        'mimeType': final String mimeType,
      }) {
        final had = trail == null && idOf == null
            ? null
            : await _assets.idOf(sha256, studysetId: root);
        if (had != null && idOf != null) {
          // there already: not read again
          assetIds[id] = had;
          there(WorkUnit.files);
        } else {
          final assetId = assetIds[id] = await _assets.add(
            await fileOf(sha256),
            fileName: switch (file['payload']) {
              {'fileName': final String name} when name.isNotEmpty => name,
              _ => sha256,
            },
            mimeType: mimeType,
            studysetId: root,
          );
          if (had == null && newFiles != null && !newFiles.contains(assetId)) {
            newFiles.add(assetId);
          }
        }
      }
      fileStep();
    }
    report(CopyStage.content, WorkUnit.studysets);
    final read = _read(release, assetIds);
    // The top studyset names its own files now too.
    final withFiles = rootContent(read.studysets['']!.content);
    if (!topThere && withFiles != rootContent(rootItem.content)) {
      await _studysets.updateContent(root, withFiles);
    }

    // The studysets inside it, each after the one it is in, in their order.
    for (final directory in read.directories) {
      if (directory.isEmpty) {
        continue;
      }
      final item = read.studysets[directory]!;
      final given = idOf?.call(item.id);
      if (given != null && studysetsThere.contains(given)) {
        studysetIds[directory] = ids[item.id] = given;
        there(WorkUnit.studysets);
      } else {
        studysetIds[directory] = ids[item.id] = await _studysets.create(
          origin == null
              ? item.content
              : _withOrigin(item.content, origin(item.id)),
          parentId: studysetIds[_parentOf(directory)],
          id: given,
        );
        made.add(directory);
      }
      step(WorkUnit.studysets);
    }

    // The PDFs before what is tied to their pages.
    final pdfIds = <String, String>{};
    for (final directory in read.directories) {
      final studysetId = studysetIds[directory]!;
      final pdfsThere = idOf == null || made.contains(directory)
          ? const <String>{}
          : await _pdfs.idsIn(studysetId);
      for (final pdf in _ordered(read.pdfs[directory])) {
        final given = idOf?.call(pdf.id);
        if (given != null && pdfsThere.contains(given)) {
          pdfIds[pdf.id] = ids[pdf.id] = given;
          there(WorkUnit.pdfs);
        } else {
          pdfIds[pdf.id] = ids[pdf.id] = await _pdfs.add(
            studysetId,
            origin == null
                ? pdf.content
                : _pdfWithOrigin(pdf.content, origin(pdf.id)),
            id: given,
          );
        }
        step(WorkUnit.pdfs);
      }
    }

    // Content naming a studyset of the release (a study button) names the
    // one made of it now, as it names the person's own files; content tied
    // to a PDF's page (a card, a note, a screenshot) the PDF made of it.
    final named = _read(
      release,
      assetIds,
      studysetIds: {
        for (final MapEntry(key: directory, value: item)
            in read.studysets.entries)
          item.id: studysetIds[directory]!,
      },
      pdfIds: pdfIds,
    );

    // An exam plan's topics are studysets of the release too: its plans
    // name the ones made of them now.
    for (final MapEntry(key: directory, value: item)
        in named.studysets.entries) {
      if (item.content.examPlans.isNotEmpty &&
          (idOf == null || made.contains(directory))) {
        final content = item.content;
        await _studysets.updateContent(
          studysetIds[directory]!,
          origin == null
              ? content
              : _withOrigin(
                  content,
                  origin(item.id),
                  location: directory.isEmpty ? location : null,
                ),
        );
      }
    }

    // A tag the person has keeps how it looks.
    final tagIds = <String, String>{};
    Future<Set<String>> tagsOf(List<String> names) async => {
      for (final name in names)
        tagIds[name] ??= switch (tags[canonicalTagName(name)]) {
          final look? => await _tags.create(
            name,
            colorName: look.colorName,
            fromJellyfin: look.fromJellyfin,
          ),
          null => await _tags.create(name),
        },
    };

    // The flashcards first, every studyset's, in batches, each counted once
    // written (decided 17 Nov 2026: the count stood still while a
    // studyset's thousands were written).
    final cardTags = <String, Set<String>>{};
    // Wherever they are now: a card may have been moved to another studyset
    // since, and its id can't be written twice.
    final cardsThere = idOf == null
        ? const <String>{}
        : {for (final card in await _cards.allCards()) card.id};
    for (final directory in named.directories) {
      final studysetId = studysetIds[directory]!;
      final all = _ordered(named.cards[directory]);
      // Those there already passed over, counted at once.
      final cards = <_Item<CardContent>>[];
      for (final card in all) {
        if (idOf?.call(card.id) case final given?
            when cardsThere.contains(given)) {
          ids[card.id] = given;
        } else {
          cards.add(card);
        }
      }
      if (all.length > cards.length) {
        there(WorkUnit.flashcards, all.length - cards.length);
        step(WorkUnit.flashcards, all.length - cards.length);
      }
      for (var at = 0; at < cards.length; at += cardBatch) {
        report(CopyStage.content, WorkUnit.flashcards);
        final batch = cards.sublist(
          at,
          (at + cardBatch).clamp(0, cards.length),
        );
        final given = idOf == null
            ? null
            : [for (final card in batch) idOf(card.id)];
        final cardIds = await _cards.createAll(
          studysetId,
          [
            for (final card in batch)
              if (origin == null)
                card.content
              else
                card.content.withField(
                  CardField.published,
                  origin(card.id),
                ),
          ],
          origin: cardOrigin,
          // Moved, each card keeps where it came from.
          origins: moved ? [for (final card in batch) card.origin] : null,
          ids: given,
        );
        for (final (i, card) in batch.indexed) {
          ids[card.id] = cardIds[i];
          if (card.tags.isNotEmpty) {
            cardTags[cardIds[i]] = {...card.tags};
          }
        }
        step(WorkUnit.flashcards, batch.length);
      }
    }

    // Then their tags, every name at once: each read of the tags takes in
    // every card's. A tag the person has keeps how it looks.
    if (cardTags.isNotEmpty) {
      final names = {for (final names in cardTags.values) ...names};
      tagIds.addAll(
        await _tags.addTagsNamed(
          cardTags,
          fromJellyfin: {
            for (final name in names)
              if (tags[canonicalTagName(name)]?.fromJellyfin ?? false) name,
          },
          colorNames: {
            for (final MapEntry(key: name, value: look) in tags.entries)
              name: look.colorName,
          },
        ),
      );
      abort?.check();
    }

    for (final directory in named.directories) {
      final studysetId = studysetIds[directory]!;
      final keep = idOf != null && !made.contains(directory);
      final notesThere = keep
          ? await _notes.idsIn(studysetId)
          : const <String>{};
      for (final note in _ordered(named.notes[directory])) {
        final given = idOf?.call(note.id);
        if (given != null && notesThere.contains(given)) {
          ids[note.id] = given;
          there(WorkUnit.notes);
        } else {
          final (:noteId, revisionId: _) = await _notes.create(
            studysetId,
            origin == null
                ? note.content
                : note.content.withField(NoteField.published, origin(note.id)),
            id: given,
          );
          ids[note.id] = noteId;
          if (note.tags.isNotEmpty) {
            await _tags.setTagsOfNote(noteId, await tagsOf(note.tags));
          }
        }
        step(WorkUnit.notes);
      }

      final pathsThere = keep
          ? await _paths.pathIdsIn(studysetId)
          : const <String>{};
      for (final path in _ordered(named.paths[directory])) {
        final steps = _ordered(named.steps[path.id]);
        final given = idOf?.call(path.id);
        final String pathId;
        var pathThere = false;
        if (given != null && pathsThere.contains(given)) {
          pathId = ids[path.id] = given;
          pathThere = true;
          there(WorkUnit.paths);
        } else {
          pathId = ids[path.id] = await _paths.createPath(
            studysetId,
            origin == null
                ? path.content
                : _pathWithOrigin(path.content, origin(path.id)),
            id: given,
          );
          if (path.tags.isNotEmpty) {
            await _tags.setTagsOfPath(pathId, await tagsOf(path.tags));
          }
        }
        step(WorkUnit.paths);
        final stepsThere = pathThere
            ? await _paths.stepIdsOf(pathId)
            : const <String>{};
        final missing = <_Item<StepContent>>[];
        for (final stepItem in steps) {
          if (idOf?.call(stepItem.id) case final known?
              when stepsThere.contains(known)) {
            ids[stepItem.id] = known;
            there(WorkUnit.steps);
          } else {
            missing.add(stepItem);
          }
        }
        final stepIds = await _paths.createSteps(
          pathId,
          [
            for (final stepItem in missing)
              (
                kind: stepItem.kind!,
                content: origin == null
                    ? stepItem.content
                    : stepItem.content.withField(
                        StepField.published,
                        origin(stepItem.id),
                      ),
              ),
          ],
          ids: idOf == null
              ? null
              : [for (final stepItem in missing) idOf(stepItem.id)],
        );
        for (final (i, stepItem) in missing.indexed) {
          ids[stepItem.id] = stepIds[i];
        }
        if (steps.isNotEmpty) {
          step(WorkUnit.steps, steps.length);
        }
      }
    }
    return (top: studysetIds['']!, ids: ids);
  }

  /// [release]'s items decoded, each file of the release named by the
  /// asset row [assetIds] gives its old one, each studyset of it a study
  /// button or an exam plan names by the one [studysetIds] gives, and each
  /// PDF a page is tied to by the one [pdfIds] gives; throws
  /// [ReleaseUnreadable] for an item this app can't read.
  _Read _read(
    PublishedRelease release,
    Map<String, String> assetIds, {
    Map<String, String> studysetIds = const {},
    Map<String, String> pdfIds = const {},
  }) {
    final read = _Read();
    try {
      for (final MapEntry(key: path, value: json) in release.items.entries) {
        if (path == 'files.json') {
          continue;
        }
        final segments = path.split('/');
        final kindAt = segments.indexWhere(_kinds.contains);
        final directory = segments
            .take(kindAt < 0 ? segments.length - 1 : kindAt)
            .join('/');
        final id = json['id']! as String;
        final position = switch (json['position']) {
          final String position => position,
          _ => 'a0',
        };
        final tags = [
          for (final tag in json['tags'] as List<Object?>? ?? const [])
            tag! as String,
        ];
        // The person's own files in place of the author's.
        final payload = ByteData.sublistView(
          utf8.encode(
            jsonEncode(
              withOwnIds(
                json['payload'],
                studysets: studysetIds,
                pdfs: pdfIds,
                assets: assetIds,
              ),
            ),
          ),
        );
        switch (kindAt < 0 ? 'studyset.json' : segments[kindAt]) {
          case 'studyset.json' when segments.last == 'studyset.json':
            read.studysets[directory] = _Item(
              id: id,
              position: position,
              content: decodeStudysetPayload(payload),
            );
          case 'cards':
            (read.cards[directory] ??= []).add(
              _Item(
                id: id,
                position: position,
                tags: tags,
                content: decodeCardPayload(payload),
                origin: cardOriginOf(payload),
              ),
            );
          case 'notes':
            (read.notes[directory] ??= []).add(
              _Item(
                id: id,
                position: position,
                tags: tags,
                content: decodeNotePayload(payload),
              ),
            );
          case 'paths' when segments.last == 'path.json':
            (read.paths[directory] ??= []).add(
              _Item(
                id: id,
                position: position,
                tags: tags,
                content: decodeLearningPathPayload(payload),
              ),
            );
          case 'paths':
            final kind = StepKind.of(json['kind']! as String);
            if (kind == null) {
              throw ReleaseUnreadable();
            }
            // `paths/<path id>/steps/<id>.json`
            (read.steps[segments[kindAt + 1]] ??= []).add(
              _Item(
                id: id,
                position: position,
                kind: kind,
                content: decodeStepPayload(payload, kind),
              ),
            );
          case 'pdfs':
            (read.pdfs[directory] ??= []).add(
              _Item(
                id: id,
                position: position,
                content: decodePdfSourcePayload(payload),
              ),
            );
          default:
            throw ReleaseUnreadable();
        }
      }
    } on ReleaseUnreadable {
      rethrow;
    } on Object {
      // A newer schema, or not a release's item.
      throw ReleaseUnreadable();
    }
    if (!read.studysets.containsKey('')) {
      throw ReleaseUnreadable();
    }
    return read;
  }

  static const _kinds = {'cards', 'notes', 'paths', 'pdfs'};

  /// How many flashcards are written, and counted, at once.
  static const cardBatch = 500;

  /// How many items [byDirectory] holds in all.
  static int _count(Map<String, List<Object?>> byDirectory) =>
      byDirectory.values.fold(0, (sum, items) => sum + items.length);

  /// The directory of the studyset [directory] is in.
  static String _parentOf(String directory) => switch (directory.lastIndexOf(
    '/',
  )) {
    -1 => '',
    final at => directory.substring(0, at),
  };

  /// [items] in their order: by position, ties by id.
  static List<_Item<T>> _ordered<T>(List<_Item<T>>? items) => [...?items]
    ..sort(
      (a, b) => switch (a.position.compareTo(b.position)) {
        0 => a.id.compareTo(b.id),
        final order => order,
      },
    );

  static StudysetContent _withOrigin(
    StudysetContent content,
    PublishedRef origin, {
    String? location,
  }) => StudysetContent(
    title: content.title,
    description: content.description,
    secondaryTitle: content.secondaryTitle,
    colorName: content.colorName,
    license: content.license,
    licenseHolder: content.licenseHolder,
    licenseYear: content.licenseYear,
    frontLanguage: content.frontLanguage,
    backLanguage: content.backLanguage,
    studyOptions: content.studyOptions,
    bibliography: content.bibliography,
    published: origin,
    publishedAt: location,
    examPlans: content.examPlans,
    exam: content.exam,
    subject: content.subject,
    codeLanguage: content.codeLanguage,
  );

  static LearningPathContent _pathWithOrigin(
    LearningPathContent content,
    PublishedRef origin,
  ) => LearningPathContent(
    title: content.title,
    secondaryTitle: content.secondaryTitle,
    description: content.description,
    published: origin,
  );

  static PdfSourceContent _pdfWithOrigin(
    PdfSourceContent content,
    PublishedRef origin,
  ) => PdfSourceContent(
    title: content.title,
    fileName: content.fileName,
    assetId: content.assetId,
    pageCount: content.pageCount,
    published: origin,
    kind: content.kind,
    address: content.address,
    key: content.key,
  );
}

/// A release's [json] (an item's payload, or a part of it) with the ids of
/// what it names swapped for the person's own: every studyset a study
/// button or an exam plan names by the one [studysets] gives, every PDF a
/// page is tied to (a card's or note's `source`, a screenshot's attribute:
/// both `pdf`) by the one [pdfs] gives, and every file a block shows or
/// plays (its `url`, `asset:<id>`) or a PDF is (its `asset`) by the one
/// [assets] gives. Only whole values are swapped, so an id in the text
/// stays as written.
Object? withOwnIds(
  Object? json, {
  required Map<String, String> studysets,
  required Map<String, String> pdfs,
  required Map<String, String> assets,
}) => switch (json) {
  _ when studysets.isEmpty && pdfs.isEmpty && assets.isEmpty => json,
  final List<Object?> list => [
    for (final item in list)
      withOwnIds(item, studysets: studysets, pdfs: pdfs, assets: assets),
  ],
  final Map<String, Object?> map => {
    for (final MapEntry(:key, :value) in map.entries)
      key: switch ((key, value)) {
        (studyButtonStudysetKey, final String id) => studysets[id] ?? id,
        // The topics an exam plan covers.
        ('topics', final List<Object?> ids) => [
          for (final id in ids)
            if (id is String) studysets[id] ?? id else id,
        ],
        (imagePdfKey, final String id) => pdfs[id] ?? id,
        ('url', final String url) => switch (assets[assetIdOf(url)]) {
          final own? => assetUrl(own),
          null => url,
        },
        ('asset', final String id) => assets[id] ?? id,
        _ => withOwnIds(
          value,
          studysets: studysets,
          pdfs: pdfs,
          assets: assets,
        ),
      },
  },
  _ => json,
};

/// A release's items decoded, by the directory of the studyset they are in
/// (`''` for the top one, `<id>/<id>` further in); steps by their path.
final class _Read() {
  final studysets = <String, _Item<StudysetContent>>{};
  final cards = <String, List<_Item<CardContent>>>{};
  final notes = <String, List<_Item<NoteContent>>>{};
  final paths = <String, List<_Item<LearningPathContent>>>{};
  final steps = <String, List<_Item<StepContent>>>{};
  final pdfs = <String, List<_Item<PdfSourceContent>>>{};

  /// The studysets' directories, each after the one it is in, siblings in
  /// their order.
  List<String> get directories {
    final ordered = <String>[];
    void visit(String directory) {
      ordered.add(directory);
      final children =
          [
            for (final MapEntry(key: child, value: item) in studysets.entries)
              if (child.isNotEmpty &&
                  ReleaseCopier._parentOf(child) == directory)
                (child, item),
          ]..sort(
            (a, b) => switch (a.$2.position.compareTo(b.$2.position)) {
              0 => a.$2.id.compareTo(b.$2.id),
              final order => order,
            },
          );
      for (final (child, _) in children) {
        visit(child);
      }
    }

    visit('');
    return ordered;
  }
}

/// An item of a release: its id there, its position, its tags by name, a
/// step's kind, its content, and where a card came from (an archive's).
final class _Item<T>({
  required final String id,
  required final String position,
  required final T content,
  final List<String> tags = const [],
  final StepKind? kind,
  final String? origin,
});
