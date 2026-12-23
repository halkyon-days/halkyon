import 'dart:developer';
import 'dart:math' as math;

import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/device_dictionaries.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/dictionary_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/sentence_words.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/text_words.dart';

/// The instance's dictionaries: which there are, words looked up in one,
/// and all its words with a label. Reference data on the server, so it needs
/// the instance to be reachable; the cards made from it don't. Lines in a
/// dictionary the device holds ([DeviceDictionaries]) are cut into words
/// and looked up on the device instead, their text never sent.
class DictionaryRepository(
  final DictionaryGateway _gateway,
  final DeviceDictionaries _device,
) {
  /// The dictionaries as last asked; asked again after a failure.
  List<Dictionary>? _known;

  /// How many words one request takes, when all words with a label come.
  static const page = 500;

  /// The dictionaries the instance holds, asked once.
  Future<List<Dictionary>> dictionaries() async =>
      _known ??= await _gateway.dictionaries();

  /// The dictionary of [kind] (words unless given) for a studyset in
  /// [languages]: of its front's language (the dictionary's tag as it is,
  /// else its language alone: `zh` for `zh-Hans`), with meanings in its
  /// back's, else in English, else in any; null when there is none, or no
  /// front language.
  Future<Dictionary?> dictionaryFor(
    StudysetLanguages languages, {
    DictionaryKind kind = DictionaryKind.words,
  }) async {
    final front = languages.front;
    if (front == null) {
      return null;
    }
    String primary(String tag) => tag.split('-').first.toLowerCase();
    final ofKind = [
      for (final dictionary in await dictionaries())
        if (dictionary.kind == kind) dictionary,
    ];
    final exactly = [
      for (final dictionary in ofKind)
        if (dictionary.language == front) dictionary,
    ];
    final ofLanguage = exactly.isNotEmpty
        ? exactly
        : [
            for (final dictionary in ofKind)
              if (primary(dictionary.language) == primary(front)) dictionary,
          ];
    final back = languages.back;
    return ofLanguage
            .where(
              (dictionary) =>
                  back != null &&
                  primary(dictionary.glossLanguage) == primary(back),
            )
            .firstOrNull ??
        ofLanguage
            .where((dictionary) => dictionary.glossLanguage == 'en')
            .firstOrNull ??
        ofLanguage.firstOrNull;
  }

  /// The entries of [dictionary] that [query] finds, best first.
  Future<List<DictionaryItem>> search(Dictionary dictionary, String query) =>
      query.trim().isEmpty
      ? Future.value(const [])
      : _gateway.search(dictionary, query);

  /// How many entries one request compares, when cards ask whether their
  /// entries were corrected.
  static const comparedAtOnce = 500;

  /// Of the entries [versions] names (each id with the version a card
  /// keeps of it), those [dictionary] corrected since, as they are now;
  /// asked [comparedAtOnce] at a time.
  Future<List<DictionaryItem>> changed(
    Dictionary dictionary,
    Map<String, String> versions,
  ) async {
    final entries = versions.entries.toList();
    return [
      for (var at = 0; at < entries.length; at += comparedAtOnce)
        ...await _gateway.changed(
          dictionary,
          Map.fromEntries(
            entries.sublist(
              at,
              math.min(at + comparedAtOnce, entries.length),
            ),
          ),
        ),
    ];
  }

  /// The entries of [dictionary] with the ids [ids], in that order, those
  /// gone from it left out; asked [comparedAtOnce] at a time.
  Future<List<DictionaryItem>> entries(
    Dictionary dictionary,
    List<String> ids,
  ) async => [
    for (var at = 0; at < ids.length; at += comparedAtOnce)
      ...await _gateway.entries(
        dictionary,
        ids.sublist(at, math.min(at + comparedAtOnce, ids.length)),
      ),
  ];

  /// The most keys one look-up in the held dictionary asks for, when
  /// sentences are cut into words.
  static const keysAtOnce = 3000;

  /// Sentences cut into words already, by dictionary and sentence, and
  /// whether on the device; the oldest go once there are [_sentencesKept].
  final _parts = <(String, String, String, bool), List<SentencePart>>{};
  static const _sentencesKept = 5000;

  /// [sentences] each cut into the words of [dictionary], those cut before
  /// as they were: with MeCab where the device holds its dictionary (as
  /// Jisho.org cuts Japanese: MeCab and Ve's rules), else as its language is
  /// cut ([WordCutting]) with the keys looked up in as few look-ups as
  /// [keysAtOnce] allows, one sentence never split over two. Should MeCab
  /// fail, the sentences are cut as their language is.
  Future<List<List<SentencePart>>> wordsOf(
    Dictionary dictionary,
    List<String> sentences,
  ) async {
    if (_device.covers(dictionary)) {
      try {
        return await _onDevice(dictionary, sentences);
      } on Object catch (error, st) {
        log(
          'Cutting lines on the device failed',
          name: 'Dictionary',
          error: error,
          stackTrace: st,
        );
      }
    }
    (String, String, String, bool) keyOf(String sentence) =>
        (dictionary.source, dictionary.glossLanguage, sentence, false);
    final cutting = WordCutting.of(dictionary.language);
    final asking = <String, Set<String>>{
      for (final sentence in sentences.toSet())
        if (!_parts.containsKey(keyOf(sentence)))
          sentence: cutting.keysOf(sentence),
    };
    final batch = <String>[];
    final keys = <String>{};
    Future<void> ask() async {
      if (batch.isEmpty) {
        return;
      }
      final found = await _gateway.withKeys(dictionary, keys.toList());
      for (final sentence in batch) {
        _parts[keyOf(sentence)] = cutting.partsOf(sentence, found);
      }
      batch.clear();
      keys.clear();
    }

    for (final MapEntry(key: sentence, value: ofSentence) in asking.entries) {
      if (keys.length + ofSentence.length > keysAtOnce) {
        await ask();
      }
      batch.add(sentence);
      keys.addAll(ofSentence.take(keysAtOnce));
    }
    await ask();
    _forgetOldest();
    return [
      for (final sentence in sentences)
        _parts[keyOf(sentence)] ?? const <SentencePart>[],
    ];
  }

  /// [sentences] each cut into the words of [dictionary] on the device,
  /// those cut before as they were.
  Future<List<List<SentencePart>>> _onDevice(
    Dictionary dictionary,
    List<String> sentences,
  ) async {
    (String, String, String, bool) keyOf(String sentence) =>
        (dictionary.source, dictionary.glossLanguage, sentence, true);
    final asking = [
      for (final sentence in sentences.toSet())
        if (!_parts.containsKey(keyOf(sentence))) sentence,
    ];
    if (asking.isNotEmpty) {
      final cut = await _device.wordsOf(dictionary, asking);
      if (cut == null) {
        throw StateError('The device no longer holds ${dictionary.source}');
      }
      for (final (index, sentence) in asking.indexed) {
        _parts[keyOf(sentence)] = cut[index];
      }
      _forgetOldest();
    }
    return [
      for (final sentence in sentences)
        _parts[keyOf(sentence)] ?? const <SentencePart>[],
    ];
  }

  void _forgetOldest() {
    while (_parts.length > _sentencesKept) {
      _parts.remove(_parts.keys.first);
    }
  }

  /// Stretches chosen by hand looked up already, by dictionary and text;
  /// the oldest go once there are [_sentencesKept].
  final _stretches = <(String, String, String), SentencePart>{};

  /// [text], a stretch of a line chosen by hand from [start], looked up in
  /// [dictionary] as one word, as its language is cut ([WordCutting]): on
  /// the device where it holds the dictionary, else with one request for
  /// its keys; none for one asked before.
  Future<SentencePart> wordOfStretch(
    Dictionary dictionary,
    String text, {
    int start = 0,
  }) async {
    if (_device.covers(dictionary)) {
      try {
        if (await _device.wordOfStretch(dictionary, text, start: start)
            case final part?) {
          return part;
        }
      } on Object catch (error, st) {
        log(
          'Looking up a stretch on the device failed',
          name: 'Dictionary',
          error: error,
          stackTrace: st,
        );
      }
    }
    final key = (dictionary.source, dictionary.glossLanguage, text);
    if (_stretches[key] case final known?) {
      return SentencePart(
        text: known.text,
        start: start,
        entries: known.entries,
        steps: known.steps,
      );
    }
    final cutting = WordCutting.of(dictionary.language);
    final keys = cutting.stretchKeysOf(text);
    final found = keys.isEmpty
        ? const <String, List<DictionaryItem>>{}
        : await _gateway.withKeys(dictionary, keys.toList());
    final part = _stretches[key] = cutting.stretchPartOf(text, start, found);
    while (_stretches.length > _sentencesKept) {
      _stretches.remove(_stretches.keys.first);
    }
    return part;
  }

  /// How many entries of [dictionary] carry [label] (`jlpt:n5`).
  Future<int> countLabelled(Dictionary dictionary, String label) =>
      _gateway.countLabelled(dictionary, label);

  /// Every entry of [dictionary] that carries [label], in its order, a page
  /// at a time; [onProgress] hears how many have come so far.
  Future<List<DictionaryItem>> allLabelled(
    Dictionary dictionary,
    String label, {
    void Function(int count)? onProgress,
  }) async {
    final words = <DictionaryItem>[];
    while (true) {
      final next = await _gateway.labelled(
        dictionary,
        label,
        offset: words.length,
        limit: page,
      );
      words.addAll(next);
      onProgress?.call(words.length);
      if (next.length < page) {
        return words;
      }
    }
  }
}
