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

/// A key a search for words matches (`DictionaryEndpoint.search`), one row
/// each: every key and loose key of every entry, with its first one, two and
/// three characters in columns of their own, so that finding the keys a
/// query starts is an equality an index answers whatever the database's
/// collation (decided 2026-10-17: LIKE '%|eat%' over the entries' barred
/// keys read every entry, 43–57 ms a search in JMdict; this takes 1–6 ms).
/// Written by the loader beside the entries.
abstract class DictionarySearchKey
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  DictionarySearchKey._({
    this.id,
    required this.source,
    required this.glossLanguage,
    required this.key,
    required this.loose,
    required this.start1,
    required this.start2,
    required this.start3,
    required this.sourceId,
    required this.rank,
  });

  factory DictionarySearchKey({
    int? id,
    required String source,
    required String glossLanguage,
    required String key,
    required bool loose,
    required String start1,
    required String start2,
    required String start3,
    required String sourceId,
    required int rank,
  }) = _DictionarySearchKeyImpl;

  factory DictionarySearchKey.fromJson(Map<String, dynamic> jsonSerialization) {
    return DictionarySearchKey(
      id: jsonSerialization['id'] as int?,
      source: jsonSerialization['source'] as String,
      glossLanguage: jsonSerialization['glossLanguage'] as String,
      key: jsonSerialization['key'] as String,
      loose: _isc.BoolJsonExtension.fromJson(jsonSerialization['loose']),
      start1: jsonSerialization['start1'] as String,
      start2: jsonSerialization['start2'] as String,
      start3: jsonSerialization['start3'] as String,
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

  /// The key as the entry's `searchKeys` or `looseKeys` hold it.
  String key;

  /// Whether it is a loose key: a spelling people type that isn't quite
  /// right, found after the right ones.
  bool loose;

  /// The key's first character, its first two and its first three (a key
  /// shorter than that whole); characters as Unicode counts them.
  String start1;

  String start2;

  String start3;

  /// The entry's id in its source, which with the source finds it.
  String sourceId;

  /// The entry's rank, so the best entries come first.
  int rank;

  /// Returns a shallow copy of this [DictionarySearchKey]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  DictionarySearchKey copyWith({
    int? id,
    String? source,
    String? glossLanguage,
    String? key,
    bool? loose,
    String? start1,
    String? start2,
    String? start3,
    String? sourceId,
    int? rank,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'DictionarySearchKey',
      if (id != null) 'id': id,
      'source': source,
      'glossLanguage': glossLanguage,
      'key': key,
      'loose': loose,
      'start1': start1,
      'start2': start2,
      'start3': start3,
      'sourceId': sourceId,
      'rank': rank,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'DictionarySearchKey',
      if (id != null) 'id': id,
      'source': source,
      'glossLanguage': glossLanguage,
      'key': key,
      'loose': loose,
      'start1': start1,
      'start2': start2,
      'start3': start3,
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

class _DictionarySearchKeyImpl extends DictionarySearchKey {
  _DictionarySearchKeyImpl({
    int? id,
    required String source,
    required String glossLanguage,
    required String key,
    required bool loose,
    required String start1,
    required String start2,
    required String start3,
    required String sourceId,
    required int rank,
  }) : super._(
         id: id,
         source: source,
         glossLanguage: glossLanguage,
         key: key,
         loose: loose,
         start1: start1,
         start2: start2,
         start3: start3,
         sourceId: sourceId,
         rank: rank,
       );

  /// Returns a shallow copy of this [DictionarySearchKey]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  DictionarySearchKey copyWith({
    Object? id = _Undefined,
    String? source,
    String? glossLanguage,
    String? key,
    bool? loose,
    String? start1,
    String? start2,
    String? start3,
    String? sourceId,
    int? rank,
  }) {
    return DictionarySearchKey(
      id: id is int? ? id : this.id,
      source: source ?? this.source,
      glossLanguage: glossLanguage ?? this.glossLanguage,
      key: key ?? this.key,
      loose: loose ?? this.loose,
      start1: start1 ?? this.start1,
      start2: start2 ?? this.start2,
      start3: start3 ?? this.start3,
      sourceId: sourceId ?? this.sourceId,
      rank: rank ?? this.rank,
    );
  }
}
