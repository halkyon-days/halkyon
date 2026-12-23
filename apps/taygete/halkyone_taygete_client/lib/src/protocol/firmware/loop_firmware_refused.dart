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

/// Why the instance relays no firmware (ADR 0030, D40): `off` where its
/// operator turned relaying off, `invalid` for a band's figures it doesn't
/// take, `unknown` for a file it wasn't told of (or no longer holds),
/// `unreachable` where Polar's service didn't answer or answered with
/// something else than an update, `tooOften` beyond 10 checks and
/// downloads a minute for a person (D55).
abstract class LoopFirmwareRefused
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  LoopFirmwareRefused._({required this.reason});

  factory LoopFirmwareRefused({required String reason}) =
      _LoopFirmwareRefusedImpl;

  factory LoopFirmwareRefused.fromJson(Map<String, dynamic> jsonSerialization) {
    return LoopFirmwareRefused(reason: jsonSerialization['reason'] as String);
  }

  String reason;

  /// Returns a shallow copy of this [LoopFirmwareRefused]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  LoopFirmwareRefused copyWith({String? reason});
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'LoopFirmwareRefused',
      'reason': reason,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'LoopFirmwareRefused',
      'reason': reason,
    };
  }

  @override
  String toString() {
    return 'LoopFirmwareRefused(reason: $reason)';
  }
}

class _LoopFirmwareRefusedImpl extends LoopFirmwareRefused {
  _LoopFirmwareRefusedImpl({required String reason}) : super._(reason: reason);

  /// Returns a shallow copy of this [LoopFirmwareRefused]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  LoopFirmwareRefused copyWith({String? reason}) {
    return LoopFirmwareRefused(reason: reason ?? this.reason);
  }
}
