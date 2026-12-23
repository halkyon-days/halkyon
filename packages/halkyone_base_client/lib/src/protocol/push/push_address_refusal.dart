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

/// Why a push address was refused (Halkyon's ADR 0054, D10); nothing
/// changed.
enum PushAddressRefusal implements _isc.SerializableModel {
  /// The instance pushes to nobody: its operator set no VAPID key.
  unavailable,

  /// Not an https URL on its default port, or with a user or password.
  notHttps,

  /// The instance's operator allows other distributors alone
  /// (`PUSH_DISTRIBUTORS`).
  distributorNotAllowed,

  /// Its host has no address, or one that is not public (loopback,
  /// private, link-local, …).
  notPublic,

  /// The keys are not a P-256 point and a 16-byte secret.
  badKeys;

  static PushAddressRefusal fromJson(String name) {
    switch (name) {
      case 'unavailable':
        return PushAddressRefusal.unavailable;
      case 'notHttps':
        return PushAddressRefusal.notHttps;
      case 'distributorNotAllowed':
        return PushAddressRefusal.distributorNotAllowed;
      case 'notPublic':
        return PushAddressRefusal.notPublic;
      case 'badKeys':
        return PushAddressRefusal.badKeys;
      default:
        throw ArgumentError(
          'Value "$name" cannot be converted to "PushAddressRefusal"',
        );
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
