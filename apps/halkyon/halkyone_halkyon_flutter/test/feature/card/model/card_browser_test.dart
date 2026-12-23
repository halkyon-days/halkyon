import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/model/card_browser.dart';

void main() {
  test('a search finds words of any language as typed on any keyboard: '
      'without accents, tone marks or umlauts, ß as ss, kana by romaji', () {
    bool finds(String text, String query) =>
        matchesQuery(searchableText(text), query);

    expect(finds('Straße', 'strasse'), isTrue);
    expect(finds('Mädchen', 'madchen'), isTrue);
    expect(finds('Mädchen', 'maedchen'), isTrue);
    expect(finds('το σπίτι', 'σπιτι'), isTrue);
    expect(finds('ο δρόμος', 'δρομος'), isTrue);
    expect(finds('xué xí', 'xue xi'), isTrue);
    expect(finds('nǚ ér', 'nu er'), isTrue);
    expect(finds('café', 'CAFE'), isTrue);
    expect(finds('たべる', 'taberu'), isTrue);
    expect(finds('テレビ', 'てれび'), isTrue);
    expect(finds('Haus', 'maus'), isFalse);
    // Only a card's umlauts are written out, never a query's ue, oe or ae.
    expect(finds('Müller', 'mueller'), isTrue);
    expect(finds('blunt', 'blue'), isFalse);
    expect(finds('aquí', 'que'), isFalse);
    expect(finds('god', 'goed'), isFalse);
  });

  test('a blank search needs no search text: every card matches', () {
    expect(queryMatcher('  '), isNull);
    expect(queryMatcher('neko')?.call('neko\nねこ'), isTrue);
  });

  test("A–Z works each card's key out once, not at every comparison", () {
    BrowsedCard browsed(String front) => (
      card: Card(
        id: 'card-$front',
        position: 'a0',
        content: CardContent(
          front: RichContent.plain(front),
          back: RichContent.empty(),
        ),
        heads: const {},
      ),
      studysetId: 'japanese',
      tags: const [],
      schedule: null,
    );
    var worked = 0;

    final sorted = sortedCards(
      [
        for (final front in ['ね', 'a', 'Ärger', 'c', 'b']) browsed(front),
      ],
      CardBrowserSort.alphabetical,
      alphabeticKey: (card) {
        worked++;
        return alphabeticKeyOf(card);
      },
    );

    expect(
      [for (final each in sorted) each.card.content.front.plainText],
      [
        'a',
        'Ärger',
        'b',
        'c',
        'ね',
      ],
    );
    expect(worked, 5);
  });

  test('A–Z compares letters as their bare ones: Ärger among the a, xué '
      'beside xue', () {
    expect(searchFolded('Ärger'), 'arger');
    expect(searchFolded('xué'), 'xue');
    expect(searchFolded('ὁδός'), 'οδοσ');
  });
}
