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

/// A file of the latest release of a studyset on Explore whose SHA-256
/// starts as asked (Halkyon's ADR 0048, D9): the whole hash, which the
/// device matches against its own, and the studyset holding it.
abstract class PublishedFileMatch
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  PublishedFileMatch._({
    required this.sha256,
    required this.publicId,
    required this.title,
    required this.version,
  });

  factory PublishedFileMatch({
    required String sha256,
    required _isc.UuidValue publicId,
    required String title,
    required int version,
  }) = _PublishedFileMatchImpl;

  factory PublishedFileMatch.fromJson(Map<String, dynamic> jsonSerialization) {
    return PublishedFileMatch(
      sha256: jsonSerialization['sha256'] as String,
      publicId: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['publicId'],
      ),
      title: jsonSerialization['title'] as String,
      version: jsonSerialization['version'] as int,
    );
  }

  /// The file's SHA-256, in lowercase hex.
  String sha256;

  /// The published studyset's public id, as Explore names it.
  _isc.UuidValue publicId;

  /// Its latest release's title.
  String title;

  /// Its latest release's version.
  int version;

  /// Returns a shallow copy of this [PublishedFileMatch]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  PublishedFileMatch copyWith({
    String? sha256,
    _isc.UuidValue? publicId,
    String? title,
    int? version,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'PublishedFileMatch',
      'sha256': sha256,
      'publicId': publicId.toJson(),
      'title': title,
      'version': version,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'PublishedFileMatch',
      'sha256': sha256,
      'publicId': publicId.toJson(),
      'title': title,
      'version': version,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _PublishedFileMatchImpl extends PublishedFileMatch {
  _PublishedFileMatchImpl({
    required String sha256,
    required _isc.UuidValue publicId,
    required String title,
    required int version,
  }) : super._(
         sha256: sha256,
         publicId: publicId,
         title: title,
         version: version,
       );

  /// Returns a shallow copy of this [PublishedFileMatch]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  PublishedFileMatch copyWith({
    String? sha256,
    _isc.UuidValue? publicId,
    String? title,
    int? version,
  }) {
    return PublishedFileMatch(
      sha256: sha256 ?? this.sha256,
      publicId: publicId ?? this.publicId,
      title: title ?? this.title,
      version: version ?? this.version,
    );
  }
}
