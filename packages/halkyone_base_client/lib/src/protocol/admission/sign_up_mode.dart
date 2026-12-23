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

/// Who may make an account on this instance (Halkyon's ADR 0021,
/// D19), as its operator says (SIGN_UP).
enum SignUpMode implements _isc.SerializableModel {
  /// Anyone: a new account signs in at once.
  open,

  /// Anyone, but a new account waits until an operator approves it.
  approval,

  /// Nobody new: only the accounts there are sign in.
  closed;

  static SignUpMode fromJson(String name) {
    switch (name) {
      case 'open':
        return SignUpMode.open;
      case 'approval':
        return SignUpMode.approval;
      case 'closed':
        return SignUpMode.closed;
      default:
        throw ArgumentError(
          'Value "$name" cannot be converted to "SignUpMode"',
        );
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
