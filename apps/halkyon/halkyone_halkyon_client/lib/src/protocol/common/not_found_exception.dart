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

/// Something doesn't exist, or doesn't belong to the caller. Both look exactly
/// the same, so nobody can find out which ids exist.
abstract class NotFoundException
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  NotFoundException._({required this.what});

  factory NotFoundException({required String what}) = _NotFoundExceptionImpl;

  factory NotFoundException.fromJson(Map<String, dynamic> jsonSerialization) {
    return NotFoundException(what: jsonSerialization['what'] as String);
  }

  /// What wasn't found, such as "device".
  String what;

  /// Returns a shallow copy of this [NotFoundException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  NotFoundException copyWith({String? what});
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'NotFoundException',
      'what': what,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'NotFoundException',
      'what': what,
    };
  }

  @override
  String toString() {
    return 'NotFoundException(what: $what)';
  }
}

class _NotFoundExceptionImpl extends NotFoundException {
  _NotFoundExceptionImpl({required String what}) : super._(what: what);

  /// Returns a shallow copy of this [NotFoundException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  NotFoundException copyWith({String? what}) {
    return NotFoundException(what: what ?? this.what);
  }
}
