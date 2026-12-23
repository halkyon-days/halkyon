import 'dart:convert';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/core/content/revision_merge.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/explore/data/release_copier.dart';
import 'package:halkyone_halkyon_core/feature/explore/model/published_release.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_step_payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path_step.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_payload.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_payload.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/exam_plan.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/release_entries.dart';

/// What a later release would bring a copy, counted from the release it
/// last took: items it changed, items new in it, items its author withdrew
/// (of those the copy still holds).
final class const CopyUpdate({
  required final int version,
  final int changed = 0,
  final int added = 0,
  final int withdrawn = 0,
}) with Equatable {
  /// Whether it brings nothing.
  bool get isEmpty => changed == 0 && added == 0 && withdrawn == 0;

  @override
  List<Object?> get props => [version, changed, added, withdrawn];
}

/// Takes a later release of a published studyset into the person's copy of
/// it (ADR 0005, rule 4), from the release the copy last took, never by
/// itself:
///
/// - what only the release changed comes in, what the learner changed
///   stays: cards, notes and steps take the release's content as a revision
///   beside the one where they last took one, merging per side, so a side
///   both changed is a conflict the learner settles (as a dictionary's
///   corrections, ADR 0003); studysets, paths and PDFs, kept whole, take
///   each field the learner left as it was;
/// - what is new in it comes in where it belongs, unless the learner deleted
///   that part of the copy;
/// - what the author withdrew stays, marked (`withdrawn`), studied on;
/// - what the learner deleted stays deleted, and progress is never touched.
class CopyUpdater(
  final StudysetRepository _studysets,
  final CardRepository _cards,
  final NoteRepository _notes,
  final LearningPathRepository _paths,
  final PdfSourceRepository _pdfs,
  final TagRepository _tags,
  final AssetRepository _assets,
) {
  /// What taking [newer] into the copy whose top studyset is [rootId] would
  /// bring, from [base], the release the copy last took.
  Future<CopyUpdate> plan(
    String rootId,
    PublishedRelease base,
    PublishedRelease newer,
  ) async {
    final diff = _Diff(
      await _copyOf(rootId, newer.publicId),
      releaseEntries(base),
      releaseEntries(newer),
    );
    return CopyUpdate(
      version: newer.version,
      changed: diff.changed.length,
      added: diff.added.length,
      withdrawn: diff.withdrawn.length,
    );
  }

  /// Takes [newer] into the copy whose top studyset is [rootId], from
  /// [base], the release the copy last took; the files its content names
  /// read through [fileOf] unless the person has them already. Returns how
  /// many cards, notes and steps have a conflict to settle now.
  Future<int> take(
    String rootId,
    PublishedRelease base,
    PublishedRelease newer, {
    required Future<Uint8List> Function(String sha256) fileOf,
  }) async {
    final copy = await _copyOf(rootId, newer.publicId);
    final diff = _Diff(copy, releaseEntries(base), releaseEntries(newer));
    final version = newer.version;

    // The author's files as the person's own: those of the base to read the
    // base as the copy holds it, those of the newer release to write it.
    final own = <String, String>{};
    for (final release in [base, newer]) {
      final files = switch (release.items['files.json']) {
        final Map<String, Object?> index => index,
        null => const <String, Object?>{},
      };
      for (final MapEntry(key: id, value: file) in files.entries) {
        if (file case {
          'sha256': final String sha256,
          'mimeType': final String mimeType,
        }) {
          // The copy's files are sealed with its key where it is private
          // (ADR 0019): the same file elsewhere is another.
          final mine =
              await _assets.idOf(sha256, studysetId: rootId) ??
              (identical(release, newer)
                  ? await _assets.add(
                      await fileOf(sha256),
                      fileName: switch (file['payload']) {
                        {'fileName': final String name} when name.isNotEmpty =>
                          name,
                        _ => sha256,
                      },
                      mimeType: mimeType,
                      studysetId: rootId,
                    )
                  : null);
          if (mine != null) {
            own[id] = mine;
          }
        }
      }
    }
    // A payload of the release naming the copy's own studysets, PDFs and
    // files, as the copier wrote the copy; those the update brings as soon
    // as they are made.
    Map<String, Object?> owned(Map<String, Object?> payload) =>
        withOwnIds(
              payload,
              studysets: {
                for (final MapEntry(key: item, value: studyset)
                    in copy.studysets.entries)
                  item: studyset.id,
              },
              pdfs: {
                for (final MapEntry(key: item, value: pdf) in copy.pdfs.entries)
                  item: pdf.id,
              },
              assets: own,
            )!
            as Map<String, Object?>;

    var toSettle = 0;
    void count(UpdateTaken taken) {
      if (taken == UpdateTaken.toSettle) {
        toSettle++;
      }
    }

    final tagging = await _tags.read();
    final tagIds = <String, String>{};
    Future<Set<String>> tagIdsOf(Iterable<String> names) async => {
      for (final name in names)
        tagIds[name.toLowerCase()] ??= await _tags.create(name),
    };
    // The item's tags with those the release added and without those it
    // took away; null when that changes nothing.
    Future<Set<String>?> retagged(
      List<String> now,
      ReleaseEntry before,
      ReleaseEntry after,
    ) async {
      final lower = {for (final name in now) name.toLowerCase(): name};
      final was = {for (final name in before.tags) name.toLowerCase()};
      final will = {for (final name in after.tags) name.toLowerCase(): name};
      final names = {
        for (final MapEntry(:key, value: name) in lower.entries)
          if (!was.contains(key) || will.containsKey(key)) key: name,
        for (final MapEntry(:key, value: name) in will.entries)
          if (!was.contains(key)) key: lower[key] ?? name,
      };
      if (names.keys.toSet().difference(lower.keys.toSet()).isEmpty &&
          lower.keys.toSet().difference(names.keys.toSet()).isEmpty) {
        return null;
      }
      return await tagIdsOf(names.values);
    }

    // Studysets: the top one always, to say which release it holds now.
    // Their exam plans' topics are read as the copy names them, so plans
    // the learner left as they came compare equal; topics new in the
    // release are named once their studysets are made, below.
    final copied = {
      for (final MapEntry(key: item, value: studyset) in copy.studysets.entries)
        item: studyset.id,
    };
    for (final entry in diff.changed.where(_is(ReleaseKind.studyset))) {
      final studyset = copy.studysets[entry.id]!;
      await _studysets.updateContent(
        studyset.id,
        _withOrigin(
          decodeStudysetPayload(
            _bytes(
              _threeWay(
                _withTopicsOf(owned(diff.base[entry.id]!.payload), copied),
                _withTopicsOf(owned(entry.payload), copied),
                _json(encodeStudysetPayload(studyset.content)),
              ),
            ),
          ),
          studyset.content.published!.taking(version),
          location: studyset.content.publishedAt,
        ),
      );
    }
    if (!diff.changed.any((entry) => copy.studysets[entry.id]?.id == rootId)) {
      final root = copy.studysets.values.firstWhere(
        (studyset) => studyset.id == rootId,
      );
      await _studysets.updateContent(
        rootId,
        _withOrigin(
          root.content,
          root.content.published!.taking(version),
          location: root.content.publishedAt,
        ),
      );
    }
    for (final entry in diff.added.where(_is(ReleaseKind.studyset))) {
      final content = decodeStudysetPayload(_bytes(owned(entry.payload)));
      final id = await _studysets.create(
        _withOrigin(content, _origin(newer, entry.id)),
        parentId: copy.studysets[entry.container]!.id,
      );
      copy.studysets[entry.id] = Studyset(
        id: id,
        content: content,
        parentId: copy.studysets[entry.container]!.id,
      );
    }

    // An exam plan's topics are studysets of the release: the plans name
    // the copy's own in their place.
    final studysetOf = {
      for (final MapEntry(key: item, value: studyset) in copy.studysets.entries)
        item: studyset.id,
    };
    final ours = studysetOf.values.toSet();
    for (final studyset in await _studysets.all()) {
      final plans = studyset.content.examPlans;
      if (!ours.contains(studyset.id) || plans.isEmpty) {
        continue;
      }
      final renamed = [
        for (final plan in plans)
          ExamPlan(
            id: plan.id,
            name: plan.name,
            topics: [
              for (final topic in plan.topics) studysetOf[topic] ?? topic,
            ],
            tags: plan.tags,
          ),
      ];
      if (renamed.indexed.any((each) => each.$2 != plans[each.$1])) {
        await _studysets.updateContent(
          studyset.id,
          studyset.content.withExamPlans(renamed),
        );
      }
    }

    // PDFs, before what is tied to their pages.
    for (final entry in diff.changed.where(_is(ReleaseKind.pdf))) {
      final pdf = copy.pdfs[entry.id]!;
      await _pdfs.update(
        pdf.id,
        _pdfWithOrigin(
          decodePdfSourcePayload(
            _bytes(
              _threeWay(
                owned(diff.base[entry.id]!.payload),
                owned(entry.payload),
                _json(encodePdfSourcePayload(pdf.content)),
              ),
            ),
          ),
          pdf.content.published!.taking(version),
        ),
      );
    }
    for (final entry
        in diff.added.where(_is(ReleaseKind.pdf)).toList()..sort(_byPosition)) {
      final studysetId = copy.studysets[entry.container]!.id;
      final content = _pdfWithOrigin(
        decodePdfSourcePayload(_bytes(owned(entry.payload))),
        _origin(newer, entry.id),
      );
      copy.pdfs[entry.id] = PdfSource(
        id: await _pdfs.add(studysetId, content),
        studysetId: studysetId,
        content: content,
      );
    }

    // Cards.
    for (final entry in diff.changed.where(_is(ReleaseKind.card))) {
      final card = copy.cards[entry.id]!;
      final content = decodeCardPayload(_bytes(owned(entry.payload)));
      count(
        await _cards.takeRelease(
          card.id,
          (base) => content.withField(
            CardField.published,
            base.published!.taking(version),
          ),
        ),
      );
      if (await retagged(
            [for (final tag in tagging.of(card.id)) tag.name],
            diff.base[entry.id]!,
            entry,
          )
          case final ids?) {
        await _tags.setTagsOf(card.id, ids);
      }
    }
    final addedCards = diff.added.where(_is(ReleaseKind.card)).toList()
      ..sort(_byPosition);
    for (final MapEntry(key: studysetItem, value: entries) in {
      for (final entry in addedCards) entry.container!: <ReleaseEntry>[],
    }.entries) {
      entries.addAll(
        addedCards.where((entry) => entry.container == studysetItem),
      );
      final ids = await _cards.createAll(copy.studysets[studysetItem]!.id, [
        for (final entry in entries)
          decodeCardPayload(
            _bytes(owned(entry.payload)),
          ).withField(CardField.published, _origin(newer, entry.id)),
      ]);
      await _tags.addTags({
        for (final (i, entry) in entries.indexed)
          if (entry.tags.isNotEmpty) ids[i]: await tagIdsOf(entry.tags),
      });
    }

    // Notes.
    for (final entry in diff.changed.where(_is(ReleaseKind.note))) {
      final note = copy.notes[entry.id]!;
      final content = decodeNotePayload(_bytes(owned(entry.payload)));
      count(
        await _notes.takeRelease(
          note.id,
          (base) => content.withField(
            NoteField.published,
            base.published!.taking(version),
          ),
        ),
      );
      if (await retagged(
            [for (final tag in tagging.ofNote(note.id)) tag.name],
            diff.base[entry.id]!,
            entry,
          )
          case final ids?) {
        await _tags.setTagsOfNote(note.id, ids);
      }
    }
    for (final entry
        in diff.added.where(_is(ReleaseKind.note)).toList()
          ..sort(_byPosition)) {
      final (:noteId, revisionId: _) = await _notes.create(
        copy.studysets[entry.container]!.id,
        decodeNotePayload(
          _bytes(owned(entry.payload)),
        ).withField(NoteField.published, _origin(newer, entry.id)),
      );
      if (entry.tags.isNotEmpty) {
        await _tags.setTagsOfNote(noteId, await tagIdsOf(entry.tags));
      }
    }

    // Learning paths, then their steps.
    for (final entry in diff.changed.where(_is(ReleaseKind.path))) {
      final path = copy.paths[entry.id]!;
      final content = decodeLearningPathPayload(
        _bytes(
          _threeWay(
            owned(diff.base[entry.id]!.payload),
            owned(entry.payload),
            _json(encodeLearningPathPayload(path.content)),
          ),
        ),
      );
      await _paths.updatePath(
        path.id,
        _pathWithOrigin(content, path.content.published!.taking(version)),
      );
      if (await retagged(
            [for (final tag in tagging.ofPath(path.id)) tag.name],
            diff.base[entry.id]!,
            entry,
          )
          case final ids?) {
        await _tags.setTagsOfPath(path.id, ids);
      }
    }
    final addedPaths = <String, String>{};
    for (final entry
        in diff.added.where(_is(ReleaseKind.path)).toList()
          ..sort(_byPosition)) {
      final id = addedPaths[entry.id] = await _paths.createPath(
        copy.studysets[entry.container]!.id,
        _pathWithOrigin(
          decodeLearningPathPayload(_bytes(owned(entry.payload))),
          _origin(newer, entry.id),
        ),
      );
      if (entry.tags.isNotEmpty) {
        await _tags.setTagsOfPath(id, await tagIdsOf(entry.tags));
      }
    }
    for (final entry in diff.changed.where(_is(ReleaseKind.step))) {
      final step = copy.steps[entry.id]!;
      final content = decodeStepPayload(
        _bytes(owned(entry.payload)),
        step.kind,
      );
      count(
        await _paths.takeStepRelease(
          step.id,
          step.kind,
          (base) => content.withField(
            StepField.published,
            base.published!.taking(version),
          ),
        ),
      );
    }
    for (final entry
        in diff.added.where(_is(ReleaseKind.step)).toList()
          ..sort(_byPosition)) {
      final kind = StepKind.of(entry.stepKind ?? '');
      final pathId =
          copy.paths[entry.container]?.id ?? addedPaths[entry.container];
      if (kind == null || pathId == null) {
        continue;
      }
      await _paths.createStep(
        pathId,
        kind,
        decodeStepPayload(
          _bytes(owned(entry.payload)),
          kind,
        ).withField(StepField.published, _origin(newer, entry.id)),
      );
    }

    // What the author withdrew stays the learner's, marked.
    for (final entry in diff.withdrawn) {
      switch (entry.kind) {
        case ReleaseKind.studyset:
          final studyset = copy.studysets[entry.id]!;
          await _studysets.updateContent(
            studyset.id,
            _withOrigin(
              studyset.content,
              studyset.content.published!.withdrawnIn(version),
              location: studyset.content.publishedAt,
            ),
          );
        case ReleaseKind.card:
          count(
            await _cards.takeRelease(
              copy.cards[entry.id]!.id,
              (base) => base.withField(
                CardField.published,
                base.published!.withdrawnIn(version),
              ),
            ),
          );
        case ReleaseKind.note:
          count(
            await _notes.takeRelease(
              copy.notes[entry.id]!.id,
              (base) => base.withField(
                NoteField.published,
                base.published!.withdrawnIn(version),
              ),
            ),
          );
        case ReleaseKind.path:
          final path = copy.paths[entry.id]!;
          await _paths.updatePath(
            path.id,
            _pathWithOrigin(
              path.content,
              path.content.published!.withdrawnIn(version),
            ),
          );
        case ReleaseKind.step:
          final step = copy.steps[entry.id]!;
          count(
            await _paths.takeStepRelease(
              step.id,
              step.kind,
              (base) => base.withField(
                StepField.published,
                base.published!.withdrawnIn(version),
              ),
            ),
          );
        case ReleaseKind.pdf:
          final pdf = copy.pdfs[entry.id]!;
          await _pdfs.update(
            pdf.id,
            _pdfWithOrigin(
              pdf.content,
              pdf.content.published!.withdrawnIn(version),
            ),
          );
      }
    }
    return toSettle;
  }

  /// The items of the copy whose top studyset is [rootId] that came from
  /// the published studyset [publication], by their ids in its releases.
  Future<_Copy> _copyOf(String rootId, String publication) async {
    final copy = _Copy();
    bool from(PublishedRef? origin) => origin?.publication == publication;
    final all = await _studysets.all();
    for (final id in subtreeOf(rootId, all)) {
      final studyset = all.firstWhere((each) => each.id == id);
      if (studyset.content.published case final origin? when from(origin)) {
        copy.studysets[origin.item] = studyset;
      }
      for (final card in await _cards.cardsOf(id)) {
        if (card.content.published case final origin? when from(origin)) {
          copy.cards[origin.item] = card;
        }
      }
      for (final note in await _notes.notesOf(id)) {
        if (note.content.published case final origin? when from(origin)) {
          copy.notes[origin.item] = note;
        }
      }
      for (final path in await _paths.pathsOf(id)) {
        if (path.content.published case final origin? when from(origin)) {
          copy.paths[origin.item] = path;
        }
        for (final step in await _paths.stepsOf(path.id)) {
          if (step.content.published case final origin? when from(origin)) {
            copy.steps[origin.item] = step;
          }
        }
      }
      for (final pdf in await _pdfs.sourcesOf(id)) {
        if (pdf.content.published case final origin? when from(origin)) {
          copy.pdfs[origin.item] = pdf;
        }
      }
    }
    return copy;
  }

  static bool Function(ReleaseEntry entry) _is(ReleaseKind kind) =>
      (entry) => entry.kind == kind;

  static int _byPosition(ReleaseEntry a, ReleaseEntry b) =>
      switch (a.position.compareTo(b.position)) {
        0 => a.id.compareTo(b.id),
        final order => order,
      };

  static PublishedRef _origin(PublishedRelease release, String item) =>
      PublishedRef(
        publication: release.publicId,
        item: item,
        version: release.version,
      );

  /// What the learner's [mine] becomes with the release's [newer] taken
  /// from [base], each field (a key of the payload) on its own: one the
  /// learner left as [base] had it takes [newer]'s, one they changed stays
  /// theirs. The schema stays the app's. Fields compare whatever the order
  /// of their keys: a release keeps them sorted, the app writes its own.
  static Map<String, Object?> _threeWay(
    Map<String, Object?> base,
    Map<String, Object?> newer,
    Map<String, Object?> mine,
  ) => {
    for (final key in {...base.keys, ...newer.keys, ...mine.keys})
      if (key == 'schemaVersion')
        key: mine[key]
      else if (jsonEncode(_sorted(mine[key])) ==
          jsonEncode(_sorted(base[key]))) ...{
        if (newer.containsKey(key)) key: newer[key],
      } else if (mine.containsKey(key))
        key: mine[key],
  };

  /// [json] with the keys of every map in it sorted.
  static Object? _sorted(Object? json) => switch (json) {
    final Map<String, Object?> map => {
      for (final key in map.keys.toList()..sort()) key: _sorted(map[key]),
    },
    final List<Object?> list => [for (final value in list) _sorted(value)],
    _ => json,
  };

  /// A studyset's [payload] with the topics of its exam plans named by the
  /// studysets [copied] gives for them; topics it doesn't know stay.
  static Map<String, Object?> _withTopicsOf(
    Map<String, Object?> payload,
    Map<String, String> copied,
  ) => switch (payload['examPlans']) {
    final List<Object?> plans => {
      ...payload,
      'examPlans': [
        for (final plan in plans)
          if (plan case <String, Object?>{'topics': final List<Object?> topics})
            {
              ...plan,
              'topics': [
                for (final topic in topics)
                  if (topic is String) copied[topic] ?? topic else topic,
              ],
            }
          else
            plan,
      ],
    },
    _ => payload,
  };

  static Map<String, Object?> _json(ByteData payload) =>
      jsonDecode(utf8.decode(Uint8List.sublistView(payload)))
          as Map<String, Object?>;

  static ByteData _bytes(Map<String, Object?> json) =>
      ByteData.sublistView(utf8.encode(jsonEncode(json)));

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
    deadline: content.deadline,
    published: origin,
    kind: content.kind,
    address: content.address,
    key: content.key,
  );
}

