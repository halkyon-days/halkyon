/// [tag]'s language alone, lower case (`zh` for `zh-Hant-TW`); '' for none.
String primaryLanguageOf(String? tag) =>
    (tag ?? '').split('-').first.toLowerCase();

/// Whether [tag] (BCP 47) is Chinese written in traditional characters: its
/// script (`zh-Hant`) or a region that writes them (Taiwan, Hong Kong,
/// Macau).
bool isTraditionalChinese(String? tag) {
  final parts = (tag ?? '').toLowerCase().split('-');
  return parts.first == 'zh' &&
      const ['hant', 'tw', 'hk', 'mo'].any(parts.contains);
}

/// A word's [reading] as shown beside it in [language]: Korean's, its
/// pronunciation where it differs from the spelling, in brackets as
/// dictionaries print it (`[가치]`); others as they are (kana, pinyin).
String shownReading(String reading, String? language) =>
    primaryLanguageOf(language) == 'ko' ? '[$reading]' : reading;
