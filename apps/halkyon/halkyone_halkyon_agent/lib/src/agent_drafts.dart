import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:fractional_indexing_dart/fractional_indexing_dart.dart';
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_agent/src/agent_library.dart';
import 'package:halkyone_halkyon_agent/src/agent_writer.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/draft/data/draft_payload.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_step_payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_payload.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_payload.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:path/path.dart' as p;

/// Where the agent keeps its drafts between calls and runs (Halkyon's ADR
/// 0065, D9): one document per shared studyset, as [AgentDrafts] writes it.
abstract interface class DraftStore() {
  /// The draft of [studysetId]; null for none.
  Future<Map<String, Object?>?> read(String studysetId);

  /// Keeps [draft] as the draft of [studysetId].
  Future<void> write(String studysetId, Map<String, Object?> draft);

  /// Forgets the draft of [studysetId].
  Future<void> delete(String studysetId);
}

/// A [DraftStore] in memory, for tests.
final class MemoryDraftStore() implements DraftStore {
  /// The drafts kept, by studyset, as their JSON's text.
  final drafts = <String, String>{};

  @override
  Future<Map<String, Object?>?> read(String studysetId) async =>
      switch (drafts[studysetId]) {
        final String json => jsonDecode(json) as Map<String, Object?>,
        null => null,
      };

  @override
  Future<void> write(String studysetId, Map<String, Object?> draft) async =>
      drafts[studysetId] = jsonEncode(draft);

  @override
  Future<void> delete(String studysetId) async => drafts.remove(studysetId);
}

