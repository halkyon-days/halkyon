import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';

/// The boundary to the instance's dictionaries. Tests replace it with a
/// fake.
abstract interface class DictionaryGateway() {
  /// The dictionaries the instance holds.
  Future<List<Dictionary>> dictionaries();

  /// The entries of [dictionary] that [query] finds, best first: words or
  /// characters, as it holds.
  Future<List<DictionaryItem>> search(Dictionary dictionary, String query);

  /// The entries of [dictionary] with a key that is one of [keys], by
  /// that key, each key's best first; keys without entries left out.
  Future<Map<String, List<DictionaryItem>>> withKeys(
    Dictionary dictionary,
    List<String> keys,
  );

  /// How many entries of [dictionary] carry [label].
  Future<int> countLabelled(Dictionary dictionary, String label);

  /// Of the entries [versions] names (each id with the version a card
  /// keeps of it), those [dictionary] corrected since: as they are now.
  Future<List<DictionaryItem>> changed(
    Dictionary dictionary,
    Map<String, String> versions,
  );

  /// The entries of [dictionary] with the ids [ids], in that order; those
  /// gone from it left out.
  Future<List<DictionaryItem>> entries(Dictionary dictionary, List<String> ids);

  /// The entries of [dictionary] that carry [label], in its order: [limit]
  /// of them after the first [offset].
  Future<List<DictionaryItem>> labelled(
    Dictionary dictionary,
    String label, {
    required int offset,
    required int limit,
  });
}
