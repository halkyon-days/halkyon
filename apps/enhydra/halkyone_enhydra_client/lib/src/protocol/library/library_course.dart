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
import 'package:halkyone_enhydra_client/src/protocol/protocol.dart'
    as _idbqiolq;
import 'package:serverpod_client/serverpod_client.dart' as _isc;

import '../library/library_lesson.dart' as _i8407zl3;

/// A course of the instance's library (ADR 0038, D16): lessons in order, each
/// a library item.
abstract class LibraryCourse
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  LibraryCourse._({
    required this.id,
    required this.title,
    this.description,
    required this.category,
    required this.language,
    this.image,
    required this.lessons,
  });

  factory LibraryCourse({
    required String id,
    required String title,
    String? description,
    required String category,
    required String language,
    String? image,
    required List<_i8407zl3.LibraryLesson> lessons,
  }) = _LibraryCourseImpl;

  factory LibraryCourse.fromJson(Map<String, dynamic> jsonSerialization) {
    return LibraryCourse(
      id: jsonSerialization['id'] as String,
      title: jsonSerialization['title'] as String,
      description: jsonSerialization['description'] as String?,
      category: jsonSerialization['category'] as String,
      language: jsonSerialization['language'] as String,
      image: jsonSerialization['image'] as String?,
      lessons: _idbqiolq.Protocol().deserialize<List<_i8407zl3.LibraryLesson>>(
        jsonSerialization['lessons'],
      ),
    );
  }

  /// The operator's stable slug, which lessons done refer to.
  String id;

  String title;

  String? description;

  String category;

  /// Its language, as BCP 47.
  String language;

  /// Its picture's served name, if it has one.
  String? image;

  List<_i8407zl3.LibraryLesson> lessons;

  /// Returns a shallow copy of this [LibraryCourse]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  LibraryCourse copyWith({
    String? id,
    String? title,
    String? description,
    String? category,
    String? language,
    String? image,
    List<_i8407zl3.LibraryLesson>? lessons,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'LibraryCourse',
      'id': id,
      'title': title,
      if (description != null) 'description': description,
      'category': category,
      'language': language,
      if (image != null) 'image': image,
      'lessons': lessons.toJson(valueToJson: (v) => v.toJson()),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'LibraryCourse',
      'id': id,
      'title': title,
      if (description != null) 'description': description,
      'category': category,
      'language': language,
      if (image != null) 'image': image,
      'lessons': lessons.toJson(valueToJson: (v) => v.toJsonForProtocol()),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _LibraryCourseImpl extends LibraryCourse {
  _LibraryCourseImpl({
    required String id,
    required String title,
    String? description,
    required String category,
    required String language,
    String? image,
    required List<_i8407zl3.LibraryLesson> lessons,
  }) : super._(
         id: id,
         title: title,
         description: description,
         category: category,
         language: language,
         image: image,
         lessons: lessons,
       );

  /// Returns a shallow copy of this [LibraryCourse]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  LibraryCourse copyWith({
    String? id,
    String? title,
    Object? description = _Undefined,
    String? category,
    String? language,
    Object? image = _Undefined,
    List<_i8407zl3.LibraryLesson>? lessons,
  }) {
    return LibraryCourse(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description is String? ? description : this.description,
      category: category ?? this.category,
      language: language ?? this.language,
      image: image is String? ? image : this.image,
      lessons: lessons ?? this.lessons.map((e0) => e0.copyWith()).toList(),
    );
  }
}
