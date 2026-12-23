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

import '../assistant/assistant_limits.dart' as _inm8zjwk;
import '../assistant/assistant_offer.dart' as _ify4died;
import '../assistant/assistant_use.dart' as _i25whxul;

/// What an instance offers the person who asks, of assistants (Halkyon
/// Halkyon's ADR 0021): those granted to them, their budget and what is used
/// of it, and whether they may add their own keys.
abstract class AssistantsOffered
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AssistantsOffered._({
    required this.assistants,
    required this.ownKeys,
    required this.currency,
    required this.budget,
    required this.usedToday,
    required this.usedThisMonth,
  });

  factory AssistantsOffered({
    required List<_ify4died.AssistantOffer> assistants,
    required bool ownKeys,
    required String currency,
    required _inm8zjwk.AssistantLimits budget,
    required _i25whxul.AssistantUse usedToday,
    required _i25whxul.AssistantUse usedThisMonth,
  }) = _AssistantsOfferedImpl;

  factory AssistantsOffered.fromJson(Map<String, dynamic> jsonSerialization) {
    return AssistantsOffered(
      assistants: _ic344pde.Protocol()
          .deserialize<List<_ify4died.AssistantOffer>>(
            jsonSerialization['assistants'],
          ),
      ownKeys: _isc.BoolJsonExtension.fromJson(jsonSerialization['ownKeys']),
      currency: jsonSerialization['currency'] as String,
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

  /// The assistants granted to them that are set, in the operator's order.
  List<_ify4died.AssistantOffer> assistants;

  /// Whether they may add their own keys here (D5, D6).
  bool ownKeys;

  /// The currency costs are in (ISO 4217).
  String currency;

  /// Their budget for all of them together (D58); every limit null for
  /// none.
  _inm8zjwk.AssistantLimits budget;

  /// What this UTC day used so far.
  _i25whxul.AssistantUse usedToday;

  /// What this UTC month used so far.
  _i25whxul.AssistantUse usedThisMonth;

  /// Returns a shallow copy of this [AssistantsOffered]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AssistantsOffered copyWith({
    List<_ify4died.AssistantOffer>? assistants,
    bool? ownKeys,
    String? currency,
    _inm8zjwk.AssistantLimits? budget,
    _i25whxul.AssistantUse? usedToday,
    _i25whxul.AssistantUse? usedThisMonth,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.AssistantsOffered',
      'assistants': assistants.toJson(valueToJson: (v) => v.toJson()),
      'ownKeys': ownKeys,
      'currency': currency,
      'budget': budget.toJson(),
      'usedToday': usedToday.toJson(),
      'usedThisMonth': usedThisMonth.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.AssistantsOffered',
      'assistants': assistants.toJson(
        valueToJson: (v) => v.toJsonForProtocol(),
      ),
      'ownKeys': ownKeys,
      'currency': currency,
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

class _AssistantsOfferedImpl extends AssistantsOffered {
  _AssistantsOfferedImpl({
    required List<_ify4died.AssistantOffer> assistants,
    required bool ownKeys,
    required String currency,
    required _inm8zjwk.AssistantLimits budget,
    required _i25whxul.AssistantUse usedToday,
    required _i25whxul.AssistantUse usedThisMonth,
  }) : super._(
         assistants: assistants,
         ownKeys: ownKeys,
         currency: currency,
         budget: budget,
         usedToday: usedToday,
         usedThisMonth: usedThisMonth,
       );

  /// Returns a shallow copy of this [AssistantsOffered]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AssistantsOffered copyWith({
    List<_ify4died.AssistantOffer>? assistants,
    bool? ownKeys,
    String? currency,
    _inm8zjwk.AssistantLimits? budget,
    _i25whxul.AssistantUse? usedToday,
    _i25whxul.AssistantUse? usedThisMonth,
  }) {
    return AssistantsOffered(
      assistants:
          assistants ?? this.assistants.map((e0) => e0.copyWith()).toList(),
      ownKeys: ownKeys ?? this.ownKeys,
      currency: currency ?? this.currency,
      budget: budget ?? this.budget.copyWith(),
      usedToday: usedToday ?? this.usedToday.copyWith(),
      usedThisMonth: usedThisMonth ?? this.usedThisMonth.copyWith(),
    );
  }
}
