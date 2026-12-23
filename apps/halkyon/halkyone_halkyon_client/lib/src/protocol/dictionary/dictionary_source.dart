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
import 'package:halkyone_halkyon_client/src/protocol/protocol.dart'
    as _it1aqsy8;
import 'package:serverpod_client/serverpod_client.dart' as _isc;

import '../dictionary/dictionary_credit.dart' as _it7o1p0g;

/// A dictionary the instance holds: one source in one meaning language, as
/// loaded from its file. The app lists the credits where it names its data
/// sources; the file's hash tells the loader whether it changed since.
abstract class DictionarySource
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  DictionarySource._({
    this.id,
    required this.source,
    required this.sourceVersion,
    String? kind,
    required this.language,
    required this.glossLanguage,
    required this.license,
    required this.credits,
    required this.entryCount,
    required this.fileName,
    required this.fileHash,
    required this.loadedAt,
  }) : kind = kind ?? 'words';

  factory DictionarySource({
    int? id,
    required String source,
    required String sourceVersion,
    String? kind,
    required String language,
    required String glossLanguage,
    required String license,
    required List<_it7o1p0g.DictionaryCredit> credits,
    required int entryCount,
    required String fileName,
    required String fileHash,
    required DateTime loadedAt,
  }) = _DictionarySourceImpl;

  factory DictionarySource.fromJson(Map<String, dynamic> jsonSerialization) {
    return DictionarySource(
      id: jsonSerialization['id'] as int?,
      source: jsonSerialization['source'] as String,
      sourceVersion: jsonSerialization['sourceVersion'] as String,
      kind: jsonSerialization['kind'] as String?,
      language: jsonSerialization['language'] as String,
      glossLanguage: jsonSerialization['glossLanguage'] as String,
      license: jsonSerialization['license'] as String,
      credits: _it1aqsy8.Protocol()
          .deserialize<List<_it7o1p0g.DictionaryCredit>>(
            jsonSerialization['credits'],
          ),
      entryCount: jsonSerialization['entryCount'] as int,
      fileName: jsonSerialization['fileName'] as String,
      fileHash: jsonSerialization['fileHash'] as String,
      loadedAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['loadedAt'],
      ),
    );
  }

  /// The database id, set if the object has been inserted into the
  /// database or if it has been fetched from the database. Otherwise,
  /// the id will be null.
  int? id;

  /// The source (`jmdict`).
  String source;

  /// Its version (`3.6.2 (2026-10-05)`).
  String sourceVersion;

  /// What it holds: `words` (JMdict) or `characters` (KANJIDIC2). A string
  /// rather than an enum, so an app older than a new kind can leave out
  /// what it doesn't know.
  String kind;

  /// The words' language (`ja`).
  String language;

  /// The meanings' language (`en`).
  String glossLanguage;

  /// The data's licence, an SPDX identifier.
  String license;

  /// Everything it is drawn from.
  List<_it7o1p0g.DictionaryCredit> credits;

  /// How many entries it has.
  int entryCount;

  /// The file it was loaded from, and the file's SHA-256.
  String fileName;

  String fileHash;

  /// When it was loaded, in UTC.
  DateTime loadedAt;

  /// Returns a shallow copy of this [DictionarySource]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  DictionarySource copyWith({
    int? id,
    String? source,
    String? sourceVersion,
    String? kind,
    String? language,
    String? glossLanguage,
    String? license,
    List<_it7o1p0g.DictionaryCredit>? credits,
    int? entryCount,
    String? fileName,
    String? fileHash,
    DateTime? loadedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'DictionarySource',
      if (id != null) 'id': id,
      'source': source,
      'sourceVersion': sourceVersion,
      'kind': kind,
      'language': language,
      'glossLanguage': glossLanguage,
      'license': license,
      'credits': credits.toJson(valueToJson: (v) => v.toJson()),
      'entryCount': entryCount,
      'fileName': fileName,
      'fileHash': fileHash,
      'loadedAt': loadedAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'DictionarySource',
      if (id != null) 'id': id,
      'source': source,
      'sourceVersion': sourceVersion,
      'kind': kind,
      'language': language,
      'glossLanguage': glossLanguage,
      'license': license,
      'credits': credits.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'entryCount': entryCount,
      'fileName': fileName,
      'fileHash': fileHash,
      'loadedAt': loadedAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _DictionarySourceImpl extends DictionarySource {
  _DictionarySourceImpl({
    int? id,
    required String source,
    required String sourceVersion,
    String? kind,
    required String language,
    required String glossLanguage,
    required String license,
    required List<_it7o1p0g.DictionaryCredit> credits,
    required int entryCount,
    required String fileName,
    required String fileHash,
    required DateTime loadedAt,
  }) : super._(
         id: id,
         source: source,
         sourceVersion: sourceVersion,
         kind: kind,
         language: language,
         glossLanguage: glossLanguage,
         license: license,
         credits: credits,
         entryCount: entryCount,
         fileName: fileName,
         fileHash: fileHash,
         loadedAt: loadedAt,
       );

  /// Returns a shallow copy of this [DictionarySource]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  DictionarySource copyWith({
    Object? id = _Undefined,
    String? source,
    String? sourceVersion,
    String? kind,
    String? language,
    String? glossLanguage,
    String? license,
    List<_it7o1p0g.DictionaryCredit>? credits,
    int? entryCount,
    String? fileName,
    String? fileHash,
    DateTime? loadedAt,
  }) {
    return DictionarySource(
      id: id is int? ? id : this.id,
      source: source ?? this.source,
      sourceVersion: sourceVersion ?? this.sourceVersion,
      kind: kind ?? this.kind,
      language: language ?? this.language,
      glossLanguage: glossLanguage ?? this.glossLanguage,
      license: license ?? this.license,
      credits: credits ?? this.credits.map((e0) => e0.copyWith()).toList(),
      entryCount: entryCount ?? this.entryCount,
      fileName: fileName ?? this.fileName,
      fileHash: fileHash ?? this.fileHash,
      loadedAt: loadedAt ?? this.loadedAt,
    );
  }
}
