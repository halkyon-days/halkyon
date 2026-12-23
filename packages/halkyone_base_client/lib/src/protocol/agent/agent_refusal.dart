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

/// Why a call about agents was refused (Halkyon's ADR 0044, D45).
enum AgentRefusal implements _isc.SerializableModel {
  /// The operator switched agents off (`AGENTS=off`).
  agentsOff,

  /// The person has as many agents as they may (5).
  tooMany,

  /// An agent asked for what only people do, or a person for what only
  /// agents do.
  notForAgents,

  /// No agent of yours is that: another person's answers alike.
  noSuchAgent,

  /// No token is that, or it lapsed.
  notValid,

  /// The agent set its keys already.
  keysSet,

  /// Too many sign-ins from this network this hour.
  tooManyAttempts;

  static AgentRefusal fromJson(String name) {
    switch (name) {
      case 'agentsOff':
        return AgentRefusal.agentsOff;
      case 'tooMany':
        return AgentRefusal.tooMany;
      case 'notForAgents':
        return AgentRefusal.notForAgents;
      case 'noSuchAgent':
        return AgentRefusal.noSuchAgent;
      case 'notValid':
        return AgentRefusal.notValid;
      case 'keysSet':
        return AgentRefusal.keysSet;
      case 'tooManyAttempts':
        return AgentRefusal.tooManyAttempts;
      default:
        throw ArgumentError(
          'Value "$name" cannot be converted to "AgentRefusal"',
        );
    }
  }

  @override
  String toJson() => name;

  @override
  String toString() => name;
}
