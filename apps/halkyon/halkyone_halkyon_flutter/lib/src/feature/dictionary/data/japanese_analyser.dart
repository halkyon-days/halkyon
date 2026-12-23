import 'dart:io';
import 'dart:isolate';

import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/device_dictionary_store.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/analysed_words.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/mecab_tokens.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/sentence_words.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/ve_words.dart';
import 'package:mecab_for_dart/mecab_dart.dart';

/// Cuts Japanese into words on the device and looks them up there (ADR
/// 0012): MeCab with IPADIC, Ve's rules, and the instance's dictionary as
/// the device holds it, built from the instance's export. Tests
/// replace it with a fake: MeCab needs IPADIC, which the app downloads.
abstract interface class JapaneseAnalyser() {
  /// [sentences], each cut into the words of the dictionary in [database],
  /// MeCab reading them with the dictionary in the folder [ipadic].
  Future<List<List<SentencePart>>> wordsOf({
    required String ipadic,
    required String database,
    required List<String> sentences,
  });

  /// [text], a stretch of a line chosen by hand from [start], looked up as
  /// one word in the dictionary in [database].
  Future<SentencePart> wordOfStretch({
    required String database,
    required String text,
    required int start,
  });
}

/// [JapaneseAnalyser] running MeCab and SQLite on an isolate of its own for
/// each call, so the screen never waits on them. Each opens IPADIC and the
/// database anew, which takes milliseconds: lines are cut a few at once,
/// then a whole video's.
class IsolateJapaneseAnalyser() implements JapaneseAnalyser {
  @override
  Future<List<List<SentencePart>>> wordsOf({
    required String ipadic,
    required String database,
    required List<String> sentences,
  }) => Isolate.run(() => _wordsOf(ipadic, database, sentences));

  @override
  Future<SentencePart> wordOfStretch({
    required String database,
    required String text,
    required int start,
  }) => Isolate.run(() => _wordOfStretch(database, text, start));
}

Future<List<List<SentencePart>>> _wordsOf(
  String ipadic,
  String database,
  List<String> sentences,
) async {
  final mecab = await Mecab.create(dictDir: ipadic);
  try {
    final store = DeviceDictionaryStore.open(File(database));
    try {
      return [
        for (final sentence in sentences)
          analyseSentence(sentence, mecab.rawParse, store.withKeys),
      ];
    } finally {
      store.close();
    }
  } finally {
    mecab.dispose();
  }
}

SentencePart _wordOfStretch(String database, String text, int start) {
  final store = DeviceDictionaryStore.open(File(database));
  try {
    final keys = stretchKeys(text);
    return stretchPart(
      text,
      start,
      keys.isEmpty ? const {} : store.withKeys(keys),
    );
  } finally {
    store.close();
  }
}

/// [sentence] cut into words: MeCab's output for it ([parse]) grouped by
/// Ve's rules, each word looked up by its keys ([lookUp]). MeCab reads a
/// line at a time, so it is given the sentence with every space, line break
/// and tab as a plain space, which keeps every place in it.
List<SentencePart> analyseSentence(
  String sentence,
  String Function(String text) parse,
  Map<String, List<DictionaryItem>> Function(Iterable<String> keys) lookUp,
) {
  final words = veWords(
    mecabTokens(sentence, parse(sentence.replaceAll(RegExp(r'\s'), ' '))),
  );
  return analysedSentenceParts(
    sentence,
    words,
    lookUp(analysedSentenceKeys(sentence, words)),
  );
}
