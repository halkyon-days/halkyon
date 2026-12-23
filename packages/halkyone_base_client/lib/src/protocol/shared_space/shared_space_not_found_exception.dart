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

/// No shared space of that ID that the caller is a member of, or no member
/// of that ID in it: said alike for each, so a caller learns nothing of
/// spaces they are not in.
abstract class SharedSpaceNotFoundException
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  SharedSpaceNotFoundException._({required this.what});

  factory SharedSpaceNotFoundException({required String what}) =
      _SharedSpaceNotFoundExceptionImpl;

  factory SharedSpaceNotFoundException.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return SharedSpaceNotFoundException(
      what: jsonSerialization['what'] as String,
    );
  }

  /// `space` or `member`.
  String what;

  /// Returns a shallow copy of this [SharedSpaceNotFoundException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  SharedSpaceNotFoundException copyWith({String? what});
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.SharedSpaceNotFoundException',
      'what': what,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.SharedSpaceNotFoundException',
      'what': what,
    };
  }

  @override
  String toString() {
    return 'SharedSpaceNotFoundException(what: $what)';
  }
}

class _SharedSpaceNotFoundExceptionImpl extends SharedSpaceNotFoundException {
  _SharedSpaceNotFoundExceptionImpl({required String what})
    : super._(what: what);

  /// Returns a shallow copy of this [SharedSpaceNotFoundException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  SharedSpaceNotFoundException copyWith({String? what}) {
    return SharedSpaceNotFoundException(what: what ?? this.what);
  }
}
