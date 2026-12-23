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

/// How many accounts an operator's screen lists (Halkyon's ADR 0021,
/// D62): each row of its overview.
abstract class OperatorCounts
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  OperatorCounts._({
    required this.waiting,
    required this.operators,
    required this.accounts,
  });

  factory OperatorCounts({
    required int waiting,
    required int operators,
    required int accounts,
  }) = _OperatorCountsImpl;

  factory OperatorCounts.fromJson(Map<String, dynamic> jsonSerialization) {
    return OperatorCounts(
      waiting: jsonSerialization['waiting'] as int,
      operators: jsonSerialization['operators'] as int,
      accounts: jsonSerialization['accounts'] as int,
    );
  }

  /// The accounts that wait, new or suspended.
  int waiting;

  /// The instance's operators.
  int operators;

  /// Every account.
  int accounts;

  /// Returns a shallow copy of this [OperatorCounts]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  OperatorCounts copyWith({
    int? waiting,
    int? operators,
    int? accounts,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.OperatorCounts',
      'waiting': waiting,
      'operators': operators,
      'accounts': accounts,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.OperatorCounts',
      'waiting': waiting,
      'operators': operators,
      'accounts': accounts,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _OperatorCountsImpl extends OperatorCounts {
  _OperatorCountsImpl({
    required int waiting,
    required int operators,
    required int accounts,
  }) : super._(
         waiting: waiting,
         operators: operators,
         accounts: accounts,
       );

  /// Returns a shallow copy of this [OperatorCounts]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  OperatorCounts copyWith({
    int? waiting,
    int? operators,
    int? accounts,
  }) {
    return OperatorCounts(
      waiting: waiting ?? this.waiting,
      operators: operators ?? this.operators,
      accounts: accounts ?? this.accounts,
    );
  }
}
