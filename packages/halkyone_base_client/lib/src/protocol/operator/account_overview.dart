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
import 'package:halkyone_base_client/src/protocol/protocol.dart' as _ic344pde;
import 'package:serverpod_client/serverpod_client.dart' as _isc;

/// An account as an operator sees it (Halkyon's ADR 0021, point 3):
/// what the instance knows of it, never its content.
abstract class AccountOverview
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  AccountOverview._({
    required this.account,
    this.handle,
    required this.since,
    required this.isOperator,
    this.waitingSince,
    this.words,
    required this.suspended,
  });

  factory AccountOverview({
    required _isc.UuidValue account,
    String? handle,
    required DateTime since,
    required bool isOperator,
    DateTime? waitingSince,
    List<String>? words,
    required bool suspended,
  }) = _AccountOverviewImpl;

  factory AccountOverview.fromJson(Map<String, dynamic> jsonSerialization) {
    return AccountOverview(
      account: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['account'],
      ),
      handle: jsonSerialization['handle'] as String?,
      since: _isc.DateTimeJsonExtension.fromJson(jsonSerialization['since']),
      isOperator: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['isOperator'],
      ),
      waitingSince: jsonSerialization['waitingSince'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(
              jsonSerialization['waitingSince'],
            ),
      words: jsonSerialization['words'] == null
          ? null
          : _ic344pde.Protocol().deserialize<List<String>>(
              jsonSerialization['words'],
            ),
      suspended: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['suspended'],
      ),
    );
  }

  /// The account's ID, which the operator's calls name it by.
  _isc.UuidValue account;

  /// Its handle; null for an account without one.
  String? handle;

  /// When it was made.
  DateTime since;

  /// Whether it is an operator.
  bool isOperator;

  /// Whether it waits (new or suspended), and since when.
  DateTime? waitingSince;

  /// Its matching code while it waits (D33), which the operator reads out.
  List<String>? words;

  /// Whether it waits suspended, approved before.
  bool suspended;

  /// Returns a shallow copy of this [AccountOverview]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AccountOverview copyWith({
    _isc.UuidValue? account,
    String? handle,
    DateTime? since,
    bool? isOperator,
    DateTime? waitingSince = const _isc.$UndefinedDateTime(),
    List<String>? words = const _isc.$UndefinedList<String>(),
    bool? suspended,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.AccountOverview',
      'account': account.toJson(),
      if (handle != null) 'handle': handle,
      'since': since.toJson(),
      'isOperator': isOperator,
      if (waitingSince != null) 'waitingSince': waitingSince?.toJson(),
      if (words != null) 'words': words?.toJson(),
      'suspended': suspended,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.AccountOverview',
      'account': account.toJson(),
      if (handle != null) 'handle': handle,
      'since': since.toJson(),
      'isOperator': isOperator,
      if (waitingSince != null) 'waitingSince': waitingSince?.toJson(),
      if (words != null) 'words': words?.toJson(),
      'suspended': suspended,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AccountOverviewImpl extends AccountOverview {
  _AccountOverviewImpl({
    required _isc.UuidValue account,
    String? handle,
    required DateTime since,
    required bool isOperator,
    DateTime? waitingSince,
    List<String>? words,
    required bool suspended,
  }) : super._(
         account: account,
         handle: handle,
         since: since,
         isOperator: isOperator,
         waitingSince: waitingSince,
         words: words,
         suspended: suspended,
       );

  /// Returns a shallow copy of this [AccountOverview]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AccountOverview copyWith({
    _isc.UuidValue? account,
    Object? handle = _Undefined,
    DateTime? since,
    bool? isOperator,
    DateTime? waitingSince = const _isc.$UndefinedDateTime(),
    List<String>? words = const _isc.$UndefinedList<String>(),
    bool? suspended,
  }) {
    return AccountOverview(
      account: account ?? this.account,
      handle: handle is String? ? handle : this.handle,
      since: since ?? this.since,
      isOperator: isOperator ?? this.isOperator,
      waitingSince: waitingSince is _isc.UndefinedSentinel
          ? this.waitingSince
          : waitingSince,
      words: words is _isc.UndefinedSentinel
          ? this.words?.map((e0) => e0).toList()
          : words,
      suspended: suspended ?? this.suspended,
    );
  }
}