/// The agent's drafts of the studysets shared with it (Halkyon's ADR 0065,
/// D5, D8, D9): built on its own machine, nobody seeing them, in as many
/// calls as it needs; then packed and submitted whole as one suggestion,
/// which the studyset's Owner and Editors review; submitted again, revised
/// in the same thread. A draft holds new topics, cards, notes, paths and
/// their steps, PDFs and other files from the agent's machine, changes to
/// what exists (based on its revisions) and removals, all within the
/// studyset's tree. Every id it hands back is the item's in the draft or,
/// for one that exists, its own.
class AgentDrafts({
  required final AgentLibrary library,
  required final FeedbackRepository feedback,
  required final AssetRepository assets,
  required final DraftStore store,

  /// Reads a file on the agent's machine; refused as the model's error.
  final Future<Uint8List> Function(String path) readFile = _readLocal,

  /// A new item's id in the draft.
  final String Function() newId = generateUuid,
}) {
  /// The card types it writes: those whose parts are text alone.
  static const writableTypes = AgentLibrary.writableTypes;

  /// Starts an empty draft of the shared studyset [studysetId]; refused
  /// where one is open already.
  Future<Map<String, Object?>> start(String studysetId) async {
    library.sharedOne(await library.sharedById(), studysetId);
    if (await store.read(studysetId) != null) {
      throw AgentRefused(
        'A draft of $studysetId is open: show_draft shows it, '
        'discard_draft drops it.',
      );
    }
    await _save(_Draft(studysetId));
    return await show(studysetId);
  }

  /// Drops the draft of [studysetId]. What was submitted stays, for the
  /// deciders to decline.
  Future<Map<String, Object?>> discard(String studysetId) async {
    final draft = await _load(studysetId);
    await store.delete(studysetId);
    return {'discarded': true, 'submitted': ?draft.thread};
  }

  /// Adds a topic to the draft, in [parentId] (the studyset where none is
  /// given), or changes the topic [topicId]: one in the draft, one that
  /// exists, or the studyset itself. Returns its id.
  Future<String> topic(
    String studysetId, {
    String? topicId,
    String? parentId,
    String? title,
    String? tagline,
    String? introduction,
    String? license,
    String? licenseHolder,
    int? licenseYear,
    List<Object?>? bibliography,
  }) async {
    final draft = await _load(studysetId);
    final tree = await _tree(studysetId);
    StudysetContent changed(StudysetContent content) {
      final described = content.copyWith(
        title: title,
        description: introduction == null
            ? null
            : AgentLibrary.markdown(introduction),
      );
      final detailed = described.withDetails(
        secondaryTitle: tagline ?? described.secondaryTitle,
        license: license ?? described.license,
        licenseHolder: licenseHolder ?? described.licenseHolder,
        licenseYear: licenseYear ?? described.licenseYear,
      );
      return bibliography == null
          ? detailed
          : detailed.withBibliography(sourcesOf(bibliography));
    }

    if (topicId == null) {
      if (title == null || title.trim().isEmpty) {
        throw const AgentRefused('A new topic needs its title.');
      }
      final id = newId();
      draft.items.add(
        _New(
          kind: DraftItemKind.studyset,
          id: id,
          container: _container(draft, tree, parentId ?? studysetId),
          payload: _json(
            encodeStudysetPayload(changed(StudysetContent.titled(title))),
          ),
        ),
      );
      await _save(draft);
      return id;
    }
    _noMove(parentId, 'topic');
    if (draft.newOf(topicId, DraftItemKind.studyset) case final item?) {
      item.payload = _json(
        encodeStudysetPayload(
          changed(decodeStudysetPayload(_bytes(item.payload))),
        ),
      );
      await _save(draft);
      return topicId;
    }
    final existing =
        tree.studysets[topicId] ??
        (throw AgentRefused('No topic $topicId in $studysetId.'));
    final base = switch (draft.changeOf(topicId, DraftItemKind.studyset)) {
      DraftChange(:final payload?) => decodeStudysetPayload(_bytes(payload)),
      _ => existing.content,
    };
    draft.change(
      DraftItemKind.studyset,
      topicId,
      basedOn: const {},
      payload: _json(encodeStudysetPayload(changed(base))),
    );
    await _save(draft);
    return topicId;
  }

  /// Adds a card to the draft, in [topicId] (the studyset where none is
  /// given), of [type] (`frontBack` or `vocabulary`), or changes the card
  /// [cardId]: each part given replaces its own. Returns its id.
  Future<String> card(
    String studysetId, {
    String? cardId,
    String? topicId,
    String type = 'frontBack',
    String? front,
    String? back,
    String? reading,
    List<String>? meanings,
    List<String>? hints,
    String? explanation,
  }) async {
    final draft = await _load(studysetId);
    final tree = await _tree(studysetId);
    CardContent changed(CardContent content) => AgentLibrary.withParts(
      content,
      front: front,
      back: back,
      reading: reading,
      meanings: meanings,
      hints: hints,
      explanation: explanation,
    ).withField(CardField.report, null);

    if (cardId == null) {
      final cardType = CardType.values.where((t) => t.name == type).firstOrNull;
      if (cardType == null || !writableTypes.contains(cardType)) {
        throw AgentRefused(
          'Cards of type "$type" are written in the app; here frontBack or '
          'vocabulary.',
        );
      }
      if (front == null) {
        throw const AgentRefused('A new card needs its front.');
      }
      final id = newId();
      draft.items.add(
        _New(
          kind: DraftItemKind.card,
          id: id,
          container: _container(draft, tree, topicId ?? studysetId),
          payload: _json(
            encodeCardPayload(
              changed(
                CardContent(
                  type: cardType,
                  front: RichContent.empty(),
                  back: RichContent.empty(),
                ),
              ),
            ),
          ),
        ),
      );
      await _save(draft);
      return id;
    }
    _noMove(topicId, 'card');
    if (draft.newOf(cardId, DraftItemKind.card) case final item?) {
      item.payload = _json(
        encodeCardPayload(changed(decodeCardPayload(_bytes(item.payload)))),
      );
      await _save(draft);
      return cardId;
    }
    final (inStudyset, existing) = await library.cardOf(cardId);
    _inTree(tree, inStudyset, 'card $cardId');
    if (!writableTypes.contains(existing.content.type)) {
      throw AgentRefused(
        'A ${existing.content.type.name} card is changed in the app, not '
        'here.',
      );
    }
    final base = switch (draft.changeOf(cardId, DraftItemKind.card)) {
      DraftChange(:final payload?) => decodeCardPayload(_bytes(payload)),
      _ => existing.content,
    };
    draft.change(
      DraftItemKind.card,
      cardId,
      basedOn: existing.heads,
      payload: _json(encodeCardPayload(changed(base))),
    );
    await _save(draft);
    return cardId;
  }

  /// Adds a note to the draft, in [topicId] (the studyset where none is
  /// given), or changes the note [noteId]. Returns its id.
  Future<String> note(
    String studysetId, {
    String? noteId,
    String? topicId,
    String? title,
    String? body,
  }) async {
    final draft = await _load(studysetId);
    final tree = await _tree(studysetId);
    NoteContent changed(NoteContent content) {
      final titled = title == null
          ? content
          : content.withField(NoteField.title, title);
      return body == null
          ? titled
          : titled.withField(NoteField.body, AgentLibrary.markdown(body));
    }

    if (noteId == null) {
      if (title == null) {
        throw const AgentRefused('A new note needs its title.');
      }
      final id = newId();
      draft.items.add(
        _New(
          kind: DraftItemKind.note,
          id: id,
          container: _container(draft, tree, topicId ?? studysetId),
          payload: _json(
            encodeNotePayload(
              changed(NoteContent(title: title, body: RichContent.empty())),
            ),
          ),
        ),
      );
      await _save(draft);
      return id;
    }
    _noMove(topicId, 'note');
    if (draft.newOf(noteId, DraftItemKind.note) case final item?) {
      item.payload = _json(
        encodeNotePayload(changed(decodeNotePayload(_bytes(item.payload)))),
      );
      await _save(draft);
      return noteId;
    }
    final (inStudyset, existing) = await library.noteOf(noteId);
    _inTree(tree, inStudyset, 'note $noteId');
    final base = switch (draft.changeOf(noteId, DraftItemKind.note)) {
      DraftChange(:final payload?) => decodeNotePayload(_bytes(payload)),
      _ => existing.content,
    };
    draft.change(
      DraftItemKind.note,
      noteId,
      basedOn: existing.heads,
      payload: _json(encodeNotePayload(changed(base))),
    );
    await _save(draft);
    return noteId;
  }

  /// Adds a learning path to the draft, in [topicId] (the studyset where
  /// none is given), or changes the path [pathId]. Returns its id.
  Future<String> path(
    String studysetId, {
    String? pathId,
    String? topicId,
    String? title,
    String? tagline,
    String? description,
  }) async {
    final draft = await _load(studysetId);
    final tree = await _tree(studysetId);
    LearningPathContent changed(LearningPathContent content) =>
        LearningPathContent(
          title: title ?? content.title,
          secondaryTitle: tagline ?? content.secondaryTitle,
          description: description == null
              ? content.description
              : AgentLibrary.markdown(description),
          published: content.published,
        );

    if (pathId == null) {
      if (title == null) {
        throw const AgentRefused('A new path needs its title.');
      }
      final id = newId();
      draft.items.add(
        _New(
          kind: DraftItemKind.path,
          id: id,
          container: _container(draft, tree, topicId ?? studysetId),
          payload: _json(
            encodeLearningPathPayload(
              changed(LearningPathContent.titled(title)),
            ),
          ),
        ),
      );
      await _save(draft);
      return id;
    }
    _noMove(topicId, 'path');
    if (draft.newOf(pathId, DraftItemKind.path) case final item?) {
      item.payload = _json(
        encodeLearningPathPayload(
          changed(decodeLearningPathPayload(_bytes(item.payload))),
        ),
      );
      await _save(draft);
      return pathId;
    }
    final existing = await _pathOf(tree, pathId);
    final base = switch (draft.changeOf(pathId, DraftItemKind.path)) {
      DraftChange(:final payload?) => decodeLearningPathPayload(
        _bytes(payload),
      ),
      _ => existing.path.content,
    };
    draft.change(
      DraftItemKind.path,
      pathId,
      basedOn: const {},
      payload: _json(encodeLearningPathPayload(changed(base))),
    );
    await _save(draft);
    return pathId;
  }

  /// Adds a step of [kind] to the path [pathId] (one in the draft or one
  /// that exists), or changes the step [stepId]; its [exercise] as
  /// `read_studyset` reads one. Returns its id.
  Future<String> step(
    String studysetId, {
    String? stepId,
    String? pathId,
    String? kind,
    String? title,
    String? body,
    Map<String, Object?>? exercise,
    String? rightFeedback,
    String? wrongFeedback,
    List<Object?>? sources,
  }) async {
    final draft = await _load(studysetId);
    final tree = await _tree(studysetId);
    StepContent changed(StepContent content, StepKind stepKind) => stepWith(
      content,
      stepKind,
      title: title,
      body: body,
      exercise: exercise,
      rightFeedback: rightFeedback,
      wrongFeedback: wrongFeedback,
      sources: sources,
    );

    if (stepId == null) {
      final stepKind =
          StepKind.values.where((k) => k.name == kind).firstOrNull ??
          (throw AgentRefused(
            'A step is of a kind: '
            '${StepKind.values.map((k) => k.name).join(', ')}.',
          ));
      final path =
          pathId ?? (throw const AgentRefused('A new step needs its path.'));
      if (draft.newOf(path, DraftItemKind.path) == null) {
        await _pathOf(tree, path);
      }
      final id = newId();
      draft.items.add(
        _New(
          kind: DraftItemKind.step,
          id: id,
          container: path,
          stepKind: stepKind.name,
          payload: _json(
            encodeStepPayload(changed(StepContent.empty(stepKind), stepKind)),
          ),
        ),
      );
      await _save(draft);
      return id;
    }
    _noMove(pathId, 'step');
    if (draft.newOf(stepId, DraftItemKind.step) case final item?) {
      final stepKind = StepKind.values.byName(item.stepKind!);
      _sameKind(kind, stepKind);
      item.payload = _json(
        encodeStepPayload(
          changed(decodeStepPayload(_bytes(item.payload), stepKind), stepKind),
        ),
      );
      await _save(draft);
      return stepId;
    }
    final (:step, pathId: inPath) =
        await library.paths.stepById(stepId) ??
        (throw AgentRefused('No step $stepId in $studysetId.'));
    await _pathOf(tree, inPath);
    _sameKind(kind, step.kind);
    final base = switch (draft.changeOf(stepId, DraftItemKind.step)) {
      DraftChange(:final payload?) => decodeStepPayload(
        _bytes(payload),
        step.kind,
      ),
      _ => step.content,
    };
    draft.change(
      DraftItemKind.step,
      stepId,
      basedOn: step.heads,
      payload: _json(encodeStepPayload(changed(base, step.kind))),
    );
    await _save(draft);
    return stepId;
  }

  /// Adds the file at [path] on the agent's machine to the draft: a PDF as
  /// a new source in [topicId] (the studyset where none is given) titled
  /// [title]; any other file to be named in Markdown, as the result says.
  /// It is read and uploaded as the draft is submitted (D11).
  Future<Map<String, Object?>> file(
    String studysetId, {
    required String path,
    String? topicId,
    String? title,
  }) async {
    final draft = await _load(studysetId);
    final tree = await _tree(studysetId);
    final fileName = p.basename(path);
    final mimeType =
        _mediaTypes[p.extension(path).toLowerCase()] ??
        (throw AgentRefused(
          'A file of ${_mediaTypes.keys.join(', ')}; not $fileName.',
        ));
    final bytes = await readFile(path);
    final limit = await assets.maxBytesOf(mimeType);
    if (bytes.isEmpty || bytes.length > limit) {
      throw AgentRefused(
        '$fileName is ${bytes.length} bytes; the instance takes 1 to $limit.',
      );
    }
    final fileId = newId();
    draft.files[fileId] = {
      'path': path,
      'mimeType': mimeType,
      'fileName': fileName,
      'byteSize': bytes.length,
    };
    if (mimeType != AssetRepository.pdfMediaType) {
      await _save(draft);
      return {
        'file': fileId,
        'markdown': '![${title ?? fileName}](asset:$fileId)',
      };
    }
    final id = newId();
    draft.items.add(
      _New(
        kind: DraftItemKind.pdf,
        id: id,
        container: _container(draft, tree, topicId ?? studysetId),
        payload: _json(
          encodePdfSourcePayload(
            PdfSourceContent(
              title: title ?? p.basenameWithoutExtension(path),
              fileName: fileName,
              assetId: fileId,
            ),
          ),
        ),
      ),
    );
    await _save(draft);
    return {'id': id, 'file': fileId};
  }

  /// Removes [id], an item of [kind] (`studyset` for a topic): one in the
  /// draft goes, with what it holds; one that exists is proposed for
  /// removal, any change of it dropped.
  Future<void> remove(String studysetId, String kind, String id) async {
    final draft = await _load(studysetId);
    final itemKind = _kindOf(kind);
    if (draft.newOf(id, itemKind) != null) {
      draft.removeNew(id);
      await _save(draft);
      return;
    }
    await _exists(await _tree(studysetId), itemKind, id);
    if (id == studysetId) {
      throw const AgentRefused("The studyset itself isn't removed by a draft.");
    }
    draft.changes.removeWhere((c) => c.kind == itemKind && c.id == id);
    if (!draft.removals.any((r) => r.kind == itemKind && r.id == id)) {
      draft.removals.add(DraftRemoval(kind: itemKind, id: id));
    }
    await _save(draft);
  }

  /// Moves [id], an item of [kind], into [topicId]: a topic, card, note,
  /// path or PDF in the draft, with what it holds; a topic or card that
  /// exists, as a change (the app moves nothing else into another topic).
  Future<void> move(
    String studysetId,
    String kind,
    String id, {
    required String topicId,
  }) async {
    final draft = await _load(studysetId);
    final tree = await _tree(studysetId);
    final itemKind = _kindOf(kind);
    if (itemKind == DraftItemKind.step) {
      throw const AgentRefused('Steps are moved in the app.');
    }
    final container = _container(draft, tree, topicId);
    if (itemKind == DraftItemKind.studyset &&
        (container == id || draft.isWithin(container, id))) {
      throw const AgentRefused("A topic doesn't go into itself.");
    }
    if (draft.newOf(id, itemKind) case final item?) {
      item.container = container;
      await _save(draft);
      return;
    }
    // The app moves only flashcards and topics into another topic.
    if (itemKind != DraftItemKind.card && itemKind != DraftItemKind.studyset) {
      throw AgentRefused(
        'A ${itemKind.name} that exists stays in its topic: only flashcards '
        'and topics move into another.',
      );
    }
    if (id == studysetId) {
      throw const AgentRefused("The studyset itself doesn't move.");
    }
    final basedOn = await _exists(tree, itemKind, id);
    draft.change(itemKind, id, basedOn: basedOn, container: container);
    await _save(draft);
  }

  /// The draft of [studysetId] as the model reads it: what it holds, and
  /// whether it was submitted.
  Future<Map<String, Object?>> show(String studysetId) async {
    final draft = await _load(studysetId);
    final pack = await _pack(draft);
    return {
      'studyset': studysetId,
      'summary': DraftSummary.of(pack).toJson(),
      'new': [
        for (final item in draft.items)
          {
            'kind': item.kind.name,
            'id': item.id,
            'in': item.container,
            'title': ?_titleOf(item),
          },
      ],
      'changed': [
        for (final change in draft.changes)
          {
            'kind': change.kind.name,
            'id': change.id,
            'moved to': ?change.container,
            'content': change.payload != null,
          },
      ],
      'removed': [
        for (final removal in draft.removals)
          {'kind': removal.kind.name, 'id': removal.id},
      ],
      'files': [
        for (final MapEntry(key: id, :value) in draft.files.entries)
          {'file': id, 'name': value['fileName'], 'bytes': value['byteSize']},
      ],
      'submitted': ?draft.thread,
    };
  }

  /// What the draft of [studysetId] holds and whether it was submitted, as
  /// `read_studyset` says; null where there is none.
  Future<Map<String, Object?>?> summaryOf(String studysetId) async {
    if (await store.read(studysetId) == null) {
      return null;
    }
    final shown = await show(studysetId);
    return {'summary': shown['summary'], 'submitted': ?shown['submitted']};
  }

  /// The draft of [studysetId] as it would be packed now, its files named
  /// by their ids in the draft.
  Future<DraftPack> pack(String studysetId) async =>
      await _pack(await _load(studysetId));

  /// Submits the draft of [studysetId], saying [message]: its files read
  /// and added as the studyset's, then the pack, in a new thread, or in
  /// the thread it was submitted in before as a revision (D8), the files
  /// the earlier version alone named freed. The draft stays, to be revised.
  Future<Map<String, Object?>> submit(
    String studysetId, {
    required String message,
  }) async {
    final draft = await _load(studysetId);
    final revising = draft.thread != null;
    final named = jsonEncode([
      for (final item in draft.items) item.payload,
      for (final change in draft.changes) ?change.payload,
    ]);
    final uploaded = <String, String>{};
    final index = <String, Object?>{};
    for (final MapEntry(key: fileId, value: file) in draft.files.entries) {
      if (!named.contains(fileId)) {
        continue;
      }
      final bytes = await readFile(file['path']! as String);
      final assetId = uploaded[fileId] = await assets.add(
        bytes,
        fileName: file['fileName']! as String,
        mimeType: file['mimeType']! as String,
        studysetId: studysetId,
      );
      index[assetId] = {
        'sha256': sha256.convert(bytes).toString(),
        'mimeType': file['mimeType'],
        'byteSize': bytes.length,
        'payload': {'fileName': file['fileName']},
      };
    }
    final pack = await _pack(draft, uploaded: uploaded, index: index);
    final DraftRef sent;
    final String threadId;
    if (draft.thread case final submitted?) {
      final thread =
          (await feedback.threadsInSpaceOf(
            studysetId,
          )).where((t) => t.threadId == submitted).firstOrNull ??
          (throw AgentRefused(
            'The draft submitted as $submitted is gone; discard_draft and '
            'start anew.',
          ));
      sent = await feedback.reviseDraftInSpace(thread, pack, body: message);
      threadId = submitted;
    } else {
      final submittedNow = await feedback.submitDraftInSpace(
        pack,
        body: message,
      );
      sent = submittedNow.draft;
      threadId = submittedNow.threadId;
    }
    final now = {sent.pack, ...sent.files};
    for (final earlier in draft.sent) {
      if (!now.contains(earlier)) {
        await assets.delete(earlier);
      }
    }
    draft
      ..thread = threadId
      ..sent = now.toList();
    await _save(draft);
    return {
      'thread': threadId,
      'revised': revising,
      'summary': sent.summary.toJson(),
    };
  }

  /// [draft] packed: its new items laid out below its studyset as a
  /// release lays them out, in the order they were added, the files named
  /// as [uploaded] says where it does, with [index] as their `files.json`.
  Future<DraftPack> _pack(
    _Draft draft, {
    Map<String, String> uploaded = const {},
    Map<String, Object?> index = const {},
  }) async {
    final root = draft.studysetId;
    final newById = {for (final item in draft.items) item.id: item};
    // The studyset of each path that exists, for its new steps' folders.
    final pathStudysets = <String, String>{};
    Future<String> folderOfPath(String pathId) async {
      if (newById[pathId] case final path?) {
        return '${_folder(path.container, root, newById)}paths/$pathId/';
      }
      final studyset = pathStudysets[pathId] ??= (await _pathOf(
        await _tree(root),
        pathId,
      )).studysetId;
      return '${_folder(studyset, root, newById)}paths/$pathId/';
    }

    final positions = <String, String?>{};
    final items = <String, Map<String, Object?>>{};
    for (final item in draft.items) {
      final folder = _folder(item.container, root, newById);
      final path = switch (item.kind) {
        DraftItemKind.studyset => '$folder${item.id}/studyset.json',
        DraftItemKind.card => '${folder}cards/${item.id}.json',
        DraftItemKind.note => '${folder}notes/${item.id}.json',
        DraftItemKind.pdf => '${folder}pdfs/${item.id}.json',
        DraftItemKind.path => '${folder}paths/${item.id}/path.json',
        DraftItemKind.step =>
          '${await folderOfPath(item.container)}steps/${item.id}.json',
      };
      final position = FractionalIndexing.generateKeyBetween(
        positions[item.container],
        null,
      );
      positions[item.container] = position;
      items[path] = {
        'id': item.id,
        'position': position,
        'payload': item.payload,
        'stepKind': ?item.stepKind,
      };
    }
    if (index.isNotEmpty) {
      items['files.json'] = index;
    }
    // The files by the asset rows they have now, wherever content names
    // them: `asset:<id>` in rich text, a PDF's `asset`.
    Map<String, Object?> named(Map<String, Object?> json) {
      var text = jsonEncode(json);
      for (final MapEntry(key: fileId, value: assetId) in uploaded.entries) {
        text = text.replaceAll(fileId, assetId);
      }
      return jsonDecode(text) as Map<String, Object?>;
    }

    return DraftPack(
      studysetId: root,
      items: named(items).map(
        (path, item) => MapEntry(path, item! as Map<String, Object?>),
      ),
      changes: [
        for (final change in draft.changes)
          DraftChange(
            kind: change.kind,
            id: change.id,
            basedOn: change.basedOn,
            payload: switch (change.payload) {
              final payload? => named(payload),
              null => null,
            },
            container: change.container,
            position: change.position,
          ),
      ],
      removals: [...draft.removals],
    );
  }

  /// The folder of a new item in [container] below [root]: none for the
  /// studyset itself, a topic that exists by its id, a new one within its
  /// own container's.
  static String _folder(
    String container,
    String root,
    Map<String, _New> newById,
  ) {
    if (container == root) {
      return '';
    }
    if (newById[container] case final topic?) {
      return '${_folder(topic.container, root, newById)}$container/';
    }
    return '$container/';
  }

  Future<_Draft> _load(String studysetId) async => switch (await store.read(
    studysetId,
  )) {
    final Map<String, Object?> json => _Draft.fromJson(studysetId, json),
    null => throw AgentRefused(
      'No draft of $studysetId: start_draft starts one.',
    ),
  };

  Future<void> _save(_Draft draft) =>
      store.write(draft.studysetId, draft.toJson());

  /// The studyset [studysetId] shared with it and its topics.
  Future<_Tree> _tree(String studysetId) async {
    final shared = await library.sharedById();
    library.sharedOne(shared, studysetId);
    return _Tree(studysetId, {
      for (final id in [studysetId, ...library.topicsOf(studysetId, shared)])
        id: shared[id]!,
    });
  }

  /// [id] as a new item's container: the studyset, a topic of it, or a
  /// topic new in [draft].
  static String _container(_Draft draft, _Tree tree, String id) {
    if (tree.studysets.containsKey(id) ||
        draft.newOf(id, DraftItemKind.studyset) != null) {
      return id;
    }
    throw AgentRefused('No topic $id in ${tree.root} or its draft.');
  }

  static void _inTree(_Tree tree, String studysetId, String what) {
    if (!tree.studysets.containsKey(studysetId)) {
      throw AgentRefused('No $what in ${tree.root}.');
    }
  }

  Future<({String studysetId, LearningPath path})> _pathOf(
    _Tree tree,
    String pathId,
  ) async {
    for (final studysetId in tree.studysets.keys) {
      for (final path in await library.paths.pathsOf(studysetId)) {
        if (path.id == pathId) {
          return (studysetId: studysetId, path: path);
        }
      }
    }
    throw AgentRefused('No path $pathId in ${tree.root}.');
  }

  /// The revisions of [id], an item of [kind] that exists in [tree];
  /// refused for one that doesn't.
  Future<Set<String>> _exists(_Tree tree, DraftItemKind kind, String id) async {
    switch (kind) {
      case DraftItemKind.studyset:
        if (!tree.studysets.containsKey(id)) {
          throw AgentRefused('No topic $id in ${tree.root}.');
        }
        return const {};
      case DraftItemKind.card:
        final (inStudyset, card) = await library.cardOf(id);
        _inTree(tree, inStudyset, 'card $id');
        return card.heads;
      case DraftItemKind.note:
        final (inStudyset, note) = await library.noteOf(id);
        _inTree(tree, inStudyset, 'note $id');
        return note.heads;
      case DraftItemKind.path:
        await _pathOf(tree, id);
        return const {};
      case DraftItemKind.step:
        final (:step, :pathId) =
            await library.paths.stepById(id) ??
            (throw AgentRefused('No step $id in ${tree.root}.'));
        await _pathOf(tree, pathId);
        return step.heads;
      case DraftItemKind.pdf:
        throw const AgentRefused('PDFs that exist are removed in the app.');
    }
  }

  static DraftItemKind _kindOf(String kind) =>
      DraftItemKind.values.asNameMap()[kind == 'topic' ? 'studyset' : kind] ??
      (throw AgentRefused(
        'A kind of item: topic, card, note, path, step or pdf; not $kind.',
      ));

  static void _noMove(String? container, String what) {
    if (container != null) {
      throw AgentRefused('A $what is moved with draft_move.');
    }
  }

  static void _sameKind(String? kind, StepKind stepKind) {
    if (kind != null && kind != stepKind.name) {
      throw AgentRefused('The step is a ${stepKind.name} step.');
    }
  }

  static String? _titleOf(_New item) => switch (item.payload) {
    {'title': final String title} => title,
    _ => null,
  };

  static Map<String, Object?> _json(ByteData payload) =>
      jsonDecode(utf8.decode(Uint8List.sublistView(payload)))
          as Map<String, Object?>;

  static ByteData _bytes(Map<String, Object?> json) =>
      ByteData.sublistView(utf8.encode(jsonEncode(json)));

  static Future<Uint8List> _readLocal(String path) async {
    try {
      return await File(path).readAsBytes();
    } on FileSystemException catch (error) {
      throw AgentRefused("Can't read $path: ${error.message}.");
    }
  }

  /// The kinds of file a draft brings, by their extension.
  static const _mediaTypes = {
    '.pdf': AssetRepository.pdfMediaType,
    '.png': 'image/png',
    '.jpg': 'image/jpeg',
    '.jpeg': 'image/jpeg',
    '.gif': 'image/gif',
    '.webp': 'image/webp',
    '.svg': 'image/svg+xml',
    '.mp3': 'audio/mpeg',
    '.m4a': 'audio/mp4',
    '.ogg': 'audio/ogg',
    '.wav': 'audio/wav',
  };
}

