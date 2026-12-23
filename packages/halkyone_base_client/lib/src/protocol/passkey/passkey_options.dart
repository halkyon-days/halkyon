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

/// What a device asks a passkey with (ADR 0077): the ceremony, which its
/// answer names, and WebAuthn's options in the JSON its specification gives
/// them, as Credential Manager and browsers take it.
abstract class PasskeyOptions
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  PasskeyOptions._({
    required this.ceremony,
    required this.options,
  });

  factory PasskeyOptions({
    required _isc.UuidValue ceremony,
    required String options,
  }) = _PasskeyOptionsImpl;

  factory PasskeyOptions.fromJson(Map<String, dynamic> jsonSerialization) {
    return PasskeyOptions(
      ceremony: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['ceremony'],
      ),
      options: jsonSerialization['options'] as String,
    );
  }

  _isc.UuidValue ceremony;

  String options;

  /// Returns a shallow copy of this [PasskeyOptions]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  PasskeyOptions copyWith({
    _isc.UuidValue? ceremony,
    String? options,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.PasskeyOptions',
      'ceremony': ceremony.toJson(),
      'options': options,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.PasskeyOptions',
      'ceremony': ceremony.toJson(),
      'options': options,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _PasskeyOptionsImpl extends PasskeyOptions {
  _PasskeyOptionsImpl({
    required _isc.UuidValue ceremony,
    required String options,
  }) : super._(
         ceremony: ceremony,
         options: options,
       );

  /// Returns a shallow copy of this [PasskeyOptions]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  PasskeyOptions copyWith({
    _isc.UuidValue? ceremony,
    String? options,
  }) {
    return PasskeyOptions(
      ceremony: ceremony ?? this.ceremony,
      options: options ?? this.options,
    );
  }
}
