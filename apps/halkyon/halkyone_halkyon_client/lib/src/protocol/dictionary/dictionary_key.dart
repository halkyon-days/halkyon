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

/// A key of a dictionary entry, one row each, for finding words as a text
/// writes them (`食べる`, `たべる`): `DictionaryEndpoint.withKeys` asks for
/// hundreds at once, which the entries' barred `searchKeys` could only
/// answer by reading the whole dictionary (1.2 s for JMdict); an index on
/// these answers at once. Written by the loader beside the entries, keys
/// with a space left out: text is looked up a word at a time.
abstract class DictionaryKey
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  DictionaryKey._({
    this.id,
    required this.source,
    required this.glossLanguage,
    required this.key,
    required this.sourceId,
    required this.rank,
  });

  factory DictionaryKey({
    int? id,
    required String source,
    required String glossLanguage,
    required String key,
    required String sourceId,
    required int rank,
  }) = _DictionaryKeyImpl;

  factory DictionaryKey.fromJson(Map<String, dynamic> jsonSerialization) {
    return DictionaryKey(
      id: jsonSerialization['id'] as int?,
      source: jsonSerialization['source'] as String,
      glossLanguage: jsonSerialization['glossLanguage'] as String,
      key: jsonSerialization['key'] as String,
      sourceId: jsonSerialization['sourceId'] as String,
      rank: jsonSerialization['rank'] as int,
    );
  }

  /// The database id, set if the object has been inserted into the
  /// database or if it has been fetched from the database. Otherwise,
  /// the id will be null.
  int? id;

  /// The entry's source and meaning language, as on the entry.
  String source;

  String glossLanguage;

  /// The key, in lower case, as the entry's `searchKeys` hold it.
  String key;

  /// The entry's id in its source, which with the two above finds it.
  String sourceId;

  /// The entry's rank, so the best entries of a key come first.
  int rank;

  /// Returns a shallow copy of this [DictionaryKey]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  DictionaryKey copyWith({
    int? id,
    String? source,
    String? glossLanguage,
    String? key,
    String? sourceId,
    int? rank,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'DictionaryKey',
      if (id != null) 'id': id,
      'source': source,
      'glossLanguage': glossLanguage,
      'key': key,
      'sourceId': sourceId,
      'rank': rank,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'DictionaryKey',
      if (id != null) 'id': id,
      'source': source,
      'glossLanguage': glossLanguage,
      'key': key,
      'sourceId': sourceId,
      'rank': rank,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _DictionaryKeyImpl extends DictionaryKey {
  _DictionaryKeyImpl({
    int? id,
    required String source,
    required String glossLanguage,
    required String key,
    required String sourceId,
    required int rank,
  }) : super._(
         id: id,
         source: source,
         glossLanguage: glossLanguage,
         key: key,
         sourceId: sourceId,
         rank: rank,
       );

  /// Returns a shallow copy of this [DictionaryKey]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  DictionaryKey copyWith({
    Object? id = _Undefined,
    String? source,
    String? glossLanguage,
    String? key,
    String? sourceId,
    int? rank,
  }) {
    return DictionaryKey(
      id: id is int? ? id : this.id,
      source: source ?? this.source,
      glossLanguage: glossLanguage ?? this.glossLanguage,
      key: key ?? this.key,
      sourceId: sourceId ?? this.sourceId,
      rank: rank ?? this.rank,
    );
  }
}