/// The studyset a draft is of, and its topics, as shared with the agent.
final class _Tree(final String root, final Map<String, Studyset> studysets);

/// A new item of a draft, its [container] a studyset's id (a path's for a
/// step).
final class _New({
  required final DraftItemKind kind,
  required final String id,
  required var String container,
  required var Map<String, Object?> payload,
  final String? stepKind,
}) {
  factory fromJson(Map<String, Object?> json) => _New(
    kind: DraftItemKind.values.byName(json['kind']! as String),
    id: json['id']! as String,
    container: json['container']! as String,
    payload: json['payload']! as Map<String, Object?>,
    stepKind: json['stepKind'] as String?,
  );

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'id': id,
    'container': container,
    'payload': payload,
    'stepKind': ?stepKind,
  };
}

/// A draft as the agent keeps it: its new items in the order they were
/// added, its changes and removals, the files it brings by their ids in
/// it, and once submitted, its thread and what that names.
final class _Draft(final String studysetId) {
  factory fromJson(String studysetId, Map<String, Object?> json) {
    final edits = decodeDraftPack(
      utf8.encode(
        jsonEncode(
          json['edits'] ??
              {
                'schemaVersion': draftSchemaVersion,
                'studyset': studysetId,
              },
        ),
      ),
    );
    return _Draft(studysetId)
      ..items.addAll([
        for (final item in json['items'] as List<Object?>? ?? const [])
          _New.fromJson(item! as Map<String, Object?>),
      ])
      ..changes.addAll(edits.changes)
      ..removals.addAll(edits.removals)
      ..files.addAll({
        for (final MapEntry(:key, :value)
            in (json['files'] as Map<String, Object?>? ?? const {}).entries)
          key: value! as Map<String, Object?>,
      })
      ..thread = json['thread'] as String?
      ..sent = [
        for (final id in json['sent'] as List<Object?>? ?? const [])
          id! as String,
      ];
  }

