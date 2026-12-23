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

import '../publish/release_info.dart' as _ia42v78b;

/// A published studyset as the app shows it to its person: where it is, and
/// its releases, the newest first.
abstract class Publication
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  Publication._({
    required this.publicId,
    required this.studysetId,
    required this.slug,
    required this.location,
    required this.releases,
    required this.withdrawn,
    this.learners,
  });

  factory Publication({
    required _isc.UuidValue publicId,
    required _isc.UuidValue studysetId,
    required String slug,
    required String location,
    required List<_ia42v78b.ReleaseInfo> releases,
    required bool withdrawn,
    int? learners,
  }) = _PublicationImpl;

  factory Publication.fromJson(Map<String, dynamic> jsonSerialization) {
    return Publication(
      publicId: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['publicId'],
      ),
      studysetId: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['studysetId'],
      ),
      slug: jsonSerialization['slug'] as String,
      location: jsonSerialization['location'] as String,
      releases: _it1aqsy8.Protocol().deserialize<List<_ia42v78b.ReleaseInfo>>(
        jsonSerialization['releases'],
      ),
      withdrawn: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['withdrawn'],
      ),
      learners: jsonSerialization['learners'] as int?,
    );
  }

  /// Its identity for good.
  _isc.UuidValue publicId;

  /// The studyset published.
  _isc.UuidValue studysetId;

  /// Its name in its location.
  String slug;

  /// Where it is (`halkyon.eu/@ada/japanese`).
  String location;

  List<_ia42v78b.ReleaseInfo> releases;

  /// Whether its author took it off Explore.
  bool withdrawn;

  /// How many people learn it here, rounded as Explore shows it; null for
  /// fewer than 5.
  int? learners;

  /// Returns a shallow copy of this [Publication]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  Publication copyWith({
    _isc.UuidValue? publicId,
    _isc.UuidValue? studysetId,
    String? slug,
    String? location,
    List<_ia42v78b.ReleaseInfo>? releases,
    bool? withdrawn,
    int? learners,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Publication',
      'publicId': publicId.toJson(),
      'studysetId': studysetId.toJson(),
      'slug': slug,
      'location': location,
      'releases': releases.toJson(valueToJson: (v) => v.toJson()),
      'withdrawn': withdrawn,
      if (learners != null) 'learners': learners,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'Publication',
      'publicId': publicId.toJson(),
      'studysetId': studysetId.toJson(),
      'slug': slug,
      'location': location,
      'releases': releases.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'withdrawn': withdrawn,
      if (learners != null) 'learners': learners,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _PublicationImpl extends Publication {
  _PublicationImpl({
    required _isc.UuidValue publicId,
    required _isc.UuidValue studysetId,
    required String slug,
    required String location,
    required List<_ia42v78b.ReleaseInfo> releases,
    required bool withdrawn,
    int? learners,
  }) : super._(
         publicId: publicId,
         studysetId: studysetId,
         slug: slug,
         location: location,
         releases: releases,
         withdrawn: withdrawn,
         learners: learners,
       );

  /// Returns a shallow copy of this [Publication]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  Publication copyWith({
    _isc.UuidValue? publicId,
    _isc.UuidValue? studysetId,
    String? slug,
    String? location,
    List<_ia42v78b.ReleaseInfo>? releases,
    bool? withdrawn,
    Object? learners = _Undefined,
  }) {
    return Publication(
      publicId: publicId ?? this.publicId,
      studysetId: studysetId ?? this.studysetId,
      slug: slug ?? this.slug,
      location: location ?? this.location,
      releases: releases ?? this.releases.map((e0) => e0.copyWith()).toList(),
      withdrawn: withdrawn ?? this.withdrawn,
      learners: learners is int? ? learners : this.learners,
    );
  }
}
