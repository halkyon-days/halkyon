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

/// A category of the operator's own (ADR 0038, D16), with its names, beside
/// Enhydra's own, which the app names.
abstract class LibraryCategory
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  LibraryCategory._({
    required this.key,
    required this.english,
    required this.german,
  });

  factory LibraryCategory({
    required String key,
    required String english,
    required String german,
  }) = _LibraryCategoryImpl;

  factory LibraryCategory.fromJson(Map<String, dynamic> jsonSerialization) {
    return LibraryCategory(
      key: jsonSerialization['key'] as String,
      english: jsonSerialization['english'] as String,
      german: jsonSerialization['german'] as String,
    );
  }

  String key;

  String english;

  String german;

  /// Returns a shallow copy of this [LibraryCategory]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  LibraryCategory copyWith({
    String? key,
    String? english,
    String? german,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'LibraryCategory',
      'key': key,
      'english': english,
      'german': german,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'LibraryCategory',
      'key': key,
      'english': english,
      'german': german,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _LibraryCategoryImpl extends LibraryCategory {
  _LibraryCategoryImpl({
    required String key,
    required String english,
    required String german,
  }) : super._(
         key: key,
         english: english,
         german: german,
       );

  /// Returns a shallow copy of this [LibraryCategory]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  LibraryCategory copyWith({
    String? key,
    String? english,
    String? german,
  }) {
    return LibraryCategory(
      key: key ?? this.key,
      english: english ?? this.english,
      german: german ?? this.german,
    );
  }
}