/// A copy's items that came from the published studyset, by their ids in
/// its releases.
final class _Copy() {
  final studysets = <String, Studyset>{};
  final cards = <String, Card>{};
  final notes = <String, Note>{};
  final paths = <String, LearningPath>{};
  final steps = <String, LearningPathStep>{};
  final pdfs = <String, PdfSource>{};

  /// Whether the copy holds the item [id] of [kind], not withdrawn.
  bool holds(ReleaseKind kind, String id) => switch (kind) {
    ReleaseKind.studyset => _live(studysets[id]?.content.published),
    ReleaseKind.card => _live(cards[id]?.content.published),
    ReleaseKind.note => _live(notes[id]?.content.published),
    ReleaseKind.path => _live(paths[id]?.content.published),
    ReleaseKind.step => _live(steps[id]?.content.published),
    ReleaseKind.pdf => _live(pdfs[id]?.content.published),
  };

  static bool _live(PublishedRef? origin) =>
      origin != null && !origin.withdrawn;
}

/// What a newer release changes against the base one, for a copy: the
/// items it changed that the copy holds, the items new in it whose
/// studyset (a step's path) the copy holds or gets, and the items it no
/// longer has that the copy holds.
final class _Diff(
  _Copy copy,
  final Map<String, ReleaseEntry> base,
  Map<String, ReleaseEntry> newer,
) {
  this {
    for (final entry in newer.values) {
      if (base[entry.id] case final before?) {
        if (copy.holds(entry.kind, entry.id) &&
            (jsonEncode(before.payload) != jsonEncode(entry.payload) ||
                before.tags.join('\n') != entry.tags.join('\n'))) {
          changed.add(entry);
        }
      }
    }
    // New items, each once what it is in is the copy's or comes too: a
    // studyset inside a new one, a step of a new path.
    final candidates = [
      for (final entry in newer.values)
        if (!base.containsKey(entry.id)) entry,
    ];
    final coming = <String>{};
    var grew = true;
    while (grew) {
      grew = false;
      for (final entry in candidates) {
        if (coming.contains(entry.id)) {
          continue;
        }
        final container = entry.container;
        final inside = entry.kind == ReleaseKind.step
            ? ReleaseKind.path
            : ReleaseKind.studyset;
        if (container != null &&
            (copy.holds(inside, container) || coming.contains(container))) {
          coming.add(entry.id);
          added.add(entry);
          grew = true;
        }
      }
    }
    for (final entry in base.values) {
      if (!newer.containsKey(entry.id) && copy.holds(entry.kind, entry.id)) {
        withdrawn.add(entry);
      }
    }
    // A new studyset before what goes into it.
    added.sort(
      (a, b) => _depth(a, newer).compareTo(_depth(b, newer)),
    );
  }

  final changed = <ReleaseEntry>[];
  final added = <ReleaseEntry>[];
  final withdrawn = <ReleaseEntry>[];

  static int _depth(ReleaseEntry entry, Map<String, ReleaseEntry> all) {
    var depth = 0;
    for (var at = entry.container; at != null; at = all[at]?.container) {
      depth++;
      if (depth > all.length) {
        break;
      }
    }
    return depth;
  }
}
