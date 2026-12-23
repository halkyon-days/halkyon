import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/dictionary_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';

/// [DictionaryGateway] asking the instance through the Serverpod client.
class ServerpodDictionaryGateway(final protocol.Client _client)
    implements DictionaryGateway {
  /// The dictionaries, but those of a kind this app doesn't know (a newer
  /// instance's).
  @override
  Future<List<Dictionary>> dictionaries() async => [
    for (final source in await _client.dictionary.dictionaries())
      if (DictionaryKind.values.asNameMap()[source.kind] case final kind?)
        Dictionary(
          source: source.source,
          sourceVersion: source.sourceVersion,
          kind: kind,
          language: source.language,
          glossLanguage: source.glossLanguage,
          license: source.license,
          credits: [
            for (final credit in source.credits)
              (
                name: credit.name,
                by: credit.by,
                license: credit.license,
                url: credit.url,
              ),
          ],
          entryCount: source.entryCount,
        ),
  ];

  @override
  Future<List<DictionaryItem>> search(
    Dictionary dictionary,
    String query,
  ) async => [
    for (final hit in await _client.dictionary.search(
      dictionary.source,
      dictionary.glossLanguage,
      query,
    ))
      _item(dictionary, hit),
  ];

  @override
  Future<Map<String, List<DictionaryItem>>> withKeys(
    Dictionary dictionary,
    List<String> keys,
  ) async {
    final byKey = <String, List<DictionaryItem>>{};
    for (final found in await _client.dictionary.withKeys(
      dictionary.source,
      dictionary.glossLanguage,
      keys,
    )) {
      (byKey[found.key] ??= []).add(_item(dictionary, found.hit));
    }
    return byKey;
  }

  @override
  Future<List<DictionaryItem>> changed(
    Dictionary dictionary,
    Map<String, String> versions,
  ) async => [
    for (final hit in await _client.dictionary.changed(
      dictionary.source,
      dictionary.glossLanguage,
      versions,
    ))
      _item(dictionary, hit),
  ];

  @override
  Future<List<DictionaryItem>> entries(
    Dictionary dictionary,
    List<String> ids,
  ) async => [
    for (final hit in await _client.dictionary.entries(
      dictionary.source,
      dictionary.glossLanguage,
      ids,
    ))
      _item(dictionary, hit),
  ];

  @override
  Future<int> countLabelled(Dictionary dictionary, String label) =>
      _client.dictionary.countLabelled(
        dictionary.source,
        dictionary.glossLanguage,
        label,
      );

  @override
  Future<List<DictionaryItem>> labelled(
    Dictionary dictionary,
    String label, {
    required int offset,
    required int limit,
  }) async => [
    for (final hit in await _client.dictionary.labelled(
      dictionary.source,
      dictionary.glossLanguage,
      label,
      offset: offset,
      limit: limit,
    ))
      _item(dictionary, hit),
  ];

  /// [hit] as a word or a character, as [dictionary] holds.
  DictionaryItem _item(Dictionary dictionary, protocol.DictionaryHit hit) =>
      switch (dictionary.kind) {
        DictionaryKind.words => DictionaryWord.fromEntry(
          ref: (source: hit.source, id: hit.sourceId),
          headword: hit.headword,
          reading: hit.reading,
          labels: hit.labels,
          entry: hit.entry,
          version: hit.version,
          language: dictionary.language,
          glossLanguage: dictionary.glossLanguage,
        ),
        DictionaryKind.characters => DictionaryCharacter.fromEntry(
          ref: (source: hit.source, id: hit.sourceId),
          headword: hit.headword,
          labels: hit.labels,
          entry: hit.entry,
          version: hit.version,
          language: dictionary.language,
        ),
      };
}
