import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_repository.dart';
import 'package:halkyone_halkyon_core/feature/feedback/model/feedback.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_step_payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/practice_item.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';

/// Why the agent did nothing: a studyset not shared with it, an item it
/// can't find there, or what it was asked for isn't something it does.
/// Said to the model as the tool's error.
final class const AgentRefused(
  /// What to tell the model.
  final String message,
) implements Exception {
  @override
  String toString() => message;
}

/// What the agent reads and suggests (Halkyon's ADR 0044, D7, D10, D51),
/// on Halkyon's repositories as the app has them: only the studysets shared
/// with it, their rich text as Markdown both ways (ADR 0065, D10); every
/// change here a suggestion in the studyset's space; where the agent is an
/// Editor, `AgentWriter` writes, naming the versions read here. What it hands back is
/// JSON, for the model to read.
class AgentLibrary({
  required final StudysetRepository studysets,
  required final CardRepository cards,
  required final NoteRepository notes,
  required final LearningPathRepository paths,

  /// The practice environments and scenarios (ADR 0082).
  required final PracticeRepository practice,

  /// Where its suggestions go: the studyset's discussion (Halkyon's ADR
  /// 0073, A4).
  required final FeedbackRepository feedback,

  /// Its PDFs and web sources, listed as it reads a studyset (ADR 0065, D9).
  required final PdfSourceRepository pdfs,
}) {
  /// The card types it writes: those whose parts are text alone.
  static const writableTypes = {CardType.frontBack, CardType.vocabulary};

  /// The studysets shared with it, not deleted, each with its parent, its
  /// role and how many cards and notes it holds.
  Future<List<Map<String, Object?>>> sharedStudysets() async {
    final shared = await sharedById();
    final listed = <Map<String, Object?>>[];
    for (final studyset in shared.values) {
      listed.add({
        'id': studyset.id,
        'title': studyset.content.title,
        'parent': shared.containsKey(studyset.parentId)
            ? studyset.parentId
            : null,
        'role': studyset.viewOnly ? 'viewer' : 'editor',
        if (studyset.isLocked) 'locked': true,
        'cards': (await cards.cardsOf(studyset.id)).length,
        'notes': (await notes.notesOf(studyset.id)).length,
      });
    }
    return listed;
  }

  /// The studyset [id] whole: its title and tagline, its introduction,
  /// licence and bibliography, its topics, cards, notes and learning paths
  /// with their steps, rich text as Markdown. Refused for one not shared
  /// with it.
  Future<Map<String, Object?>> studyset(String id) async {
    final shared = await sharedById();
    final studyset = sharedOne(shared, id);
    final content = studyset.content;
    // only who may change it needs to say what they read
    Map<String, Object?> version(String version) =>
        studyset.viewOnly ? const {} : {'version': version};
    final environments = await practice.environmentsOf(id);
    final scenarios = await practice.scenariosOf(id);
    return {
      'id': studyset.id,
      ...version(versionOfStudyset(content)),
      'title': content.title,
      if (content.secondaryTitle case final tagline? when tagline.isNotEmpty)
        'tagline': tagline,
      if (!content.description.isBlank)
        'introduction': RichMarkdown.write(content.description),
      // a topic without a colour takes that of the studyset above it
      'subject': ?content.subject,
      'color': ?content.colorName,
      if (content.license case final license?)
        'license': {
          'license': license,
          'holder': ?content.licenseHolder,
          'year': ?content.licenseYear,
        },
      if (content.bibliography.isNotEmpty)
        'bibliography': [
          for (final source in content.bibliography) source.toJson(),
        ],
      'role': studyset.viewOnly ? 'viewer' : 'editor',
      if (studyset.isLocked) 'locked': true,
      'topics': [
        for (final topic in shared.values)
          if (topic.parentId == id)
            {'id': topic.id, 'title': topic.content.title},
      ],
      'cards': [
        for (final card in await cards.cardsOf(id))
          {..._cardJson(card), ...version(versionOf(card.heads))},
      ],
      'notes': [
        for (final note in await notes.notesOf(id))
          {..._noteJson(note), ...version(versionOf(note.heads))},
      ],
      if (environments.isNotEmpty)
        'environments': [
          for (final environment in environments)
            {
              ..._environmentJson(environment),
              ...version(versionOf(environment.heads)),
            },
        ],
      if (scenarios.isNotEmpty)
        'scenarios': [
          for (final scenario in scenarios)
            {
              ..._scenarioJson(scenario),
              ...version(versionOf(scenario.heads)),
            },
        ],
      'files': [
        for (final source in await pdfs.sourcesOf(id))
          {
            'id': source.id,
            'title': source.content.title,
            'kind': source.content.kind.name,
            if (source.content.fileName.isNotEmpty)
              'fileName': source.content.fileName,
            'pages': ?source.content.pageCount,
            'address': ?source.content.address,
          },
      ],
      'paths': [
        for (final path in await paths.pathsOf(id))
          {
            'id': path.id,
            ...version(versionOfPath(path.content)),
            'title': path.content.title,
            if (path.content.secondaryTitle case final tagline?
                when tagline.isNotEmpty)
              'tagline': tagline,
            if (!path.content.description.isBlank)
              'description': RichMarkdown.write(path.content.description),
            'steps': [
              for (final step in await paths.stepsOf(path.id))
                {
                  'id': step.id,
                  ...version(versionOf(step.heads)),
                  'kind': step.kind.name,
                  if (step.content.title.isNotEmpty)
                    'title': step.content.title,
                  if (!step.content.body.isBlank)
                    'body': RichMarkdown.write(step.content.body),
                  if (step.content.exercise case final exercise?)
                    'exercise': exerciseToJson(exercise),
                  if (!step.content.rightFeedback.isBlank)
                    'rightFeedback': RichMarkdown.write(
                      step.content.rightFeedback,
                    ),
                  if (!step.content.wrongFeedback.isBlank)
                    'wrongFeedback': RichMarkdown.write(
                      step.content.wrongFeedback,
                    ),
                  if (step.content.sources.isNotEmpty)
                    'sources': [
                      for (final source in step.content.sources)
                        source.toJson(),
                    ],
                },
            ],
          },
      ],
    };
  }

  /// The shared cards whose text holds [query], whatever its case, within
  /// [studysetId] and its topics where given.
  Future<List<Map<String, Object?>>> search(
    String query, {
    String? studysetId,
  }) async {
    final shared = await sharedById();
    final within = studysetId == null
        ? shared.keys.toList()
        : [
            sharedOne(shared, studysetId).id,
            ...topicsOf(studysetId, shared),
          ];
    final needle = query.toLowerCase();
    return [
      for (final id in within)
        for (final card in await cards.cardsOf(id))
          if (_textOf(card.content).toLowerCase().contains(needle))
            {..._cardJson(card), 'studyset': id},
    ];
  }

  /// Suggests a change to the card [cardId]: each part given replaces the
  /// card's, the rest kept.
  Future<void> suggestCardChange(
    String cardId, {
    required String message,
    String? front,
    String? back,
    String? reading,
    List<String>? meanings,
    List<String>? hints,
    String? explanation,
  }) async {
    final (studysetId, card) = await cardOf(cardId);
    if (!writableTypes.contains(card.content.type)) {
      throw AgentRefused(
        'A ${card.content.type.name} card is changed in the app, not here.',
      );
    }
    await feedback.suggestCardInSpace(
      withParts(
        card.content,
        front: front,
        back: back,
        reading: reading,
        meanings: meanings,
        hints: hints,
        explanation: explanation,
      ),
      studysetId: studysetId,
      cardId: cardId,
      body: message,
    );
  }

  /// Suggests a new card for the studyset [studysetId], of [type]
  /// (`frontBack` or `vocabulary`).
  Future<void> suggestNewCard(
    String studysetId, {
    required String front,
    required String message,
    String type = 'frontBack',
    String back = '',
    String reading = '',
    List<String> meanings = const [],
    List<String> hints = const [],
    String? explanation,
  }) async {
    sharedOne(await sharedById(), studysetId);
    final cardType = CardType.values.where((t) => t.name == type).firstOrNull;
    if (cardType == null || !writableTypes.contains(cardType)) {
      throw AgentRefused(
        'Cards of type "$type" are written in the app; here frontBack or '
        'vocabulary.',
      );
    }
    await feedback.suggestCardInSpace(
      withParts(
        CardContent(
          type: cardType,
          front: RichContent.empty(),
          back: RichContent.empty(),
        ),
        front: front,
        back: back,
        reading: reading,
        meanings: meanings,
        hints: hints,
        explanation: explanation,
      ),
      studysetId: studysetId,
      body: message,
    );
  }

  /// Suggests a change to the note [noteId]: its title or text, or both.
  Future<void> suggestNoteChange(
    String noteId, {
    required String message,
    String? title,
    String? body,
  }) async {
    final (studysetId, note) = await noteOf(noteId);
    await feedback.suggestNoteInSpace(
      NoteContent(
        title: title ?? note.content.title,
        body: body == null ? note.content.body : markdown(body),
      ),
      studysetId: studysetId,
      noteId: noteId,
      body: message,
    );
  }

  /// Suggests a new note for the studyset [studysetId].
  Future<void> suggestNewNote(
    String studysetId, {
    required String title,
    required String body,
    required String message,
  }) async {
    sharedOne(await sharedById(), studysetId);
    await feedback.suggestNoteInSpace(
      NoteContent(title: title, body: markdown(body)),
      studysetId: studysetId,
      body: message,
    );
  }

  /// Asks for the card or note ([kind]) [itemId] to go, saying why in
  /// [message], which it must.
  Future<void> report(
    String kind,
    String itemId, {
    required String message,
  }) async {
    if (message.trim().isEmpty) {
      throw const AgentRefused('Say why it should go.');
    }
    final (targetKind, studysetId) = switch (kind) {
      'card' => (FeedbackTargetKind.card, (await cardOf(itemId)).$1),
      'note' => (FeedbackTargetKind.note, (await noteOf(itemId)).$1),
      _ => throw AgentRefused(
        'Only a card or a note is reported, not "$kind".',
      ),
    };
    await feedback.reportInSpace(
      studysetId: studysetId,
      kind: targetKind,
      item: itemId,
      category: ReportCategory.other,
      body: message,
    );
  }

  /// The suggestions and reports within the studyset [studysetId], each
  /// with its replies and how it was decided.
  Future<List<Map<String, Object?>>> suggestions(String studysetId) async {
    sharedOne(await sharedById(), studysetId);
    return [
      for (final thread in await feedback.threadsInSpaceOf(studysetId))
        {
          'id': thread.threadId,
          'kind': thread.kind.name,
          'target': {
            'kind': thread.target.kind.name,
            'item': thread.target.item,
          },
          'by': '@${thread.writer.handle}',
          'status': thread.status.name,
          'message': thread.body,
          'replies': [
            for (final reply in thread.messages)
              {
                'by': '@${reply.by.handle}',
                'message': reply.body,
                // Of a draft: what its deciders took (ADR 0065, D7).
                'taken': ?reply.taken,
              },
          ],
        },
    ];
  }

  /// Replies [message] to the suggestion or report [threadId] within the
  /// studyset [studysetId].
  Future<void> reply(
    String studysetId,
    String threadId, {
    required String message,
  }) async {
    sharedOne(await sharedById(), studysetId);
    final thread =
        (await feedback.threadsInSpaceOf(studysetId))
            .where((thread) => thread.threadId == threadId)
            .firstOrNull ??
        (throw AgentRefused('No suggestion $threadId in $studysetId.'));
    await feedback.reply(thread, message);
  }

  /// The studysets shared with it, not deleted, by id.
  Future<Map<String, Studyset>> sharedById() async => {
    for (final studyset in await studysets.all())
      if (studyset.isShared) studyset.id: studyset,
  };

  /// The shared studyset [id]; refused for any other.
  Studyset sharedOne(Map<String, Studyset> shared, String id) =>
      shared[id] ?? (throw AgentRefused('No studyset $id is shared with you.'));

  /// Every topic below [id], at any depth.
  List<String> topicsOf(String id, Map<String, Studyset> shared) => [
    for (final topic in shared.values)
      if (topic.parentId == id) ...[topic.id, ...topicsOf(topic.id, shared)],
  ];

  /// The shared studyset holding the card [cardId], and the card.
  Future<(String, Card)> cardOf(String cardId) async {
    for (final id in (await sharedById()).keys) {
      for (final card in await cards.cardsOf(id)) {
        if (card.id == cardId) {
          return (id, card);
        }
      }
    }
    throw AgentRefused('No card $cardId in a studyset shared with you.');
  }

  /// The shared studyset holding the note [noteId], and the note.
  Future<(String, Note)> noteOf(String noteId) async {
    for (final id in (await sharedById()).keys) {
      for (final note in await notes.notesOf(id)) {
        if (note.id == noteId) {
          return (id, note);
        }
      }
    }
    throw AgentRefused('No note $noteId in a studyset shared with you.');
  }

  static CardContent withParts(
    CardContent content, {
    String? front,
    String? back,
    String? reading,
    List<String>? meanings,
    List<String>? hints,
    String? explanation,
  }) {
    final changed = content.copyWith(
      front: front == null ? null : markdown(front),
      back: back == null ? null : markdown(back),
      reading: reading,
      meanings: meanings,
      hints: hints == null ? null : [for (final h in hints) markdown(h)],
    );
    return explanation == null
        ? changed
        : changed.withField(
            CardField.explanation,
            markdown(explanation),
          );
  }

  /// [markdown] as rich text; refused as the model's error where it can't
  /// be kept.
  static RichContent markdown(String markdown) {
    try {
      return RichMarkdown.read(markdown);
    } on RichMarkdownRefused catch (refused) {
      throw AgentRefused(refused.reason);
    }
  }

  static String _textOf(CardContent content) => [
    content.front.plainText,
    content.back.plainText,
    content.reading,
    ...content.meanings,
    for (final hint in content.hints) hint.plainText,
    content.explanation?.plainText ?? '',
  ].join('\n');

  static Map<String, Object?> _cardJson(Card card) {
    final content = card.content;
    return {
      'id': card.id,
      'type': content.type.name,
      'front': RichMarkdown.write(content.front),
      if (!content.back.isBlank) 'back': RichMarkdown.write(content.back),
      if (content.reading.isNotEmpty) 'reading': content.reading,
      if (content.meanings.isNotEmpty) 'meanings': content.meanings,
      if (content.hints.isNotEmpty)
        'hints': [for (final hint in content.hints) RichMarkdown.write(hint)],
      if (content.explanation case final explanation? when !explanation.isBlank)
        'explanation': RichMarkdown.write(explanation),
    };
  }

  static Map<String, Object?> _environmentJson(
    PracticeEnvironment environment,
  ) => {
    'id': environment.id,
    'title': environment.content.title,
    'release': environment.content.release,
    'cpus': environment.content.cpus,
    'memory_mb': environment.content.memoryMb,
    'disk_gb': environment.content.diskGb,
    'cloud_init': environment.content.cloudInit,
    'fresh_vm': environment.content.freshVm,
  };

  static Map<String, Object?> _scenarioJson(PracticeScenario scenario) => {
    'id': scenario.id,
    'environment_id': scenario.environmentId,
    'title': scenario.content.title,
    'task': RichMarkdown.write(scenario.content.task),
    'setup': scenario.content.setup,
    'check': scenario.content.check,
    if (scenario.content.hints.isNotEmpty)
      'hints': [
        for (final hint in scenario.content.hints) RichMarkdown.write(hint),
      ],
    if (scenario.content.solution case final solution?)
      'solution': RichMarkdown.write(solution),
  };

  static Map<String, Object?> _noteJson(Note note) => {
    'id': note.id,
    'title': note.content.title,
    'body': RichMarkdown.write(note.content.body),
  };
}

/// The version an item with the revisions [heads] is in, which a change names
/// to say what it was made of.
String versionOf(Set<String> heads) => (heads.toList()..sort()).join(' ');

/// [versionOf] for a studyset, which keeps no revisions: what it holds.
String versionOfStudyset(StudysetContent content) =>
    _digest(encodeStudysetPayload(content));

/// [versionOf] for a path, which keeps no revisions either.
String versionOfPath(LearningPathContent content) =>
    _digest(encodeLearningPathPayload(content));

String _digest(ByteData payload) =>
    '${sha256.convert(Uint8List.sublistView(payload))}'.substring(0, 16);
