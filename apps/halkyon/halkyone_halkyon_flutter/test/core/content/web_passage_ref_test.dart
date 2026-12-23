import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/core/content/web_passage_ref.dart';

void main() {
  group('webPassage', () {
    test('keeps the passage selected, its whitespace folded', () {
      final ref = webPassage(
        webId: 'book',
        address: 'https://example.org/ch1',
        quote: '  The  quick\n brown fox  ',
      );

      expect(ref, (
        webId: 'book',
        address: 'https://example.org/ch1',
        quote: 'The quick brown fox',
      ));
    });

    test('cuts a passage at 1,000 characters, never inside one', () {
      final long = '猫' * 999 + '😀😀';

      final quote = webPassage(
        webId: 'book',
        address: 'https://example.org/',
        quote: long,
      ).quote;

      expect(quote.runes.length, maxQuoteLength);
      expect(quote, '猫' * 999 + '😀');
    });
  });

  group('the JSON a payload keeps', () {
    test('survives a round trip', () {
      const ref = (
        webId: 'book',
        address: 'https://example.org/ch1',
        quote: 'the passage',
      );

      expect(webPassageRefFromJson(webPassageRefToJson(ref)), ref);
      expect(webPassageRefToJson(ref), {
        'source': 'book',
        'address': 'https://example.org/ch1',
        'quote': 'the passage',
      });
      expect(webPassageRefFromJson(null), isNull);
    });

    test('refuses an address that is not the web, or none', () {
      for (final address in [
        '',
        'javascript:alert(1)',
        'file:///etc/passwd',
        'example.org',
      ]) {
        expect(
          () => webPassageRefFromJson({
            'source': 'book',
            'address': address,
            'quote': '',
          }),
          throwsFormatException,
          reason: address,
        );
      }
    });

    test('refuses what is malformed', () {
      expect(
        () => webPassageRefFromJson({'source': 'book'}),
        throwsFormatException,
      );
      expect(() => webPassageRefFromJson('book'), throwsFormatException);
    });
  });

  group('passageLink', () {
    test('marks a short passage whole, its special characters escaped', () {
      final link = passageLink((
        webId: 'book',
        address: 'https://example.org/ch1#intro',
        quote: 'Tom & Jerry, re-run',
      ));

      expect(
        link,
        'https://example.org/ch1#:~:text=Tom%20%26%20Jerry%2C%20re%2Drun',
      );
    });

    test('marks a long passage by its first and last words', () {
      final link = passageLink((
        webId: 'book',
        address: 'https://example.org/ch1',
        quote: 'one two three four five six seven eight nine ten eleven',
      ));

      expect(
        link,
        'https://example.org/ch1#:~:text=one%20two%20three%20four,'
        'eight%20nine%20ten%20eleven',
      );
    });

    test('marks text without spaces by its first and last characters', () {
      final link = passageLink((
        webId: 'book',
        address: 'https://example.org/',
        quote: '吾輩は猫である。名前はまだ無い。どこで生れたかとんと見当がつかぬ。',
      ));

      expect(
        Uri.decodeComponent(link.split('#').last),
        ':~:text=吾輩は猫である。名前,とんと見当がつかぬ。',
      );
    });

    test('is the address alone without a passage', () {
      expect(
        passageLink((
          webId: 'book',
          address: 'https://example.org/ch1',
          quote: '',
        )),
        'https://example.org/ch1',
      );
    });
  });
}
