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

import 'package:serverpod/serverpod.dart' as _is;

/// An account that gets no session until an operator approves it (Halkyon
/// Halkyon's ADR 0021, D22 to D25, D31): new where the instance's sign-ups
/// wait for approval, or suspended. Kept by the register alone.
abstract class WaitingAccount
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  WaitingAccount._({
    this.id,
    required this.authUserId,
    required this.since,
    required this.words,
    this.suspendedAt,
  });

  factory WaitingAccount({
    int? id,
    required _is.UuidValue authUserId,
    required DateTime since,
    required String words,
    DateTime? suspendedAt,
  }) = _WaitingAccountImpl;

  factory WaitingAccount.fromJson(Map<String, dynamic> jsonSerialization) {
    return WaitingAccount(
      id: jsonSerialization['id'] as int?,
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      since: _is.DateTimeJsonExtension.fromJson(jsonSerialization['since']),
      words: jsonSerialization['words'] as String,
      suspendedAt: jsonSerialization['suspendedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(
              jsonSerialization['suspendedAt'],
            ),
    );
  }

  static final t = WaitingAccountTable();

  static const db = WaitingAccountRepository._();

  @override
  int? id;

  /// The account: its person's ID (deleted with them, `deletePerson`).
  _is.UuidValue authUserId;

  /// When it signed up, or was suspended.
  DateTime since;

  /// The matching code (D33): four words of BIP-39's English list, by
  /// spaces.
  String words;

  /// When an operator suspended it, approved before (D22); null for an
  /// account new here, which is deleted unapproved after 14 days (D25) and
  /// which an operator may refuse.
  DateTime? suspendedAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [WaitingAccount]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  WaitingAccount copyWith({
    int? id,
    _is.UuidValue? authUserId,
    DateTime? since,
    String? words,
    DateTime? suspendedAt = const _is.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.WaitingAccount',
      if (id != null) 'id': id,
      'authUserId': authUserId.toJson(),
      'since': since.toJson(),
      'words': words,
      if (suspendedAt != null) 'suspendedAt': suspendedAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static WaitingAccountInclude include() {
    return WaitingAccountInclude._();
  }

  static WaitingAccountIncludeList includeList({
    _is.WhereExpressionBuilder<WaitingAccountTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<WaitingAccountTable>? orderBy,
    _is.OrderByListBuilder<WaitingAccountTable>? orderByList,
    WaitingAccountInclude? include,
  }) {
    return WaitingAccountIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(WaitingAccount.t),
      orderByList: orderByList?.call(WaitingAccount.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _WaitingAccountImpl extends WaitingAccount {
  _WaitingAccountImpl({
    int? id,
    required _is.UuidValue authUserId,
    required DateTime since,
    required String words,
    DateTime? suspendedAt,
  }) : super._(
         id: id,
         authUserId: authUserId,
         since: since,
         words: words,
         suspendedAt: suspendedAt,
       );

  /// Returns a shallow copy of this [WaitingAccount]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  WaitingAccount copyWith({
    Object? id = _Undefined,
    _is.UuidValue? authUserId,
    DateTime? since,
    String? words,
    DateTime? suspendedAt = const _is.$UndefinedDateTime(),
  }) {
    return WaitingAccount(
      id: id is int? ? id : this.id,
      authUserId: authUserId ?? this.authUserId,
      since: since ?? this.since,
      words: words ?? this.words,
      suspendedAt: suspendedAt is _is.UndefinedSentinel
          ? this.suspendedAt
          : suspendedAt,
    );
  }
}

class WaitingAccountUpdateTable extends _is.UpdateTable<WaitingAccountTable> {
  WaitingAccountUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> since(DateTime value) => _is.ColumnValue(
    table.since,
    value,
  );

  _is.ColumnValue<String, String> words(String value) => _is.ColumnValue(
    table.words,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> suspendedAt(DateTime? value) =>
      _is.ColumnValue(
        table.suspendedAt,
        value,
      );
}

class WaitingAccountTable extends _is.Table<int?> {
  WaitingAccountTable({super.tableRelation})
    : super(tableName: 'waiting_account') {
    updateTable = WaitingAccountUpdateTable(this);
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    since = _is.ColumnDateTime(
      'since',
      this,
    );
    words = _is.ColumnString(
      'words',
      this,
    );
    suspendedAt = _is.ColumnDateTime(
      'suspendedAt',
      this,
    );
  }

  late final WaitingAccountUpdateTable updateTable;

  /// The account: its person's ID (deleted with them, `deletePerson`).
  late final _is.ColumnUuid authUserId;

  /// When it signed up, or was suspended.
  late final _is.ColumnDateTime since;

  /// The matching code (D33): four words of BIP-39's English list, by
  /// spaces.
  late final _is.ColumnString words;

  /// When an operator suspended it, approved before (D22); null for an
  /// account new here, which is deleted unapproved after 14 days (D25) and
  /// which an operator may refuse.
  late final _is.ColumnDateTime suspendedAt;

  @override
  List<_is.Column> get columns => [
    id,
    authUserId,
    since,
    words,
    suspendedAt,
  ];
}

class WaitingAccountInclude extends _is.IncludeObject {
  WaitingAccountInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => WaitingAccount.t;
}

class WaitingAccountIncludeList extends _is.IncludeList {
  WaitingAccountIncludeList._({
    _is.WhereExpressionBuilder<WaitingAccountTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(WaitingAccount.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => WaitingAccount.t;
}

class WaitingAccountRepository {
  const WaitingAccountRepository._();

  /// Returns a list of [WaitingAccount]s matching the given query parameters.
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
  Future<List<WaitingAccount>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<WaitingAccountTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<WaitingAccountTable>? orderBy,
    _is.OrderByListBuilder<WaitingAccountTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<WaitingAccount>(
      where: where?.call(WaitingAccount.t),
      orderBy: orderBy?.call(WaitingAccount.t),
      orderByList: orderByList?.call(WaitingAccount.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [WaitingAccount]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `WaitingAccount.t`.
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
  _ida.Stream<List<WaitingAccount>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<WaitingAccountTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<WaitingAccountTable>? orderBy,
    _is.OrderByListBuilder<WaitingAccountTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<WaitingAccount>(
      where: where?.call(WaitingAccount.t),
      orderBy: orderBy?.call(WaitingAccount.t),
      orderByList: orderByList?.call(WaitingAccount.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [WaitingAccount] matching the given query parameters.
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
  Future<WaitingAccount?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<WaitingAccountTable>? where,
    int? offset,
    _is.OrderByBuilder<WaitingAccountTable>? orderBy,
    _is.OrderByListBuilder<WaitingAccountTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<WaitingAccount>(
      where: where?.call(WaitingAccount.t),
      orderBy: orderBy?.call(WaitingAccount.t),
      orderByList: orderByList?.call(WaitingAccount.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [WaitingAccount] by its [id] or null if no such row exists.
  Future<WaitingAccount?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<WaitingAccount>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [WaitingAccount]s in the list and returns the inserted rows.
  ///
  /// The returned [WaitingAccount]s will have their `id` fields set.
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
  Future<List<WaitingAccount>> insert(
    _is.DatabaseSession session,
    List<WaitingAccount> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<WaitingAccount>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [WaitingAccount] and returns the inserted row.
  ///
  /// The returned [WaitingAccount] will have its `id` field set.
  Future<WaitingAccount> insertRow(
    _is.DatabaseSession session,
    WaitingAccount row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<WaitingAccount>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [WaitingAccount]s in the list and returns the resulting rows.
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
  /// The returned [WaitingAccount]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<WaitingAccount>> upsert(
    _is.DatabaseSession session,
    List<WaitingAccount> rows, {
    required _is.ColumnSelections<WaitingAccountTable> conflictColumns,
    _is.ColumnSelections<WaitingAccountTable>? updateColumns,
    _is.WhereExpressionBuilder<WaitingAccountTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<WaitingAccount>(
      rows,
      conflictColumns: conflictColumns(WaitingAccount.t),
      updateColumns: updateColumns?.call(WaitingAccount.t),
      updateWhere: updateWhere?.call(WaitingAccount.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [WaitingAccount] and returns the resulting row.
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
  /// The returned [WaitingAccount] will have its `id` field set.
  Future<WaitingAccount?> upsertRow(
    _is.DatabaseSession session,
    WaitingAccount row, {
    required _is.ColumnSelections<WaitingAccountTable> conflictColumns,
    _is.ColumnSelections<WaitingAccountTable>? updateColumns,
    _is.WhereExpressionBuilder<WaitingAccountTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<WaitingAccount>(
      row,
      conflictColumns: conflictColumns(WaitingAccount.t),
      updateColumns: updateColumns?.call(WaitingAccount.t),
      updateWhere: updateWhere?.call(WaitingAccount.t),
      transaction: transaction,
    );
  }

  /// Updates all [WaitingAccount]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<WaitingAccount>> update(
    _is.DatabaseSession session,
    List<WaitingAccount> rows, {
    _is.ColumnSelections<WaitingAccountTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<WaitingAccount>(
      rows,
      columns: columns?.call(WaitingAccount.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [WaitingAccount]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<WaitingAccount> updateRow(
    _is.DatabaseSession session,
    WaitingAccount row, {
    _is.ColumnSelections<WaitingAccountTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<WaitingAccount>(
      row,
      columns: columns?.call(WaitingAccount.t),
      transaction: transaction,
    );
  }

  /// Updates a single [WaitingAccount] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<WaitingAccount?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<WaitingAccountUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<WaitingAccount>(
      id,
      columnValues: columnValues(WaitingAccount.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [WaitingAccount]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<WaitingAccount>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<WaitingAccountUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<WaitingAccountTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<WaitingAccountTable>? orderBy,
    _is.OrderByListBuilder<WaitingAccountTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<WaitingAccount>(
      columnValues: columnValues(WaitingAccount.t.updateTable),
      where: where(WaitingAccount.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(WaitingAccount.t),
      orderByList: orderByList?.call(WaitingAccount.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [WaitingAccount]s in the list and returns the deleted rows.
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
  Future<List<WaitingAccount>> delete(
    _is.DatabaseSession session,
    List<WaitingAccount> rows, {
    _is.OrderByBuilder<WaitingAccountTable>? orderBy,
    _is.OrderByListBuilder<WaitingAccountTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<WaitingAccount>(
      rows,
      orderBy: orderBy?.call(WaitingAccount.t),
      orderByList: orderByList?.call(WaitingAccount.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [WaitingAccount].
  Future<WaitingAccount> deleteRow(
    _is.DatabaseSession session,
    WaitingAccount row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<WaitingAccount>(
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
  Future<List<WaitingAccount>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<WaitingAccountTable> where,
    _is.OrderByBuilder<WaitingAccountTable>? orderBy,
    _is.OrderByListBuilder<WaitingAccountTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<WaitingAccount>(
      where: where(WaitingAccount.t),
      orderBy: orderBy?.call(WaitingAccount.t),
      orderByList: orderByList?.call(WaitingAccount.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<WaitingAccountTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<WaitingAccount>(
      where: where?.call(WaitingAccount.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [WaitingAccount] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<WaitingAccountTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<WaitingAccount>(
      where: where(WaitingAccount.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
