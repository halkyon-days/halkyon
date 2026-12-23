/// Where a word of a language is looked up on the web, once someone taps
/// for it (decided 2026-10-14): Jisho for Japanese, built on JMdict as the
/// app's Japanese dictionary is, with sentences and kanji parts beside;
/// for every other language Wiktionary, which the app's dictionaries of
/// those languages are drawn from.
typedef WordSite = ({
  String name,
  Uri Function(String word) entry,
  Uri Function(String text) search,
});

/// The site words of [language] (a BCP 47 tag) are looked up on.
WordSite wordSiteOf(String language) {
  final primary = language.split('-').first.toLowerCase();
  if (primary == 'ja') {
    return (
      name: 'Jisho',
      entry: (word) => Uri.https('jisho.org', '/search/$word'),
      search: (text) => Uri.https('jisho.org', '/search/$text'),
    );
  }
  final heading = _englishNames[primary];
  return (
    name: 'Wiktionary',
    // The word's page, at the language's section where it has one.
    entry: (word) => Uri(
      scheme: 'https',
      host: 'en.wiktionary.org',
      path: '/wiki/${word.replaceAll(' ', '_')}',
      fragment: heading,
    ),
    search: (text) => Uri.https('en.wiktionary.org', '/w/index.php', {
      'search': text,
    }),
  );
}

/// Languages by the English name of their sections on Wiktionary.
const _englishNames = {
  'ar': 'Arabic',
  'de': 'German',
  'el': 'Greek',
  'en': 'English',
  'es': 'Spanish',
  'fr': 'French',
  'he': 'Hebrew',
  'hi': 'Hindi',
  'it': 'Italian',
  'ko': 'Korean',
  'nl': 'Dutch',
  'pl': 'Polish',
  'pt': 'Portuguese',
  'ru': 'Russian',
  'sv': 'Swedish',
  'th': 'Thai',
  'tr': 'Turkish',
  'uk': 'Ukrainian',
  'vi': 'Vietnamese',
  'zh': 'Chinese',
};
