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

import '../grammar/grammar_refusal.dart' as _i6zxv7br;

/// A text wasn't checked (ADR 0024).
abstract class GrammarRefusedException
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  GrammarRefusedException._({required this.reason});

  factory GrammarRefusedException({required _i6zxv7br.GrammarRefusal reason}) =
      _GrammarRefusedExceptionImpl;

  factory GrammarRefusedException.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return GrammarRefusedException(
      reason: _i6zxv7br.GrammarRefusal.fromJson(
        (jsonSerialization['reason'] as String),
      ),
    );
  }

  /// Why.
  _i6zxv7br.GrammarRefusal reason;

  /// Returns a shallow copy of this [GrammarRefusedException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  GrammarRefusedException copyWith({_i6zxv7br.GrammarRefusal? reason});
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'GrammarRefusedException',
      'reason': reason.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'GrammarRefusedException',
      'reason': reason.toJson(),
    };
  }

  @override
  String toString() {
    return 'GrammarRefusedException(reason: $reason)';
  }
}

class _GrammarRefusedExceptionImpl extends GrammarRefusedException {
  _GrammarRefusedExceptionImpl({required _i6zxv7br.GrammarRefusal reason})
    : super._(reason: reason);

  /// Returns a shallow copy of this [GrammarRefusedException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  GrammarRefusedException copyWith({_i6zxv7br.GrammarRefusal? reason}) {
    return GrammarRefusedException(reason: reason ?? this.reason);
  }
}
