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

/// How much room the caller's files take, and how much they may take.
abstract class FileUsage
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  FileUsage._({
    required this.usedBytes,
    required this.limitBytes,
  });

  factory FileUsage({
    required int usedBytes,
    required int limitBytes,
  }) = _FileUsageImpl;

  factory FileUsage.fromJson(Map<String, dynamic> jsonSerialization) {
    return FileUsage(
      usedBytes: jsonSerialization['usedBytes'] as int,
      limitBytes: jsonSerialization['limitBytes'] as int,
    );
  }

  /// What their files take now, in bytes.
  int usedBytes;

  /// What they may keep, in bytes: their own limit, or less when the instance
  /// has less room left.
  int limitBytes;

  /// Returns a shallow copy of this [FileUsage]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  FileUsage copyWith({
    int? usedBytes,
    int? limitBytes,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.FileUsage',
      'usedBytes': usedBytes,
      'limitBytes': limitBytes,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.FileUsage',
      'usedBytes': usedBytes,
      'limitBytes': limitBytes,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _FileUsageImpl extends FileUsage {
  _FileUsageImpl({
    required int usedBytes,
    required int limitBytes,
  }) : super._(
         usedBytes: usedBytes,
         limitBytes: limitBytes,
       );

  /// Returns a shallow copy of this [FileUsage]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  FileUsage copyWith({
    int? usedBytes,
    int? limitBytes,
  }) {
    return FileUsage(
      usedBytes: usedBytes ?? this.usedBytes,
      limitBytes: limitBytes ?? this.limitBytes,
    );
  }
}
