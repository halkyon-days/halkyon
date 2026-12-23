import 'dart:convert';

import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/assistant_files.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_conversation.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_lookup.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_topic.dart';
import 'package:halkyone_llm/halkyone_llm.dart';

/// The lookups a model may make in a conversation (ADR 0021, D7): read-only,
/// answered on this device from the person's own studysets, and only within
/// the scope they chose; private studysets only where they switched them on
/// (D8), never what is locked here, never progress (D11), and nothing at
/// all where only what is ticked goes (D50). Text first: a PDF as PDFium
/// reads it; an image only for an assistant that reads them, each once the
/// person approves it (D12).
class AssistantLookups({
  /// Every studyset of the person's on this device, deleted ones too.
  required final Future<List<Studyset>> Function() studysets,

  /// The cards of a studyset, in order.
  required final Future<List<Card>> Function(String studysetId) cardsOf,

  /// The notes of a studyset, in order.
  required final Future<List<Note>> Function(String studysetId) notesOf,

  /// The PDFs of a studyset, in order.
  required final Future<List<PdfSource>> Function(String studysetId) pdfsOf,

  /// What is read of the person's files: PDFs' pages, images.
  required final AssistantFiles files,
}) {
  /// How many cards or notes a search returns unless the model says.
  static const defaultLimit = 10;

  /// How many cards or notes a search returns at most.
  static const maxLimit = 25;

  /// How much of a note reading one ([LookupKind.note]) sends: enough for
  /// a long note, not a book.
  static const maxNoteLength = 6000;

  /// How much of a PDF's page reading one ([LookupKind.pdfPage]) sends.
  static const maxPageLength = maxNoteLength;

  /// The tools offered within [scope], those showing images only where
  /// the assistant reads [images]; none where only what is ticked goes.
  List<LlmTool> toolsFor(AssistantScope scope, {bool images = false}) =>
      scope.reach == AssistantReach.ticked
      ? const []
      : [..._tools, if (images) ..._imageTools];

  static const _query = {
    'type': 'string',
    'description': 'Text to look for, in any language; matched ignoring case.',
  };
  static const _limit = {
    'type': 'integer',
    'description': 'How many at most: 10 unless set, 25 at most.',
  };

  static final _tools = [
    LlmTool(
      name: LookupKind.studysets.tool,
      description:
          "Lists the person's studysets within reach of this conversation: "
          "each one's id, title, parent, and how many cards and notes it "
          'holds.',
      inputSchema: {'type': 'object', 'properties': <String, Object?>{}},
    ),
    LlmTool(
      name: LookupKind.cards.tool,
      description:
          "Finds the person's flashcards within reach whose front, back, "
          'hints or explanation contain the query. Each comes with its '
          "studyset's title.",
      inputSchema: {
        'type': 'object',
        'properties': {'query': _query, 'limit': _limit},
        'required': ['query'],
      },
    ),
    LlmTool(
      name: LookupKind.notes.tool,
      description:
          "Finds the person's notes within reach whose title or text contain "
          'the query, each with the start of its text; read_note reads one '
          'whole.',
      inputSchema: {
        'type': 'object',
        'properties': {'query': _query, 'limit': _limit},
        'required': ['query'],
      },
    ),
    LlmTool(
      name: LookupKind.note.tool,
      description: 'Reads one of the notes find_notes found, whole.',
      inputSchema: {
        'type': 'object',
        'properties': {
          'id': {'type': 'string', 'description': "The note's id."},
        },
        'required': ['id'],
      },
    ),
    LlmTool(
      name: LookupKind.pdfs.tool,
      description:
          "Finds the person's PDFs within reach whose title contains the "
          'query, or lists them all without one: each with its id, title, '
          "page count and studyset's title. read_pdf_page reads a page.",
      inputSchema: {
        'type': 'object',
        'properties': {'query': _query, 'limit': _limit},
      },
    ),
    LlmTool(
      name: LookupKind.pdfPage.tool,
      description:
          'Reads the text of a page of a PDF find_pdfs found, as it is '
          'extracted: figures and graphs drawn on the page are not in it.',
      inputSchema: _pageInput,
    ),
  ];

  static const _pageInput = {
    'type': 'object',
    'properties': {
      'id': {'type': 'string', 'description': "The PDF's id."},
      'page': {'type': 'integer', 'description': 'The page, from 1.'},
    },
    'required': ['id', 'page'],
  };

  static final _imageTools = [
    LlmTool(
      name: LookupKind.cardImage.tool,
      description:
          'Shows you an image on a card find_cards found with images, once '
          'the person approves it; ask only where the question needs it.',
      inputSchema: {
        'type': 'object',
        'properties': {
          'id': {'type': 'string', 'description': "The card's id."},
          'number': {
            'type': 'integer',
            'description': 'Which of its images, from 1.',
          },
        },
        'required': ['id', 'number'],
      },
    ),
    LlmTool(
      name: LookupKind.pageImage.tool,
      description:
          'Shows you a page of a PDF as a picture, once the person approves '
          'it: for figures, graphs or formulas its text leaves out; ask only '
          'where the question needs it.',
      inputSchema: _pageInput,
    ),
  ];

  /// The studysets [scope] reaches, in the library's order: the studyset
  /// asked on with everything inside it as studying it covers (archived ones
  /// left out), its tree from the top, or every studyset; private ones only
  /// where switched on, locked ones never.
  Future<List<Studyset>> reach(AssistantScope scope) async {
    final all = notDeleted(await studysets());
    final byId = {for (final studyset in all) studyset.id: studyset};
    final roots = switch ((scope.reach, scope.studysetId)) {
      (AssistantReach.ticked, _) => const <String>[],
      (AssistantReach.studyset, final id?) => [id],
      (AssistantReach.tree, final id?) => [_topOf(id, byId)],
      (AssistantReach.library, _) => [
        for (final studyset in topLevel(all)) studyset.id,
      ],
      // A studyset's reach without one: Home's, which reaches nothing.
      (_, null) => const <String>[],
    };
    final skipped = <String>{};
    return [
      for (final root in roots)
        for (final id in studiedIn(root, all))
          if (byId[id] case final studyset?)
            if (_within(studyset, scope, byId, skipped)) studyset,
    ];
  }

  /// The title of the studyset [scope] is named by, for the model to be
  /// told: the one asked on, or its tree's top; null for the library, for
  /// only what is ticked, and for one out of reach, whose title isn't sent
  /// either (D8).
  Future<String?> titleOf(AssistantScope scope) async {
    final id = scope.studysetId;
    if (id == null ||
        scope.reach == AssistantReach.ticked ||
        scope.reach == AssistantReach.library) {
      return null;
    }
    final reached = await reach(scope);
    final byId = {for (final studyset in reached) studyset.id: studyset};
    final named = scope.reach == AssistantReach.tree
        ? _topOf(id, {
            for (final studyset in notDeleted(await studysets()))
              studyset.id: studyset,
          })
        : id;
    return byId[named]?.content.title;
  }

  /// The language of the cards' fronts of the studyset [scope] is asked on,
  /// its own or inherited, as a BCP 47 tag: what a text to check is written
  /// in (D54); null without one.
  Future<String?> languageOf(AssistantScope scope) async {
    final id = scope.studysetId;
    if (id == null) {
      return null;
    }
    return languagesOf(id, notDeleted(await studysets())).front;
  }

  /// The private studysets whose content a question within [scope] sends
  /// to a model, for the warning of D9: those its parts came from and,
  /// with private studysets switched on, those within its reach; each
  /// named by the studyset its tree is private by (its top, or a private
  /// topic's own inside a readable tree), in the library's order. Never one
  /// locked here, whose content can't be read.
  Future<List<Studyset>> privateSent(AssistantScope scope) async {
    final all = notDeleted(await studysets());
    final byId = {for (final studyset in all) studyset.id: studyset};
    final from = {
      ...scope.partsFrom,
      if (scope.includePrivate && scope.reach != AssistantReach.ticked)
        for (final studyset in await reach(scope)) studyset.id,
    };
    final deciding = {
      for (final id in from)
        if (byId[id] case final studyset? when !studyset.isLocked)
          ?privateTopOf(id, all),
    };
    return [
      for (final studyset in all)
        if (deciding.contains(studyset.id)) studyset,
    ];
  }

  /// Whether [studyset] is within [scope]: not locked, not private unless
  /// switched on, and not inside one left out ([skipped], filled as the tree
  /// is walked from the top).
  bool _within(
    Studyset studyset,
    AssistantScope scope,
    Map<String, Studyset> byId,
    Set<String> skipped,
  ) {
    final out =
        studyset.isLocked ||
        (studyset.isPrivate && !scope.includePrivate) ||
        skipped.contains(studyset.parentId);
    if (out) {
      skipped.add(studyset.id);
    }
    return !out;
  }

  /// The top of [id]'s tree: its farthest parent here, short of a cycle.
  static String _topOf(String id, Map<String, Studyset> byId) {
    final seen = {id};
    var top = id;
    while (true) {
      final parent = byId[top]?.parentId;
      if (parent == null || !byId.containsKey(parent) || !seen.add(parent)) {
        return top;
      }
      top = parent;
    }
  }

  /// [call]'s answer within [scope]: what it found as JSON, or an error the
  /// model reads, for a tool not offered there, input it doesn't take, or
  /// something outside the scope, which reads as if there were none. A
  /// card says how many images it has where the assistant reads [images].
  /// An image is never answered here: the person approves each first
  /// ([askedImage]).
  Future<LlmToolResult> answer(
    LlmToolCall call,
    AssistantScope scope, {
    bool images = false,
  }) async {
    LlmToolResult error(String why) =>
        LlmToolResult(callId: call.id, content: why, isError: true);
    if (!toolsFor(
      scope,
      images: images,
    ).any((tool) => tool.name == call.name)) {
      return error('There is no tool ${call.name} in this conversation.');
    }
    final reached = await reach(scope);
    final titles = {
      for (final studyset in reached) studyset.id: studyset.content.title,
    };
    String result(Object? json) => jsonEncode(json);
    switch (LookupKind.ofTool(call.name)) {
      case LookupKind.studysets:
        return LlmToolResult(
          callId: call.id,
          content: result([
            for (final studyset in reached)
              {
                'id': studyset.id,
                'title': studyset.content.title,
                if (titles.containsKey(studyset.parentId))
                  'parent': studyset.parentId,
                'cards': (await cardsOf(studyset.id)).length,
                'notes': (await notesOf(studyset.id)).length,
              },
          ]),
        );
      case LookupKind.cards || LookupKind.notes:
        final query = call.input['query'];
        if (query is! String || query.trim().isEmpty) {
          return error('"query" must be text.');
        }
        final limit = switch (call.input['limit']) {
          final int limit when limit > 0 => limit.clamp(1, maxLimit),
          _ => defaultLimit,
        };
        final needle = query.trim().toLowerCase();
        final found = <Map<String, Object?>>[];
        for (final studyset in reached) {
          if (call.name == LookupKind.cards.tool) {
            for (final card in await cardsOf(studyset.id)) {
              final json = _cardJson(
                card,
                studyset.content.title,
                images: images,
              );
              if (_mentions(json, needle)) {
                found.add(json);
              }
              if (found.length == limit) {
                break;
              }
            }
          } else {
            for (final note in await notesOf(studyset.id)) {
              final text = note.content.body.plainText.trim();
              if ('${note.content.title}\n$text'.toLowerCase().contains(
                needle,
              )) {
                found.add({
                  'id': note.id,
                  'studyset': studyset.content.title,
                  'title': note.content.title,
                  'start': _cut(text, AssistantPart.maxLength),
                });
              }
              if (found.length == limit) {
                break;
              }
            }
          }
          if (found.length == limit) {
            break;
          }
        }
        return LlmToolResult(callId: call.id, content: result(found));
      case LookupKind.note:
        final id = call.input['id'];
        if (id is! String) {
          return error('"id" must be text.');
        }
        for (final studyset in reached) {
          for (final note in await notesOf(studyset.id)) {
            if (note.id == id) {
              return LlmToolResult(
                callId: call.id,
                content: result({
                  'id': note.id,
                  'studyset': studyset.content.title,
                  'title': note.content.title,
                  'text': _cut(
                    note.content.body.plainText.trim(),
                    maxNoteLength,
                  ),
                }),
              );
            }
          }
        }
        return error('No note $id within reach.');
      case LookupKind.pdfs:
        final query = call.input['query'];
        if (query != null && query is! String) {
          return error('"query" must be text.');
        }
        final limit = switch (call.input['limit']) {
          final int limit when limit > 0 => limit.clamp(1, maxLimit),
          _ => defaultLimit,
        };
        final needle = (query as String? ?? '').trim().toLowerCase();
        final found = <Map<String, Object?>>[];
        for (final studyset in reached) {
          for (final pdf in await pdfsOf(studyset.id)) {
            if (found.length < limit &&
                pdf.content.title.toLowerCase().contains(needle)) {
              found.add({
                'id': pdf.id,
                'studyset': studyset.content.title,
                'title': pdf.content.title,
                'pages': ?pdf.content.pageCount,
              });
            }
          }
        }
        return LlmToolResult(callId: call.id, content: result(found));
      case LookupKind.pdfPage:
        final (id, page) = (call.input['id'], call.input['page']);
        if (id is! String || page is! int) {
          return error('"id" must be text and "page" a number.');
        }
        final (pdf, studyset) = await _pdfWithin(id, reached) ?? (null, null);
        if (pdf == null || studyset == null) {
          return error('No PDF $id within reach.');
        }
        final text = await files.pageText(pdf, page);
        if (text == null) {
          return error(
            'Page $page of that PDF cannot be read now: it has no such page, '
            'or its file is not on this device.',
          );
        }
        return LlmToolResult(
          callId: call.id,
          content: result({
            'id': pdf.id,
            'studyset': studyset.content.title,
            'title': pdf.content.title,
            'page': page,
            'pages': ?pdf.content.pageCount,
            'text': _cut(text.trim(), maxPageLength),
          }),
        );
      case LookupKind.cardImage || LookupKind.pageImage:
        return error('An image is shown only once the person approves it.');
      case null:
        return error('There is no tool ${call.name} in this conversation.');
    }
  }

  /// The image [call] asks to see within [scope], for the person to
  /// approve; null for one not within reach, or input the tool doesn't
  /// take.
  Future<AskedImage?> askedImage(LlmToolCall call, AssistantScope scope) async {
    final reached = await reach(scope);
    final id = call.input['id'];
    if (id is! String) {
      return null;
    }
    switch (LookupKind.ofTool(call.name)) {
      case LookupKind.cardImage:
        final number = call.input['number'];
        if (number is! int) {
          return null;
        }
        for (final studyset in reached) {
          for (final card in await cardsOf(studyset.id)) {
            if (card.id == id) {
              final images = cardImageIds(card.content);
              return number < 1 || number > images.length
                  ? null
                  : AskedImage(
                      kind: LookupKind.cardImage,
                      title: _cut(cardFrontText(card.content), 80),
                      number: number,
                      assetId: images[number - 1],
                    );
            }
          }
        }
        return null;
      case LookupKind.pageImage:
        final page = call.input['page'];
        final (pdf, _) = await _pdfWithin(id, reached) ?? (null, null);
        if (pdf == null || page is! int || page < 1) {
          return null;
        }
        if (pdf.content.pageCount case final pages? when page > pages) {
          return null;
        }
        return AskedImage(
          kind: LookupKind.pageImage,
          title: pdf.content.title,
          number: page,
          pdfId: pdf.id,
        );
      case _:
        return null;
    }
  }

  /// The image [asked] names, approved, within [scope]; null where it can't
  /// be had now, or no longer is within reach.
  Future<LlmImage?> imageOf(AskedImage asked, AssistantScope scope) async {
    if (asked.assetId case final assetId?) {
      return await files.image(assetId);
    }
    if (asked.pdfId case final pdfId?) {
      final (pdf, _) =
          await _pdfWithin(pdfId, await reach(scope)) ?? (null, null);
      return pdf == null ? null : await files.pageImage(pdf, asked.number);
    }
    return null;
  }

  /// The image of the asset row [assetId], chosen to go along (D12).
  Future<LlmImage?> chosenImage(String assetId) => files.image(assetId);

  /// The PDF [id] within the studysets [reached], with its studyset.
  Future<(PdfSource, Studyset)?> _pdfWithin(
    String id,
    List<Studyset> reached,
  ) async {
    for (final studyset in reached) {
      for (final pdf in await pdfsOf(studyset.id)) {
        if (pdf.id == id) {
          return (pdf, studyset);
        }
      }
    }
    return null;
  }

  /// What a card says, as a lookup sends it: its parts, each cut as a
  /// ticked part is, and how many images it has where the assistant reads
  /// [images]; never its progress.
  static Map<String, Object?> _cardJson(
    Card card,
    String studyset, {
    bool images = false,
  }) {
    final content = card.content;
    final imageCount = images ? cardImageIds(content).length : 0;
    final hints = [
      for (final hint in content.hints)
        if (hint.plainText.trim() case final text when text.isNotEmpty)
          _cut(text, AssistantPart.maxLength),
    ];
    final explanation = content.explanation?.plainText.trim() ?? '';
    return {
      'id': card.id,
      'studyset': studyset,
      'front': _cut(cardFrontText(content), AssistantPart.maxLength),
      'back': _cut(cardBackText(content), AssistantPart.maxLength),
      if (hints.isNotEmpty) 'hints': hints,
      if (explanation.isNotEmpty)
        'explanation': _cut(explanation, AssistantPart.maxLength),
      if (imageCount > 0) 'images': imageCount,
    };
  }

  static bool _mentions(Map<String, Object?> card, String needle) => [
    card['front'],
    card['back'],
    ...?card['hints'] as List<Object?>?,
    card['explanation'],
  ].any((text) => text is String && text.toLowerCase().contains(needle));

  static String _cut(String text, int length) =>
      text.length <= length ? text : '${text.substring(0, length - 1)}…';
}
