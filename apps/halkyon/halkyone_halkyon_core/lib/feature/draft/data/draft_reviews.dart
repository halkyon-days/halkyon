import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/core/work/work_progress.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft_review.dart';
import 'package:halkyone_halkyon_core/feature/explore/data/release_copier.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_repository.dart';
import 'package:halkyone_halkyon_core/feature/feedback/model/feedback.dart';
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
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';

/// How far accepting a draft has come: `done` of `total` writes.
typedef DraftProgress = ({int done, int total});

/// A draft's review and its accepting (Halkyon's ADR 0065, D6, D7, D16): its
/// pack read against the shared studyset's tree as this device holds it,
/// and the items its deciders ticked written into the studyset through the
/// repositories, as they would write them by hand, all or nothing.
class DraftReviews({
  required final FeedbackRepository feedback,
  required final StudysetRepository studysets,
  required final CardRepository cards,
  required final NoteRepository notes,
  required final LearningPathRepository paths,
  required final PdfSourceRepository pdfs,
  required final AssetRepository assets,
}) {
  /// The review of the draft [thread] as it is now (its latest revision):
  /// the shared studyset's topics, what the draft adds where, what it
  /// changes beside what is there now, and what it removes. Throws as
  /// [FeedbackRepository.draftPackOf] does, and [SuggestionNotTaken] where
  /// the shared studyset isn't on this device.
  Future<DraftReview> open(FeedbackThread thread) async {
    final pack = await feedback.draftPackOf(thread);
    final tree = await _treeOf(pack.studysetId);
    final entries = <DraftEntry>[];
    final changes = {
      for (final change in pack.changes)
        DraftKey(change.kind, change.id): change,
    };
    final removals = {
      for (final removal in pack.removals) DraftKey(removal.kind, removal.id),
    };
    final newItems = {
      for (final item in draftItemsOf(pack)) DraftKey(item.kind, item.id): item,
    };
    final newTopics = {
      for (final key in newItems.keys)
        if (key.kind == DraftItemKind.studyset) key.id,
    };

    // Where an item moves to: a topic of the tree, or one the draft adds.
    DraftKey? topicOf(String? id) =>
        id == null ? null : DraftKey(DraftItemKind.studyset, id);
    bool known(String? container) =>
        container == null ||
        tree.studysets.containsKey(container) ||
        newTopics.contains(container);

    // The topics of the tree, marked by what the draft does to them.
    for (final studyset in tree.inOrder) {
      final key = DraftKey(DraftItemKind.studyset, studyset.id);
      final change = changes.remove(key);
      final removed = removals.remove(key);
      final movesInto = change?.container;
      final DraftRefusal? refused;
      if (movesInto != null &&
          (studyset.id == pack.studysetId ||
              movesInto == studyset.id ||
              tree.isWithin(movesInto, studyset.id))) {
        refused = DraftRefusal.cantMove;
      } else if (!known(movesInto)) {
        refused = DraftRefusal.gone;
      } else if (removed && studyset.id == pack.studysetId) {
        refused = DraftRefusal.cantMove;
      } else {
        refused = null;
      }
      entries.add(
        DraftEntry(
          key: key,
          mark: removed
              ? DraftMark.removed
              : change != null
              ? DraftMark.changed
              : DraftMark.existing,
          title: studyset.content.title,
          parent: studyset.id == pack.studysetId
              ? null
              : topicOf(studyset.parentId),
          proposed: switch (change?.payload) {
            final payload? when !removed => decodeStudysetPayload(
              _bytes(payload),
            ),
            _ => null,
          },
          current: studyset.content,
          movedTo: removed ? null : topicOf(movesInto),
          refused: refused,
        ),
      );
    }

    // The paths that exist and hold something of the draft's.
    final pathEntries = <String>{};
    void addPath(String pathId) {
      if (!pathEntries.add(pathId)) {
        return;
      }
      final (:studysetId, :path) = tree.paths[pathId]!;
      final key = DraftKey(DraftItemKind.path, pathId);
      if (changes.containsKey(key) || removals.contains(key)) {
        return;
      }
      entries.add(
        DraftEntry(
          key: key,
          mark: DraftMark.existing,
          title: path.content.title,
          parent: topicOf(studysetId),
          current: path.content,
        ),
      );
    }

    // The changes and removals of what is within the topics.
    for (final key in {...changes.keys, ...removals}) {
      final change = changes[key];
      final removed = removals.contains(key);
      final movesInto = removed ? null : change?.container;
      final (parent, current, heads) = switch (key.kind) {
        DraftItemKind.card => switch (tree.cards[key.id]) {
          (:final studysetId, :final card)? => (
            topicOf(studysetId),
            card.content as Object,
            card.heads,
          ),
          null => (null, null, null),
        },
        DraftItemKind.note => switch (tree.notes[key.id]) {
          (:final studysetId, :final note)? => (
            topicOf(studysetId),
            note.content as Object,
            note.heads,
          ),
          null => (null, null, null),
        },
        DraftItemKind.path => switch (tree.paths[key.id]) {
          (:final studysetId, :final path)? => (
            topicOf(studysetId),
            path.content as Object,
            null,
          ),
          null => (null, null, null),
        },
        DraftItemKind.step => switch (tree.steps[key.id]) {
          (:final pathId, :final step)? => (
            DraftKey(DraftItemKind.path, pathId),
            step.content as Object,
            step.heads,
          ),
          null => (null, null, null),
        },
        DraftItemKind.pdf => switch (tree.pdfs[key.id]) {
          (:final studysetId, :final pdf)? => (
            topicOf(studysetId),
            pdf.content as Object,
            null,
          ),
          null => (null, null, null),
        },
        // A topic that isn't in the tree.
        DraftItemKind.studyset => (null, null, null),
      };
      if (parent?.kind == DraftItemKind.path) {
        addPath(parent!.id);
      }
      final proposed = switch (change?.payload) {
        final payload? when !removed => _decode(
          key.kind,
          payload,
          stepKind: switch (tree.steps[key.id]) {
            (pathId: _, :final step)? => step.kind.name,
            null => null,
          },
        ),
        _ => null,
      };
      entries.add(
        DraftEntry(
          key: key,
          mark: removed ? DraftMark.removed : DraftMark.changed,
          title: _titleOf(current ?? proposed) ?? key.id,
          parent: parent ?? topicOf(pack.studysetId),
          proposed: proposed,
          current: current,
          movedTo: topicOf(movesInto),
          changedSince:
              !removed &&
              heads != null &&
              (change?.basedOn.isNotEmpty ?? false) &&
              !(change!.basedOn.length == heads.length &&
                  change.basedOn.containsAll(heads)),
          refused: current == null
              ? DraftRefusal.gone
              : movesInto != null && key.kind != DraftItemKind.card
              ? DraftRefusal.cantMove
              : !known(movesInto)
              ? DraftRefusal.gone
              : null,
        ),
      );
    }

    // What the draft adds, where it puts it.
    for (final MapEntry(:key, value: item) in newItems.entries) {
      final json = pack.items[item.path]!;
      final DraftKey parent;
      final bool placed;
      if (key.kind == DraftItemKind.step) {
        parent = DraftKey(DraftItemKind.path, item.container);
        final newPath = newItems.containsKey(parent);
        if (!newPath && tree.paths.containsKey(item.container)) {
          addPath(item.container);
        }
        placed = newPath || tree.paths.containsKey(item.container);
      } else {
        parent = DraftKey(DraftItemKind.studyset, item.container);
        placed = known(item.container);
      }
      final proposed = _decode(
        key.kind,
        json['payload'],
        stepKind: json['stepKind'] as String?,
      );
      entries.add(
        DraftEntry(
          key: key,
          mark: DraftMark.added,
          title: _titleOf(proposed) ?? '',
          parent: parent,
          proposed: proposed,
          refused: placed ? null : DraftRefusal.gone,
        ),
      );
    }
    return DraftReview(pack: pack, entries: entries);
  }

  /// Takes what of [review] is [ticked] into its studyset, from the draft
  /// [thread] (D7): the files it brings among the studyset's own, sealed
  /// with its key where it is private; the topics, PDFs, flashcards, notes,
  /// paths and steps it adds, with ids of the studyset's own; its changes,
  /// a change of what was edited since as a revision beside that edit, so
  /// the newer is never lost unseen (D6); then its removals, a topic to
  /// Recently deleted. Records the thread accepted, with a reply saying
  /// [body] of how many of all were taken. Returns how many were.
  ///
  /// Checks everything it would write before writing any: throws
  /// [SuggestionNotTaken] where the thread isn't an open draft for this
  /// person, or what it names (a file, a topic) isn't the studyset's or the
  /// draft's. Stops at [abort] ([WorkAborted]), as at any failure, with
  /// what it wrote undone, until the removals, which it then makes to the
  /// end. Tells [onProgress] how far it has come.
  Future<int> accept(
    FeedbackThread thread,
    DraftReview review,
    Set<DraftKey> ticked, {
    required String Function(int taken, int of) body,
    void Function(DraftProgress progress)? onProgress,
    AbortSignal? abort,
  }) async {
    if (thread.kind != FeedbackKind.draft ||
        !thread.forMe ||
        thread.status != FeedbackStatus.open ||
        thread.studysetId != review.studysetId) {
      throw SuggestionNotTaken();
    }
    final pack = review.pack;
    final root = pack.studysetId;
    final taken = [
      for (final entry in review.entries)
        if (entry.takeable && ticked.contains(entry.key)) entry,
    ];
    final jsons = _jsonsOf(pack);
    final stepKinds = {
      for (final item in draftItemsOf(pack))
        if (item.kind == DraftItemKind.step)
          item.id: StepKind.values
              .asNameMap()[pack.items[item.path]!['stepKind']],
    };
    final index = switch (pack.items['files.json']) {
      final Map<String, Object?> files => files,
      _ => const <String, Object?>{},
    };

    // Every file named is the draft's own or one of the studyset's tree.
    final treeKey = await assets.keyOfStudyset(root);
    final named = <String>{};
    for (final entry in taken) {
      final json = jsons[entry.key];
      for (final assetId in {
        ...assetIdsIn(json),
        if (entry.key.kind == DraftItemKind.pdf)
          if (json case {'asset': final String asset}) asset,
      }) {
        if (index.containsKey(assetId)) {
          named.add(assetId);
        } else if (!await assets.exists(assetId) ||
            await assets.keyIdOf(assetId) != treeKey) {
          throw SuggestionNotTaken();
        }
      }
    }

    final added = [
      for (final entry in taken)
        if (entry.mark == DraftMark.added) entry,
    ];
    final changed = [
      for (final entry in taken)
        if (entry.mark == DraftMark.changed) entry,
    ];
    final removed = [
      for (final entry in taken)
        if (entry.mark == DraftMark.removed) entry,
    ];
    final total =
        named.length + added.length + changed.length + removed.length + 1;
    var done = 0;
    void step() => onProgress?.call((done: ++done, total: total));

    final studysetIds = <String, String>{};
    final pathIds = <String, String>{};
    final pdfIds = <String, String>{};
    final assetIds = <String, String>{};
    final newFiles = <String>[];
    final made = <DraftKey>[];
    final undo = <Future<void> Function()>[];
    T contentOf<T>(DraftEntry entry, T Function(ByteData) decode) => decode(
      _bytes(
        withOwnIds(
              jsons[entry.key],
              studysets: studysetIds,
              pdfs: pdfIds,
              assets: assetIds,
            )!
            as Map<String, Object?>,
      ),
    );
    String topic(String id) => studysetIds[id] ?? id;

    try {
      for (final assetId in named) {
        abort?.check();
        final file = index[assetId]! as Map<String, Object?>;
        final bytes = await feedback.draftFileOf(thread, assetId);
        final sha = sha256.convert(bytes).toString();
        if (file['sha256'] != sha) {
          throw SuggestionNotTaken();
        }
        final had = await assets.idOf(sha, studysetId: root);
        final own = assetIds[assetId] = await assets.add(
          bytes,
          fileName: switch (file['payload']) {
            {'fileName': final String name} when name.isNotEmpty => name,
            _ => sha,
          },
          mimeType: file['mimeType']! as String,
          studysetId: root,
        );
        if (had == null) {
          newFiles.add(own);
        }
        step();
      }

      // Topics before what they hold, each after the topic it is in.
      final topics = [
        for (final entry in added)
          if (entry.key.kind == DraftItemKind.studyset) entry,
      ];
      while (topics.isNotEmpty) {
        final next = topics.firstWhere(
          (entry) => !topics.any((other) => other.key.id == entry.parent!.id),
          orElse: () => throw SuggestionNotTaken(),
        );
        topics.remove(next);
        abort?.check();
        studysetIds[next.key.id] = await studysets.create(
          contentOf(next, decodeStudysetPayload),
          parentId: topic(next.parent!.id),
        );
        made.add(DraftKey(DraftItemKind.studyset, studysetIds[next.key.id]!));
        step();
      }
      // A topic's text naming another new topic, now that each has its id.
      for (final entry in added) {
        if (entry.key.kind == DraftItemKind.studyset) {
          final content = contentOf(entry, decodeStudysetPayload);
          if (content != entry.proposed) {
            await studysets.updateContent(topic(entry.key.id), content);
          }
        }
      }
      for (final kind in const [
        DraftItemKind.pdf,
        DraftItemKind.card,
        DraftItemKind.note,
        DraftItemKind.path,
        DraftItemKind.step,
      ]) {
        for (final entry in added) {
          if (entry.key.kind != kind) {
            continue;
          }
          abort?.check();
          final into = entry.parent!.id;
          switch (kind) {
            case DraftItemKind.pdf:
              final id = pdfIds[entry.key.id] = await pdfs.add(
                topic(into),
                contentOf(entry, decodePdfSourcePayload),
              );
              made.add(DraftKey(kind, id));
            case DraftItemKind.card:
              final id = await cards.create(
                topic(into),
                contentOf(entry, decodeCardPayload),
                origin: thread.writer.agentOf == null
                    ? suggestedCardOrigin
                    : agentCardOrigin,
              );
              made.add(DraftKey(kind, id));
            case DraftItemKind.note:
              final (:noteId, revisionId: _) = await notes.create(
                topic(into),
                contentOf(entry, decodeNotePayload),
              );
              made.add(DraftKey(kind, noteId));
            case DraftItemKind.path:
              final id = pathIds[entry.key.id] = await paths.createPath(
                topic(into),
                contentOf(entry, decodeLearningPathPayload),
              );
              made.add(DraftKey(kind, id));
            case DraftItemKind.step:
              final stepKind =
                  stepKinds[entry.key.id] ?? (throw SuggestionNotTaken());
              final (:stepId, revisionId: _) = await paths.createStep(
                pathIds[into] ?? into,
                stepKind,
                contentOf(entry, (bytes) => decodeStepPayload(bytes, stepKind)),
              );
              made.add(DraftKey(kind, stepId));
            case DraftItemKind.studyset:
              break;
          }
          step();
        }
      }

      final heads = {
        for (final change in pack.changes)
          DraftKey(change.kind, change.id): change.basedOn,
      };
      for (final entry in changed) {
        abort?.check();
        final id = entry.key.id;
        final basedOn = heads[entry.key] ?? const <String>{};
        final hasContent = jsons[entry.key] != null;
        switch (entry.key.kind) {
          case DraftItemKind.studyset:
            final before = entry.current! as StudysetContent;
            if (hasContent) {
              await studysets.updateContent(
                id,
                contentOf(entry, decodeStudysetPayload),
              );
              undo.add(() => studysets.updateContent(id, before));
            }
            if (entry.movedTo case final into?) {
              final was = (await studysets.all())
                  .firstWhere((s) => s.id == id)
                  .parentId;
              await studysets.move(id, parentId: topic(into.id));
              undo.add(() => studysets.move(id, parentId: was));
            }
          case DraftItemKind.card:
            final card = await cards.byId(id) ?? (throw SuggestionNotTaken());
            if (hasContent) {
              await cards.saveEdit(
                id,
                contentOf(
                  entry,
                  decodeCardPayload,
                ).withField(CardField.report, card.content.report),
                basedOn: basedOn.isEmpty ? card.heads : basedOn,
              );
              undo.add(
                () async => await cards.saveEdit(
                  id,
                  card.content,
                  basedOn: await cards.headsOf(id),
                ),
              );
            }
            if (entry.movedTo case final into?) {
              final was = entry.parent!.id;
              await cards.moveTo(topic(into.id), [id]);
              undo.add(() => cards.moveTo(was, [id]));
            }
          case DraftItemKind.note:
            final note = await notes.byId(id) ?? (throw SuggestionNotTaken());
            await notes.saveEdit(
              id,
              contentOf(entry, decodeNotePayload),
              basedOn: basedOn.isEmpty ? note.heads : basedOn,
            );
            undo.add(
              () async => await notes.saveEdit(
                id,
                note.content,
                basedOn: (await notes.byId(id))?.heads ?? note.heads,
              ),
            );
          case DraftItemKind.step:
            final (:step, pathId: _) =
                await paths.stepById(id) ?? (throw SuggestionNotTaken());
            await paths.saveStep(
              id,
              contentOf(entry, (bytes) => decodeStepPayload(bytes, step.kind)),
              basedOn: basedOn.isEmpty ? step.heads : basedOn,
            );
            undo.add(
              () async => await paths.saveStep(
                id,
                step.content,
                basedOn: (await paths.stepById(id))?.step.heads ?? step.heads,
              ),
            );
          case DraftItemKind.path:
            final before = entry.current! as LearningPathContent;
            await paths.updatePath(
              id,
              contentOf(entry, decodeLearningPathPayload),
            );
            undo.add(() => paths.updatePath(id, before));
          case DraftItemKind.pdf:
            final before = entry.current! as PdfSourceContent;
            await pdfs.update(id, contentOf(entry, decodePdfSourcePayload));
            undo.add(() => pdfs.update(id, before));
        }
        step();
      }
      // The last moment to cancel: the removals can't be taken back.
      abort?.check();
    } on Object {
      for (final back in undo.reversed) {
        await back();
      }
      for (final key in made.reversed) {
        await switch (key.kind) {
          DraftItemKind.studyset => studysets.delete(key.id),
          DraftItemKind.card => cards.deleteById(key.id),
          DraftItemKind.note => notes.delete(key.id),
          DraftItemKind.path => paths.deletePath(key.id),
          DraftItemKind.step => paths.deleteStep(key.id),
          DraftItemKind.pdf => pdfs.delete(key.id),
        };
      }
      for (final id in newFiles) {
        await assets.delete(id);
      }
      rethrow;
    }

    // Past undoing: the removals, to the end.
    for (final entry in removed) {
      final id = entry.key.id;
      await switch (entry.key.kind) {
        DraftItemKind.studyset => studysets.markDeleted(id),
        DraftItemKind.card => cards.deleteById(id),
        DraftItemKind.note => notes.delete(id),
        DraftItemKind.path => paths.deletePath(id),
        DraftItemKind.step => paths.deleteStep(id),
        DraftItemKind.pdf => pdfs.delete(id),
      };
      step();
    }
    final all = review.entries.where((entry) => entry.takeable).length;
    await feedback.recordDraftAccepted(
      thread,
      body: body(taken.length, all),
      taken: [for (final entry in taken) entry.key.toString()],
    );
    step();
    return taken.length;
  }

  /// The shared studyset [root] and everything in its tree, as this device
  /// holds it.
  Future<_Tree> _treeOf(String root) async {
    final all = await studysets.all();
    if (!all.any((studyset) => studyset.id == root)) {
      throw SuggestionNotTaken();
    }
    final byParent = <String?, List<Studyset>>{};
    for (final studyset in all) {
      (byParent[studyset.parentId] ??= []).add(studyset);
    }
    final inOrder = <Studyset>[];
    void walk(Studyset studyset) {
      inOrder.add(studyset);
      [...?byParent[studyset.id]]
        ..sort(
          (a, b) => a.position == b.position
              ? a.id.compareTo(b.id)
              : a.position.compareTo(b.position),
        )
        ..forEach(walk);
    }

    walk(all.firstWhere((studyset) => studyset.id == root));
    final tree = _Tree(inOrder);
    for (final studyset in inOrder) {
      for (final card in await cards.cardsOf(studyset.id)) {
        tree.cards[card.id] = (studysetId: studyset.id, card: card);
      }
      for (final note in await notes.notesOf(studyset.id)) {
        tree.notes[note.id] = (studysetId: studyset.id, note: note);
      }
      for (final path in await paths.pathsOf(studyset.id)) {
        tree.paths[path.id] = (studysetId: studyset.id, path: path);
        for (final step in await paths.stepsOf(path.id)) {
          tree.steps[step.id] = (pathId: path.id, step: step);
        }
      }
      for (final pdf in await pdfs.sourcesOf(studyset.id)) {
        tree.pdfs[pdf.id] = (studysetId: studyset.id, pdf: pdf);
      }
    }
    return tree;
  }

  /// The JSON of each of [pack]'s new items and changes, by its key.
  static Map<DraftKey, Map<String, Object?>> _jsonsOf(DraftPack pack) => {
    for (final item in draftItemsOf(pack))
      if (pack.items[item.path]?['payload']
          case final Map<String, Object?> payload)
        DraftKey(item.kind, item.id): payload,
    for (final change in pack.changes)
      DraftKey(change.kind, change.id): ?change.payload,
  };

  /// [json] as the content of [kind]; throws a [FormatException] for one
  /// that isn't.
  static Object _decode(
    DraftItemKind kind,
    Object? json, {
    required String? stepKind,
  }) {
    final payload = switch (json) {
      final Map<String, Object?> payload => payload,
      _ => throw const FormatException("A draft's item without content."),
    };
    return switch (kind) {
      DraftItemKind.studyset => decodeStudysetPayload(_bytes(payload)),
      DraftItemKind.card => decodeCardPayload(_bytes(payload)),
      DraftItemKind.note => decodeNotePayload(_bytes(payload)),
      DraftItemKind.path => decodeLearningPathPayload(_bytes(payload)),
      DraftItemKind.pdf => decodePdfSourcePayload(_bytes(payload)),
      DraftItemKind.step => decodeStepPayload(
        _bytes(payload),
        StepKind.values.asNameMap()[stepKind] ??
            (throw const FormatException('A step of no kind.')),
      ),
    };
  }

  /// A content's name, as a list shows it.
  static String? _titleOf(Object? content) => switch (content) {
    StudysetContent(:final title) => title,
    CardContent(:final front) => front.plainText,
    NoteContent(:final title) => title,
    LearningPathContent(:final title) => title,
    StepContent(:final title, :final body) =>
      title.isNotEmpty ? title : body.plainText,
    PdfSourceContent(:final title) => title,
    _ => null,
  };

  static ByteData _bytes(Map<String, Object?> json) =>
      ByteData.sublistView(utf8.encode(jsonEncode(json)));
}

/// The shared studyset's tree as this device holds it: its studysets in
/// order, and what is in them by id.
final class _Tree(final List<Studyset> inOrder) {
  late final studysets = {for (final s in inOrder) s.id: s};
  final cards = <String, ({String studysetId, Card card})>{};
  final notes = <String, ({String studysetId, Note note})>{};
  final paths = <String, ({String studysetId, LearningPath path})>{};
  final steps = <String, ({String pathId, LearningPathStep step})>{};
  final pdfs = <String, ({String studysetId, PdfSource pdf})>{};

  /// Whether the studyset [id] is within [ancestor].
  bool isWithin(String id, String ancestor) {
    var current = studysets[id]?.parentId;
    while (current != null) {
      if (current == ancestor) {
        return true;
      }
      current = studysets[current]?.parentId;
    }
    return false;
  }
}
