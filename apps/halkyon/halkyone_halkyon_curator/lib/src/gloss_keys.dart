/// What a search for a meaning matches in [gloss], lower case: the gloss
/// without its remarks in brackets, and without a leading "to" or article
/// too (`to eat` gives `to eat` and `eat`; `the sun (in the sky)` gives
/// `the sun` and `sun`). Empty for a gloss of remarks only. Meanings in
/// German ([language] `de`) lose their article or `sich` instead
/// (`das Haus` gives `das haus` and `haus`).
List<String> glossKeys(String gloss, {String language = 'en'}) {
  final plain = gloss
      .toLowerCase()
      .replaceAll(RegExp(r'\([^)]*\)'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (plain.isEmpty) {
    return const [];
  }
  final bare = plain.replaceFirst(_leading[language] ?? _leading['en']!, '');
  return {plain, bare}.toList();
}

/// The words a meaning may start with that a search does without.
final _leading = {
  'en': RegExp('^(to|a|an|the) '),
  'de': RegExp('^(der|die|das|den|dem|des|ein|eine|einen|einem|einer|sich) '),
};
