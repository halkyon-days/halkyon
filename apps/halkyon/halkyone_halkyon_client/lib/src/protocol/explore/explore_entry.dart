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

/// A published studyset as Explore lists it: where it is, who made it, and
/// its latest release.
abstract class ExploreEntry
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ExploreEntry._({
    required this.publicId,
    required this.location,
    required this.handle,
    required this.displayName,
    this.avatarUrl,
    required this.version,
    required this.releasedAt,
    required this.notes,
    required this.title,
    this.secondaryTitle,
    this.description,
    this.frontLanguage,
    this.backLanguage,
    this.basedOn,
    this.colorName,
    required this.license,
    this.licenseHolder,
    this.licenseYear,
    required this.studysetCount,
    required this.cardCount,
    required this.noteCount,
    required this.pathCount,
    required this.pdfCount,
    this.learners,
    this.yourStudysetId,
  });

  factory ExploreEntry({
    required _isc.UuidValue publicId,
    required String location,
    required String handle,
    required String displayName,
    String? avatarUrl,
    required int version,
    required DateTime releasedAt,
    required String notes,
    required String title,
    String? secondaryTitle,
    String? description,
    String? frontLanguage,
    String? backLanguage,
    String? basedOn,
    String? colorName,
    required String license,
    String? licenseHolder,
    int? licenseYear,
    required int studysetCount,
    required int cardCount,
    required int noteCount,
    required int pathCount,
    required int pdfCount,
    int? learners,
    _isc.UuidValue? yourStudysetId,
  }) = _ExploreEntryImpl;

  factory ExploreEntry.fromJson(Map<String, dynamic> jsonSerialization) {
    return ExploreEntry(
      publicId: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['publicId'],
      ),
      location: jsonSerialization['location'] as String,
      handle: jsonSerialization['handle'] as String,
      displayName: jsonSerialization['displayName'] as String,
      avatarUrl: jsonSerialization['avatarUrl'] as String?,
      version: jsonSerialization['version'] as int,
      releasedAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['releasedAt'],
      ),
      notes: jsonSerialization['notes'] as String,
      title: jsonSerialization['title'] as String,
      secondaryTitle: jsonSerialization['secondaryTitle'] as String?,
      description: jsonSerialization['description'] as String?,
      frontLanguage: jsonSerialization['frontLanguage'] as String?,
      backLanguage: jsonSerialization['backLanguage'] as String?,
      basedOn: jsonSerialization['basedOn'] as String?,
      colorName: jsonSerialization['colorName'] as String?,
      license: jsonSerialization['license'] as String,
      licenseHolder: jsonSerialization['licenseHolder'] as String?,
      licenseYear: jsonSerialization['licenseYear'] as int?,
      studysetCount: jsonSerialization['studysetCount'] as int,
      cardCount: jsonSerialization['cardCount'] as int,
      noteCount: jsonSerialization['noteCount'] as int,
      pathCount: jsonSerialization['pathCount'] as int,
      pdfCount: jsonSerialization['pdfCount'] as int,
      learners: jsonSerialization['learners'] as int?,
      yourStudysetId: jsonSerialization['yourStudysetId'] == null
          ? null
          : _isc.UuidValueJsonExtension.fromJson(
              jsonSerialization['yourStudysetId'],
            ),
    );
  }

  /// Its identity for good.
  _isc.UuidValue publicId;

  /// Where it is (`halkyon.eu/@ada/japanese`).
  String location;

  /// Its author: their handle, display name (empty for none) and avatar.
  String handle;

  String displayName;

  String? avatarUrl;

  /// Its latest release: its version, when, and what changed.
  int version;

  DateTime releasedAt;

  String notes;

  /// What the studyset says of itself: title, secondary title, description
  /// (rich text, as its JSON; null for none), languages (BCP 47).
  String title;

  String? secondaryTitle;

  String? description;

  String? frontLanguage;

  String? backLanguage;

  /// Where the published studyset it is a copy of is, for a copy.
  String? basedOn;

  /// Its colour, by the app palette's name for it; null for none.
  String? colorName;

  /// Its licence and credits.
  String license;

  String? licenseHolder;

  int? licenseYear;

  /// What it holds.
  int studysetCount;

  int cardCount;

  int noteCount;

  int pathCount;

  int pdfCount;

  /// How many people learn it here, rounded down (5, 10, 20, 50, 100, …);
  /// null for fewer than 5, so that nobody can be told apart.
  int? learners;

  /// For its author asking, their studyset it was published from (decided
  /// 2026-10-16: Explore opens it rather than adding a copy of it); null for
  /// everyone else.
  _isc.UuidValue? yourStudysetId;

  /// Returns a shallow copy of this [ExploreEntry]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ExploreEntry copyWith({
    _isc.UuidValue? publicId,
    String? location,
    String? handle,
    String? displayName,
    String? avatarUrl,
    int? version,
    DateTime? releasedAt,
    String? notes,
    String? title,
    String? secondaryTitle,
    String? description,
    String? frontLanguage,
    String? backLanguage,
    String? basedOn,
    String? colorName,
    String? license,
    String? licenseHolder,
    int? licenseYear,
    int? studysetCount,
    int? cardCount,
    int? noteCount,
    int? pathCount,
    int? pdfCount,
    int? learners,
    _isc.UuidValue? yourStudysetId = const _isc.$UndefinedUuidValue(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ExploreEntry',
      'publicId': publicId.toJson(),
      'location': location,
      'handle': handle,
      'displayName': displayName,
      if (avatarUrl != null) 'avatarUrl': avatarUrl,
      'version': version,
      'releasedAt': releasedAt.toJson(),
      'notes': notes,
      'title': title,
      if (secondaryTitle != null) 'secondaryTitle': secondaryTitle,
      if (description != null) 'description': description,
      if (frontLanguage != null) 'frontLanguage': frontLanguage,
      if (backLanguage != null) 'backLanguage': backLanguage,
      if (basedOn != null) 'basedOn': basedOn,
      if (colorName != null) 'colorName': colorName,
      'license': license,
      if (licenseHolder != null) 'licenseHolder': licenseHolder,
      if (licenseYear != null) 'licenseYear': licenseYear,
      'studysetCount': studysetCount,
      'cardCount': cardCount,
      'noteCount': noteCount,
      'pathCount': pathCount,
      'pdfCount': pdfCount,
      if (learners != null) 'learners': learners,
      if (yourStudysetId != null) 'yourStudysetId': yourStudysetId?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ExploreEntry',
      'publicId': publicId.toJson(),
      'location': location,
      'handle': handle,
      'displayName': displayName,
      if (avatarUrl != null) 'avatarUrl': avatarUrl,
      'version': version,
      'releasedAt': releasedAt.toJson(),
      'notes': notes,
      'title': title,
      if (secondaryTitle != null) 'secondaryTitle': secondaryTitle,
      if (description != null) 'description': description,
      if (frontLanguage != null) 'frontLanguage': frontLanguage,
      if (backLanguage != null) 'backLanguage': backLanguage,
      if (basedOn != null) 'basedOn': basedOn,
      if (colorName != null) 'colorName': colorName,
      'license': license,
      if (licenseHolder != null) 'licenseHolder': licenseHolder,
      if (licenseYear != null) 'licenseYear': licenseYear,
      'studysetCount': studysetCount,
      'cardCount': cardCount,
      'noteCount': noteCount,
      'pathCount': pathCount,
      'pdfCount': pdfCount,
      if (learners != null) 'learners': learners,
      if (yourStudysetId != null) 'yourStudysetId': yourStudysetId?.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ExploreEntryImpl extends ExploreEntry {
  _ExploreEntryImpl({
    required _isc.UuidValue publicId,
    required String location,
    required String handle,
    required String displayName,
    String? avatarUrl,
    required int version,
    required DateTime releasedAt,
    required String notes,
    required String title,
    String? secondaryTitle,
    String? description,
    String? frontLanguage,
    String? backLanguage,
    String? basedOn,
    String? colorName,
    required String license,
    String? licenseHolder,
    int? licenseYear,
    required int studysetCount,
    required int cardCount,
    required int noteCount,
    required int pathCount,
    required int pdfCount,
    int? learners,
    _isc.UuidValue? yourStudysetId,
  }) : super._(
         publicId: publicId,
         location: location,
         handle: handle,
         displayName: displayName,
         avatarUrl: avatarUrl,
         version: version,
         releasedAt: releasedAt,
         notes: notes,
         title: title,
         secondaryTitle: secondaryTitle,
         description: description,
         frontLanguage: frontLanguage,
         backLanguage: backLanguage,
         basedOn: basedOn,
         colorName: colorName,
         license: license,
         licenseHolder: licenseHolder,
         licenseYear: licenseYear,
         studysetCount: studysetCount,
         cardCount: cardCount,
         noteCount: noteCount,
         pathCount: pathCount,
         pdfCount: pdfCount,
         learners: learners,
         yourStudysetId: yourStudysetId,
       );

  /// Returns a shallow copy of this [ExploreEntry]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ExploreEntry copyWith({
    _isc.UuidValue? publicId,
    String? location,
    String? handle,
    String? displayName,
    Object? avatarUrl = _Undefined,
    int? version,
    DateTime? releasedAt,
    String? notes,
    String? title,
    Object? secondaryTitle = _Undefined,
    Object? description = _Undefined,
    Object? frontLanguage = _Undefined,
    Object? backLanguage = _Undefined,
    Object? basedOn = _Undefined,
    Object? colorName = _Undefined,
    String? license,
    Object? licenseHolder = _Undefined,
    Object? licenseYear = _Undefined,
    int? studysetCount,
    int? cardCount,
    int? noteCount,
    int? pathCount,
    int? pdfCount,
    Object? learners = _Undefined,
    _isc.UuidValue? yourStudysetId = const _isc.$UndefinedUuidValue(),
  }) {
    return ExploreEntry(
      publicId: publicId ?? this.publicId,
      location: location ?? this.location,
      handle: handle ?? this.handle,
      displayName: displayName ?? this.displayName,
      avatarUrl: avatarUrl is String? ? avatarUrl : this.avatarUrl,
      version: version ?? this.version,
      releasedAt: releasedAt ?? this.releasedAt,
      notes: notes ?? this.notes,
      title: title ?? this.title,
      secondaryTitle: secondaryTitle is String?
          ? secondaryTitle
          : this.secondaryTitle,
      description: description is String? ? description : this.description,
      frontLanguage: frontLanguage is String?
          ? frontLanguage
          : this.frontLanguage,
      backLanguage: backLanguage is String? ? backLanguage : this.backLanguage,
      basedOn: basedOn is String? ? basedOn : this.basedOn,
      colorName: colorName is String? ? colorName : this.colorName,
      license: license ?? this.license,
      licenseHolder: licenseHolder is String?
          ? licenseHolder
          : this.licenseHolder,
      licenseYear: licenseYear is int? ? licenseYear : this.licenseYear,
      studysetCount: studysetCount ?? this.studysetCount,
      cardCount: cardCount ?? this.cardCount,
      noteCount: noteCount ?? this.noteCount,
      pathCount: pathCount ?? this.pathCount,
      pdfCount: pdfCount ?? this.pdfCount,
      learners: learners is int? ? learners : this.learners,
      yourStudysetId: yourStudysetId is _isc.UndefinedSentinel
          ? this.yourStudysetId
          : yourStudysetId,
    );
  }
}
