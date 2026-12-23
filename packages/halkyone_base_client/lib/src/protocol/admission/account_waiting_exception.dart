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

/// The account signed in to waits for an operator (Halkyon's ADR
/// 0021, D23 and D31): a new one not approved yet, or one an operator
/// suspended. It gets no session; its device keeps [pass] for the wait
/// screen's calls (`waiting`), and shows [words].
abstract class AccountWaitingException
    implements
        _isc.SerializableException,
        _isc.SerializableModel,
        _isc.ProtocolSerialization {
  AccountWaitingException._({
    required this.pass,
    required this.words,
    this.handle,
    required this.suspended,
  });

  factory AccountWaitingException({
    required String pass,
    required List<String> words,
    String? handle,
    required bool suspended,
  }) = _AccountWaitingExceptionImpl;

  factory AccountWaitingException.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return AccountWaitingException(
      pass: jsonSerialization['pass'] as String,
      words: _ic344pde.Protocol().deserialize<List<String>>(
        jsonSerialization['words'],
      ),
      handle: jsonSerialization['handle'] as String?,
      suspended: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['suspended'],
      ),
    );
  }

  /// The waiting pass: a random secret the instance keeps only the hash
  /// of, for this device alone.
  String pass;

  /// The matching code, four words of BIP-39's English list (D33), which
  /// the operator sees beside the handle and reads out.
  List<String> words;

  /// The account's handle; null for an account without one.
  String? handle;

  /// Whether an operator suspended the account (D22), which was approved
  /// before; otherwise it is new.
  bool suspended;

  /// Returns a shallow copy of this [AccountWaitingException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AccountWaitingException copyWith({
    String? pass,
    List<String>? words,
    String? handle,
    bool? suspended,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.AccountWaitingException',
      'pass': pass,
      'words': words.toJson(),
      if (handle != null) 'handle': handle,
      'suspended': suspended,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.AccountWaitingException',
      'pass': pass,
      'words': words.toJson(),
      if (handle != null) 'handle': handle,
      'suspended': suspended,
    };
  }

  @override
  String toString() {
    return 'AccountWaitingException(pass: $pass, words: $words, handle: $handle, suspended: $suspended)';
  }
}

class _Undefined {}

class _AccountWaitingExceptionImpl extends AccountWaitingException {
  _AccountWaitingExceptionImpl({
    required String pass,
    required List<String> words,
    String? handle,
    required bool suspended,
  }) : super._(
         pass: pass,
         words: words,
         handle: handle,
         suspended: suspended,
       );

  /// Returns a shallow copy of this [AccountWaitingException]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AccountWaitingException copyWith({
    String? pass,
    List<String>? words,
    Object? handle = _Undefined,
    bool? suspended,
  }) {
    return AccountWaitingException(
      pass: pass ?? this.pass,
      words: words ?? this.words.map((e0) => e0).toList(),
      handle: handle is String? ? handle : this.handle,
      suspended: suspended ?? this.suspended,
    );
  }
}
