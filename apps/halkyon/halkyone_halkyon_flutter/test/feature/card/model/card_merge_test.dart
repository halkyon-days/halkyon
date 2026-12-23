import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_merge.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_revision.dart';

/// Rich content holding just [text], enough to tell versions apart.
RichContent text(String text) => RichContent({
  'document': {'type': 'page', 'note': text},
});

CardContent card(String front, String back) =>
    CardContent(front: text(front), back: text(back));

/// A revision with the id [id] (ids sort by creation, like UUID v7).
CardRevision revision(
  String id,
  CardContent content, {
  Set<String> parents = const {},
}) => CardRevision(id: id, parents: parents, content: content);

void main() {
  test('a card with one revision shows it', () {
    final merged = mergeRevisions([revision('r1', card('big', 'groß'))])!;

    expect(merged.content, card('big', 'groß'));
    expect(merged.heads, {'r1'});
    expect(merged.conflicts, isEmpty);
  });

  test('the newest revision of a chain is the current one', () {
    final merged = mergeRevisions([
      revision('r1', card('big', 'groß')),
      revision('r2', card('large', 'groß'), parents: {'r1'}),
      revision('r3', card('large', 'gross'), parents: {'r2'}),
    ])!;

    expect(merged.content, card('large', 'gross'));
    expect(merged.heads, {'r3'});
  });

  test('changes to different sides on two devices both survive', () {
    final merged = mergeRevisions([
      revision('r1', card('big', 'groß')),
      revision('r2', card('large', 'groß'), parents: {'r1'}),
      revision('r3', card('big', 'gross'), parents: {'r1'}),
    ])!;

    expect(merged.content, card('large', 'gross'));
    expect(merged.heads, {'r2', 'r3'});
    expect(merged.conflicts, isEmpty);
  });

  test('the same change on two devices is no conflict', () {
    final merged = mergeRevisions([
      revision('r1', card('big', 'groß')),
      revision('r2', card('large', 'groß'), parents: {'r1'}),
      revision('r3', card('large', 'groß'), parents: {'r1'}),
    ])!;

    expect(merged.content, card('large', 'groß'));
    expect(merged.conflicts, isEmpty);
  });

  test('different changes to the same side are a conflict with every '
      'version; the other side still merges', () {
    final merged = mergeRevisions([
      revision('r1', card('big', 'groß')),
      revision('r2', card('large', 'groß'), parents: {'r1'}),
      revision('r3', card('huge', 'gross'), parents: {'r1'}),
    ])!;

    expect(merged.conflicts, {
      CardField.front: [text('large'), text('huge')],
    });
    // Until the person chooses, the newest version shows.
    expect(merged.content, card('huge', 'gross'));
    expect(merged.heads, {'r2', 'r3'});
  });

  test('a revision with both as parents resolves the conflict', () {
    final merged = mergeRevisions([
      revision('r1', card('big', 'groß')),
      revision('r2', card('large', 'groß'), parents: {'r1'}),
      revision('r3', card('huge', 'gross'), parents: {'r1'}),
      revision('r4', card('large', 'gross'), parents: {'r2', 'r3'}),
    ])!;

    expect(merged.content, card('large', 'gross'));
    expect(merged.heads, {'r4'});
    expect(merged.conflicts, isEmpty);
  });

  test('three devices merge the same way', () {
    final merged = mergeRevisions([
      revision('r1', card('big', 'groß')),
      revision('r2', card('large', 'groß'), parents: {'r1'}),
      revision('r3', card('big', 'gross'), parents: {'r1'}),
      revision('r4', card('huge', 'groß'), parents: {'r1'}),
    ])!;

    expect(merged.heads, {'r2', 'r3', 'r4'});
    expect(merged.conflicts, {
      CardField.front: [text('large'), text('huge')],
    });
    expect(merged.content.back, text('gross'));
  });

  test('counts a revision whose parent has not arrived yet as it is', () {
    final merged = mergeRevisions([
      revision('r2', card('large', 'groß'), parents: {'r1'}),
    ])!;

    expect(merged.content, card('large', 'groß'));
    expect(merged.heads, {'r2'});
  });

  test('comes out the same whatever order the revisions arrive in', () {
    final revisions = [
      revision('r1', card('big', 'groß')),
      revision('r2', card('large', 'groß'), parents: {'r1'}),
      revision('r3', card('huge', 'gross'), parents: {'r1'}),
    ];

    expect(
      mergeRevisions(revisions.reversed),
      mergeRevisions(revisions),
    );
  });

  test('a card without revisions has no content', () {
    expect(mergeRevisions([]), isNull);
  });

  group('of the other card types', () {
    CardContent word({
      String reading = 'たべる',
      List<String> meanings = const ['to eat'],
    }) => CardContent(
      type: CardType.vocabulary,
      front: text('食べる'),
      back: RichContent.empty(),
      reading: reading,
      meanings: meanings,
    );

    test('a word whose reading one device changed and whose meanings '
        'another changed keeps both', () {
      final merged = mergeRevisions([
        revision('r1', word()),
        revision('r2', word(reading: 'タベル'), parents: {'r1'}),
        revision(
          'r3',
          word(meanings: ['to eat', 'to live on']),
          parents: {'r1'},
        ),
      ])!;

      expect(merged.conflicts, isEmpty);
      expect(
        merged.content,
        word(reading: 'タベル', meanings: ['to eat', 'to live on']),
      );
    });

    test('the same list of meanings on two devices is no conflict, '
        'different ones are', () {
      final same = mergeRevisions([
        revision('r1', word()),
        revision('r2', word(meanings: ['to eat', 'to dine']), parents: {'r1'}),
        revision('r3', word(meanings: ['to eat', 'to dine']), parents: {'r1'}),
      ])!;
      final different = mergeRevisions([
        revision('r1', word()),
        revision('r2', word(meanings: ['to dine']), parents: {'r1'}),
        revision('r3', word(meanings: ['to feed']), parents: {'r1'}),
      ])!;

      expect(same.conflicts, isEmpty);
      expect(different.conflicts, {
        CardField.meanings: [
          ['to dine'],
          ['to feed'],
        ],
      });
    });

    test('answers changed differently are a conflict as a whole', () {
      CardContent question(List<String> answers) => CardContent(
        type: CardType.multipleChoice,
        front: text('Capital of Japan?'),
        back: RichContent.empty(),
        answers: [
          for (final (i, answer) in answers.indexed)
            CardAnswer(content: text(answer), correct: i == 0),
        ],
      );

      final merged = mergeRevisions([
        revision('r1', question(['Tokyo', 'Kyoto'])),
        revision('r2', question(['Tokyo', 'Osaka']), parents: {'r1'}),
        revision('r3', question(['Tokyo', 'Nara']), parents: {'r1'}),
      ])!;

      expect(merged.conflicts.keys, [CardField.answers]);
      expect(merged.conflicts[CardField.answers], hasLength(2));
    });
  });
}
