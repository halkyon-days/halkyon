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

/// What Explore is asked for: words to search titles and authors for, the
/// languages (a primary language, `ja`, takes its regional ones too),
/// which kinds of content it must hold, what its licence must allow, and
/// the licence itself.
/// Results come newest first, a page at a time.
abstract class ExploreQuery
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ExploreQuery._({
    String? text,
    this.frontLanguage,
    this.backLanguage,
    bool? withCards,
    bool? withNotes,
    bool? withPaths,
    bool? withPdfs,
    bool? adaptable,
    bool? commercial,
    this.license,
    int? offset,
  }) : text = text ?? '',
       withCards = withCards ?? false,
       withNotes = withNotes ?? false,
       withPaths = withPaths ?? false,
       withPdfs = withPdfs ?? false,
       adaptable = adaptable ?? false,
       commercial = commercial ?? false,
       offset = offset ?? 0;

  factory ExploreQuery({
    String? text,
    String? frontLanguage,
    String? backLanguage,
    bool? withCards,
    bool? withNotes,
    bool? withPaths,
    bool? withPdfs,
    bool? adaptable,
    bool? commercial,
    String? license,
    int? offset,
  }) = _ExploreQueryImpl;

  factory ExploreQuery.fromJson(Map<String, dynamic> jsonSerialization) {
    return ExploreQuery(
      text: jsonSerialization['text'] as String?,
      frontLanguage: jsonSerialization['frontLanguage'] as String?,
      backLanguage: jsonSerialization['backLanguage'] as String?,
      withCards: jsonSerialization['withCards'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['withCards']),
      withNotes: jsonSerialization['withNotes'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['withNotes']),
      withPaths: jsonSerialization['withPaths'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['withPaths']),
      withPdfs: jsonSerialization['withPdfs'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['withPdfs']),
      adaptable: jsonSerialization['adaptable'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['adaptable']),
      commercial: jsonSerialization['commercial'] == null
          ? null
          : _isc.BoolJsonExtension.fromJson(jsonSerialization['commercial']),
      license: jsonSerialization['license'] as String?,
      offset: jsonSerialization['offset'] as int?,
    );
  }

  String text;

  String? frontLanguage;

  String? backLanguage;

  bool withCards;

  bool withNotes;

  bool withPaths;

  bool withPdfs;

  /// Only licences allowing adaptations: no NoDerivatives.
  bool adaptable;

  /// Only licences allowing commercial use: no NonCommercial.
  bool commercial;

  /// Only this licence, exactly as the latest release names it (the
  /// developer's decision of 17 Nov 2026), among those
  /// `ExploreEndpoint.licenses` lists; null or empty for any.
  String? license;

  /// How many to skip, for the next page.
  int offset;

  /// Returns a shallow copy of this [ExploreQuery]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ExploreQuery copyWith({
    String? text,
    String? frontLanguage,
    String? backLanguage,
    bool? withCards,
    bool? withNotes,
    bool? withPaths,
    bool? withPdfs,
    bool? adaptable,
    bool? commercial,
    String? license,
    int? offset,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ExploreQuery',
      'text': text,
      if (frontLanguage != null) 'frontLanguage': frontLanguage,
      if (backLanguage != null) 'backLanguage': backLanguage,
      'withCards': withCards,
      'withNotes': withNotes,
      'withPaths': withPaths,
      'withPdfs': withPdfs,
      'adaptable': adaptable,
      'commercial': commercial,
      if (license != null) 'license': license,
      'offset': offset,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ExploreQuery',
      'text': text,
      if (frontLanguage != null) 'frontLanguage': frontLanguage,
      if (backLanguage != null) 'backLanguage': backLanguage,
      'withCards': withCards,
      'withNotes': withNotes,
      'withPaths': withPaths,
      'withPdfs': withPdfs,
      'adaptable': adaptable,
      'commercial': commercial,
      if (license != null) 'license': license,
      'offset': offset,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ExploreQueryImpl extends ExploreQuery {
  _ExploreQueryImpl({
    String? text,
    String? frontLanguage,
    String? backLanguage,
    bool? withCards,
    bool? withNotes,
    bool? withPaths,
    bool? withPdfs,
    bool? adaptable,
    bool? commercial,
    String? license,
    int? offset,
  }) : super._(
         text: text,
         frontLanguage: frontLanguage,
         backLanguage: backLanguage,
         withCards: withCards,
         withNotes: withNotes,
         withPaths: withPaths,
         withPdfs: withPdfs,
         adaptable: adaptable,
         commercial: commercial,
         license: license,
         offset: offset,
       );

  /// Returns a shallow copy of this [ExploreQuery]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ExploreQuery copyWith({
    String? text,
    Object? frontLanguage = _Undefined,
    Object? backLanguage = _Undefined,
    bool? withCards,
    bool? withNotes,
    bool? withPaths,
    bool? withPdfs,
    bool? adaptable,
    bool? commercial,
    Object? license = _Undefined,
    int? offset,
  }) {
    return ExploreQuery(
      text: text ?? this.text,
      frontLanguage: frontLanguage is String?
          ? frontLanguage
          : this.frontLanguage,
      backLanguage: backLanguage is String? ? backLanguage : this.backLanguage,
      withCards: withCards ?? this.withCards,
      withNotes: withNotes ?? this.withNotes,
      withPaths: withPaths ?? this.withPaths,
      withPdfs: withPdfs ?? this.withPdfs,
      adaptable: adaptable ?? this.adaptable,
      commercial: commercial ?? this.commercial,
      license: license is String? ? license : this.license,
      offset: offset ?? this.offset,
    );
  }
}
