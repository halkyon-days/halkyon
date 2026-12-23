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

/// More room for one person's files than the instance's default (decided
/// 2026-10-02): the operator grants it on request, by adding a row. Only the
/// server reads it; deleting the person deletes it.
abstract class FileAllowance
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  FileAllowance._({
    this.id,
    required this.authUserId,
    required this.maxBytes,
    this.note,
  });

  factory FileAllowance({
    int? id,
    required _isc.UuidValue authUserId,
    required int maxBytes,
    String? note,
  }) = _FileAllowanceImpl;

  factory FileAllowance.fromJson(Map<String, dynamic> jsonSerialization) {
    return FileAllowance(
      id: jsonSerialization['id'] as int?,
      authUserId: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      maxBytes: jsonSerialization['maxBytes'] as int,
      note: jsonSerialization['note'] as String?,
    );
  }

  /// The database id, set if the object has been inserted into the
  /// database or if it has been fetched from the database. Otherwise,
  /// the id will be null.
  int? id;

  /// The person: the AuthUser's id.
  _isc.UuidValue authUserId;

  /// How many bytes of files they may keep.
  int maxBytes;

  /// Why, for the operator (e.g. "asked by mail, 2026-10-02").
  String? note;

  /// Returns a shallow copy of this [FileAllowance]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  FileAllowance copyWith({
    int? id,
    _isc.UuidValue? authUserId,
    int? maxBytes,
    String? note,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.FileAllowance',
      if (id != null) 'id': id,
      'authUserId': authUserId.toJson(),
      'maxBytes': maxBytes,
      if (note != null) 'note': note,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.FileAllowance',
      if (id != null) 'id': id,
      'authUserId': authUserId.toJson(),
      'maxBytes': maxBytes,
      if (note != null) 'note': note,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FileAllowanceImpl extends FileAllowance {
  _FileAllowanceImpl({
    int? id,
    required _isc.UuidValue authUserId,
    required int maxBytes,
    String? note,
  }) : super._(
         id: id,
         authUserId: authUserId,
         maxBytes: maxBytes,
         note: note,
       );

  /// Returns a shallow copy of this [FileAllowance]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  FileAllowance copyWith({
    Object? id = _Undefined,
    _isc.UuidValue? authUserId,
    int? maxBytes,
    Object? note = _Undefined,
  }) {
    return FileAllowance(
      id: id is int? ? id : this.id,
      authUserId: authUserId ?? this.authUserId,
      maxBytes: maxBytes ?? this.maxBytes,
      note: note is String? ? note : this.note,
    );
  }
}
