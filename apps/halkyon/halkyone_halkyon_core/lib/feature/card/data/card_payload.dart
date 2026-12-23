import 'dart:typed_data';

import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/core/content/pdf_page_ref.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/core/content/web_passage_ref.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';

// A card revision's content as its synced row stores it (see
// core/content/payload).
//
// Schema 1 held the front and the back. Schema 2 added the card's type and
// the fields of the other types (answers; reading and meanings; matching;
// map), each left out while empty; schema 1 reads as a front/back card.
// Schema 3 added where a card came from (`origin`, e.g. "anki"), in its first
// revision only and beside its content; left out for a card written here.
// Schema 4 added the page of a PDF the card was made from (`source`, see
// pdf_page_ref.dart), left out for a card of its own. Schema 5 added, each
// left out while empty: `hints` (rich text, in order), `explanation` (rich
// text), `report` ({category, note, at}: what is wrong, a note, when in
// UTC; a category this app doesn't know reads as other) and a word's
// `senses` ([{glosses, label, pos, misc, field, dialect}], the codes as
// dictionaries write them). Schema 6 added the dictionary entry a word was
// made from (`dictionary`: {source, id}), left out for a word of its own.
// Schema 7 added the character card (type `character`) and a kanji's
// readings, `on` and `kun`, each left out while empty. Schema 8 added the
// version of the dictionary entry the card took last (`version` in
// `dictionary`), left out for one made before versions. Schema 9 added where
// a copy's card came from (`published`, see published_ref.dart), left out for
// a card of its own. Schema 10 added the passage of a web source the card
// was made from (`web`, see web_passage_ref.dart; Halkyon's ADR 0047, D3),
// written only for a card tied to one, so that apps from before skip it
// rather than show it without; every other card is still written in 9.

/// The newest schema this app writes.
const cardSchemaVersion = 10;

/// The schema a card without a web passage is written in, which apps from
/// before web sources read.
const _withoutWebSchema = 9;

/// The origin of cards an assistant proposed in the app: like an import's,
/// nobody's own writing.
const assistantCardOrigin = 'assistant';

/// The origin of cards Halkyon's agent suggested and the person took
/// (Halkyon's ADR 0044, D50), since 18 Nov 2026: before, `suggestion`, as
/// a member's.
const agentCardOrigin = 'agent';

/// The origins of cards a language model wrote, marked as such until
/// anyone edits them (the developer's, 18 Nov 2026, as Vaia marks its own).
const madeByAssistantOrigins = {assistantCardOrigin, agentCardOrigin};

/// Encodes a card's content into a revision's payload; [origin] names where
/// an imported card came from, in its first revision.
ByteData encodeCardPayload(CardContent content, {String? origin}) =>
    encodePayload(
      content.web == null ? _withoutWebSchema : cardSchemaVersion,
      {
        'origin': ?origin,
        'type': content.type.name,
        'front': content.front.toJson(),
        'back': content.back.toJson(),
        if (content.answers.isNotEmpty)
          'answers': [
            for (final answer in content.answers)
              {
                'content': answer.content.toJson(),
                'correct': answer.correct,
                'region': ?answer.region,
              },
          ],
        if (content.reading.isNotEmpty) 'reading': content.reading,
        if (content.onReadings.isNotEmpty) 'on': content.onReadings,
        if (content.kunReadings.isNotEmpty) 'kun': content.kunReadings,
        if (content.meanings.isNotEmpty) 'meanings': content.meanings,
        if (content.matching.targets.isNotEmpty ||
            content.matching.items.isNotEmpty)
          'matching': {
            'targets': content.matching.targets,
            'items': [
              for (final item in content.matching.items)
                {'text': item.text, 'target': item.target},
            ],
          },
        'map': ?content.map,
        if (content.source case final source?)
          'source': pdfPageRefToJson(source),
        if (content.web case final web?) 'web': webPassageRefToJson(web),
        if (content.hints.isNotEmpty)
          'hints': [for (final hint in content.hints) hint.toJson()],
        if (content.explanation case final explanation?)
          'explanation': explanation.toJson(),
        if (content.report case final report?)
          'report': {
            'category': report.category.name,
            if (report.note.isNotEmpty) 'note': report.note,
            'at': report.at.toUtc().toIso8601String(),
          },
        if (content.entry case (:final source, :final id))
          'dictionary': {
            'source': source,
            'id': id,
            'version': ?content.entryVersion,
          },
        if (content.published case final published?)
          'published': publishedRefToJson(published),
        if (content.senses.isNotEmpty)
          'senses': [
            for (final sense in content.senses)
              {
                'glosses': sense.glosses,
                'label': ?sense.label,
                if (sense.pos.isNotEmpty) 'pos': sense.pos,
                if (sense.misc.isNotEmpty) 'misc': sense.misc,
                if (sense.field.isNotEmpty) 'field': sense.field,
                if (sense.dialect.isNotEmpty) 'dialect': sense.dialect,
              },
          ],
      },
    );

/// Where the card of a revision's [payload] came from: null for one written
/// here, or for a payload that can't be read.
String? cardOriginOf(ByteData payload) {
  try {
    return switch (decodePayload(payload, newestSchema: cardSchemaVersion)) {
      {'origin': final String origin} => origin,
      _ => null,
    };
  } on FormatException {
    return null;
  }
}

/// Decodes a revision's payload.
///
/// Throws a [FormatException] for anything else, including content written
/// by a newer app version in a schema this one doesn't know, or of a type it
/// doesn't know.
CardContent decodeCardPayload(ByteData payload) =>
    decodeCardRevision(payload).content;

