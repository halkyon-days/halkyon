import 'dart:typed_data';

import 'package:halkyone_enhydra_flutter/src/core/sealed/json_payload.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/model/dream.dart';

/// The schema of a dream's payload this app writes and reads.
const dreamSchemaVersion = 1;

/// [dream] as its row's payload, before sealing: what it leaves empty left
/// out, the night as its date, marks and mood by name.
ByteData encodeDream(Dream dream) => encodeJson(dreamSchemaVersion, {
  'night': _date(dream.night),
  if (dream.title.isNotEmpty) 'title': dream.title,
  'text': dream.text,
  if (dream.marks.isNotEmpty)
    'marks': [
      for (final mark in DreamMark.values)
        if (dream.has(mark)) mark.name,
    ],
  'clarity': ?dream.clarity,
  'mood': ?dream.mood?.name,
  if (dream.labels.isNotEmpty) 'labels': dream.labels,
  'writtenAt': dream.writtenAt.toUtc().toIso8601String(),
});

/// The dream [payload] holds, opened; null for a newer schema or one it
/// can't read. A mark, mood, clarity or label this version doesn't know
/// reads as none.
Dream? decodeDream(ByteData payload) => decodeJson(
  payload,
  version: dreamSchemaVersion,
  name: 'Dream',
  read: (json) => Dream(
    night: DateTime.parse('${json['night']! as String}T00:00:00Z'),
    title: json['title'] as String? ?? '',
    text: json['text']! as String,
    marks: switch (json['marks']) {
      final List<Object?> names => {
        for (final name in names) ?DreamMark.values.asNameMap()[name],
      },
      _ => const {},
    },
    clarity: switch (json['clarity']) {
      final int clarity when clarity >= 1 && clarity <= maxClarity => clarity,
      _ => null,
    },
    mood: WakingMood.values.asNameMap()[json['mood']],
    labels: switch (json['labels']) {
      final List<Object?> labels => [
        for (final label in labels)
          if (label is String) label,
      ],
      _ => const [],
    },
    writtenAt: DateTime.parse(json['writtenAt']! as String).toUtc(),
  ),
);

/// [day] as its date alone, `2026-11-03`.
String _date(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';
