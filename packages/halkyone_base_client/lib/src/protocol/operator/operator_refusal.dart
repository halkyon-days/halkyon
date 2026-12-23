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

/// Why an operator's call was refused (Halkyon's ADR 0021, D21 and
/// D22); nothing changed.
enum OperatorRefusal implements _isc.SerializableModel {
  /// No such account, or not as the call needs it: approving one that
  /// doesn't wait, refusing one that isn't new, suspending one that waits.
  notFound,

  /// An operator is never suspended: take their role back first.
  isOperator,

  /// The last operator keeps the role.
  lastOperator,

  /// No assistant of that ID is set (`deploy/assistants.env`), so none is
  /// granted (Halkyon's ADR 0021, D44).
  assistantNotSet,

  /// A limit below 0.
  invalidLimit,

  /// The account is an agent (Halkyon's ADR 0044, D45): never an operator,
  /// and granted no assistant.
  isAgent;

  static OperatorRefusal fromJson(String name) {
    switch (name) {
      case 'notFound':
        return OperatorRefusal.notFound;
      case 'isOperator':
        return OperatorRefusal.isOperator;
      case 'lastOperator':
        return OperatorRefusal.lastOperator;
      case 'assistantNotSet':
        return OperatorRefusal.assistantNotSet;
      case 'invalidLimit':
        return OperatorRefusal.invalidLimit;
      case 'isAgent':
        return OperatorRefusal.isAgent;
      default:
        throw ArgumentError(
          'Value "$name" cannot be converted to "OperatorRefusal"',
        );
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
