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

/// A reset asked for (ADR 0017): it takes effect at [takesEffectAt], unless
/// the account's owner signs in before; a mail said so.
abstract class ResetPending
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  ResetPending._({required this.takesEffectAt});

  factory ResetPending({required DateTime takesEffectAt}) = _ResetPendingImpl;

  factory ResetPending.fromJson(Map<String, dynamic> jsonSerialization) {
    return ResetPending(
      takesEffectAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['takesEffectAt'],
      ),
    );
  }

  DateTime takesEffectAt;

  /// Returns a shallow copy of this [ResetPending]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ResetPending copyWith({DateTime? takesEffectAt});
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.ResetPending',
      'takesEffectAt': takesEffectAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.ResetPending',
      'takesEffectAt': takesEffectAt.toJson(),
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _ResetPendingImpl extends ResetPending {
  _ResetPendingImpl({required DateTime takesEffectAt})
    : super._(takesEffectAt: takesEffectAt);

  /// Returns a shallow copy of this [ResetPending]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ResetPending copyWith({DateTime? takesEffectAt}) {
    return ResetPending(takesEffectAt: takesEffectAt ?? this.takesEffectAt);
  }
}
