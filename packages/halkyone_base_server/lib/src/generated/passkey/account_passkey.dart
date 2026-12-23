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

/// A passkey an account signs in with (ADR 0077; ADR 0084, D15), as the
/// register keeps it: its public key, which its answers check against, and
/// the account's private keys sealed by its PRF secret, which only a device
/// the passkey answers on can open.
abstract class AccountPasskey
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  AccountPasskey._({
    this.id,
    required this.authUserId,
    required this.relyingParty,
    required this.credentialId,
    required this.publicKey,
    required this.signCount,
    required this.backupEligible,
    required this.aaguid,
    required this.keysNonce,
    required this.keysCipherText,
    required this.createdAt,
    this.lastUsedAt,
  });

  factory AccountPasskey({
    _is.UuidValue? id,
    required _is.UuidValue authUserId,
    required String relyingParty,
    required String credentialId,
    required _idt.ByteData publicKey,
    required int signCount,
    required bool backupEligible,
    required _is.UuidValue aaguid,
    required _idt.ByteData keysNonce,
    required _idt.ByteData keysCipherText,
    required DateTime createdAt,
    DateTime? lastUsedAt,
  }) = _AccountPasskeyImpl;

  factory AccountPasskey.fromJson(Map<String, dynamic> jsonSerialization) {
    return AccountPasskey(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      relyingParty: jsonSerialization['relyingParty'] as String,
      credentialId: jsonSerialization['credentialId'] as String,
      publicKey: _is.ByteDataJsonExtension.fromJson(
        jsonSerialization['publicKey'],
      ),
      signCount: jsonSerialization['signCount'] as int,
      backupEligible: _is.BoolJsonExtension.fromJson(
        jsonSerialization['backupEligible'],
      ),
      aaguid: _is.UuidValueJsonExtension.fromJson(jsonSerialization['aaguid']),
      keysNonce: _is.ByteDataJsonExtension.fromJson(
        jsonSerialization['keysNonce'],
      ),
      keysCipherText: _is.ByteDataJsonExtension.fromJson(
        jsonSerialization['keysCipherText'],
      ),
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      lastUsedAt: jsonSerialization['lastUsedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['lastUsedAt']),
    );
  }

  static final t = AccountPasskeyTable();

  static const db = AccountPasskeyRepository._();

  @override
  _is.UuidValue? id;

  /// The account: its person's ID (deleted with them, `deletePerson`).
  _is.UuidValue authUserId;

  /// The host it was made for (WebAuthn's relying party), the only one it
  /// answers.
  String relyingParty;

  /// The credential's ID, in base64url.
  String credentialId;

  /// Its public key, as the COSE key it came as.
  _idt.ByteData publicKey;

  /// Its signature counter, which must go on; zero where it keeps none.
  int signCount;

  /// Whether it may be backed up (synced), which never changes.
  bool backupEligible;

  /// Which password manager made it, where it says so.
  _is.UuidValue aaguid;

  /// The account's private keys under the passkey's key:
  /// XChaCha20-Poly1305's nonce.
  _idt.ByteData keysNonce;

  /// …and what it sealed.
  _idt.ByteData keysCipherText;

  DateTime createdAt;

  /// When it last signed in; null until then.
  DateTime? lastUsedAt;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [AccountPasskey]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  AccountPasskey copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    _is.UuidValue? authUserId,
    String? relyingParty,
    String? credentialId,
    _idt.ByteData? publicKey,
    int? signCount,
    bool? backupEligible,
    _is.UuidValue? aaguid,
    _idt.ByteData? keysNonce,
    _idt.ByteData? keysCipherText,
    DateTime? createdAt,
    DateTime? lastUsedAt = const _is.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.AccountPasskey',
      if (id != null) 'id': id?.toJson(),
      'authUserId': authUserId.toJson(),
      'relyingParty': relyingParty,
      'credentialId': credentialId,
      'publicKey': publicKey.toJson(),
      'signCount': signCount,
      'backupEligible': backupEligible,
      'aaguid': aaguid.toJson(),
      'keysNonce': keysNonce.toJson(),
      'keysCipherText': keysCipherText.toJson(),
      'createdAt': createdAt.toJson(),
      if (lastUsedAt != null) 'lastUsedAt': lastUsedAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static AccountPasskeyInclude include() {
    return AccountPasskeyInclude._();
  }

  static AccountPasskeyIncludeList includeList({
    _is.WhereExpressionBuilder<AccountPasskeyTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AccountPasskeyTable>? orderBy,
    _is.OrderByListBuilder<AccountPasskeyTable>? orderByList,
    AccountPasskeyInclude? include,
  }) {
    return AccountPasskeyIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(AccountPasskey.t),
      orderByList: orderByList?.call(AccountPasskey.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _AccountPasskeyImpl extends AccountPasskey {
  _AccountPasskeyImpl({
    _is.UuidValue? id,
    required _is.UuidValue authUserId,
    required String relyingParty,
    required String credentialId,
    required _idt.ByteData publicKey,
    required int signCount,
    required bool backupEligible,
    required _is.UuidValue aaguid,
    required _idt.ByteData keysNonce,
    required _idt.ByteData keysCipherText,
    required DateTime createdAt,
    DateTime? lastUsedAt,
  }) : super._(
         id: id,
         authUserId: authUserId,
         relyingParty: relyingParty,
         credentialId: credentialId,
         publicKey: publicKey,
         signCount: signCount,
         backupEligible: backupEligible,
         aaguid: aaguid,
         keysNonce: keysNonce,
         keysCipherText: keysCipherText,
         createdAt: createdAt,
         lastUsedAt: lastUsedAt,
       );

  /// Returns a shallow copy of this [AccountPasskey]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  AccountPasskey copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    _is.UuidValue? authUserId,
    String? relyingParty,
    String? credentialId,
    _idt.ByteData? publicKey,
    int? signCount,
    bool? backupEligible,
    _is.UuidValue? aaguid,
    _idt.ByteData? keysNonce,
    _idt.ByteData? keysCipherText,
    DateTime? createdAt,
    DateTime? lastUsedAt = const _is.$UndefinedDateTime(),
  }) {
    return AccountPasskey(
      id: id is _is.UndefinedSentinel ? this.id : id,
      authUserId: authUserId ?? this.authUserId,
      relyingParty: relyingParty ?? this.relyingParty,
      credentialId: credentialId ?? this.credentialId,
      publicKey: publicKey ?? this.publicKey.clone(),
      signCount: signCount ?? this.signCount,
      backupEligible: backupEligible ?? this.backupEligible,
      aaguid: aaguid ?? this.aaguid,
      keysNonce: keysNonce ?? this.keysNonce.clone(),
      keysCipherText: keysCipherText ?? this.keysCipherText.clone(),
      createdAt: createdAt ?? this.createdAt,
      lastUsedAt: lastUsedAt is _is.UndefinedSentinel
          ? this.lastUsedAt
          : lastUsedAt,
    );
  }
}

class AccountPasskeyUpdateTable extends _is.UpdateTable<AccountPasskeyTable> {
  AccountPasskeyUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<String, String> relyingParty(String value) => _is.ColumnValue(
    table.relyingParty,
    value,
  );

  _is.ColumnValue<String, String> credentialId(String value) => _is.ColumnValue(
    table.credentialId,
    value,
  );

  _is.ColumnValue<_idt.ByteData, _idt.ByteData> publicKey(
    _idt.ByteData value,
  ) => _is.ColumnValue(
    table.publicKey,
    value,
  );

  _is.ColumnValue<int, int> signCount(int value) => _is.ColumnValue(
    table.signCount,
    value,
  );

  _is.ColumnValue<bool, bool> backupEligible(bool value) => _is.ColumnValue(
    table.backupEligible,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> aaguid(_is.UuidValue value) =>
      _is.ColumnValue(
        table.aaguid,
        value,
      );

  _is.ColumnValue<_idt.ByteData, _idt.ByteData> keysNonce(
    _idt.ByteData value,
  ) => _is.ColumnValue(
    table.keysNonce,
    value,
  );

  _is.ColumnValue<_idt.ByteData, _idt.ByteData> keysCipherText(
    _idt.ByteData value,
  ) => _is.ColumnValue(
    table.keysCipherText,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> lastUsedAt(DateTime? value) =>
      _is.ColumnValue(
        table.lastUsedAt,
        value,
      );
}

class AccountPasskeyTable extends _is.Table<_is.UuidValue?> {
  AccountPasskeyTable({super.tableRelation})
    : super(tableName: 'account_passkey') {
    updateTable = AccountPasskeyUpdateTable(this);
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    relyingParty = _is.ColumnString(
      'relyingParty',
      this,
    );
    credentialId = _is.ColumnString(
      'credentialId',
      this,
    );
    publicKey = _is.ColumnByteData(
      'publicKey',
      this,
    );
    signCount = _is.ColumnInt(
      'signCount',
      this,
    );
    backupEligible = _is.ColumnBool(
      'backupEligible',
      this,
    );
    aaguid = _is.ColumnUuid(
      'aaguid',
      this,
    );
    keysNonce = _is.ColumnByteData(
      'keysNonce',
      this,
    );
    keysCipherText = _is.ColumnByteData(
      'keysCipherText',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
    );
    lastUsedAt = _is.ColumnDateTime(
      'lastUsedAt',
      this,
    );
  }

  late final AccountPasskeyUpdateTable updateTable;

  /// The account: its person's ID (deleted with them, `deletePerson`).
  late final _is.ColumnUuid authUserId;

  /// The host it was made for (WebAuthn's relying party), the only one it
  /// answers.
  late final _is.ColumnString relyingParty;

  /// The credential's ID, in base64url.
  late final _is.ColumnString credentialId;

  /// Its public key, as the COSE key it came as.
  late final _is.ColumnByteData publicKey;

  /// Its signature counter, which must go on; zero where it keeps none.
  late final _is.ColumnInt signCount;

  /// Whether it may be backed up (synced), which never changes.
  late final _is.ColumnBool backupEligible;

  /// Which password manager made it, where it says so.
  late final _is.ColumnUuid aaguid;

  /// The account's private keys under the passkey's key:
  /// XChaCha20-Poly1305's nonce.
  late final _is.ColumnByteData keysNonce;

  /// …and what it sealed.
  late final _is.ColumnByteData keysCipherText;

  late final _is.ColumnDateTime createdAt;

  /// When it last signed in; null until then.
  late final _is.ColumnDateTime lastUsedAt;

  @override
  List<_is.Column> get columns => [
    id,
    authUserId,
    relyingParty,
    credentialId,
    publicKey,
    signCount,
    backupEligible,
    aaguid,
    keysNonce,
    keysCipherText,
    createdAt,
    lastUsedAt,
  ];
}

class AccountPasskeyInclude extends _is.IncludeObject {
  AccountPasskeyInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<_is.UuidValue?> get table => AccountPasskey.t;
}

class AccountPasskeyIncludeList extends _is.IncludeList {
  AccountPasskeyIncludeList._({
    _is.WhereExpressionBuilder<AccountPasskeyTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(AccountPasskey.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => AccountPasskey.t;
}

class AccountPasskeyRepository {
  const AccountPasskeyRepository._();

  /// Returns a list of [AccountPasskey]s matching the given query parameters.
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
  Future<List<AccountPasskey>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AccountPasskeyTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AccountPasskeyTable>? orderBy,
    _is.OrderByListBuilder<AccountPasskeyTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<AccountPasskey>(
      where: where?.call(AccountPasskey.t),
      orderBy: orderBy?.call(AccountPasskey.t),
      orderByList: orderByList?.call(AccountPasskey.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [AccountPasskey]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `AccountPasskey.t`.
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
  _ida.Stream<List<AccountPasskey>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AccountPasskeyTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AccountPasskeyTable>? orderBy,
    _is.OrderByListBuilder<AccountPasskeyTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<AccountPasskey>(
      where: where?.call(AccountPasskey.t),
      orderBy: orderBy?.call(AccountPasskey.t),
      orderByList: orderByList?.call(AccountPasskey.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [AccountPasskey] matching the given query parameters.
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
  Future<AccountPasskey?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AccountPasskeyTable>? where,
    int? offset,
    _is.OrderByBuilder<AccountPasskeyTable>? orderBy,
    _is.OrderByListBuilder<AccountPasskeyTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<AccountPasskey>(
      where: where?.call(AccountPasskey.t),
      orderBy: orderBy?.call(AccountPasskey.t),
      orderByList: orderByList?.call(AccountPasskey.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [AccountPasskey] by its [id] or null if no such row exists.
  Future<AccountPasskey?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<AccountPasskey>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [AccountPasskey]s in the list and returns the inserted rows.
  ///
  /// The returned [AccountPasskey]s will have their `id` fields set.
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
  Future<List<AccountPasskey>> insert(
    _is.DatabaseSession session,
    List<AccountPasskey> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<AccountPasskey>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [AccountPasskey] and returns the inserted row.
  ///
  /// The returned [AccountPasskey] will have its `id` field set.
  Future<AccountPasskey> insertRow(
    _is.DatabaseSession session,
    AccountPasskey row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<AccountPasskey>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [AccountPasskey]s in the list and returns the resulting rows.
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
  /// The returned [AccountPasskey]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AccountPasskey>> upsert(
    _is.DatabaseSession session,
    List<AccountPasskey> rows, {
    required _is.ColumnSelections<AccountPasskeyTable> conflictColumns,
    _is.ColumnSelections<AccountPasskeyTable>? updateColumns,
    _is.WhereExpressionBuilder<AccountPasskeyTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<AccountPasskey>(
      rows,
      conflictColumns: conflictColumns(AccountPasskey.t),
      updateColumns: updateColumns?.call(AccountPasskey.t),
      updateWhere: updateWhere?.call(AccountPasskey.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [AccountPasskey] and returns the resulting row.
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
  /// The returned [AccountPasskey] will have its `id` field set.
  Future<AccountPasskey?> upsertRow(
    _is.DatabaseSession session,
    AccountPasskey row, {
    required _is.ColumnSelections<AccountPasskeyTable> conflictColumns,
    _is.ColumnSelections<AccountPasskeyTable>? updateColumns,
    _is.WhereExpressionBuilder<AccountPasskeyTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<AccountPasskey>(
      row,
      conflictColumns: conflictColumns(AccountPasskey.t),
      updateColumns: updateColumns?.call(AccountPasskey.t),
      updateWhere: updateWhere?.call(AccountPasskey.t),
      transaction: transaction,
    );
  }

  /// Updates all [AccountPasskey]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AccountPasskey>> update(
    _is.DatabaseSession session,
    List<AccountPasskey> rows, {
    _is.ColumnSelections<AccountPasskeyTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<AccountPasskey>(
      rows,
      columns: columns?.call(AccountPasskey.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [AccountPasskey]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<AccountPasskey> updateRow(
    _is.DatabaseSession session,
    AccountPasskey row, {
    _is.ColumnSelections<AccountPasskeyTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<AccountPasskey>(
      row,
      columns: columns?.call(AccountPasskey.t),
      transaction: transaction,
    );
  }

  /// Updates a single [AccountPasskey] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<AccountPasskey?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<AccountPasskeyUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<AccountPasskey>(
      id,
      columnValues: columnValues(AccountPasskey.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [AccountPasskey]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AccountPasskey>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<AccountPasskeyUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<AccountPasskeyTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AccountPasskeyTable>? orderBy,
    _is.OrderByListBuilder<AccountPasskeyTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<AccountPasskey>(
      columnValues: columnValues(AccountPasskey.t.updateTable),
      where: where(AccountPasskey.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(AccountPasskey.t),
      orderByList: orderByList?.call(AccountPasskey.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [AccountPasskey]s in the list and returns the deleted rows.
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
  Future<List<AccountPasskey>> delete(
    _is.DatabaseSession session,
    List<AccountPasskey> rows, {
    _is.OrderByBuilder<AccountPasskeyTable>? orderBy,
    _is.OrderByListBuilder<AccountPasskeyTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<AccountPasskey>(
      rows,
      orderBy: orderBy?.call(AccountPasskey.t),
      orderByList: orderByList?.call(AccountPasskey.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [AccountPasskey].
  Future<AccountPasskey> deleteRow(
    _is.DatabaseSession session,
    AccountPasskey row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<AccountPasskey>(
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
  Future<List<AccountPasskey>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<AccountPasskeyTable> where,
    _is.OrderByBuilder<AccountPasskeyTable>? orderBy,
    _is.OrderByListBuilder<AccountPasskeyTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<AccountPasskey>(
      where: where(AccountPasskey.t),
      orderBy: orderBy?.call(AccountPasskey.t),
      orderByList: orderByList?.call(AccountPasskey.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AccountPasskeyTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<AccountPasskey>(
      where: where?.call(AccountPasskey.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [AccountPasskey] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<AccountPasskeyTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<AccountPasskey>(
      where: where(AccountPasskey.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
