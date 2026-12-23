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

/// A release as the app shows it.
abstract class ReleaseInfo
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ReleaseInfo._({
    required this.version,
    required this.notes,
    required this.license,
    required this.studysetCount,
    required this.cardCount,
    required this.noteCount,
    required this.pathCount,
    required this.pdfCount,
    required this.releasedAt,
    this.description,
    this.tags,
  });

  factory ReleaseInfo({
    required int version,
    required String notes,
    required String license,
    required int studysetCount,
    required int cardCount,
    required int noteCount,
    required int pathCount,
    required int pdfCount,
    required DateTime releasedAt,
    String? description,
    List<String>? tags,
  }) = _ReleaseInfoImpl;

  factory ReleaseInfo.fromJson(Map<String, dynamic> jsonSerialization) {
    return ReleaseInfo(
      version: jsonSerialization['version'] as int,
      notes: jsonSerialization['notes'] as String,
      license: jsonSerialization['license'] as String,
      studysetCount: jsonSerialization['studysetCount'] as int,
      cardCount: jsonSerialization['cardCount'] as int,
      noteCount: jsonSerialization['noteCount'] as int,
      pathCount: jsonSerialization['pathCount'] as int,
      pdfCount: jsonSerialization['pdfCount'] as int,
      releasedAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['releasedAt'],
      ),
      description: jsonSerialization['description'] as String?,
      tags: jsonSerialization['tags'] == null
          ? null
          : _it1aqsy8.Protocol().deserialize<List<String>>(
              jsonSerialization['tags'],
            ),
    );
  }

  /// 1, 2, 3, …
  int version;

  /// What changed; empty for nothing said.
  String notes;

  /// The licence it is under.
  String license;

  int studysetCount;

  int cardCount;

  int noteCount;

  int pathCount;

  int pdfCount;

  /// When it was released, in UTC.
  DateTime releasedAt;

  /// What Explore shows of it as its description (rich text, as its JSON);
  /// null for none.
  String? description;

  /// The tags its author gave it, in the order given (`release_tag`); null
  /// from an instance before them.
  List<String>? tags;

  /// Returns a shallow copy of this [ReleaseInfo]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ReleaseInfo copyWith({
    int? version,
    String? notes,
    String? license,
    int? studysetCount,
    int? cardCount,
    int? noteCount,
    int? pathCount,
    int? pdfCount,
    DateTime? releasedAt,
    String? description,
    List<String>? tags = const _isc.$UndefinedList<String>(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ReleaseInfo',
      'version': version,
      'notes': notes,
      'license': license,
      'studysetCount': studysetCount,
      'cardCount': cardCount,
      'noteCount': noteCount,
      'pathCount': pathCount,
      'pdfCount': pdfCount,
      'releasedAt': releasedAt.toJson(),
      if (description != null) 'description': description,
      if (tags != null) 'tags': tags?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ReleaseInfo',
      'version': version,
      'notes': notes,
      'license': license,
      'studysetCount': studysetCount,
      'cardCount': cardCount,
      'noteCount': noteCount,
      'pathCount': pathCount,
      'pdfCount': pdfCount,
      'releasedAt': releasedAt.toJson(),
      if (description != null) 'description': description,
      if (tags != null) 'tags': tags?.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ReleaseInfoImpl extends ReleaseInfo {
  _ReleaseInfoImpl({
    required int version,
    required String notes,
    required String license,
    required int studysetCount,
    required int cardCount,
    required int noteCount,
    required int pathCount,
    required int pdfCount,
    required DateTime releasedAt,
    String? description,
    List<String>? tags,
  }) : super._(
         version: version,
         notes: notes,
         license: license,
         studysetCount: studysetCount,
         cardCount: cardCount,
         noteCount: noteCount,
         pathCount: pathCount,
         pdfCount: pdfCount,
         releasedAt: releasedAt,
         description: description,
         tags: tags,
       );

  /// Returns a shallow copy of this [ReleaseInfo]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ReleaseInfo copyWith({
    int? version,
    String? notes,
    String? license,
    int? studysetCount,
    int? cardCount,
    int? noteCount,
    int? pathCount,
    int? pdfCount,
    DateTime? releasedAt,
    Object? description = _Undefined,
    List<String>? tags = const _isc.$UndefinedList<String>(),
  }) {
    return ReleaseInfo(
      version: version ?? this.version,
      notes: notes ?? this.notes,
      license: license ?? this.license,
      studysetCount: studysetCount ?? this.studysetCount,
      cardCount: cardCount ?? this.cardCount,
      noteCount: noteCount ?? this.noteCount,
      pathCount: pathCount ?? this.pathCount,
      pdfCount: pdfCount ?? this.pdfCount,
      releasedAt: releasedAt ?? this.releasedAt,
      description: description is String? ? description : this.description,
      tags: tags is _isc.UndefinedSentinel
          ? this.tags?.map((e0) => e0).toList()
          : tags,
    );
  }
}
