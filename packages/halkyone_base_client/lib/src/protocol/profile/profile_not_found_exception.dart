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

/// The person asked for has no public profile here, or the caller has none
/// to change.
abstract class ProfileNotFoundException
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  ProfileNotFoundException._({required this.what});

  factory ProfileNotFoundException({required String what}) =
      _ProfileNotFoundExceptionImpl;

  factory ProfileNotFoundException.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return ProfileNotFoundException(what: jsonSerialization['what'] as String);
  }

  /// What was looked for: `profile`.
  String what;

  /// Returns a shallow copy of this [ProfileNotFoundException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ProfileNotFoundException copyWith({String? what});
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.ProfileNotFoundException',
      'what': what,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.ProfileNotFoundException',
      'what': what,
    };
  }

  @override
  String toString() {
    return 'ProfileNotFoundException(what: $what)';
  }
}

class _ProfileNotFoundExceptionImpl extends ProfileNotFoundException {
  _ProfileNotFoundExceptionImpl({required String what}) : super._(what: what);

  /// Returns a shallow copy of this [ProfileNotFoundException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ProfileNotFoundException copyWith({String? what}) {
    return ProfileNotFoundException(what: what ?? this.what);
  }
}
