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
import 'package:halkyone_halkyon_client/src/protocol/protocol.dart'
    as _it1aqsy8;
import 'package:serverpod_client/serverpod_client.dart' as _isc;

import '../publish/publish_refusal.dart' as _i5rbkflk;

/// Publishing was refused; nothing was published.
abstract class PublishRefusedException
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  PublishRefusedException._({
    required this.reason,
    this.items,
    this.license,
  });

  factory PublishRefusedException({
    required _i5rbkflk.PublishRefusal reason,
    List<_isc.UuidValue>? items,
    String? license,
  }) = _PublishRefusedExceptionImpl;

  factory PublishRefusedException.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return PublishRefusedException(
      reason: _i5rbkflk.PublishRefusal.fromJson(
        (jsonSerialization['reason'] as String),
      ),
      items: jsonSerialization['items'] == null
          ? null
          : _it1aqsy8.Protocol().deserialize<List<_isc.UuidValue>>(
              jsonSerialization['items'],
            ),
      license: jsonSerialization['license'] as String?,
    );
  }

  /// Why.
  _i5rbkflk.PublishRefusal reason;

  /// With `conflicts`, the cards, notes and steps to settle; with
  /// `licenseNotOpen`, the studysets whose licence doesn't allow it.
  List<_isc.UuidValue>? items;

  /// With `licenseMustStay`, the licence the copy must keep.
  String? license;

  /// Returns a shallow copy of this [PublishRefusedException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  PublishRefusedException copyWith({
    _i5rbkflk.PublishRefusal? reason,
    List<_isc.UuidValue>? items = const _isc.$UndefinedList<_isc.UuidValue>(),
    String? license,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'PublishRefusedException',
      'reason': reason.toJson(),
      if (items != null) 'items': items?.toJson(valueToJson: (v) => v.toJson()),
      if (license != null) 'license': license,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'PublishRefusedException',
      'reason': reason.toJson(),
      if (items != null) 'items': items?.toJson(valueToJson: (v) => v.toJson()),
      if (license != null) 'license': license,
    };
  }

  @override
  String toString() {
    return 'PublishRefusedException(reason: $reason, items: $items, license: $license)';
  }
}

class _Undefined {}

class _PublishRefusedExceptionImpl extends PublishRefusedException {
  _PublishRefusedExceptionImpl({
    required _i5rbkflk.PublishRefusal reason,
    List<_isc.UuidValue>? items,
    String? license,
  }) : super._(
         reason: reason,
         items: items,
         license: license,
       );

  /// Returns a shallow copy of this [PublishRefusedException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  PublishRefusedException copyWith({
    _i5rbkflk.PublishRefusal? reason,
    List<_isc.UuidValue>? items = const _isc.$UndefinedList<_isc.UuidValue>(),
    Object? license = _Undefined,
  }) {
    return PublishRefusedException(
      reason: reason ?? this.reason,
      items: items is _isc.UndefinedSentinel
          ? this.items?.map((e0) => e0).toList()
          : items,
      license: license is String? ? license : this.license,
    );
  }
}
