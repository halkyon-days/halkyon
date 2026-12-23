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

/// A firmware update for the person's Polar Loop that the instance relays
/// from Polar's firmware service (ADR 0030, D10, D40): its version, whose file
/// the app then downloads (`firmware.download`).
abstract class LoopFirmware
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  LoopFirmware._({required this.version});

  factory LoopFirmware({required String version}) = _LoopFirmwareImpl;

  factory LoopFirmware.fromJson(Map<String, dynamic> jsonSerialization) {
    return LoopFirmware(version: jsonSerialization['version'] as String);
  }

  /// The firmware's version, as Polar names it (`3.1.2`).
  String version;

  /// Returns a shallow copy of this [LoopFirmware]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  LoopFirmware copyWith({String? version});
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'LoopFirmware',
      'version': version,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'LoopFirmware',
      'version': version,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _LoopFirmwareImpl extends LoopFirmware {
  _LoopFirmwareImpl({required String version}) : super._(version: version);

  /// Returns a shallow copy of this [LoopFirmware]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  LoopFirmware copyWith({String? version}) {
    return LoopFirmware(version: version ?? this.version);
  }
}
