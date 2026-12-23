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
import 'package:serverpod/serverpod.dart' as _is;

/// A device someone is signed in on, i.e. one of their sessions.
abstract class Device
    implements _is.SerializableModel, _is.ProtocolSerialization {
  Device._({
    required this.sessionId,
    required this.method,
    required this.createdAt,
    required this.lastUsedAt,
    required this.isThisDevice,
  });

  factory Device({
    required _is.UuidValue sessionId,
    required String method,
    required DateTime createdAt,
    required DateTime lastUsedAt,
    required bool isThisDevice,
  }) = _DeviceImpl;

  factory Device.fromJson(Map<String, dynamic> jsonSerialization) {
    return Device(
      sessionId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['sessionId'],
      ),
      method: jsonSerialization['method'] as String,
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      lastUsedAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['lastUsedAt'],
      ),
      isThisDevice: _is.BoolJsonExtension.fromJson(
        jsonSerialization['isThisDevice'],
      ),
    );
  }

  /// The session's id; signing the device out takes it.
  _is.UuidValue sessionId;

  /// How the session was started: "password", or for one from before
  /// "simplelogin" (ADR 0055), "email", "github" or "anonymous".
  String method;

  DateTime createdAt;

  DateTime lastUsedAt;

  /// Whether this is the device that is asking.
  bool isThisDevice;

  /// Returns a shallow copy of this [Device]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  Device copyWith({
    _is.UuidValue? sessionId,
    String? method,
    DateTime? createdAt,
    DateTime? lastUsedAt,
    bool? isThisDevice,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Device',
      'sessionId': sessionId.toJson(),
      'method': method,
      'createdAt': createdAt.toJson(),
      'lastUsedAt': lastUsedAt.toJson(),
      'isThisDevice': isThisDevice,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'Device',
      'sessionId': sessionId.toJson(),
      'method': method,
      'createdAt': createdAt.toJson(),
      'lastUsedAt': lastUsedAt.toJson(),
      'isThisDevice': isThisDevice,
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _DeviceImpl extends Device {
  _DeviceImpl({
    required _is.UuidValue sessionId,
    required String method,
    required DateTime createdAt,
    required DateTime lastUsedAt,
    required bool isThisDevice,
  }) : super._(
         sessionId: sessionId,
         method: method,
         createdAt: createdAt,
         lastUsedAt: lastUsedAt,
         isThisDevice: isThisDevice,
       );

  /// Returns a shallow copy of this [Device]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  Device copyWith({
    _is.UuidValue? sessionId,
    String? method,
    DateTime? createdAt,
    DateTime? lastUsedAt,
    bool? isThisDevice,
  }) {
    return Device(
      sessionId: sessionId ?? this.sessionId,
      method: method ?? this.method,
      createdAt: createdAt ?? this.createdAt,
      lastUsedAt: lastUsedAt ?? this.lastUsedAt,
      isThisDevice: isThisDevice ?? this.isThisDevice,
    );
  }
}
