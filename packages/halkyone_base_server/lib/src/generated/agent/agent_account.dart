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

/// An agent (Halkyon's ADR 0044, D6, D45): an account of the register that
/// its owner made from their Profile, signing in with a token alone
/// (`agent_token`), never a password. Its public keys are its own, set by
/// the agent once where it runs; it has no others.
abstract class AgentAccount
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  AgentAccount._({
    this.id,
    required this.agentId,
    required this.ownerId,
    required this.name,
    required this.createdAt,
    this.encryptionPublicKey,
    this.signingPublicKey,
  });

  factory AgentAccount({
    int? id,
    required _is.UuidValue agentId,
    required _is.UuidValue ownerId,
    required String name,
    required DateTime createdAt,
    _idt.ByteData? encryptionPublicKey,
    _idt.ByteData? signingPublicKey,
  }) = _AgentAccountImpl;

  factory AgentAccount.fromJson(Map<String, dynamic> jsonSerialization) {
    return AgentAccount(
      id: jsonSerialization['id'] as int?,
      agentId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['agentId'],
      ),
      ownerId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['ownerId'],
      ),
      name: jsonSerialization['name'] as String,
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      encryptionPublicKey: jsonSerialization['encryptionPublicKey'] == null
          ? null
          : _is.ByteDataJsonExtension.fromJson(
              jsonSerialization['encryptionPublicKey'],
            ),
      signingPublicKey: jsonSerialization['signingPublicKey'] == null
          ? null
          : _is.ByteDataJsonExtension.fromJson(
              jsonSerialization['signingPublicKey'],
            ),
    );
  }

  static final t = AgentAccountTable();

  static const db = AgentAccountRepository._();

  @override
  int? id;

  /// The agent's account: its AuthUser's id.
  _is.UuidValue agentId;

  /// The person who made it, and whose it is.
  _is.UuidValue ownerId;

  /// What its owner called it.
  String name;

  DateTime createdAt;

  /// X25519's public key, which shared keys are sealed to; null until the
  /// agent set its keys.
  _idt.ByteData? encryptionPublicKey;

  /// Ed25519's public key, which its signatures check against.
  _idt.ByteData? signingPublicKey;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [AgentAccount]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  AgentAccount copyWith({
    int? id,
    _is.UuidValue? agentId,
    _is.UuidValue? ownerId,
    String? name,
    DateTime? createdAt,
    _idt.ByteData? encryptionPublicKey,
    _idt.ByteData? signingPublicKey,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.AgentAccount',
      if (id != null) 'id': id,
      'agentId': agentId.toJson(),
      'ownerId': ownerId.toJson(),
      'name': name,
      'createdAt': createdAt.toJson(),
      if (encryptionPublicKey != null)
        'encryptionPublicKey': encryptionPublicKey?.toJson(),
      if (signingPublicKey != null)
        'signingPublicKey': signingPublicKey?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static AgentAccountInclude include() {
    return AgentAccountInclude._();
  }

  static AgentAccountIncludeList includeList({
    _is.WhereExpressionBuilder<AgentAccountTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AgentAccountTable>? orderBy,
    _is.OrderByListBuilder<AgentAccountTable>? orderByList,
    AgentAccountInclude? include,
  }) {
    return AgentAccountIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(AgentAccount.t),
      orderByList: orderByList?.call(AgentAccount.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AgentAccountImpl extends AgentAccount {
  _AgentAccountImpl({
    int? id,
    required _is.UuidValue agentId,
    required _is.UuidValue ownerId,
    required String name,
    required DateTime createdAt,
    _idt.ByteData? encryptionPublicKey,
    _idt.ByteData? signingPublicKey,
  }) : super._(
         id: id,
         agentId: agentId,
         ownerId: ownerId,
         name: name,
         createdAt: createdAt,
         encryptionPublicKey: encryptionPublicKey,
         signingPublicKey: signingPublicKey,
       );

  /// Returns a shallow copy of this [AgentAccount]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  AgentAccount copyWith({
    Object? id = _Undefined,
    _is.UuidValue? agentId,
    _is.UuidValue? ownerId,
    String? name,
    DateTime? createdAt,
    Object? encryptionPublicKey = _Undefined,
    Object? signingPublicKey = _Undefined,
  }) {
    return AgentAccount(
      id: id is int? ? id : this.id,
      agentId: agentId ?? this.agentId,
      ownerId: ownerId ?? this.ownerId,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
      encryptionPublicKey: encryptionPublicKey is _idt.ByteData?
          ? encryptionPublicKey
          : this.encryptionPublicKey?.clone(),
      signingPublicKey: signingPublicKey is _idt.ByteData?
          ? signingPublicKey
          : this.signingPublicKey?.clone(),
    );
  }
}

class AgentAccountUpdateTable extends _is.UpdateTable<AgentAccountTable> {
  AgentAccountUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> agentId(_is.UuidValue value) =>
      _is.ColumnValue(
        table.agentId,
        value,
      );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> ownerId(_is.UuidValue value) =>
      _is.ColumnValue(
        table.ownerId,
        value,
      );

  _is.ColumnValue<String, String> name(String value) => _is.ColumnValue(
    table.name,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );

  _is.ColumnValue<_idt.ByteData, _idt.ByteData> encryptionPublicKey(
    _idt.ByteData? value,
  ) => _is.ColumnValue(
    table.encryptionPublicKey,
    value,
  );

  _is.ColumnValue<_idt.ByteData, _idt.ByteData> signingPublicKey(
    _idt.ByteData? value,
  ) => _is.ColumnValue(
    table.signingPublicKey,
    value,
  );
}

class AgentAccountTable extends _is.Table<int?> {
  AgentAccountTable({super.tableRelation}) : super(tableName: 'agent_account') {
    updateTable = AgentAccountUpdateTable(this);
    agentId = _is.ColumnUuid(
      'agentId',
      this,
    );
    ownerId = _is.ColumnUuid(
      'ownerId',
      this,
    );
    name = _is.ColumnString(
      'name',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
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
  }

  late final AgentAccountUpdateTable updateTable;

  /// The agent's account: its AuthUser's id.
  late final _is.ColumnUuid agentId;

  /// The person who made it, and whose it is.
  late final _is.ColumnUuid ownerId;

  /// What its owner called it.
  late final _is.ColumnString name;

  late final _is.ColumnDateTime createdAt;

  /// X25519's public key, which shared keys are sealed to; null until the
  /// agent set its keys.
  late final _is.ColumnByteData encryptionPublicKey;

  /// Ed25519's public key, which its signatures check against.
  late final _is.ColumnByteData signingPublicKey;

  @override
  List<_is.Column> get columns => [
    id,
    agentId,
    ownerId,
    name,
    createdAt,
    encryptionPublicKey,
    signingPublicKey,
  ];
}

class AgentAccountInclude extends _is.IncludeObject {
  AgentAccountInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => AgentAccount.t;
}

class AgentAccountIncludeList extends _is.IncludeList {
  AgentAccountIncludeList._({
    _is.WhereExpressionBuilder<AgentAccountTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(AgentAccount.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => AgentAccount.t;
}

class AgentAccountRepository {
  const AgentAccountRepository._();

  /// Returns a list of [AgentAccount]s matching the given query parameters.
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
  Future<List<AgentAccount>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AgentAccountTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AgentAccountTable>? orderBy,
    _is.OrderByListBuilder<AgentAccountTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<AgentAccount>(
      where: where?.call(AgentAccount.t),
      orderBy: orderBy?.call(AgentAccount.t),
      orderByList: orderByList?.call(AgentAccount.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [AgentAccount]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `AgentAccount.t`.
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
  _ida.Stream<List<AgentAccount>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AgentAccountTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AgentAccountTable>? orderBy,
    _is.OrderByListBuilder<AgentAccountTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<AgentAccount>(
      where: where?.call(AgentAccount.t),
      orderBy: orderBy?.call(AgentAccount.t),
      orderByList: orderByList?.call(AgentAccount.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [AgentAccount] matching the given query parameters.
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
  Future<AgentAccount?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AgentAccountTable>? where,
    int? offset,
    _is.OrderByBuilder<AgentAccountTable>? orderBy,
    _is.OrderByListBuilder<AgentAccountTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<AgentAccount>(
      where: where?.call(AgentAccount.t),
      orderBy: orderBy?.call(AgentAccount.t),
      orderByList: orderByList?.call(AgentAccount.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [AgentAccount] by its [id] or null if no such row exists.
  Future<AgentAccount?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<AgentAccount>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [AgentAccount]s in the list and returns the inserted rows.
  ///
  /// The returned [AgentAccount]s will have their `id` fields set.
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
  Future<List<AgentAccount>> insert(
    _is.DatabaseSession session,
    List<AgentAccount> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<AgentAccount>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [AgentAccount] and returns the inserted row.
  ///
  /// The returned [AgentAccount] will have its `id` field set.
  Future<AgentAccount> insertRow(
    _is.DatabaseSession session,
    AgentAccount row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<AgentAccount>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [AgentAccount]s in the list and returns the resulting rows.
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
  /// The returned [AgentAccount]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AgentAccount>> upsert(
    _is.DatabaseSession session,
    List<AgentAccount> rows, {
    required _is.ColumnSelections<AgentAccountTable> conflictColumns,
    _is.ColumnSelections<AgentAccountTable>? updateColumns,
    _is.WhereExpressionBuilder<AgentAccountTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<AgentAccount>(
      rows,
      conflictColumns: conflictColumns(AgentAccount.t),
      updateColumns: updateColumns?.call(AgentAccount.t),
      updateWhere: updateWhere?.call(AgentAccount.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [AgentAccount] and returns the resulting row.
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
  /// The returned [AgentAccount] will have its `id` field set.
  Future<AgentAccount?> upsertRow(
    _is.DatabaseSession session,
    AgentAccount row, {
    required _is.ColumnSelections<AgentAccountTable> conflictColumns,
    _is.ColumnSelections<AgentAccountTable>? updateColumns,
    _is.WhereExpressionBuilder<AgentAccountTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<AgentAccount>(
      row,
      conflictColumns: conflictColumns(AgentAccount.t),
      updateColumns: updateColumns?.call(AgentAccount.t),
      updateWhere: updateWhere?.call(AgentAccount.t),
      transaction: transaction,
    );
  }

  /// Updates all [AgentAccount]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AgentAccount>> update(
    _is.DatabaseSession session,
    List<AgentAccount> rows, {
    _is.ColumnSelections<AgentAccountTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<AgentAccount>(
      rows,
      columns: columns?.call(AgentAccount.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [AgentAccount]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<AgentAccount> updateRow(
    _is.DatabaseSession session,
    AgentAccount row, {
    _is.ColumnSelections<AgentAccountTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<AgentAccount>(
      row,
      columns: columns?.call(AgentAccount.t),
      transaction: transaction,
    );
  }

  /// Updates a single [AgentAccount] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<AgentAccount?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<AgentAccountUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<AgentAccount>(
      id,
      columnValues: columnValues(AgentAccount.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [AgentAccount]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AgentAccount>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<AgentAccountUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<AgentAccountTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AgentAccountTable>? orderBy,
    _is.OrderByListBuilder<AgentAccountTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<AgentAccount>(
      columnValues: columnValues(AgentAccount.t.updateTable),
      where: where(AgentAccount.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(AgentAccount.t),
      orderByList: orderByList?.call(AgentAccount.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [AgentAccount]s in the list and returns the deleted rows.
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
  Future<List<AgentAccount>> delete(
    _is.DatabaseSession session,
    List<AgentAccount> rows, {
    _is.OrderByBuilder<AgentAccountTable>? orderBy,
    _is.OrderByListBuilder<AgentAccountTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<AgentAccount>(
      rows,
      orderBy: orderBy?.call(AgentAccount.t),
      orderByList: orderByList?.call(AgentAccount.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [AgentAccount].
  Future<AgentAccount> deleteRow(
    _is.DatabaseSession session,
    AgentAccount row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<AgentAccount>(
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
  Future<List<AgentAccount>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<AgentAccountTable> where,
    _is.OrderByBuilder<AgentAccountTable>? orderBy,
    _is.OrderByListBuilder<AgentAccountTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<AgentAccount>(
      where: where(AgentAccount.t),
      orderBy: orderBy?.call(AgentAccount.t),
      orderByList: orderByList?.call(AgentAccount.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AgentAccountTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<AgentAccount>(
      where: where?.call(AgentAccount.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [AgentAccount] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<AgentAccountTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<AgentAccount>(
      where: where(AgentAccount.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
