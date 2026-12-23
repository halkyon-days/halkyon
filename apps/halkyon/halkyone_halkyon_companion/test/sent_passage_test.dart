import 'package:halkyone_halkyon_companion/sent_passage.dart';
import 'package:test/test.dart';

/// What the right-click menu hands the sidebar (Halkyon's ADR 0047, D6,
/// step 4a): the text selected, where it goes, the page's address and
/// title, through the browser's session storage.
void main() {
  const passage = SentPassage(
    id: 'a1',
    target: SentTarget.answer,
    text: 'A goroutine is a lightweight thread',
    address: 'https://example.org/go/ch10',
    title: 'Concurrency · Learning Go',
  );

  test('survives the round trip through session storage', () {
    expect(SentPassage.fromJson(passage.toJson()), passage);
  });

  test('a page without a title keeps its address alone', () {
    final untitled = SentPassage.fromJson({...passage.toJson(), 'title': null});

    expect(untitled?.title, isNull);
    expect(untitled?.address, 'https://example.org/go/ch10');
  });

  test('reads nothing malformed, nor an address off the web, nor what is '
      'gone', () {
    expect(SentPassage.fromJson(null), isNull);
    expect(SentPassage.fromJson('text'), isNull);
    expect(SentPassage.fromJson({...passage.toJson(), 'target': 'x'}), isNull);
    expect(
      SentPassage.fromJson({
        ...passage.toJson(),
        'address': 'javascript:alert(1)',
      }),
      isNull,
    );
  });

  test("names each menu item in the browser's language, English "
      'otherwise', () {
    expect(menuTitles('de-DE'), {
      SentTarget.question: 'An die Frage senden',
      SentTarget.answer: 'An die Antwort senden',
      SentTarget.note: 'An die Notiz senden',
    });
    expect(menuTitles('fr'), {
      SentTarget.question: 'Send to question',
      SentTarget.answer: 'Send to answer',
      SentTarget.note: 'Send to note',
    });
  });
}
