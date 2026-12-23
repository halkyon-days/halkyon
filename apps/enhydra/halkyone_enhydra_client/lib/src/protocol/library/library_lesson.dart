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

/// A lesson of a library course (ADR 0038, D16): the item it plays, once in
/// the course, and a title of its own where the course gives one.
abstract class LibraryLesson
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  LibraryLesson._({
    required this.item,
    this.title,
  });

  factory LibraryLesson({
    required String item,
    String? title,
  }) = _LibraryLessonImpl;

  factory LibraryLesson.fromJson(Map<String, dynamic> jsonSerialization) {
    return LibraryLesson(
      item: jsonSerialization['item'] as String,
      title: jsonSerialization['title'] as String?,
    );
  }

  /// The item's id.
  String item;

  String? title;

  /// Returns a shallow copy of this [LibraryLesson]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  LibraryLesson copyWith({
    String? item,
    String? title,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'LibraryLesson',
      'item': item,
      if (title != null) 'title': title,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'LibraryLesson',
      'item': item,
      if (title != null) 'title': title,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _LibraryLessonImpl extends LibraryLesson {
  _LibraryLessonImpl({
    required String item,
    String? title,
  }) : super._(
         item: item,
         title: title,
       );

  /// Returns a shallow copy of this [LibraryLesson]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  LibraryLesson copyWith({
    String? item,
    Object? title = _Undefined,
  }) {
    return LibraryLesson(
      item: item ?? this.item,
      title: title is String? ? title : this.title,
    );
  }
}
