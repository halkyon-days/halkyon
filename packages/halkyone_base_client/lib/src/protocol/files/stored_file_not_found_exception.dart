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

/// The file asked for can't be had: no row of that ID the caller may read, a
/// deleted row, or a file not uploaded yet. Said alike for each, so a caller
/// learns nothing of rows they can't read.
abstract class StoredFileNotFoundException
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  StoredFileNotFoundException._({required this.what});

  factory StoredFileNotFoundException({required String what}) =
      _StoredFileNotFoundExceptionImpl;

  factory StoredFileNotFoundException.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return StoredFileNotFoundException(
      what: jsonSerialization['what'] as String,
    );
  }

  /// Always 'file'.
  String what;

  /// Returns a shallow copy of this [StoredFileNotFoundException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  StoredFileNotFoundException copyWith({String? what});
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.StoredFileNotFoundException',
      'what': what,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.StoredFileNotFoundException',
      'what': what,
    };
  }

  @override
  String toString() {
    return 'StoredFileNotFoundException(what: $what)';
  }
}

class _StoredFileNotFoundExceptionImpl extends StoredFileNotFoundException {
  _StoredFileNotFoundExceptionImpl({required String what})
    : super._(what: what);

  /// Returns a shallow copy of this [StoredFileNotFoundException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  StoredFileNotFoundException copyWith({String? what}) {
    return StoredFileNotFoundException(what: what ?? this.what);
  }
}
