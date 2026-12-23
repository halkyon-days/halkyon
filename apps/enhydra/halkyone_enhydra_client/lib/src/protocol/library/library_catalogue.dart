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

import '../library/library_category.dart' as _isl35f3w;
import '../library/library_course.dart' as _i55xxs4r;
import '../library/library_item.dart' as _iva84vsy;

/// The instance's library as a signed-in person's device gets it (ADR 0038,
/// D16): what the operator's manifest offers that passed its checks, the
/// operator's own categories, and where and how the device fetches the files.
/// Empty where the instance has no library. Never stored: the server holds it
/// in memory, read from the operator's folder.
abstract class LibraryCatalogue
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  LibraryCatalogue._({
    required this.items,
    required this.courses,
    required this.categories,
    this.filesUrl,
    this.access,
    this.accessUntil,
  });

  factory LibraryCatalogue({
    required List<_iva84vsy.LibraryItem> items,
    required List<_i55xxs4r.LibraryCourse> courses,
    required List<_isl35f3w.LibraryCategory> categories,
    String? filesUrl,
    String? access,
    DateTime? accessUntil,
  }) = _LibraryCatalogueImpl;

  factory LibraryCatalogue.fromJson(Map<String, dynamic> jsonSerialization) {
    return LibraryCatalogue(
      items: _idbqiolq.Protocol().deserialize<List<_iva84vsy.LibraryItem>>(
        jsonSerialization['items'],
      ),
      courses: _idbqiolq.Protocol().deserialize<List<_i55xxs4r.LibraryCourse>>(
        jsonSerialization['courses'],
      ),
      categories: _idbqiolq.Protocol()
          .deserialize<List<_isl35f3w.LibraryCategory>>(
            jsonSerialization['categories'],
          ),
      filesUrl: jsonSerialization['filesUrl'] as String?,
      access: jsonSerialization['access'] as String?,
      accessUntil: jsonSerialization['accessUntil'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['accessUntil'],
            ),
    );
  }

  /// Every item served, as the manifest lists them.
  List<_iva84vsy.LibraryItem> items;

  /// Every course served, as the manifest lists them.
  List<_i55xxs4r.LibraryCourse> courses;

  /// The operator's own categories, with their names; Enhydra's own are
  /// named by the app.
  List<_isl35f3w.LibraryCategory> categories;

  /// Where the files are: a file's URL is this, `/`, its served name, then
  /// `?access=` and [access]. Null where the instance has no web server.
  String? filesUrl;

  /// What lets the device fetch the files until [accessUntil], signed by the
  /// server; null with no library.
  String? access;

  /// Until when [access] holds.
  DateTime? accessUntil;

  /// Returns a shallow copy of this [LibraryCatalogue]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  LibraryCatalogue copyWith({
    List<_iva84vsy.LibraryItem>? items,
    List<_i55xxs4r.LibraryCourse>? courses,
    List<_isl35f3w.LibraryCategory>? categories,
    String? filesUrl,
    String? access,
    DateTime? accessUntil = const _isc.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'LibraryCatalogue',
      'items': items.toJson(valueToJson: (v) => v.toJson()),
      'courses': courses.toJson(valueToJson: (v) => v.toJson()),
      'categories': categories.toJson(valueToJson: (v) => v.toJson()),
      if (filesUrl != null) 'filesUrl': filesUrl,
      if (access != null) 'access': access,
      if (accessUntil != null) 'accessUntil': accessUntil?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'LibraryCatalogue',
      'items': items.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'courses': courses.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'categories': categories.toJson(
        valueToJson: (v) => v.toJsonForProtocol(),
      ),
      if (filesUrl != null) 'filesUrl': filesUrl,
      if (access != null) 'access': access,
      if (accessUntil != null) 'accessUntil': accessUntil?.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _LibraryCatalogueImpl extends LibraryCatalogue {
  _LibraryCatalogueImpl({
    required List<_iva84vsy.LibraryItem> items,
    required List<_i55xxs4r.LibraryCourse> courses,
    required List<_isl35f3w.LibraryCategory> categories,
    String? filesUrl,
    String? access,
    DateTime? accessUntil,
  }) : super._(
         items: items,
         courses: courses,
         categories: categories,
         filesUrl: filesUrl,
         access: access,
         accessUntil: accessUntil,
       );

  /// Returns a shallow copy of this [LibraryCatalogue]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  LibraryCatalogue copyWith({
    List<_iva84vsy.LibraryItem>? items,
    List<_i55xxs4r.LibraryCourse>? courses,
    List<_isl35f3w.LibraryCategory>? categories,
    Object? filesUrl = _Undefined,
    Object? access = _Undefined,
    DateTime? accessUntil = const _isc.$UndefinedDateTime(),
  }) {
    return LibraryCatalogue(
      items: items ?? this.items.map((e0) => e0.copyWith()).toList(),
      courses: courses ?? this.courses.map((e0) => e0.copyWith()).toList(),
      categories:
          categories ?? this.categories.map((e0) => e0.copyWith()).toList(),
      filesUrl: filesUrl is String? ? filesUrl : this.filesUrl,
      access: access is String? ? access : this.access,
      accessUntil: accessUntil is _isc.UndefinedSentinel
          ? this.accessUntil
          : accessUntil,
    );
  }
}
