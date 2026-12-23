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

/// Where a waiting account stands, as its wait screen asks with its pass
/// (Halkyon's ADR 0021, D31).
enum WaitingState implements _isc.SerializableModel {
  /// New, not approved yet.
  waiting,

  /// Suspended by an operator, waiting to be approved anew.
  suspended,

  /// Approved: the person signs in once more, as they signed in before,
  /// which opens their keys. The pass is gone with this answer.
  approved,

  /// The pass is unknown: forgotten, past its time, or its account gone
  /// (refused by an operator, unapproved for too long, or deleted).
  unknown;

  static WaitingState fromJson(String name) {
    switch (name) {
      case 'waiting':
        return WaitingState.waiting;
      case 'suspended':
        return WaitingState.suspended;
      case 'approved':
        return WaitingState.approved;
      case 'unknown':
        return WaitingState.unknown;
      default:
        throw ArgumentError(
          'Value "$name" cannot be converted to "WaitingState"',
        );
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
