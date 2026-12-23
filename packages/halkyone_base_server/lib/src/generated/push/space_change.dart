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

/// A change told to an account's running apps through the server's messages
/// (Halkyon's ADR 0054, D12): the session of the device that wrote it, which
/// isn't told; never sent to a device.
abstract class SpaceChange
    implements _is.SerializableModel, _is.ProtocolSerialization {
  SpaceChange._({this.fromSession});

  factory SpaceChange({_is.UuidValue? fromSession}) = _SpaceChangeImpl;

  factory SpaceChange.fromJson(Map<String, dynamic> jsonSerialization) {
    return SpaceChange(
      fromSession: jsonSerialization['fromSession'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(
              jsonSerialization['fromSession'],
            ),
    );
  }

  /// The writing device's server-side session, where one wrote it.
  _is.UuidValue? fromSession;

  /// Returns a shallow copy of this [SpaceChange]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  SpaceChange copyWith({
    _is.UuidValue? fromSession = const _is.$UndefinedUuidValue(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.SpaceChange',
      if (fromSession != null) 'fromSession': fromSession?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _SpaceChangeImpl extends SpaceChange {
  _SpaceChangeImpl({_is.UuidValue? fromSession})
    : super._(fromSession: fromSession);

  /// Returns a shallow copy of this [SpaceChange]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  SpaceChange copyWith({
    _is.UuidValue? fromSession = const _is.$UndefinedUuidValue(),
  }) {
    return SpaceChange(
      fromSession: fromSession is _is.UndefinedSentinel
          ? this.fromSession
          : fromSession,
    );
  }
}
