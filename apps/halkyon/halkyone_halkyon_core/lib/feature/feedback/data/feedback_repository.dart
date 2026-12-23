import 'dart:convert';
import 'dart:developer';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_sealing.dart';
import 'package:halkyone_halkyon_core/core/content/asset_refs.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/core/profile/public_person.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/draft/data/draft_payload.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_envelopes.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_gateway.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_payload.dart';
import 'package:halkyone_halkyon_core/feature/feedback/model/feedback.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_step_payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_payload.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';

/// A suggestion the author can't take: what it is about isn't in their
/// studyset any more, or its content can't be read by this app.
final class SuggestionNotTaken() implements Exception {
  @override
  String toString() => 'SuggestionNotTaken';
}

/// The origin of a card taken from a person's suggestion within a shared
/// space (Halkyon's ADR 0044, D48): nobody's own writing, as an
/// assistant's. An agent's is `agentCardOrigin`.
const suggestedCardOrigin = 'suggestion';

/// Reports and suggestions on published studysets (ADR 0005, rule 6): the
/// person's own are written in their synced space, so writing them works
/// offline; what everyone wrote is read from the instance, which gathers
/// it. Reports and suggestions are public to everyone learning the
/// studyset, unless its author hides them.
///
/// Within a shared space (Halkyon's ADR 0044, D44, D46 to D48), a Viewer
/// or an agent suggests changes and new cards and notes the same way,
/// sealed with the studyset's key where it is private ([_envelopes]); its
/// members read them, and its Owner and Editors decide on them, in the
/// space itself.
class FeedbackRepository(
  final FeedbackWriteGateway _write,
  final FeedbackServerGateway _server,
  final CardRepository _cards,
  final NoteRepository _notes,
  final LearningPathRepository _paths,
  final AssetRepository _assets,
  final FeedbackEnvelopes _envelopes,
) {
  /// Reports what is wrong with the item [origin] names (a copy's card,
  /// note or step, or with [kind] studyset the studyset itself) to the
  /// author of the published studyset it came from.
  Future<void> report(
    PublishedRef origin, {
    required FeedbackTargetKind kind,
    required ReportCategory category,
    required String body,
  }) async {
    await _write.insertThread(
      publicationId: origin.publication,
      kind: FeedbackKind.report,
      payload: encodeThreadPayload(
        target: FeedbackTarget(
          kind: kind,
          item: origin.item,
          version: origin.version,
        ),
        category: category,
        body: body.trim(),
      ),
    );
  }

  /// Suggests a copy's card, as the person has it ([content]), to the
  /// author of the published studyset it came from, with [body] saying
  /// why. Throws an [ArgumentError] for a card of the person's own.
  ///
  /// [itemId], the card's own id here, lets its files go along, those of
  /// its own tree alone (the short reading of 22 Oct).
  Future<void> suggestCard(
    CardContent content, {
    required String body,
    String? itemId,
  }) => _suggest(
    content.published,
    FeedbackTargetKind.card,
    _json(
      encodeCardPayload(
        content
            .withField(CardField.published, null)
            .withField(CardField.report, null),
      ),
    ),
    body,
    itemId: itemId,
  );

  /// Suggests a copy's note, as with [suggestCard].
  Future<void> suggestNote(
    NoteContent content, {
    required String body,
    String? itemId,
  }) => _suggest(
    content.published,
    FeedbackTargetKind.note,
    _json(
      encodeNotePayload(content.withField(NoteField.published, null)),
    ),
    body,
    itemId: itemId,
  );

  /// Suggests a copy's step, as with [suggestCard].
  Future<void> suggestStep(
    StepContent content, {
    required String body,
    String? itemId,
  }) => _suggest(
    content.published,
    FeedbackTargetKind.step,
    _json(
      encodeStepPayload(content.withField(StepField.published, null)),
    ),
    body,
    itemId: itemId,
  );

  Future<void> _suggest(
    PublishedRef? origin,
    FeedbackTargetKind kind,
    Map<String, Object?> proposed,
    String body, {
    String? itemId,
  }) async {
    // The key of the item's own tree: only files under it go along readable.
    final itemKey = itemId == null
        ? null
        : await _assets.keyOfItem(switch (kind) {
            FeedbackTargetKind.card => ItemKind.card,
            FeedbackTargetKind.note => ItemKind.note,
            _ => ItemKind.step,
          }, itemId);
    if (origin == null) {
      throw ArgumentError.value(origin, 'origin', 'is not a copy');
    }
    // The files its content names, for the author to take into theirs.
    final files = <FeedbackFile>[];
    for (final assetId in assetIdsIn(proposed)) {
      if (await _assets.fileOf(assetId) case final file?) {
        // A sealed file goes along readable only where it is of the item's
        // own tree: the instance could have named another private tree's
        // file through a row it planted (the short reading of 22 Oct).
        final fileKey = await _assets.keyIdOf(assetId);
        if (fileKey != null) {
          if (fileKey != itemKey) {
            continue;
          }
          await _assets.add(
            file.bytes,
            fileName: file.fileName,
            mimeType: file.mimeType,
            studysetId: null,
          );
        }
        files.add(
          FeedbackFile(
            assetId: assetId,
            sha256: sha256.convert(file.bytes).toString(),
            mimeType: file.mimeType,
            fileName: file.fileName,
          ),
        );
      }
    }
    await _write.insertThread(
      publicationId: origin.publication,
      kind: FeedbackKind.suggestion,
      payload: encodeThreadPayload(
        target: FeedbackTarget(
          kind: kind,
          item: origin.item,
          version: origin.version,
        ),
        body: body.trim(),
        proposed: proposed,
        files: files,
      ),
    );
  }

  /// Suggests a card within the shared studyset [studysetId], as the person
  /// would have it ([content]): a change to its card [cardId], or with
  /// none a new card for it (D48); [body] says why. Throws an
  /// [ArgumentError] where the studyset is in no shared space.
  Future<void> suggestCardInSpace(
    CardContent content, {
    required String studysetId,
    required String body,
    String? cardId,
  }) => _suggestInSpace(
    studysetId,
    FeedbackTarget(
      kind: cardId == null
          ? FeedbackTargetKind.newCard
          : FeedbackTargetKind.card,
      item: cardId ?? studysetId,
      version: 0,
    ),
    _json(
      encodeCardPayload(
        content
            .withField(CardField.published, null)
            .withField(CardField.report, null)
            .normalized,
      ),
    ),
    body,
  );

  /// Suggests a note within the shared studyset [studysetId], as
  /// [suggestCardInSpace] a card.
  Future<void> suggestNoteInSpace(
    NoteContent content, {
    required String studysetId,
    required String body,
    String? noteId,
  }) => _suggestInSpace(
    studysetId,
    FeedbackTarget(
      kind: noteId == null
          ? FeedbackTargetKind.newNote
          : FeedbackTargetKind.note,
      item: noteId ?? studysetId,
      version: 0,
    ),
    _json(
      encodeNotePayload(
        content.withField(NoteField.published, null).normalized,
      ),
    ),
    body,
  );

  /// Suggests a change to the step [stepId] of a learning path within the
  /// shared studyset [studysetId], as [suggestCardInSpace] a card.
  Future<void> suggestStepInSpace(
    StepContent content, {
    required String studysetId,
    required String stepId,
    required String body,
  }) => _suggestInSpace(
    studysetId,
    FeedbackTarget(kind: FeedbackTargetKind.step, item: stepId, version: 0),
    _json(encodeStepPayload(content.withField(StepField.published, null))),
    body,
  );

  /// Reports what is wrong with [item] (of [kind]; the studyset itself for
  /// [FeedbackTargetKind.studyset]) within the shared studyset
  /// [studysetId], to its Owner and Editors: also how a Viewer asks for
  /// something to go (D48).
  Future<void> reportInSpace({
    required String studysetId,
    required FeedbackTargetKind kind,
    required String item,
    required ReportCategory category,
    required String body,
  }) => _writeInSpace(
    studysetId,
    FeedbackKind.report,
    encodeThreadPayload(
      target: FeedbackTarget(kind: kind, item: item, version: 0),
      category: category,
      body: body.trim(),
      studysetId: studysetId,
    ),
  );

  Future<void> _suggestInSpace(
    String studysetId,
    FeedbackTarget target,
    Map<String, Object?> proposed,
    String body,
  ) async => await _writeInSpace(
    studysetId,
    FeedbackKind.suggestion,
    encodeThreadPayload(
      target: target,
      body: body.trim(),
      proposed: proposed,
      files: await _filesBrought(studysetId, proposed),
      studysetId: studysetId,
    ),
  );

  /// The files of the person's own [proposed] names for the shared studyset
  /// [studysetId], each kept in its discussion for its deciders to take
  /// (Halkyon's ADR 0071, A43); those the studyset holds are named alone.
  /// None where the gateway keeps none (the instance's sync, D48).
  Future<List<FeedbackFile>> _filesBrought(
    String studysetId,
    Map<String, Object?> proposed,
  ) async {
    final space = await _envelopes.spaceOf(studysetId);
    if (space == null) {
      return const [];
    }
    final key = await _envelopes.keyToWriteIn(studysetId);
    final files = <FeedbackFile>[];
    for (final assetId in assetIdsIn(proposed)) {
      if (await _assets.isInStudyset(assetId, studysetId)) {
        continue;
      }
      // Under another key than the studyset's, another private tree's: it
      // goes along readable to no one (the short reading of 22 Oct).
      if (await _assets.keyIdOf(assetId) case final other? when other != key) {
        continue;
      }
      final file = await _assets.fileOf(assetId);
      if (file == null) {
        continue;
      }
      final kept = await _write.keepFile(space, file.bytes);
      if (kept == null) {
        return const [];
      }
      files.add(
        FeedbackFile(
          assetId: assetId,
          sha256: sha256.convert(file.bytes).toString(),
          mimeType: file.mimeType,
          fileName: file.fileName,
          rootCid: kept.rootCid,
          fileKey: kept.fileKey,
        ),
      );
    }
    return files;
  }

  /// Writes a thread of [kind] about the shared studyset [studysetId] in
  /// the person's own space, sealed for its space with its key.
  Future<String> _writeInSpace(
    String studysetId,
    FeedbackKind kind,
    ByteData payload,
  ) async {
    final space =
        await _envelopes.spaceOf(studysetId) ??
        (throw ArgumentError.value(studysetId, 'studysetId', 'is not shared'));
    final id = _envelopes.newId();
    final sealed = _envelopes.seal(
      payload,
      keyId: await _envelopes.keyToWriteIn(studysetId),
      table: 'feedback_thread',
      id: id,
      bound: 'space:$space',
    );
    return await _write.insertThread(
      publicationId: space,
      kind: kind,
      payload: sealed.payload,
      space: space,
      id: id,
      keyId: sealed.keyId,
      nonce: sealed.nonce,
    );
  }

  /// Submits [pack], a draft of its shared studyset (Halkyon's ADR 0065,
  /// D4), saying [body], and returns its thread's id and what the thread
  /// names: the pack a file of the
  /// studyset, sealed with its key where it is private and kept in the
  /// person's own space (D15); its thread names it, the files it brings
  /// (its `files.json`) and what it holds ([DraftSummary]). Throws an
  /// [ArgumentError] for a studyset in no shared space, before writing
  /// anything.
  Future<({String threadId, DraftRef draft})> submitDraftInSpace(
    DraftPack pack, {
    required String body,
  }) async {
    final studysetId = pack.studysetId;
    if (await _envelopes.spaceOf(studysetId) == null) {
      throw ArgumentError.value(studysetId, 'pack', 'is not shared');
    }
    final draft = await _packed(pack);
    final threadId = await _writeInSpace(
      studysetId,
      FeedbackKind.draft,
      encodeThreadPayload(
        target: FeedbackTarget(
          kind: FeedbackTargetKind.studyset,
          item: studysetId,
          version: 0,
        ),
        body: body.trim(),
        studysetId: studysetId,
        draft: draft,
      ),
    );
    return (threadId: threadId, draft: draft);
  }

  /// Revises the draft [thread] the person submitted to [pack] (D8),
  /// saying [body]: a reply naming the new pack, which the deciders open
  /// from now on; returns what it names. Throws an [ArgumentError] for a
  /// thread that isn't the person's draft, or a pack of another studyset.
  Future<DraftRef> reviseDraftInSpace(
    FeedbackThread thread,
    DraftPack pack, {
    required String body,
  }) async {
    if (thread
        case FeedbackThread(
          kind: FeedbackKind.draft,
          mine: true,
          :final studysetId?,
        )
        when studysetId == pack.studysetId) {
      final draft = await _packed(pack);
      await _reply(thread, body, draft: draft);
      return draft;
    }
    throw ArgumentError.value(thread.threadId, 'thread', 'is not your draft');
  }

  /// [pack] added as a file of its studyset, and what its thread names.
  Future<DraftRef> _packed(DraftPack pack) async {
    final bytes = encodeDraftPack(pack);
    final packId = await _assets.add(
      bytes,
      fileName: 'draft.json',
      mimeType: draftMediaType,
      studysetId: pack.studysetId,
    );
    return DraftRef(
      pack: packId,
      sha256: sha256.convert(bytes).toString(),
      files: [
        if (pack.items['files.json'] case final Map<String, Object?> files)
          ...files.keys,
      ],
      summary: DraftSummary.of(pack),
    );
  }

  /// The pack of the draft [thread] as it is now (its latest revision),
  /// fetched through it from its writer (D15) and opened with its studyset's key where that is private. Throws
  /// an [ArgumentError] for a thread that is no draft, and a
  /// [FormatException] for a pack that doesn't open, isn't the file its
  /// thread names, or is of another studyset.
  Future<DraftPack> draftPackOf(FeedbackThread thread) async {
    final (ref, studysetId) = switch (thread) {
      FeedbackThread(:final currentDraft?, :final studysetId?) => (
        currentDraft,
        studysetId,
      ),
      _ => throw ArgumentError.value(thread.threadId, 'thread', 'is no draft'),
    };
    final plain = await _assets.openWithoutRow(
      await _server.draftFile(thread.threadId, ref.pack),
      assetId: ref.pack,
      studysetId: studysetId,
    );
    if (plain == null || sha256.convert(plain).toString() != ref.sha256) {
      throw const FormatException('Not the draft its thread names.');
    }
    final pack = decodeDraftPack(plain);
    if (pack.studysetId != studysetId) {
      throw const FormatException('A draft of another studyset.');
    }
    return pack;
  }

  /// The threads within the shared space of the studyset [studysetId];
  /// none where it is in none.
  Future<List<FeedbackThread>> threadsInSpaceOf(String studysetId) async =>
      switch (await _envelopes.spaceOf(studysetId)) {
        final space? => await _server.threadsInSpace(space),
        null => const [],
      };

  /// The threads within the shared [space].
  Future<List<FeedbackThread>> threadsInSpace(String space) =>
      _server.threadsInSpace(space);

  /// Replies [body] in [thread]; within a shared space, sealed as its
  /// thread is.
  Future<void> reply(FeedbackThread thread, String body) =>
      _reply(thread, body);

  /// Records the draft [thread] accepted, [taken] of it (each item as
  /// `<kind>:<id in the pack>`), in a reply saying [body] (Halkyon's ADR
  /// 0065, D7): what was taken goes to its writer with the decision.
  Future<void> recordDraftAccepted(
    FeedbackThread thread, {
    required String body,
    required List<String> taken,
  }) async {
    await _reply(thread, body, taken: taken);
    await decide(thread, FeedbackDecision.accepted);
  }

  /// The file [assetId] the draft [thread] brings, fetched through it from
  /// its writer (D15) and opened with its studyset's key where that is
  /// private. Throws a [FormatException] where it doesn't open.
  Future<Uint8List> draftFileOf(FeedbackThread thread, String assetId) async {
    final studysetId =
        thread.studysetId ??
        (throw ArgumentError.value(thread.threadId, 'thread', 'is no draft'));
    return await _assets.openWithoutRow(
          await _server.draftFile(thread.threadId, assetId),
          assetId: assetId,
          studysetId: studysetId,
        ) ??
        (throw const FormatException("A draft's file that doesn't open."));
  }

  Future<void> _reply(
    FeedbackThread thread,
    String body, {
    DraftRef? draft,
    List<String>? taken,
  }) async {
    final payload = encodeMessagePayload(
      body.trim(),
      draft: draft,
      taken: taken,
    );
    if (thread case FeedbackThread(space: _?, :final studysetId?)) {
      final id = _envelopes.newId();
      final sealed = _envelopes.seal(
        payload,
        keyId: await _envelopes.keyToWriteIn(studysetId),
        table: 'feedback_message',
        id: id,
        bound: 'thread:${thread.threadId}',
      );
      await _write.insertMessage(
        thread.threadId,
        sealed.payload,
        id: id,
        keyId: sealed.keyId,
        nonce: sealed.nonce,
      );
      return;
    }
    await _write.insertMessage(thread.threadId, payload);
  }

  /// Records the author's [decision] on [thread]; within a shared space,
  /// in the space, where its Owner and Editors alone write.
  /// Accepted or declined, the files the suggestion brought leave its
  /// discussion (Halkyon's ADR 0071, A43): taken into the studyset, or not
  /// wanted, they would take the owner's room there for nothing. One
  /// declined and opened again is taken no more where it brought files.
  Future<void> decide(FeedbackThread thread, FeedbackDecision decision) async {
    await _write.insertDecision(thread.threadId, decision, space: thread.space);
    if (thread.space != null &&
        thread.files.any((file) => file.kept) &&
        (decision == FeedbackDecision.accepted ||
            decision == FeedbackDecision.declined)) {
      try {
        await _write.dropFiles(thread);
      } on Exception catch (error) {
        // the decision stands; the files stay until the discussion goes
        log("Dropping a suggestion's files failed", error: error);
      }
    }
  }

  /// Takes the suggestion [thread] into the author's own studyset: its
  /// content as a revision of their card, note or step (which they edit
  /// freely afterwards), the files it names among their files; and records
  /// it accepted, so that the next release credits its writer. Throws
  /// [SuggestionNotTaken] when what it is about is gone or can't be read.
  Future<void> accept(FeedbackThread thread) async {
    final proposed = thread.proposed;
    if (proposed == null) {
      throw SuggestionNotTaken();
    }
    if (thread.space != null) {
      await _acceptInSpace(thread, proposed);
      return;
    }
    // The writer's files as the author's own, in the item's studyset:
    // sealed with its key where it is private (ADR 0019).
    final kind = switch (thread.target.kind) {
      FeedbackTargetKind.card => ItemKind.card,
      FeedbackTargetKind.note => ItemKind.note,
      FeedbackTargetKind.step => ItemKind.step,
      FeedbackTargetKind.studyset ||
      FeedbackTargetKind.newCard ||
      FeedbackTargetKind.newNote => throw SuggestionNotTaken(),
    };
    final item = thread.target.item;
    // Whole `asset:` values alone are swapped, never text: the writer
    // chooses the ids (the reading of 22 Oct).
    final swaps = <String, String>{};
    for (final file in thread.files) {
      final own =
          await _assets.idInItem(file.sha256, kind: kind, itemId: item) ??
          await _assets.addToItem(
            await _server.file(thread.threadId, file.sha256),
            fileName: file.fileName.isEmpty ? file.sha256 : file.fileName,
            mimeType: file.mimeType,
            kind: kind,
            itemId: item,
          );
      swaps[file.assetId] = own;
    }
    final payload = payloadWithAssets(
      ByteData.sublistView(utf8.encode(jsonEncode(proposed))),
      swaps,
    );
    try {
      switch (thread.target.kind) {
        case FeedbackTargetKind.card:
          final card = await _cards.byId(item) ?? (throw SuggestionNotTaken());
          await _cards.saveEdit(
            card.id,
            decodeCardPayload(
              payload,
            ).withField(CardField.report, card.content.report),
            basedOn: card.heads,
          );
        case FeedbackTargetKind.note:
          final note = await _notes.byId(item) ?? (throw SuggestionNotTaken());
          await _notes.saveEdit(
            note.id,
            decodeNotePayload(payload),
            basedOn: note.heads,
          );
        case FeedbackTargetKind.step:
          final (:step, pathId: _) =
              await _paths.stepById(item) ?? (throw SuggestionNotTaken());
          await _paths.saveStep(
            step.id,
            decodeStepPayload(payload, step.kind),
            basedOn: step.heads,
          );
        case FeedbackTargetKind.studyset ||
            FeedbackTargetKind.newCard ||
            FeedbackTargetKind.newNote:
          throw SuggestionNotTaken();
      }
    } on FormatException {
      throw SuggestionNotTaken();
    }
    await decide(thread, FeedbackDecision.accepted);
  }

  /// [accept] within a shared space (D48): a change as a revision of the
  /// space's card, note or step, a new card or note into the studyset it
  /// names. The files it brought, kept in the studyset's discussion
  /// (Halkyon's ADR 0071, A43), become the studyset's, each checked against
  /// the hash it was named by; beyond those it names only the studyset's
  /// own, of its tree and where its members read them: one naming another's
  /// isn't taken, as a member could name a file of the person's they never
  /// saw.
  Future<void> _acceptInSpace(
    FeedbackThread thread,
    Map<String, Object?> proposed,
  ) async {
    final target = thread.target;
    final studysetId = switch (target.kind) {
      FeedbackTargetKind.newCard || FeedbackTargetKind.newNote => target.item,
      _ => thread.studysetId ?? (throw SuggestionNotTaken()),
    };
    final treeKey = switch (target.kind) {
      FeedbackTargetKind.card => await _assets.keyOfItem(
        ItemKind.card,
        target.item,
      ),
      FeedbackTargetKind.note => await _assets.keyOfItem(
        ItemKind.note,
        target.item,
      ),
      FeedbackTargetKind.step => await _assets.keyOfItem(
        ItemKind.step,
        target.item,
      ),
      FeedbackTargetKind.newCard ||
      FeedbackTargetKind.newNote => await _envelopes.keyToWriteIn(target.item),
      FeedbackTargetKind.studyset => throw SuggestionNotTaken(),
    };
    final itemKind = switch (target.kind) {
      FeedbackTargetKind.card => ItemKind.card,
      FeedbackTargetKind.note => ItemKind.note,
      FeedbackTargetKind.step => ItemKind.step,
      _ => null,
    };
    // Everything checked before anything is added: what it names beyond the
    // files it brought, then those, read and held to their hashes.
    final brought = {for (final file in thread.files) file.assetId};
    for (final assetId in assetIdsIn(proposed)) {
      if (!brought.contains(assetId) &&
          (!await _assets.exists(assetId) ||
              await _assets.keyIdOf(assetId) != treeKey ||
              !await _assets.isInStudyset(assetId, studysetId))) {
        throw SuggestionNotTaken();
      }
    }
    final read = <(FeedbackFile, Uint8List)>[];
    for (final file in thread.files) {
      if (!file.kept) {
        throw SuggestionNotTaken();
      }
      final Uint8List bytes;
      try {
        bytes = await _server.file(thread.threadId, file.sha256);
      } on FormatException {
        throw SuggestionNotTaken();
      }
      if (sha256.convert(bytes).toString() != file.sha256) {
        throw SuggestionNotTaken();
      }
      read.add((file, bytes));
    }
    // Whole `asset:` values alone are swapped, never text: the writer
    // chooses the ids (the reading of 22 Oct).
    final swaps = <String, String>{};
    for (final (file, bytes) in read) {
      final fileName = file.fileName.isEmpty ? file.sha256 : file.fileName;
      swaps[file.assetId] = switch (itemKind) {
        final kind? =>
          await _assets.idInItem(
                file.sha256,
                kind: kind,
                itemId: target.item,
                studysetId: studysetId,
              ) ??
              await _assets.addToItem(
                bytes,
                fileName: fileName,
                mimeType: file.mimeType,
                kind: kind,
                itemId: target.item,
                studysetId: studysetId,
              ),
        null =>
          await _assets.idOf(file.sha256, studysetId: studysetId) ??
              await _assets.add(
                bytes,
                fileName: fileName,
                mimeType: file.mimeType,
                studysetId: studysetId,
              ),
      };
    }
    final payload = payloadWithAssets(
      ByteData.sublistView(utf8.encode(jsonEncode(proposed))),
      swaps,
    );
    try {
      switch (target.kind) {
        case FeedbackTargetKind.newCard:
          await _cards.create(
            target.item,
            decodeCardPayload(payload),
            origin: thread.writer.agentOf == null
                ? suggestedCardOrigin
                : agentCardOrigin,
          );
        case FeedbackTargetKind.newNote:
          await _notes.create(target.item, decodeNotePayload(payload));
        case FeedbackTargetKind.card:
          final card =
              await _cards.byId(target.item) ?? (throw SuggestionNotTaken());
          await _cards.saveEdit(
            card.id,
            decodeCardPayload(
              payload,
            ).withField(CardField.report, card.content.report),
            basedOn: card.heads,
          );
        case FeedbackTargetKind.note:
          final note =
              await _notes.byId(target.item) ?? (throw SuggestionNotTaken());
          await _notes.saveEdit(
            note.id,
            decodeNotePayload(payload),
            basedOn: note.heads,
          );
        case FeedbackTargetKind.step:
          final (:step, pathId: _) =
              await _paths.stepById(target.item) ??
              (throw SuggestionNotTaken());
          await _paths.saveStep(
            step.id,
            decodeStepPayload(payload, step.kind),
            basedOn: step.heads,
          );
        case FeedbackTargetKind.studyset:
          throw SuggestionNotTaken();
      }
    } on FormatException {
      throw SuggestionNotTaken();
    }
    await decide(thread, FeedbackDecision.accepted);
  }

  /// The author's own item [target] names, as its payload's JSON, for a
  /// suggestion to show beside; null when it is gone or isn't one.
  Future<Map<String, Object?>?> currentOf(FeedbackTarget target) async =>
      switch (target.kind) {
        FeedbackTargetKind.card => switch (await _cards.byId(target.item)) {
          final card? => _json(encodeCardPayload(card.content)),
          null => null,
        },
        FeedbackTargetKind.note => switch (await _notes.byId(target.item)) {
          final note? => _json(encodeNotePayload(note.content)),
          null => null,
        },
        FeedbackTargetKind.step => switch (await _paths.stepById(
          target.item,
        )) {
          (:final step, pathId: _) => _json(encodeStepPayload(step.content)),
          null => null,
        },
        FeedbackTargetKind.studyset ||
        FeedbackTargetKind.newCard ||
        FeedbackTargetKind.newNote => null,
      };

  /// The threads on the published studyset [publicId] the person may see.
  Future<List<FeedbackThread>> threadsOf(String publicId) =>
      _server.threadsOf(publicId);

  /// The person's inbox: threads on their published studysets and those
  /// they wrote, the most recently active first.
  Future<List<FeedbackThread>> inbox() => _server.inbox();

  /// How many threads of the inbox have something new.
  Future<int> unseen() => _server.unseen();

  /// Records that the person has read [thread].
  Future<void> markSeen(FeedbackThread thread) =>
      _server.markSeen(thread.threadId);

  /// Keeps [person] from writing on the person's published studysets.
  Future<void> block(PublicPerson person) => _server.block(person.handle);

  /// Lets the person with [handle] write on them again.
  Future<void> unblock(String handle) => _server.unblock(handle);

  /// The handles of the people the person blocked.
  Future<List<String>> blockedPeople() => _server.blockedPeople();

  static Map<String, Object?> _json(ByteData payload) =>
      jsonDecode(utf8.decode(Uint8List.sublistView(payload)))
          as Map<String, Object?>;
}
