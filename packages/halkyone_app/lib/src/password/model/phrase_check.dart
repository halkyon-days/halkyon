import 'dart:math';

import 'package:halkyone_core/halkyone_core.dart' show bip39English;

/// Which words of a recovery phrase of [length] words the person types back
/// (ADR 0017: three, chosen at random, so it was written down rather than
/// glanced at), in order, by their positions from 0.
List<int> wordsToCheck(int length, {Random? random, int count = 3}) {
  final chosen = <int>{};
  final pick = random ?? Random.secure();
  while (chosen.length < count && chosen.length < length) {
    chosen.add(pick.nextInt(length));
  }
  return chosen.toList()..sort();
}

final _phraseWords = bip39English.toSet();

/// Whether [word] is one a recovery phrase is made of (BIP-39's English
/// list), whatever its case and the spaces around it: a word typed back
/// that isn't is a typo, caught before the words are compared.
bool isPhraseWord(String word) =>
    _phraseWords.contains(word.trim().toLowerCase());

/// The words of BIP-39's English list beginning with what [typed] begins,
/// at most [limit], in the list's order; none where [typed] is empty or
/// a whole word no other begins with.
List<String> phraseWordsBeginning(String typed, {int limit = 5}) {
  final start = typed.trim().toLowerCase();
  if (start.isEmpty) {
    return const [];
  }
  final words = bip39English
      .where((word) => word.startsWith(start))
      .take(limit)
      .toList();
  return words.length == 1 && words.single == start ? const [] : words;
}

/// The words of [phrase], in order.
List<String> wordsOf(String phrase) =>
    phrase.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();

/// Whether [typed] are [phrase]'s words at [positions], whatever their case
/// and the spaces around them.
bool checksPhrase(String phrase, List<int> positions, List<String> typed) {
  final words = wordsOf(phrase);
  if (typed.length != positions.length) {
    return false;
  }
  for (var i = 0; i < positions.length; i++) {
    if (typed[i].trim().toLowerCase() != words[positions[i]].toLowerCase()) {
      return false;
    }
  }
  return true;
}
