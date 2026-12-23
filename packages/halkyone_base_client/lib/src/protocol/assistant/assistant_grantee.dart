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

import '../assistant/assistant_granted.dart' as _iycinscu;
import '../assistant/assistant_limits.dart' as _inm8zjwk;
import '../assistant/assistant_use.dart' as _i25whxul;

/// A person granted assistants, as the operator sees them (Halkyon Learn's
/// ADR 0021, D58): which, their budget, and what they used of it.
abstract class AssistantGrantee
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AssistantGrantee._({
    required this.account,
    this.handle,
    required this.assistants,
    required this.budget,
    required this.usedToday,
    required this.usedThisMonth,
  });

  factory AssistantGrantee({
    required _isc.UuidValue account,
    String? handle,
    required List<_iycinscu.AssistantGranted> assistants,
    required _inm8zjwk.AssistantLimits budget,
    required _i25whxul.AssistantUse usedToday,
    required _i25whxul.AssistantUse usedThisMonth,
  }) = _AssistantGranteeImpl;

  factory AssistantGrantee.fromJson(Map<String, dynamic> jsonSerialization) {
    return AssistantGrantee(
      account: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['account'],
      ),
      handle: jsonSerialization['handle'] as String?,
      assistants: _ic344pde.Protocol()
          .deserialize<List<_iycinscu.AssistantGranted>>(
            jsonSerialization['assistants'],
          ),
      budget: _ic344pde.Protocol().deserialize<_inm8zjwk.AssistantLimits>(
        jsonSerialization['budget'],
      ),
      usedToday: _ic344pde.Protocol().deserialize<_i25whxul.AssistantUse>(
        jsonSerialization['usedToday'],
      ),
      usedThisMonth: _ic344pde.Protocol().deserialize<_i25whxul.AssistantUse>(
        jsonSerialization['usedThisMonth'],
      ),
    );
  }

  /// The person's account.
  _isc.UuidValue account;

  /// Their handle; null for an account without one.
  String? handle;

  /// Their assistants, in the operator's order (those set no more last).
  List<_iycinscu.AssistantGranted> assistants;

  /// Their budget; every limit null for none.
  _inm8zjwk.AssistantLimits budget;

  /// What this UTC day used so far.
  _i25whxul.AssistantUse usedToday;

  /// What this UTC month used so far.
  _i25whxul.AssistantUse usedThisMonth;

  /// Returns a shallow copy of this [AssistantGrantee]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AssistantGrantee copyWith({
    _isc.UuidValue? account,
    String? handle,
    List<_iycinscu.AssistantGranted>? assistants,
    _inm8zjwk.AssistantLimits? budget,
    _i25whxul.AssistantUse? usedToday,
    _i25whxul.AssistantUse? usedThisMonth,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.AssistantGrantee',
      'account': account.toJson(),
      if (handle != null) 'handle': handle,
      'assistants': assistants.toJson(valueToJson: (v) => v.toJson()),
      'budget': budget.toJson(),
      'usedToday': usedToday.toJson(),
      'usedThisMonth': usedThisMonth.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.AssistantGrantee',
      'account': account.toJson(),
      if (handle != null) 'handle': handle,
      'assistants': assistants.toJson(
        valueToJson: (v) => v.toJsonForProtocol(),
      ),
      'budget': budget.toJsonForProtocol(),
      'usedToday': usedToday.toJsonForProtocol(),
      'usedThisMonth': usedThisMonth.toJsonForProtocol(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AssistantGranteeImpl extends AssistantGrantee {
  _AssistantGranteeImpl({
    required _isc.UuidValue account,
    String? handle,
    required List<_iycinscu.AssistantGranted> assistants,
    required _inm8zjwk.AssistantLimits budget,
    required _i25whxul.AssistantUse usedToday,
    required _i25whxul.AssistantUse usedThisMonth,
  }) : super._(
         account: account,
         handle: handle,
         assistants: assistants,
         budget: budget,
         usedToday: usedToday,
         usedThisMonth: usedThisMonth,
       );

  /// Returns a shallow copy of this [AssistantGrantee]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AssistantGrantee copyWith({
    _isc.UuidValue? account,
    Object? handle = _Undefined,
    List<_iycinscu.AssistantGranted>? assistants,
    _inm8zjwk.AssistantLimits? budget,
    _i25whxul.AssistantUse? usedToday,
    _i25whxul.AssistantUse? usedThisMonth,
  }) {
    return AssistantGrantee(
      account: account ?? this.account,
      handle: handle is String? ? handle : this.handle,
      assistants:
          assistants ?? this.assistants.map((e0) => e0.copyWith()).toList(),
      budget: budget ?? this.budget.copyWith(),
      usedToday: usedToday ?? this.usedToday.copyWith(),
      usedThisMonth: usedThisMonth ?? this.usedThisMonth.copyWith(),
    );
  }
}