/// Decodes a revision's payload, as [decodeCardPayload], with where its card
/// came from ([cardOriginOf]), read at once.
({CardContent content, String? origin}) decodeCardRevision(ByteData payload) {
  final json = decodePayload(payload, newestSchema: cardSchemaVersion);
  return (
    content: _contentOf(json),
    origin: switch (json['origin']) {
      final String origin => origin,
      _ => null,
    },
  );
}

CardContent _contentOf(Map<String, Object?> json) {
  if (json case {
    'front': final Map<String, Object?> front,
    'back': final Map<String, Object?> back,
  }) {
    return CardContent(
      type: _type(json['type']),
      front: RichContent.fromJson(front),
      back: RichContent.fromJson(back),
      answers: _answers(json['answers']),
      reading: _optional<String>(json, 'reading') ?? '',
      meanings: _strings(json['meanings'], 'meanings'),
      onReadings: _strings(json['on'], 'on readings'),
      kunReadings: _strings(json['kun'], 'kun readings'),
      matching: _matching(json['matching']),
      map: _optional<String>(json, 'map'),
      source: pdfPageRefFromJson(json['source']),
      web: webPassageRefFromJson(json['web']),
      hints: [
        for (final hint in _list(json['hints'], 'hints'))
          switch (hint) {
            final Map<String, Object?> hint => RichContent.fromJson(hint),
            _ => throw const FormatException('A card has a bad hint.'),
          },
      ],
      explanation: switch (_optional<Map<String, Object?>>(
        json,
        'explanation',
      )) {
        final explanation? => RichContent.fromJson(explanation),
        null => null,
      },
      report: _report(json['report']),
      senses: [
        for (final sense in _list(json['senses'], 'senses')) _sense(sense),
      ],
      entry: switch (json['dictionary']) {
        null => null,
        {'source': final String source, 'id': final String id} => (
          source: source,
          id: id,
        ),
        _ => throw const FormatException('A card has a bad dictionary entry.'),
      },
      entryVersion: switch (json['dictionary']) {
        {'version': final String version} => version,
        _ => null,
      },
      published: publishedRefFromJson(json['published']),
    );
  }
  throw const FormatException('Not a card payload.');
}

CardType _type(Object? json) {
  // Schema 1 knew only front/back cards.
  if (json == null) {
    return CardType.frontBack;
  }
  for (final type in CardType.values) {
    if (type.name == json) {
      return type;
    }
  }
  throw FormatException('A card of a type this app does not know: $json.');
}

List<CardAnswer> _answers(Object? json) => switch (json) {
  null => const [],
  final List<Object?> answers => [
    for (final answer in answers)
      switch (answer) {
        {
          'content': final Map<String, Object?> content,
          'correct': final bool correct,
        } =>
          CardAnswer(
            content: RichContent.fromJson(content),
            correct: correct,
            region: switch (answer['region']) {
              null => null,
              final String region => region,
              _ => throw const FormatException('A card has a bad region.'),
            },
          ),
        _ => throw const FormatException('A card has a bad answer.'),
      },
  ],
  _ => throw const FormatException('A card has bad answers.'),
};

Matching _matching(Object? json) => switch (json) {
  null => const Matching(),
  {
    'targets': final List<Object?> targets,
    'items': final List<Object?> items,
  } =>
    Matching(
      targets: _strings(targets, 'targets'),
      items: [
        for (final item in items)
          switch (item) {
            {'text': final String text, 'target': final int target} =>
              MatchingItem(text: text, target: target),
            _ => throw const FormatException('A card has a bad item.'),
          },
      ],
    ),
  _ => throw const FormatException('A card has a bad matching.'),
};

CardReport? _report(Object? json) => switch (json) {
  null => null,
  {'category': final String category, 'at': final String at} => CardReport(
    category:
        ReportCategory.values.asNameMap()[category] ?? ReportCategory.other,
    note: switch (json['note']) {
      null => '',
      final String note => note,
      _ => throw const FormatException('A card has a bad report note.'),
    },
    at:
        DateTime.tryParse(at)?.toUtc() ??
        (throw const FormatException('A card has a bad report time.')),
  ),
  _ => throw const FormatException('A card has a bad report.'),
};

VocabularySense _sense(Object? json) => switch (json) {
  {'glosses': final List<Object?> glosses} &&
      final Map<String, Object?> sense =>
    VocabularySense(
      glosses: _strings(glosses, 'glosses'),
      label: _optional<String>(sense, 'label'),
      pos: _strings(sense['pos'], 'pos'),
      misc: _strings(sense['misc'], 'misc'),
      field: _strings(sense['field'], 'field'),
      dialect: _strings(sense['dialect'], 'dialect'),
    ),
  _ => throw const FormatException('A card has a bad sense.'),
};

List<Object?> _list(Object? json, String key) => switch (json) {
  null => const [],
  final List<Object?> list => list,
  _ => throw FormatException('A card has bad $key.'),
};

List<String> _strings(Object? json, String key) => switch (json) {
  null => const [],
  final List<Object?> list when list.every((each) => each is String) =>
    list.cast<String>(),
  _ => throw FormatException('A card has bad $key.'),
};

/// The optional field [key] of [json]: null when absent, and a
/// [FormatException] when it holds something other than a [T].
T? _optional<T extends Object>(Map<String, Object?> json, String key) =>
    switch (json[key]) {
      null => null,
      final T value => value,
      _ => throw FormatException('A card payload has a malformed $key.'),
    };
