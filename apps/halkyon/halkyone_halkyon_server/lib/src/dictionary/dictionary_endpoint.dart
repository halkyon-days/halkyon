import 'dart:math' as math;

import 'package:halkyone_halkyon_server/src/dictionary/device_dictionaries.dart';
import 'package:halkyone_halkyon_server/src/dictionary/dictionary_loader.dart';
import 'package:halkyone_halkyon_server/src/dictionary/dictionary_search.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';

/// The dictionaries the instance holds, to look words up in and to take
/// words from by a label (all JLPT N5 words). A dictionary is one source
/// in one meaning language (`jmdict` in `en`). Reference data: any
/// signed-in person may read all of it.
class DictionaryEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  /// The most a search returns.
  static const maxSearchResults = 50;

  /// The most one page of labelled entries holds.
  static const maxPage = 500;

  /// The files a device studying [language] downloads to cut its text into
  /// words and look them up by itself (ADR 0012): for Japanese MeCab's
  /// IPADIC and JMdict as this instance holds it; none while one of them is
  /// being made, and none for other languages.
  Future<List<DeviceDictionaryFile>> deviceFiles(
    Session session,
    String language,
  ) => DeviceDictionaries.of(session.serverpod).filesFor(session, language);

  /// The dictionaries there are, with whose work they are.
  Future<List<DictionarySource>> dictionaries(Session session) =>
      DictionarySource.db.find(
        session,
        orderBy: (t) => t.language,
      );

  /// The entries of the dictionary of [source] with meanings in
  /// [glossLanguage] that [query] finds, best first: those with a key that
  /// is the query, then a loose key that is (`sushi` for すうし), then a key
  /// starting with it, then a loose key; each in the dictionary's order. At
  /// most [limit] (30 unless given). None for a dictionary the instance
  /// doesn't hold.
  Future<List<DictionaryHit>> search(
    Session session,
    String source,
    String glossLanguage,
    String query, {
    int? limit,
  }) async {
    final dictionary = await DictionarySource.db.findFirstRow(
      session,
      where: (t) =>
          t.source.equals(source) & t.glossLanguage.equals(glossLanguage),
    );
    if (dictionary == null) {
      return const [];
    }
    final variants = queryVariants(dictionary.language, query);
    if (variants.isEmpty) {
      return const [];
    }
    final count = (limit ?? 30).clamp(1, maxSearchResults);
    final entries = await hasSearchKeys(session, source, glossLanguage)
        ? await _byKeys(session, source, glossLanguage, variants, count)
        : await _byBarredKeys(session, source, glossLanguage, variants, count);
    return [for (final entry in entries) _hit(entry)];
  }

  /// The first [count] entries [variants] find through the dictionary's
  /// search keys (`DictionarySearchKey`), in [search]'s order, then by the
  /// entry's id in its source. A variant's keys are found by their first
  /// characters, up to three, which the index holds, and a longer variant's
  /// among those by LIKE.
  Future<List<DictionaryEntry>> _byKeys(
    Session session,
    String source,
    String glossLanguage,
    List<String> variants,
    int count,
  ) async {
    final parameters = <String, Object?>{
      'source': source,
      'glossLanguage': glossLanguage,
      'limit': count,
    };
    final starting = <String>[];
    final whole = <String>[];
    for (final (i, variant) in variants.indexed) {
      // As the keys hold it: a bar is a space there.
      final key = variant.replaceAll('|', ' ');
      final length = key.runes.length;
      final starts = math.min(length, 3);
      parameters['whole$i'] = key;
      whole.add('"key" = @whole$i');
      for (var n = 1; n <= starts; n++) {
        parameters['start${n}of$i'] = keyStart(key, n);
      }
      if (length > 3) {
        parameters['starts$i'] = '${likeEscaped(variant)}%';
      }
      starting.add(
        [
          for (var n = 1; n <= starts; n++) '"start$n" = @start${n}of$i',
          if (length > 3) '"key" LIKE @starts$i',
        ].join(' AND '),
      );
    }
    final isWhole = whole.join(' OR ');
    // SELECT "sourceId" FROM "dictionary_search_key" WHERE the dictionary
    //   is this one AND a key starts with a variant, GROUP BY entry,
    //   ORDER BY its best tier (a key that is a variant, a loose key that
    //   is, a key starting with one, a loose key), its rank, its id.
    final rows = await session.db.unsafeQuery(
      'SELECT "sourceId" FROM "dictionary_search_key" '
      'WHERE "source" = @source AND "glossLanguage" = @glossLanguage '
      'AND ((${starting.join(') OR (')})) '
      'GROUP BY "sourceId" '
      'ORDER BY min(CASE '
      'WHEN NOT "loose" AND ($isWhole) THEN 0 '
      'WHEN "loose" AND ($isWhole) THEN 1 '
      'WHEN NOT "loose" THEN 2 ELSE 3 END), min("rank"), "sourceId" '
      'LIMIT @limit',
      parameters: QueryParameters.named(parameters),
    );
    final sourceIds = [for (final row in rows) row.first! as String];
    final bySourceId = {
      for (final entry in await DictionaryEntry.db.find(
        session,
        where: (t) =>
            t.source.equals(source) &
            t.glossLanguage.equals(glossLanguage) &
            t.sourceId.inSet(sourceIds.toSet()),
      ))
        entry.sourceId: entry,
    };
    return [for (final id in sourceIds) ?bySourceId[id]];
  }

  /// [_byKeys] as the search was before search keys had rows of their own:
  /// LIKE over every entry's barred keys, which reads them all. Only for a
  /// dictionary loaded before them, until it loads again, which the server
  /// does as it starts.
  Future<List<DictionaryEntry>> _byBarredKeys(
    Session session,
    String source,
    String glossLanguage,
    List<String> variants,
    int count,
  ) async {
    // One scan, in the order the tiers give: a key that is the query, a
    // loose key that is, a key starting with it, a loose key starting with
    // it; within each the dictionary's order. A key that is the query also
    // starts with it, so the prefix patterns pick every candidate.
    String any(String column, String pattern) => [
      for (var i = 0; i < variants.length; i++) '"$column" LIKE @$pattern$i',
    ].join(' OR ');
    final rows = await session.db.unsafeQuery(
      'SELECT "id" FROM "dictionary_entry" '
      'WHERE "source" = @source AND "glossLanguage" = @glossLanguage '
      'AND (${any('searchKeys', 'starts')} OR ${any('looseKeys', 'starts')}) '
      'ORDER BY CASE '
      'WHEN ${any('searchKeys', 'whole')} THEN 0 '
      'WHEN ${any('looseKeys', 'whole')} THEN 1 '
      'WHEN ${any('searchKeys', 'starts')} THEN 2 '
      'ELSE 3 END, "rank", "id" '
      'LIMIT @limit',
      parameters: QueryParameters.named({
        'source': source,
        'glossLanguage': glossLanguage,
        'limit': count,
        for (final (i, variant) in variants.indexed) ...{
          // LIKE '%|eat|%' for a key that is "eat", '%|eat%' for one
          // starting with it.
          'whole$i': '%|${likeEscaped(variant)}|%',
          'starts$i': '%|${likeEscaped(variant)}%',
        },
      }),
    );
    final ids = [for (final row in rows) row.first! as int];
    final byId = {
      for (final entry in await DictionaryEntry.db.find(
        session,
        where: (t) => t.id.inSet(ids.toSet()),
      ))
        entry.id: entry,
    };
    return [for (final id in ids) ?byId[id]];
  }

  /// The most keys [withKeys] takes at once.
  static const maxKeys = 4000;

  /// The most entries [withKeys] gives for one key.
  static const maxPerKey = 8;

  /// The entries of the dictionary of [source] with meanings in
  /// [glossLanguage] that have a key that is one of [keys] (at most
  /// [maxKeys]), each with that key; for each key its first [maxPerKey]
  /// entries in the dictionary's order. The app asks for every part of a
  /// sentence that may be a word (`食べられなかった`, and `食べる`, which
  /// that is a form of), to cut it into words with one request. Keys are
  /// compared as written, without the variants a search tries: they come
  /// from text, not from typing; a key with a space is never one.
  Future<List<DictionaryKeyHit>> withKeys(
    Session session,
    String source,
    String glossLanguage,
    List<String> keys,
  ) async {
    if (keys.length > maxKeys) {
      throw ArgumentError.value(
        keys.length,
        'keys',
        'At most $maxKeys at once',
      );
    }
    final asked = {
      for (final key in keys)
        if (key.trim().isNotEmpty && !key.contains('|')) key.toLowerCase(),
    };
    if (asked.isEmpty) {
      return const [];
    }
    // SELECT "key", "sourceId" FROM "dictionary_key" WHERE the dictionary
    // is this one AND the key is one asked for; the first few of each key
    // by rank, in that order. Its index finds each key's rows.
    final rows = await session.db.unsafeQuery(
      'SELECT "key", "sourceId" FROM ('
      'SELECT "key", "sourceId", row_number() OVER '
      '(PARTITION BY "key" ORDER BY "rank", "sourceId") AS "place" '
      'FROM "dictionary_key" '
      'WHERE "source" = @source AND "glossLanguage" = @glossLanguage '
      'AND "key" = ANY(@keys)'
      ') AS found WHERE "place" <= @perKey ORDER BY "key", "place"',
      parameters: QueryParameters.named({
        'source': source,
        'glossLanguage': glossLanguage,
        'keys': asked.toList(),
        'perKey': maxPerKey,
      }),
    );
    final found = [
      for (final row in rows)
        (key: row[0]! as String, sourceId: row[1]! as String),
    ];
    final bySourceId = {
      for (final entry in await DictionaryEntry.db.find(
        session,
        where: (t) =>
            t.source.equals(source) &
            t.glossLanguage.equals(glossLanguage) &
            t.sourceId.inSet({for (final each in found) each.sourceId}),
      ))
        entry.sourceId: entry,
    };
    return [
      for (final each in found)
        if (bySourceId[each.sourceId] case final entry?)
          DictionaryKeyHit(key: each.key, hit: _hit(entry)),
    ];
  }

  /// How many entries of the dictionary of [source] with meanings in
  /// [glossLanguage] carry [label].
  Future<int> countLabelled(
    Session session,
    String source,
    String glossLanguage,
    String label,
  ) => DictionaryEntry.db.count(
    session,
    where: (t) =>
        t.source.equals(source) &
        t.glossLanguage.equals(glossLanguage) &
        t.labels.like('%|${likeEscaped(label)}|%'),
  );

  /// The entries that carry [label], in the dictionary's order: [limit] of
  /// them (100 unless given, at most [maxPage]) after the first [offset].
  Future<List<DictionaryHit>> labelled(
    Session session,
    String source,
    String glossLanguage,
    String label, {
    int? offset,
    int? limit,
  }) async => [
    for (final entry in await DictionaryEntry.db.find(
      session,
      where: (t) =>
          t.source.equals(source) &
          t.glossLanguage.equals(glossLanguage) &
          t.labels.like('%|${likeEscaped(label)}|%'),
      // Many share a rank (every other common word): the id breaks the tie,
      // so pages neither repeat nor skip one.
      orderByList: (t) => [t.rank, t.id],
      offset: (offset ?? 0).clamp(0, 1 << 30),
      limit: (limit ?? 100).clamp(1, maxPage),
    ))
      _hit(entry),
  ];

  /// The most entries [changed] compares at once.
  static const maxCompared = 1000;

  /// The entries of the dictionary of [source] with meanings in
  /// [glossLanguage] that changed since cards were made from them: of
  /// [versions] (an entry's id and the version a card keeps of it, at most
  /// [maxCompared]), those whose version is another now. An entry gone
  /// from the source isn't among them; nor is one loaded before versions,
  /// until its source is loaded again.
  Future<List<DictionaryHit>> changed(
    Session session,
    String source,
    String glossLanguage,
    Map<String, String> versions,
  ) async {
    if (versions.length > maxCompared) {
      throw ArgumentError.value(
        versions.length,
        'versions',
        'At most $maxCompared at once',
      );
    }
    if (versions.isEmpty) {
      return const [];
    }
    return [
      for (final entry in await DictionaryEntry.db.find(
        session,
        where: (t) =>
            t.source.equals(source) &
            t.glossLanguage.equals(glossLanguage) &
            t.sourceId.inSet(versions.keys.toSet()),
      ))
        if (entry.version.isNotEmpty &&
            entry.version != versions[entry.sourceId])
          _hit(entry),
    ];
  }

  /// The entries of the dictionary of [source] with meanings in
  /// [glossLanguage] by their ids ([sourceIds], at most [maxCompared]), in
  /// the order named: for cards an archive names by their entry, made as
  /// they would be from the dictionary. An entry gone from the source isn't
  /// among them.
  Future<List<DictionaryHit>> entries(
    Session session,
    String source,
    String glossLanguage,
    List<String> sourceIds,
  ) async {
    if (sourceIds.length > maxCompared) {
      throw ArgumentError.value(
        sourceIds.length,
        'sourceIds',
        'At most $maxCompared at once',
      );
    }
    if (sourceIds.isEmpty) {
      return const [];
    }
    final found = {
      for (final entry in await DictionaryEntry.db.find(
        session,
        where: (t) =>
            t.source.equals(source) &
            t.glossLanguage.equals(glossLanguage) &
            t.sourceId.inSet(sourceIds.toSet()),
      ))
        entry.sourceId: entry,
    };
    return [
      for (final id in sourceIds)
        if (found[id] case final entry?) _hit(entry),
    ];
  }

  DictionaryHit _hit(DictionaryEntry entry) => DictionaryHit(
    source: entry.source,
    sourceId: entry.sourceId,
    headword: entry.headword,
    reading: entry.reading,
    labels: [
      for (final label in entry.labels.split('|'))
        if (label.isNotEmpty) label,
    ],
    entry: entry.entry,
    version: entry.version.isEmpty ? null : entry.version,
  );
}