  final items = <_New>[];
  final changes = <DraftChange>[];
  final removals = <DraftRemoval>[];
  final files = <String, Map<String, Object?>>{};
  String? thread;
  List<String> sent = const [];

  Map<String, Object?> toJson() => {
    'items': [for (final item in items) item.toJson()],
    'edits': jsonDecode(
      utf8.decode(
        encodeDraftPack(
          DraftPack(
            studysetId: studysetId,
            changes: changes,
            removals: removals,
          ),
        ),
      ),
    ),
    'files': files,
    'thread': ?thread,
    'sent': sent,
  };

  /// The new item [id] of [kind]; null where it isn't one.
  _New? newOf(String id, DraftItemKind kind) =>
      items.where((item) => item.id == id && item.kind == kind).firstOrNull;

  /// Whether [id] is [ancestor] or within it, among the new topics.
  bool isWithin(String id, String ancestor) {
    var current = items.where((item) => item.id == id).firstOrNull;
    while (current != null) {
      if (current.container == ancestor) {
        return true;
      }
      final container = current.container;
      current = items.where((item) => item.id == container).firstOrNull;
    }
    return false;
  }

  /// Removes the new item [id] and what it holds, at any depth.
  void removeNew(String id) {
    final gone = {id};
    var grew = true;
    while (grew) {
      grew = false;
      for (final item in items) {
        if (gone.contains(item.container) && gone.add(item.id)) {
          grew = true;
        }
      }
    }
    items.removeWhere((item) => gone.contains(item.id));
    // A move into what went goes too.
    changes.removeWhere(
      (change) => change.container != null && gone.contains(change.container),
    );
  }

  /// The change of [id] of [kind]; null for none.
  DraftChange? changeOf(String id, DraftItemKind kind) => changes
      .where((change) => change.id == id && change.kind == kind)
      .firstOrNull;

  /// Records a change of [id], replacing an earlier one's content and
  /// keeping its move, or the other way round.
  void change(
    DraftItemKind kind,
    String id, {
    required Set<String> basedOn,
    Map<String, Object?>? payload,
    String? container,
  }) {
    final earlier = changeOf(id, kind);
    changes
      ..remove(earlier)
      ..add(
        DraftChange(
          kind: kind,
          id: id,
          basedOn: earlier?.basedOn ?? basedOn,
          payload: payload ?? earlier?.payload,
          container: container ?? earlier?.container,
        ),
      );
    removals.removeWhere((removal) => removal.kind == kind && removal.id == id);
  }
}
