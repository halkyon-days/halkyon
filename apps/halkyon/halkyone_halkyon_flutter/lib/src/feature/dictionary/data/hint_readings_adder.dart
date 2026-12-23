import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/dictionary_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/hint_readings.dart';

/// What adding readings to hints came to: of `total` hints, `tatoeba` took
/// Tatoeba's readings, `automatic` the dictionary's words', and `none` had
/// none to add (readings already, no kanji or hanzi, no word found, another
/// language, or a card with changes to settle).
typedef HintReadingsAdded = ({
  int total,
  int tatoeba,
  int automatic,
  int none,
});

/// Adds readings to the hints of a studyset's cards and its topics' that
/// have none (the developer's, 17 Nov 2026: hints written before 10 Nov
/// 2026 have none, as only cards added from the dictionary take them):
/// over Japanese furigana, over Chinese pinyin, Taiwan's too, as the
/// dictionaries hold no zhuyin. A sentence one of the dictionary's examples
/// is (Tatoeba's, whitespace aside: the card's own word's first, then the
/// words it holds) takes the readings Tatoeba transcribed; any other the
/// readings of the words the dictionary cuts it into
/// ([DictionaryRepository.wordsOf]: on the device where it holds the
/// dictionary, else on the instance, which keeps none of the text). Both
/// are marked as no one reviewed them. Each card changed is saved as an
/// edit, so it syncs and seals as one; a hint with readings is left alone,
/// so a second run adds nothing.
class HintReadingsAdder(
  final DictionaryRepository _dictionaries,
  final CardRepository _cards,
  final StudysetRepository _studysets,
) {
  /// How many cards are worked on at once: their sentences looked up in
  /// one go, then progress told.
  static const cardsAtOnce = 40;

  /// Whether a card in [studysetId] or anything inside it, in Japanese or
  /// Chinese, has a hint without readings that could take some.
  Future<bool> hasHintsWithoutReadings(String studysetId) async {
    final all = await _studysets.all();
    for (final id in subtreeOf(studysetId, all)) {
      if (HintReadingsLanguage.of(languagesOf(id, all)) == null) {
        continue;
      }
      for (final card in await _cards.cardsOf(id)) {
        if (!card.hasConflict &&
            card.content.hints.any((hint) => hintSentences(hint).isNotEmpty)) {
          return true;
        }
      }
    }
    return false;
  }

  /// Adds readings to the hints in [studysetId] and everything inside it,
  /// archived topics too, or only to the cards [only] names among them
  /// (the card browser's, those it shows); [onProgress] hears how many of
  /// how many hints were looked at.
  Future<HintReadingsAdded> addTo(
    String studysetId, {
    Set<String>? only,
    void Function(int done, int total)? onProgress,
  }) async {
    final groups = await _groupsOf(studysetId, only: only);
    final total = [
      for (final group in groups)
        for (final card in group.cards) card.content.hints.length,
    ].fold(0, (sum, count) => sum + count);
    return await _add(groups, total, onProgress);
  }

  /// The cards of [studysetId] and everything inside it, those [only] names
  /// alone where given, by the language their hints are read in and the
  /// dictionary that reads them.
  Future<
    List<
      ({
        HintReadingsLanguage language,
        Dictionary? dictionary,
        List<Card> cards,
      })
    >
  >
  _groupsOf(String studysetId, {Set<String>? only}) async {
    final all = await _studysets.all();
    final dictionaries = <String, Dictionary?>{};
    final groups =
        <
          ({
            HintReadingsLanguage language,
            Dictionary? dictionary,
            List<Card> cards,
          })
        >[];
    for (final id in subtreeOf(studysetId, all)) {
      final cards = [
        for (final card in await _cards.cardsOf(id))
          if (only == null || only.contains(card.id)) card,
      ];
      final languages = languagesOf(id, all);
      final reading = HintReadingsLanguage.of(languages);
      if (reading == null) {
        groups.add((
          language: HintReadingsLanguage.japanese,
          dictionary: null,
          cards: cards,
        ));
        continue;
      }
      final other = reading.tag == languages.front
          ? languages.back
          : languages.front;
      final key = '${reading.tag}|$other';
      final dictionary = dictionaries.containsKey(key)
          ? dictionaries[key]
          : dictionaries[key] = await _dictionaries.dictionaryFor((
              front: reading.tag,
              back: other,
            ));
      groups.add((
        language: reading.language,
        dictionary: dictionary,
        cards: cards,
      ));
    }
    return groups;
  }

  Future<HintReadingsAdded> _add(
    List<
      ({
        HintReadingsLanguage language,
        Dictionary? dictionary,
        List<Card> cards,
      })
    >
    groups,
    int total,
    void Function(int done, int total)? onProgress,
  ) async {
    var (done, tatoeba, automatic, none) = (0, 0, 0, 0);
    onProgress?.call(0, total);
    for (final (:language, :dictionary, :cards) in groups) {
      for (var at = 0; at < cards.length; at += cardsAtOnce) {
        final batch = cards.sublist(
          at,
          (at + cardsAtOnce).clamp(0, cards.length),
        );
        final counts = await _batch(batch, language, dictionary);
        tatoeba += counts.tatoeba;
        automatic += counts.automatic;
        none += counts.none;
        done += [
          for (final card in batch) card.content.hints.length,
        ].fold(0, (sum, count) => sum + count);
        onProgress?.call(done, total);
      }
    }
    return (
      total: total,
      tatoeba: tatoeba,
      automatic: automatic,
      none: none,
    );
  }

  /// Adds readings to the hints of [cards], whose studyset is in
  /// [language], from [dictionary] (none: no readings to add).
  Future<({int tatoeba, int automatic, int none})> _batch(
    List<Card> cards,
    HintReadingsLanguage language,
    Dictionary? dictionary,
  ) async {
    int hintsOf(Iterable<Card> cards) =>
        cards.fold(0, (sum, card) => sum + card.content.hints.length);
    if (dictionary == null) {
      return (tatoeba: 0, automatic: 0, none: hintsOf(cards));
    }
    // A card with changes to settle is left for the person: saving it
    // would settle them unseen.
    final open = [
      for (final card in cards)
        if (!card.hasConflict &&
            card.content.hints.any((hint) => hintSentences(hint).isNotEmpty))
          card,
    ];
    final skipped = hintsOf(cards) - hintsOf(open);
    if (open.isEmpty) {
      return (tatoeba: 0, automatic: 0, none: skipped);
    }

    // The words the cards were made from, whose examples their hints came
    // from: Tatoeba's sentences by the entry alone, the text never sent.
    final ownIds = {
      for (final card in open)
        if (card.content.entry case (:final source, :final id)
            when source == dictionary.source)
          id,
    };
    final own = {
      for (final item in await _dictionaries.entries(
        dictionary,
        ownIds.toList(),
      ))
        if (item is DictionaryWord) item.ref.id: item,
    };
    final fromTatoeba = <String, List<ExampleRuby>>{};
    final unmatched = <String>{};
    for (final card in open) {
      final word = switch (card.content.entry) {
        (:final source, :final id) when source == dictionary.source => own[id],
        _ => null,
      };
      for (final hint in card.content.hints) {
        for (final sentence in hintSentences(hint)) {
          final ruby = word == null ? null : tatoebaRuby(sentence, [word]);
          if (ruby != null) {
            fromTatoeba[sentence] = ruby;
          } else {
            unmatched.add(sentence);
          }
        }
      }
    }
    unmatched.removeAll(fromTatoeba.keys);
    final automaticRubies = <String, List<ExampleRuby>>{};
    if (unmatched.isNotEmpty) {
      final sentences = unmatched.toList();
      final cut = await _dictionaries.wordsOf(dictionary, sentences);
      for (final (index, sentence) in sentences.indexed) {
        final parts = cut[index];
        final words = [for (final part in parts) ...part.entries];
        if (tatoebaRuby(sentence, words) case final ruby?) {
          fromTatoeba[sentence] = ruby;
        } else {
          automaticRubies[sentence] = automaticRuby(parts, language);
        }
      }
    }

    var (tatoeba, automatic, none) = (0, 0, skipped);
    for (final card in open) {
      var changed = false;
      final hints = [
        for (final hint in card.content.hints)
          () {
            final readings = {
              for (final sentence in hintSentences(hint))
                if (fromTatoeba[sentence] ?? automaticRubies[sentence]
                    case final ruby? when ruby.isNotEmpty)
                  sentence: ruby,
            };
            if (readings.isEmpty) {
              none++;
              return hint;
            }
            if (readings.keys.any(fromTatoeba.containsKey)) {
              tatoeba++;
            } else {
              automatic++;
            }
            changed = true;
            return hintWithReadings(hint, readings);
          }(),
      ];
      if (changed) {
        await _cards.save(card, card.content.copyWith(hints: hints));
      }
    }
    return (tatoeba: tatoeba, automatic: automatic, none: none);
  }
}
