/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:serverpod_client/serverpod_client.dart' as _isc;

/// An entry of a dictionary the instance holds (JMdict, …): reference data for
/// everyone, owned by no one and never synced. The server loads it from a
/// dictionary file (dictionary_loader.dart; the format is the curator's README).
/// A card made from it copies what it needs and keeps the source and id only as
/// a soft reference, so loading a newer version never touches cards.
abstract class DictionaryEntry
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  DictionaryEntry._({
    this.id,
    required this.source,
    required this.sourceId,
    required this.language,
    required this.glossLanguage,
    required this.headword,
    this.reading,
    required this.rank,
    required this.labels,
    required this.searchKeys,
    required this.looseKeys,
    required this.entry,
    String? version,
  }) : version = version ?? '';

  factory DictionaryEntry({
    int? id,
    required String source,
    required String sourceId,
    required String language,
    required String glossLanguage,
    required String headword,
    String? reading,
    required int rank,
    required String labels,
    required String searchKeys,
    required String looseKeys,
    required String entry,
    String? version,
  }) = _DictionaryEntryImpl;

  factory DictionaryEntry.fromJson(Map<String, dynamic> jsonSerialization) {
    return DictionaryEntry(
      id: jsonSerialization['id'] as int?,
      source: jsonSerialization['source'] as String,
      sourceId: jsonSerialization['sourceId'] as String,
      language: jsonSerialization['language'] as String,
      glossLanguage: jsonSerialization['glossLanguage'] as String,
      headword: jsonSerialization['headword'] as String,
      reading: jsonSerialization['reading'] as String?,
      rank: jsonSerialization['rank'] as int,
      labels: jsonSerialization['labels'] as String,
      searchKeys: jsonSerialization['searchKeys'] as String,
      looseKeys: jsonSerialization['looseKeys'] as String,
      entry: jsonSerialization['entry'] as String,
      version: jsonSerialization['version'] as String?,
    );
  }

  /// The database id, set if the object has been inserted into the
  /// database or if it has been fetched from the database. Otherwise,
  /// the id will be null.
  int? id;

  /// The source its file names (`jmdict`).
  String source;

  /// Its id in the source.
  String sourceId;

  /// The words' language, a BCP 47 tag (`ja`).
  String language;

  /// The meanings' language (`en`).
  String glossLanguage;

  /// How the word is shown.
  String headword;

  /// How it is read; null when the headword is its own reading.
  String? reading;

  /// Its order among the source's entries, lower first.
  int rank;

  /// Its labels between bars (`|common|jlpt:n5|`), for LIKE to find one.
  String labels;

  /// What a search matches, lower case, between bars
  /// (`|食べる|たべる|taberu|eat|`). A search reads them from
  /// `DictionarySearchKey` since 2026-10-17; these stay for a dictionary
  /// loaded before, until it loads again, and for the server a deploy
  /// replaces, until a later release drops them.
  String searchKeys;

  /// What a search matches after every searchKeys match: spellings people
  /// type that aren't quite right (`sushi` for すうし), between bars too;
  /// kept as searchKeys are.
  String looseKeys;

  /// The entry as cards take it: its JSON, as the file holds it.
  String entry;

  /// A digest of what cards take of it (headword, reading, entry): a card
  /// keeps the one it was made from, and a different one means the source
  /// corrected the entry since. Empty until the source is loaded again.
  String version;

  /// Returns a shallow copy of this [DictionaryEntry]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  DictionaryEntry copyWith({
    int? id,
    String? source,
    String? sourceId,
    String? language,
    String? glossLanguage,
    String? headword,
    String? reading,
    int? rank,
    String? labels,
    String? searchKeys,
    String? looseKeys,
    String? entry,
    String? version,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'DictionaryEntry',
      if (id != null) 'id': id,
      'source': source,
      'sourceId': sourceId,
      'language': language,
      'glossLanguage': glossLanguage,
      'headword': headword,
      if (reading != null) 'reading': reading,
      'rank': rank,
      'labels': labels,
      'searchKeys': searchKeys,
      'looseKeys': looseKeys,
      'entry': entry,
      'version': version,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'DictionaryEntry',
      if (id != null) 'id': id,
      'source': source,
      'sourceId': sourceId,
      'language': language,
      'glossLanguage': glossLanguage,
      'headword': headword,
      if (reading != null) 'reading': reading,
      'rank': rank,
      'labels': labels,
      'searchKeys': searchKeys,
      'looseKeys': looseKeys,
      'entry': entry,
      'version': version,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _DictionaryEntryImpl extends DictionaryEntry {
  _DictionaryEntryImpl({
    int? id,
    required String source,
    required String sourceId,
    required String language,
    required String glossLanguage,
    required String headword,
    String? reading,
    required int rank,
    required String labels,
    required String searchKeys,
    required String looseKeys,
    required String entry,
    String? version,
  }) : super._(
         id: id,
         source: source,
         sourceId: sourceId,
         language: language,
         glossLanguage: glossLanguage,
         headword: headword,
         reading: reading,
         rank: rank,
         labels: labels,
         searchKeys: searchKeys,
         looseKeys: looseKeys,
         entry: entry,
         version: version,
       );

  /// Returns a shallow copy of this [DictionaryEntry]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  DictionaryEntry copyWith({
    Object? id = _Undefined,
    String? source,
    String? sourceId,
    String? language,
    String? glossLanguage,
    String? headword,
    Object? reading = _Undefined,
    int? rank,
    String? labels,
    String? searchKeys,
    String? looseKeys,
    String? entry,
    String? version,
  }) {
    return DictionaryEntry(
      id: id is int? ? id : this.id,
      source: source ?? this.source,
      sourceId: sourceId ?? this.sourceId,
      language: language ?? this.language,
      glossLanguage: glossLanguage ?? this.glossLanguage,
      headword: headword ?? this.headword,
      reading: reading is String? ? reading : this.reading,
      rank: rank ?? this.rank,
      labels: labels ?? this.labels,
      searchKeys: searchKeys ?? this.searchKeys,
      looseKeys: looseKeys ?? this.looseKeys,
      entry: entry ?? this.entry,
      version: version ?? this.version,
    );
  }
}
