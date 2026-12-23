import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/draft/data/draft_payload.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft.dart';

/// A draft's pack (Halkyon's ADR 0065, D4, D5): the new items in a
/// release's layout below the shared studyset, the changes with the
/// revisions they were based on, and the removals; its summary is what the
/// thread says of it.
void main() {
  Map<String, Object?> item(String id, Map<String, Object?> payload) => {
    'id': id,
    'position': 'a0',
    'payload': payload,
  };

  final pack = DraftPack(
    studysetId: 's1',
    items: {
      // A new topic, Serverpod, with a card and a path of one step.
      't1/studyset.json': item('t1', {'title': 'Serverpod'}),
      't1/cards/c1.json': item('c1', {'front': 'What is an endpoint?'}),
      't1/paths/p1/path.json': item('p1', {'title': 'First steps'}),
      't1/paths/p1/steps/st1.json': {
        ...item('st1', {'title': 'Install'}),
        'stepKind': 'info',
      },
      // A topic within it, and a note in a topic that exists.
      't1/t2/studyset.json': item('t2', {'title': 'Migrations'}),
      'existing/notes/n1.json': item('n1', {'title': 'Why'}),
      't1/pdfs/f1.json': item('f1', {'title': 'Docs'}),
      'files.json': {
        'a1': {
          'sha256': 'b' * 64,
          'mimeType': 'application/pdf',
          'byteSize': 1200,
          'payload': {'fileName': 'serverpod.pdf'},
        },
      },
    },
    changes: [
      const DraftChange(
        kind: DraftItemKind.studyset,
        id: 's1',
        basedOn: {'r1'},
        payload: {'title': 'Dart, Flutter & BLoC & Serverpod'},
      ),
      const DraftChange(
        kind: DraftItemKind.card,
        id: 'c9',
        basedOn: {'r2', 'r3'},
        payload: {'front': 'Better'},
      ),
    ],
    removals: const [DraftRemoval(kind: DraftItemKind.note, id: 'n9')],
  );

  test('a pack reads back as it was written', () {
    expect(decodeDraftPack(encodeDraftPack(pack)), pack);
  });

  test('its summary counts what is new, changed and removed of each kind, '
      'names the new topics, and counts the files it brings', () {
    final summary = DraftSummary.of(pack);

    expect(summary.added, {
      DraftItemKind.studyset: 2,
      DraftItemKind.card: 1,
      DraftItemKind.note: 1,
      DraftItemKind.path: 1,
      DraftItemKind.step: 1,
      DraftItemKind.pdf: 1,
    });
    expect(summary.changed, {
      DraftItemKind.studyset: 1,
      DraftItemKind.card: 1,
    });
    expect(summary.removed, {DraftItemKind.note: 1});
    expect(summary.topics, ['Serverpod', 'Migrations']);
    expect(summary.files, 1);
    expect(summary.bytes, 1200);
    expect(DraftSummary.fromJson(summary.toJson()), summary);
  });

  test('the items below the studyset are read as a release holds them, an '
      "existing topic's new items in its folder", () {
    expect(
      {
        for (final entry in draftItemsOf(pack))
          entry.id: (entry.kind, entry.container),
      },
      {
        't1': (DraftItemKind.studyset, 's1'),
        'c1': (DraftItemKind.card, 't1'),
        'p1': (DraftItemKind.path, 't1'),
        'st1': (DraftItemKind.step, 'p1'),
        't2': (DraftItemKind.studyset, 't1'),
        'n1': (DraftItemKind.note, 'existing'),
        'f1': (DraftItemKind.pdf, 't1'),
      },
    );
  });

  test("a pack this app can't read whole is refused", () {
    Uint8List bytes(Object? json) => utf8.encode(jsonEncode(json));

    for (final unreadable in [
      utf8.encode('not json'),
      bytes([]),
      bytes({'schemaVersion': 99, 'studyset': 's1'}),
      bytes({'schemaVersion': 1}),
      bytes({
        'schemaVersion': 1,
        'studyset': 's1',
        'items': {'cards/c1.json': 'not an item'},
      }),
      bytes({
        'schemaVersion': 1,
        'studyset': 's1',
        'items': {'elsewhere/x.json': item('x', {})},
      }),
      bytes({
        'schemaVersion': 1,
        'studyset': 's1',
        'items': {'../cards/c1.json': item('c1', {})},
      }),
      bytes({
        'schemaVersion': 1,
        'studyset': 's1',
        'changes': [
          {'kind': 'tag', 'id': 'x', 'basedOn': <String>[]},
        ],
      }),
      bytes({
        'schemaVersion': 1,
        'studyset': 's1',
        'removals': [
          {'kind': 'card'},
        ],
      }),
    ]) {
      expect(
        () => decodeDraftPack(unreadable),
        throwsFormatException,
        reason: utf8.decode(unreadable, allowMalformed: true),
      );
    }
  });
}
