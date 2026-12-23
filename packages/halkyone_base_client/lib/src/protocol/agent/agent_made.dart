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
import 'package:halkyone_base_client/src/protocol/protocol.dart' as _ic344pde;
import 'package:serverpod_client/serverpod_client.dart' as _isc;

import '../agent/agent_info.dart' as _idw6egxv;

/// An agent just made, or given a new token: the token, shown this once.
abstract class AgentMade
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AgentMade._({
    required this.agent,
    required this.token,
  });

  factory AgentMade({
    required _idw6egxv.AgentInfo agent,
    required String token,
  }) = _AgentMadeImpl;

  factory AgentMade.fromJson(Map<String, dynamic> jsonSerialization) {
    return AgentMade(
      agent: _ic344pde.Protocol().deserialize<_idw6egxv.AgentInfo>(
        jsonSerialization['agent'],
      ),
      token: jsonSerialization['token'] as String,
    );
  }

  _idw6egxv.AgentInfo agent;

  String token;

  /// Returns a shallow copy of this [AgentMade]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AgentMade copyWith({
    _idw6egxv.AgentInfo? agent,
    String? token,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.AgentMade',
      'agent': agent.toJson(),
      'token': token,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.AgentMade',
      'agent': agent.toJsonForProtocol(),
      'token': token,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _AgentMadeImpl extends AgentMade {
  _AgentMadeImpl({
    required _idw6egxv.AgentInfo agent,
    required String token,
  }) : super._(
         agent: agent,
         token: token,
       );

  /// Returns a shallow copy of this [AgentMade]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AgentMade copyWith({
    _idw6egxv.AgentInfo? agent,
    String? token,
  }) {
    return AgentMade(
      agent: agent ?? this.agent.copyWith(),
      token: token ?? this.token,
    );
  }
}
