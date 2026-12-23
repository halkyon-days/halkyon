import 'package:halkyone_halkyon_core/core/content/revision_merge.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/dictionary_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';

/// Cards behind their dictionary: made from an entry the source corrected
/// since, and the corrections taken into them (decided 2026-10-09: by
/// offer, never by themselves).
class DictionaryUpdates(
  final DictionaryRepository _dictionaries,
  final CardRepository _cards,
) {
  /// Of [cards], those made from an entry of the dictionaries of a
  /// studyset in [languages] (its words and its characters) that the source
  /// corrected since, by card id, each with its entry as it is now. Cards
  /// made before versions aren't asked about.
  Future<Map<String, DictionaryItem>> behind(
    List<Card> cards,
    StudysetLanguages languages,
  ) async {
    final behind = <String, DictionaryItem>{};
    for (final kind in DictionaryKind.values) {
      final dictionary = await _dictionaries.dictionaryFor(
        languages,
        kind: kind,
      );
      if (dictionary == null) {
        continue;
      }
      // Each entry's cards with the version each keeps.
      final cardsOf = <String, List<(String, String)>>{};
      for (final card in cards) {
        if ((card.content.entry, card.content.entryVersion)
            case (
              (:final source, :final id)?,
              final version?,
            )
            when source == dictionary.source) {
          (cardsOf[id] ??= []).add((card.id, version));
        }
      }
      final versions = {
        for (final MapEntry(key: id, value: kept) in cardsOf.entries)
          // Cards of one entry keeping different versions: one no entry
          // has, so the entry comes back and each card is compared.
          id: {for (final (_, version) in kept) version}.length == 1
              ? kept.first.$2
              : '',
      };
      final changed = await _dictionaries.changed(dictionary, versions);
      for (final item in changed) {
        for (final (cardId, version)
            in cardsOf[item.ref.id] ?? const <(String, String)>[]) {
          if (version != item.version) {
            behind[cardId] = item;
          }
        }
      }
    }
    return behind;
  }

  /// Takes the corrections of each item of [behind] into its card, by the
  /// card's id, all at once ([CardRepository.takeDictionaryUpdates]).
  Future<Map<String, UpdateTaken>> take(Map<String, DictionaryItem> behind) =>
      _cards.takeDictionaryUpdates({
        for (final MapEntry(key: cardId, value: item) in behind.entries)
          cardId: item.updated,
      });
}
