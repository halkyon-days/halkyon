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

/// A file doesn't fit: it would take the caller past what they may keep, or the
/// instance past what it keeps in all. Nothing was stored.
abstract class FileLimitExceededException
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  FileLimitExceededException._({
    required this.instanceFull,
    required this.limitBytes,
    required this.usedBytes,
  });

  factory FileLimitExceededException({
    required bool instanceFull,
    required int limitBytes,
    required int usedBytes,
  }) = _FileLimitExceededExceptionImpl;

  factory FileLimitExceededException.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return FileLimitExceededException(
      instanceFull: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['instanceFull'],
      ),
      limitBytes: jsonSerialization['limitBytes'] as int,
      usedBytes: jsonSerialization['usedBytes'] as int,
    );
  }

  /// Whether the instance is full, rather than the caller's own room.
  bool instanceFull;

  /// What the caller may keep, in bytes.
  int limitBytes;

  /// What the caller keeps now, in bytes.
  int usedBytes;

  /// Returns a shallow copy of this [FileLimitExceededException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  FileLimitExceededException copyWith({
    bool? instanceFull,
    int? limitBytes,
    int? usedBytes,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.FileLimitExceededException',
      'instanceFull': instanceFull,
      'limitBytes': limitBytes,
      'usedBytes': usedBytes,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.FileLimitExceededException',
      'instanceFull': instanceFull,
      'limitBytes': limitBytes,
      'usedBytes': usedBytes,
    };
  }

  @override
  String toString() {
    return 'FileLimitExceededException(instanceFull: $instanceFull, limitBytes: $limitBytes, usedBytes: $usedBytes)';
  }
}

class _FileLimitExceededExceptionImpl extends FileLimitExceededException {
  _FileLimitExceededExceptionImpl({
    required bool instanceFull,
    required int limitBytes,
    required int usedBytes,
  }) : super._(
         instanceFull: instanceFull,
         limitBytes: limitBytes,
         usedBytes: usedBytes,
       );

  /// Returns a shallow copy of this [FileLimitExceededException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  FileLimitExceededException copyWith({
    bool? instanceFull,
    int? limitBytes,
    int? usedBytes,
  }) {
    return FileLimitExceededException(
      instanceFull: instanceFull ?? this.instanceFull,
      limitBytes: limitBytes ?? this.limitBytes,
      usedBytes: usedBytes ?? this.usedBytes,
    );
  }
}
