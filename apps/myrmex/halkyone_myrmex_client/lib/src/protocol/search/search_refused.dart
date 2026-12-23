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

/// Why the instance searches nothing (ADR 0033, D32): `off` where it has no
/// Photon, `invalid` for a query shorter than `PlaceSearch.minQuery` or
/// longer than `PlaceSearch.maxQuery` characters or a place off the earth,
/// `tooOften` beyond `PlaceSearch.perMinute` searches a minute,
/// `unreachable` where Photon didn't answer.
abstract class SearchRefused
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  SearchRefused._({required this.reason});

  factory SearchRefused({required String reason}) = _SearchRefusedImpl;

  factory SearchRefused.fromJson(Map<String, dynamic> jsonSerialization) {
    return SearchRefused(reason: jsonSerialization['reason'] as String);
  }

  String reason;

  /// Returns a shallow copy of this [SearchRefused]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  SearchRefused copyWith({String? reason});
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'SearchRefused',
      'reason': reason,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'SearchRefused',
      'reason': reason,
    };
  }

  @override
  String toString() {
    return 'SearchRefused(reason: $reason)';
  }
}

class _SearchRefusedImpl extends SearchRefused {
  _SearchRefusedImpl({required String reason}) : super._(reason: reason);

  /// Returns a shallow copy of this [SearchRefused]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  SearchRefused copyWith({String? reason}) {
    return SearchRefused(reason: reason ?? this.reason);
  }
}
