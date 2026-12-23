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
import 'dart:async' as _ida;
import 'dart:typed_data' as _idt;

import 'package:serverpod/serverpod.dart' as _is;

/// An account's password as the register keeps it (ADR 0017): nothing that
/// signs in or decrypts in the password's place. The salt and Argon2id's
/// costs the device derives the password's keys with, SRP's verifier
/// (v = g^x mod N, PAD to N's length), the account's public keys, and its private keys wrapped under the
/// password's key and again under the recovery phrase's, which only a
/// device can open.
abstract class AccountPassword
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  AccountPassword._({
    this.id,
    required this.authUserId,
    required this.salt,
    required this.kdfAlgorithm,
    required this.kdfOpsLimit,
    required this.kdfMemLimit,
    required this.verifier,
    required this.encryptionPublicKey,
    required this.signingPublicKey,
    required this.passwordKeysNonce,
    required this.passwordKeysCipherText,
    required this.recoveryKeysNonce,
    required this.recoveryKeysCipherText,
    this.recoveryProofKey,
    this.sessionEndedForProofsAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AccountPassword({
    int? id,
    required _is.UuidValue authUserId,
    required _idt.ByteData salt,
    required String kdfAlgorithm,
    required int kdfOpsLimit,
    required int kdfMemLimit,
    required _idt.ByteData verifier,
    required _idt.ByteData encryptionPublicKey,
    required _idt.ByteData signingPublicKey,
    required _idt.ByteData passwordKeysNonce,
    required _idt.ByteData passwordKeysCipherText,
    required _idt.ByteData recoveryKeysNonce,
    required _idt.ByteData recoveryKeysCipherText,
    _idt.ByteData? recoveryProofKey,
    DateTime? sessionEndedForProofsAt,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _AccountPasswordImpl;

  factory AccountPassword.fromJson(Map<String, dynamic> jsonSerialization) {
    return AccountPassword(
      id: jsonSerialization['id'] as int?,
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      salt: _is.ByteDataJsonExtension.fromJson(jsonSerialization['salt']),
      kdfAlgorithm: jsonSerialization['kdfAlgorithm'] as String,
      kdfOpsLimit: jsonSerialization['kdfOpsLimit'] as int,
      kdfMemLimit: jsonSerialization['kdfMemLimit'] as int,
      verifier: _is.ByteDataJsonExtension.fromJson(
        jsonSerialization['verifier'],
      ),
      encryptionPublicKey: _is.ByteDataJsonExtension.fromJson(
        jsonSerialization['encryptionPublicKey'],
      ),
      signingPublicKey: _is.ByteDataJsonExtension.fromJson(
        jsonSerialization['signingPublicKey'],
      ),
      passwordKeysNonce: _is.ByteDataJsonExtension.fromJson(
        jsonSerialization['passwordKeysNonce'],
      ),
      passwordKeysCipherText: _is.ByteDataJsonExtension.fromJson(
        jsonSerialization['passwordKeysCipherText'],
      ),
      recoveryKeysNonce: _is.ByteDataJsonExtension.fromJson(
        jsonSerialization['recoveryKeysNonce'],
      ),
      recoveryKeysCipherText: _is.ByteDataJsonExtension.fromJson(
        jsonSerialization['recoveryKeysCipherText'],
      ),
      recoveryProofKey: jsonSerialization['recoveryProofKey'] == null
          ? null
          : _is.ByteDataJsonExtension.fromJson(
              jsonSerialization['recoveryProofKey'],
            ),
      sessionEndedForProofsAt:
          jsonSerialization['sessionEndedForProofsAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(
              jsonSerialization['sessionEndedForProofsAt'],
            ),
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      updatedAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['updatedAt'],
      ),
    );
  }

  static final t = AccountPasswordTable();

  static const db = AccountPasswordRepository._();

  @override
  int? id;

  /// The account: its person's ID (deleted with them, `deletePerson`).
  _is.UuidValue authUserId;

  /// Argon2id's salt (16 bytes).
  _idt.ByteData salt;

  /// Argon2id's version as libsodium names it (`argon2id13`).
  String kdfAlgorithm;

  /// Argon2id's passes.
  int kdfOpsLimit;

  /// Argon2id's memory, in bytes.
  int kdfMemLimit;

  /// SRP's verifier, big-endian, as long as N: every account's, since
  /// SimpleLogin's accounts, which proved their password with a proof key
  /// of its own instead, went (ADR 0055, D7).
  _idt.ByteData verifier;

  /// The account's X25519 public key, which data keys are sealed to.
  _idt.ByteData encryptionPublicKey;

  /// The account's Ed25519 public key, which its signatures check against.
  _idt.ByteData signingPublicKey;

  /// The private keys under the password's key: XChaCha20-Poly1305's nonce.
  _idt.ByteData passwordKeysNonce;

  /// …and what it sealed.
  _idt.ByteData passwordKeysCipherText;

  /// The private keys under the recovery phrase's key: the nonce.
  _idt.ByteData recoveryKeysNonce;

  /// …and what it sealed.
  _idt.ByteData recoveryKeysCipherText;

  /// The public half of the recovery phrase's own Ed25519 key, derived
  /// from the phrase alone (never the account's signing key, which every
  /// signed-in device keeps): what proves the phrase. Null for a password
  /// set up before it was kept: such an account proves no phrase until it
  /// sets a new one.
  _idt.ByteData? recoveryProofKey;

  /// When ten wrong proofs in a row from a signed-in session of the
  /// account last ended that session (`asOwnerProofTry`): someone with a
  /// session tried the password or its codes. The owner's warning, which
  /// their sign-in ways and their next sign-in carry, until they dismiss it
  /// or set a new password; null for none.
  DateTime? sessionEndedForProofsAt;

  DateTime createdAt;

  DateTime updatedAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [AccountPassword]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  AccountPassword copyWith({
    int? id,
    _is.UuidValue? authUserId,
    _idt.ByteData? salt,
    String? kdfAlgorithm,
    int? kdfOpsLimit,
    int? kdfMemLimit,
    _idt.ByteData? verifier,
    _idt.ByteData? encryptionPublicKey,
    _idt.ByteData? signingPublicKey,
    _idt.ByteData? passwordKeysNonce,
    _idt.ByteData? passwordKeysCipherText,
    _idt.ByteData? recoveryKeysNonce,
    _idt.ByteData? recoveryKeysCipherText,
    _idt.ByteData? recoveryProofKey,
    DateTime? sessionEndedForProofsAt = const _is.$UndefinedDateTime(),
    DateTime? createdAt,
    DateTime? updatedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.AccountPassword',
      if (id != null) 'id': id,
      'authUserId': authUserId.toJson(),
      'salt': salt.toJson(),
      'kdfAlgorithm': kdfAlgorithm,
      'kdfOpsLimit': kdfOpsLimit,
      'kdfMemLimit': kdfMemLimit,
      'verifier': verifier.toJson(),
      'encryptionPublicKey': encryptionPublicKey.toJson(),
      'signingPublicKey': signingPublicKey.toJson(),
      'passwordKeysNonce': passwordKeysNonce.toJson(),
      'passwordKeysCipherText': passwordKeysCipherText.toJson(),
      'recoveryKeysNonce': recoveryKeysNonce.toJson(),
      'recoveryKeysCipherText': recoveryKeysCipherText.toJson(),
      if (recoveryProofKey != null)
        'recoveryProofKey': recoveryProofKey?.toJson(),
      if (sessionEndedForProofsAt != null)
        'sessionEndedForProofsAt': sessionEndedForProofsAt?.toJson(),
      'createdAt': createdAt.toJson(),
      'updatedAt': updatedAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static AccountPasswordInclude include() {
    return AccountPasswordInclude._();
  }

  static AccountPasswordIncludeList includeList({
    _is.WhereExpressionBuilder<AccountPasswordTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AccountPasswordTable>? orderBy,
    _is.OrderByListBuilder<AccountPasswordTable>? orderByList,
    AccountPasswordInclude? include,
  }) {
    return AccountPasswordIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(AccountPassword.t),
      orderByList: orderByList?.call(AccountPassword.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AccountPasswordImpl extends AccountPassword {
  _AccountPasswordImpl({
    int? id,
    required _is.UuidValue authUserId,
    required _idt.ByteData salt,
    required String kdfAlgorithm,
    required int kdfOpsLimit,
    required int kdfMemLimit,
    required _idt.ByteData verifier,
    required _idt.ByteData encryptionPublicKey,
    required _idt.ByteData signingPublicKey,
    required _idt.ByteData passwordKeysNonce,
    required _idt.ByteData passwordKeysCipherText,
    required _idt.ByteData recoveryKeysNonce,
    required _idt.ByteData recoveryKeysCipherText,
    _idt.ByteData? recoveryProofKey,
    DateTime? sessionEndedForProofsAt,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) : super._(
         id: id,
         authUserId: authUserId,
         salt: salt,
         kdfAlgorithm: kdfAlgorithm,
         kdfOpsLimit: kdfOpsLimit,
         kdfMemLimit: kdfMemLimit,
         verifier: verifier,
         encryptionPublicKey: encryptionPublicKey,
         signingPublicKey: signingPublicKey,
         passwordKeysNonce: passwordKeysNonce,
         passwordKeysCipherText: passwordKeysCipherText,
         recoveryKeysNonce: recoveryKeysNonce,
         recoveryKeysCipherText: recoveryKeysCipherText,
         recoveryProofKey: recoveryProofKey,
         sessionEndedForProofsAt: sessionEndedForProofsAt,
         createdAt: createdAt,
         updatedAt: updatedAt,
       );

  /// Returns a shallow copy of this [AccountPassword]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  AccountPassword copyWith({
    Object? id = _Undefined,
    _is.UuidValue? authUserId,
    _idt.ByteData? salt,
    String? kdfAlgorithm,
    int? kdfOpsLimit,
    int? kdfMemLimit,
    _idt.ByteData? verifier,
    _idt.ByteData? encryptionPublicKey,
    _idt.ByteData? signingPublicKey,
    _idt.ByteData? passwordKeysNonce,
    _idt.ByteData? passwordKeysCipherText,
    _idt.ByteData? recoveryKeysNonce,
    _idt.ByteData? recoveryKeysCipherText,
    Object? recoveryProofKey = _Undefined,
    DateTime? sessionEndedForProofsAt = const _is.$UndefinedDateTime(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AccountPassword(
      id: id is int? ? id : this.id,
      authUserId: authUserId ?? this.authUserId,
      salt: salt ?? this.salt.clone(),
      kdfAlgorithm: kdfAlgorithm ?? this.kdfAlgorithm,
      kdfOpsLimit: kdfOpsLimit ?? this.kdfOpsLimit,
      kdfMemLimit: kdfMemLimit ?? this.kdfMemLimit,
      verifier: verifier ?? this.verifier.clone(),
      encryptionPublicKey:
          encryptionPublicKey ?? this.encryptionPublicKey.clone(),
      signingPublicKey: signingPublicKey ?? this.signingPublicKey.clone(),
      passwordKeysNonce: passwordKeysNonce ?? this.passwordKeysNonce.clone(),
      passwordKeysCipherText:
          passwordKeysCipherText ?? this.passwordKeysCipherText.clone(),
      recoveryKeysNonce: recoveryKeysNonce ?? this.recoveryKeysNonce.clone(),
      recoveryKeysCipherText:
          recoveryKeysCipherText ?? this.recoveryKeysCipherText.clone(),
      recoveryProofKey: recoveryProofKey is _idt.ByteData?
          ? recoveryProofKey
          : this.recoveryProofKey?.clone(),
      sessionEndedForProofsAt: sessionEndedForProofsAt is _is.UndefinedSentinel
          ? this.sessionEndedForProofsAt
          : sessionEndedForProofsAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class AccountPasswordUpdateTable extends _is.UpdateTable<AccountPasswordTable> {
  AccountPasswordUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<_idt.ByteData, _idt.ByteData> salt(_idt.ByteData value) =>
      _is.ColumnValue(
        table.salt,
        value,
      );

  _is.ColumnValue<String, String> kdfAlgorithm(String value) => _is.ColumnValue(
    table.kdfAlgorithm,
    value,
  );

  _is.ColumnValue<int, int> kdfOpsLimit(int value) => _is.ColumnValue(
    table.kdfOpsLimit,
    value,
  );

  _is.ColumnValue<int, int> kdfMemLimit(int value) => _is.ColumnValue(
    table.kdfMemLimit,
    value,
  );

  _is.ColumnValue<_idt.ByteData, _idt.ByteData> verifier(_idt.ByteData value) =>
      _is.ColumnValue(
        table.verifier,
        value,
      );

  _is.ColumnValue<_idt.ByteData, _idt.ByteData> encryptionPublicKey(
    _idt.ByteData value,
  ) => _is.ColumnValue(
    table.encryptionPublicKey,
    value,
  );

  _is.ColumnValue<_idt.ByteData, _idt.ByteData> signingPublicKey(
    _idt.ByteData value,
  ) => _is.ColumnValue(
    table.signingPublicKey,
    value,
  );

  _is.ColumnValue<_idt.ByteData, _idt.ByteData> passwordKeysNonce(
    _idt.ByteData value,
  ) => _is.ColumnValue(
    table.passwordKeysNonce,
    value,
  );

  _is.ColumnValue<_idt.ByteData, _idt.ByteData> passwordKeysCipherText(
    _idt.ByteData value,
  ) => _is.ColumnValue(
    table.passwordKeysCipherText,
    value,
  );

  _is.ColumnValue<_idt.ByteData, _idt.ByteData> recoveryKeysNonce(
    _idt.ByteData value,
  ) => _is.ColumnValue(
    table.recoveryKeysNonce,
    value,
  );

  _is.ColumnValue<_idt.ByteData, _idt.ByteData> recoveryKeysCipherText(
    _idt.ByteData value,
  ) => _is.ColumnValue(
    table.recoveryKeysCipherText,
    value,
  );

  _is.ColumnValue<_idt.ByteData, _idt.ByteData> recoveryProofKey(
    _idt.ByteData? value,
  ) => _is.ColumnValue(
    table.recoveryProofKey,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> sessionEndedForProofsAt(
    DateTime? value,
  ) => _is.ColumnValue(
    table.sessionEndedForProofsAt,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> updatedAt(DateTime value) =>
      _is.ColumnValue(
        table.updatedAt,
        value,
      );
}

class AccountPasswordTable extends _is.Table<int?> {
  AccountPasswordTable({super.tableRelation})
    : super(tableName: 'account_password') {
    updateTable = AccountPasswordUpdateTable(this);
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    salt = _is.ColumnByteData(
      'salt',
      this,
    );
    kdfAlgorithm = _is.ColumnString(
      'kdfAlgorithm',
      this,
    );
    kdfOpsLimit = _is.ColumnInt(
      'kdfOpsLimit',
      this,
    );
    kdfMemLimit = _is.ColumnInt(
      'kdfMemLimit',
      this,
    );
    verifier = _is.ColumnByteData(
      'verifier',
      this,
    );
    encryptionPublicKey = _is.ColumnByteData(
      'encryptionPublicKey',
      this,
    );
    signingPublicKey = _is.ColumnByteData(
      'signingPublicKey',
      this,
    );
    passwordKeysNonce = _is.ColumnByteData(
      'passwordKeysNonce',
      this,
    );
    passwordKeysCipherText = _is.ColumnByteData(
      'passwordKeysCipherText',
      this,
    );
    recoveryKeysNonce = _is.ColumnByteData(
      'recoveryKeysNonce',
      this,
    );
    recoveryKeysCipherText = _is.ColumnByteData(
      'recoveryKeysCipherText',
      this,
    );
    recoveryProofKey = _is.ColumnByteData(
      'recoveryProofKey',
      this,
    );
    sessionEndedForProofsAt = _is.ColumnDateTime(
      'sessionEndedForProofsAt',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
    );
    updatedAt = _is.ColumnDateTime(
      'updatedAt',
      this,
    );
  }

  late final AccountPasswordUpdateTable updateTable;

  /// The account: its person's ID (deleted with them, `deletePerson`).
  late final _is.ColumnUuid authUserId;

  /// Argon2id's salt (16 bytes).
  late final _is.ColumnByteData salt;

  /// Argon2id's version as libsodium names it (`argon2id13`).
  late final _is.ColumnString kdfAlgorithm;

  /// Argon2id's passes.
  late final _is.ColumnInt kdfOpsLimit;

  /// Argon2id's memory, in bytes.
  late final _is.ColumnInt kdfMemLimit;

  /// SRP's verifier, big-endian, as long as N: every account's, since
  /// SimpleLogin's accounts, which proved their password with a proof key
  /// of its own instead, went (ADR 0055, D7).
  late final _is.ColumnByteData verifier;

  /// The account's X25519 public key, which data keys are sealed to.
  late final _is.ColumnByteData encryptionPublicKey;

  /// The account's Ed25519 public key, which its signatures check against.
  late final _is.ColumnByteData signingPublicKey;

  /// The private keys under the password's key: XChaCha20-Poly1305's nonce.
  late final _is.ColumnByteData passwordKeysNonce;

  /// …and what it sealed.
  late final _is.ColumnByteData passwordKeysCipherText;

  /// The private keys under the recovery phrase's key: the nonce.
  late final _is.ColumnByteData recoveryKeysNonce;

  /// …and what it sealed.
  late final _is.ColumnByteData recoveryKeysCipherText;

  /// The public half of the recovery phrase's own Ed25519 key, derived
  /// from the phrase alone (never the account's signing key, which every
  /// signed-in device keeps): what proves the phrase. Null for a password
  /// set up before it was kept: such an account proves no phrase until it
  /// sets a new one.
  late final _is.ColumnByteData recoveryProofKey;

  /// When ten wrong proofs in a row from a signed-in session of the
  /// account last ended that session (`asOwnerProofTry`): someone with a
  /// session tried the password or its codes. The owner's warning, which
  /// their sign-in ways and their next sign-in carry, until they dismiss it
  /// or set a new password; null for none.
  late final _is.ColumnDateTime sessionEndedForProofsAt;

  late final _is.ColumnDateTime createdAt;

  late final _is.ColumnDateTime updatedAt;

  @override
  List<_is.Column> get columns => [
    id,
    authUserId,
    salt,
    kdfAlgorithm,
    kdfOpsLimit,
    kdfMemLimit,
    verifier,
    encryptionPublicKey,
    signingPublicKey,
    passwordKeysNonce,
    passwordKeysCipherText,
    recoveryKeysNonce,
    recoveryKeysCipherText,
    recoveryProofKey,
    sessionEndedForProofsAt,
    createdAt,
    updatedAt,
  ];
}

class AccountPasswordInclude extends _is.IncludeObject {
  AccountPasswordInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => AccountPassword.t;
}

class AccountPasswordIncludeList extends _is.IncludeList {
  AccountPasswordIncludeList._({
    _is.WhereExpressionBuilder<AccountPasswordTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(AccountPassword.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => AccountPassword.t;
}

class AccountPasswordRepository {
  const AccountPasswordRepository._();

  /// Returns a list of [AccountPassword]s matching the given query parameters.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order of the items use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// The maximum number of items can be set by [limit]. If no limit is set,
  /// all items matching the query will be returned.
  ///
  /// [offset] defines how many items to skip, after which [limit] (or all)
  /// items are read from the database.
  ///
  /// ```dart
  /// var persons = await Persons.db.find(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.firstName,
  ///   limit: 100,
  /// );
  /// ```
  Future<List<AccountPassword>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AccountPasswordTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AccountPasswordTable>? orderBy,
    _is.OrderByListBuilder<AccountPasswordTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<AccountPassword>(
      where: where?.call(AccountPassword.t),
      orderBy: orderBy?.call(AccountPassword.t),
      orderByList: orderByList?.call(AccountPassword.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [AccountPassword]s matching the given query parameters every time the
  /// source tables are modified.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order of the items use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// The maximum number of items can be set by [limit]. If no limit is set,
  /// all items matching the query will be returned.
  ///
  /// [offset] defines how many items to skip, after which [limit] (or all)
  /// items are read from the database.
  ///
  /// Use [throttle] to specify the minimum interval between queries. It can
  /// also be set to `null`, in which case the stream will only be throttled
  /// when its subscription is paused.
  ///
  /// Source tables are collected from the queried table, [where], [orderBy],
  /// [orderByList], and the [include] graph. [alsoTriggerOnTables] is added
  /// to that set. Pass [Table] instances such as `AccountPassword.t`.
  ///
  /// Raw [Expression] SQL is not inspected. Tables referenced only in raw
  /// SQL must be passed via [alsoTriggerOnTables].
  ///
  /// The stream always reads committed state and never joins an ambient
  /// [Transaction]. Emissions for a write fire after that write commits.
  ///
  /// Currently only supported on SQLite. Calling this method on PostgreSQL
  /// throws an [UnsupportedError].
  ///
  /// ```dart
  /// var subscription = Persons.db.watch(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.firstName,
  ///   limit: 100,
  /// ).listen((persons) {
  ///   // Handle the latest matching rows.
  /// });
  /// ```
  _ida.Stream<List<AccountPassword>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AccountPasswordTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AccountPasswordTable>? orderBy,
    _is.OrderByListBuilder<AccountPasswordTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<AccountPassword>(
      where: where?.call(AccountPassword.t),
      orderBy: orderBy?.call(AccountPassword.t),
      orderByList: orderByList?.call(AccountPassword.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [AccountPassword] matching the given query parameters.
  ///
  /// Use [where] to specify which items to include in the return value.
  /// If none is specified, all items will be returned.
  ///
  /// To specify the order use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// [offset] defines how many items to skip, after which the next one will be picked.
  ///
  /// ```dart
  /// var youngestPerson = await Persons.db.findFirstRow(
  ///   session,
  ///   where: (t) => t.lastName.equals('Jones'),
  ///   orderBy: (t) => t.age,
  /// );
  /// ```
  Future<AccountPassword?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AccountPasswordTable>? where,
    int? offset,
    _is.OrderByBuilder<AccountPasswordTable>? orderBy,
    _is.OrderByListBuilder<AccountPasswordTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<AccountPassword>(
      where: where?.call(AccountPassword.t),
      orderBy: orderBy?.call(AccountPassword.t),
      orderByList: orderByList?.call(AccountPassword.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [AccountPassword] by its [id] or null if no such row exists.
  Future<AccountPassword?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<AccountPassword>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [AccountPassword]s in the list and returns the inserted rows.
  ///
  /// The returned [AccountPassword]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// insert, none of the rows will be inserted.
  ///
  /// If [ignoreConflicts] is set to `true`, rows that conflict with existing
  /// rows are silently skipped, and only the successfully inserted rows are
  /// returned.
  ///
  /// If [noReturn] is set to `true`, the inserted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AccountPassword>> insert(
    _is.DatabaseSession session,
    List<AccountPassword> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<AccountPassword>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [AccountPassword] and returns the inserted row.
  ///
  /// The returned [AccountPassword] will have its `id` field set.
  Future<AccountPassword> insertRow(
    _is.DatabaseSession session,
    AccountPassword row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<AccountPassword>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [AccountPassword]s in the list and returns the resulting rows.
  ///
  /// If a row conflicts on the given [conflictColumns], the existing row is
  /// updated with the new values. Otherwise, a new row is inserted.
  ///
  /// If [updateColumns] is provided, only those columns will be updated on
  /// conflict. If null, all non-conflict, non-id columns are updated.
  ///
  /// If [updateWhere] is provided, the update only applies to rows matching the
  /// given expression. Conflicting rows that don't match are skipped and not
  /// returned, so the resulting list may be shorter than [rows].
  ///
  /// The returned [AccountPassword]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AccountPassword>> upsert(
    _is.DatabaseSession session,
    List<AccountPassword> rows, {
    required _is.ColumnSelections<AccountPasswordTable> conflictColumns,
    _is.ColumnSelections<AccountPasswordTable>? updateColumns,
    _is.WhereExpressionBuilder<AccountPasswordTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<AccountPassword>(
      rows,
      conflictColumns: conflictColumns(AccountPassword.t),
      updateColumns: updateColumns?.call(AccountPassword.t),
      updateWhere: updateWhere?.call(AccountPassword.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [AccountPassword] and returns the resulting row.
  ///
  /// If the row conflicts on the given [conflictColumns], the existing row is
  /// updated. Otherwise, a new row is inserted.
  ///
  /// If [updateColumns] is provided, only those columns will be updated on
  /// conflict. If null, all non-conflict, non-id columns are updated.
  ///
  /// If [updateWhere] is provided, the update only applies when the existing
  /// row matches the expression. Returns `null` if no row was affected — for
  /// example when [updateWhere] does not match the conflicting row.
  ///
  /// The returned [AccountPassword] will have its `id` field set.
  Future<AccountPassword?> upsertRow(
    _is.DatabaseSession session,
    AccountPassword row, {
    required _is.ColumnSelections<AccountPasswordTable> conflictColumns,
    _is.ColumnSelections<AccountPasswordTable>? updateColumns,
    _is.WhereExpressionBuilder<AccountPasswordTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<AccountPassword>(
      row,
      conflictColumns: conflictColumns(AccountPassword.t),
      updateColumns: updateColumns?.call(AccountPassword.t),
      updateWhere: updateWhere?.call(AccountPassword.t),
      transaction: transaction,
    );
  }

  /// Updates all [AccountPassword]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AccountPassword>> update(
    _is.DatabaseSession session,
    List<AccountPassword> rows, {
    _is.ColumnSelections<AccountPasswordTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<AccountPassword>(
      rows,
      columns: columns?.call(AccountPassword.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [AccountPassword]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<AccountPassword> updateRow(
    _is.DatabaseSession session,
    AccountPassword row, {
    _is.ColumnSelections<AccountPasswordTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<AccountPassword>(
      row,
      columns: columns?.call(AccountPassword.t),
      transaction: transaction,
    );
  }

  /// Updates a single [AccountPassword] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<AccountPassword?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<AccountPasswordUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<AccountPassword>(
      id,
      columnValues: columnValues(AccountPassword.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [AccountPassword]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AccountPassword>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<AccountPasswordUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<AccountPasswordTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AccountPasswordTable>? orderBy,
    _is.OrderByListBuilder<AccountPasswordTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<AccountPassword>(
      columnValues: columnValues(AccountPassword.t.updateTable),
      where: where(AccountPassword.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(AccountPassword.t),
      orderByList: orderByList?.call(AccountPassword.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [AccountPassword]s in the list and returns the deleted rows.
  ///
  /// To specify the order of the returned rows use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// This is an atomic operation, meaning that if one of the rows fail to
  /// be deleted, none of the rows will be deleted.
  ///
  /// If [noReturn] is set to `true`, the deleted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AccountPassword>> delete(
    _is.DatabaseSession session,
    List<AccountPassword> rows, {
    _is.OrderByBuilder<AccountPasswordTable>? orderBy,
    _is.OrderByListBuilder<AccountPasswordTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<AccountPassword>(
      rows,
      orderBy: orderBy?.call(AccountPassword.t),
      orderByList: orderByList?.call(AccountPassword.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [AccountPassword].
  Future<AccountPassword> deleteRow(
    _is.DatabaseSession session,
    AccountPassword row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<AccountPassword>(
      row,
      transaction: transaction,
    );
  }

  /// Deletes all rows matching the [where] expression.
  ///
  /// To specify the order of the returned rows use [orderBy] or [orderByList]
  /// when sorting by multiple columns.
  ///
  /// If [noReturn] is set to `true`, the deleted rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AccountPassword>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<AccountPasswordTable> where,
    _is.OrderByBuilder<AccountPasswordTable>? orderBy,
    _is.OrderByListBuilder<AccountPasswordTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<AccountPassword>(
      where: where(AccountPassword.t),
      orderBy: orderBy?.call(AccountPassword.t),
      orderByList: orderByList?.call(AccountPassword.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AccountPasswordTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<AccountPassword>(
      where: where?.call(AccountPassword.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [AccountPassword] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<AccountPasswordTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<AccountPassword>(
      where: where(AccountPassword.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
