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

import '../password/password_refusal.dart' as _i647hpdf;

/// Something to do with a password, an authenticator or a reset was refused
/// (ADR 0017); nothing changed.
abstract class PasswordRefusedException
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  PasswordRefusedException._({
    required this.reason,
    this.takesEffectAt,
  });

  factory PasswordRefusedException({
    required _i647hpdf.PasswordRefusal reason,
    DateTime? takesEffectAt,
  }) = _PasswordRefusedExceptionImpl;

  factory PasswordRefusedException.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return PasswordRefusedException(
      reason: _i647hpdf.PasswordRefusal.fromJson(
        (jsonSerialization['reason'] as String),
      ),
      takesEffectAt: jsonSerialization['takesEffectAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['takesEffectAt'],
            ),
    );
  }

  _i647hpdf.PasswordRefusal reason;

  /// When the reset waiting takes effect, for [PasswordRefusal.notDue];
  /// when codes are taken again, for [PasswordRefusal.codesWait]; null
  /// otherwise.
  DateTime? takesEffectAt;

  /// Returns a shallow copy of this [PasswordRefusedException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  PasswordRefusedException copyWith({
    _i647hpdf.PasswordRefusal? reason,
    DateTime? takesEffectAt = const _isc.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.PasswordRefusedException',
      'reason': reason.toJson(),
      if (takesEffectAt != null) 'takesEffectAt': takesEffectAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.PasswordRefusedException',
      'reason': reason.toJson(),
      if (takesEffectAt != null) 'takesEffectAt': takesEffectAt?.toJson(),
    };
  }

  @override
  String toString() {
    return 'PasswordRefusedException(reason: $reason, takesEffectAt: $takesEffectAt)';
  }
}

class _PasswordRefusedExceptionImpl extends PasswordRefusedException {
  _PasswordRefusedExceptionImpl({
    required _i647hpdf.PasswordRefusal reason,
    DateTime? takesEffectAt,
  }) : super._(
         reason: reason,
         takesEffectAt: takesEffectAt,
       );

  /// Returns a shallow copy of this [PasswordRefusedException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  PasswordRefusedException copyWith({
    _i647hpdf.PasswordRefusal? reason,
    DateTime? takesEffectAt = const _isc.$UndefinedDateTime(),
  }) {
    return PasswordRefusedException(
      reason: reason ?? this.reason,
      takesEffectAt: takesEffectAt is _isc.UndefinedSentinel
          ? this.takesEffectAt
          : takesEffectAt,
    );
  }
}
