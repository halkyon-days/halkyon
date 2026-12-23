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

import '../password/account_reset_kind.dart' as _itrk9fro;

/// A reset asked for that takes effect only later (ADR 0017), so the
/// account's owner, told by mail, can call it off by signing in meanwhile:
/// the second factor's, or the whole account's (new keys).
abstract class AccountReset
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  AccountReset._({
    this.id,
    required this.authUserId,
    required this.kind,
    required this.takesEffectAt,
    this.heldOutUntil,
    required this.createdAt,
  });

  factory AccountReset({
    int? id,
    required _is.UuidValue authUserId,
    required _itrk9fro.AccountResetKind kind,
    required DateTime takesEffectAt,
    DateTime? heldOutUntil,
    required DateTime createdAt,
  }) = _AccountResetImpl;

  factory AccountReset.fromJson(Map<String, dynamic> jsonSerialization) {
    return AccountReset(
      id: jsonSerialization['id'] as int?,
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      kind: _itrk9fro.AccountResetKind.fromJson(
        (jsonSerialization['kind'] as String),
      ),
      takesEffectAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['takesEffectAt'],
      ),
      heldOutUntil: jsonSerialization['heldOutUntil'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(
              jsonSerialization['heldOutUntil'],
            ),
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
    );
  }

  static final t = AccountResetTable();

  static const db = AccountResetRepository._();

  @override
  int? id;

  /// The account: its person's ID (deleted with them, `deletePerson`).
  _is.UuidValue authUserId;

  /// Which.
  _itrk9fro.AccountResetKind kind;

  /// When it may be carried out.
  DateTime takesEffectAt;

  /// Until when its owner's hold-outs were counted (`pushOutResets`), so
  /// a hold-out moves it on only by the time no earlier one covered.
  DateTime? heldOutUntil;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [AccountReset]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  AccountReset copyWith({
    int? id,
    _is.UuidValue? authUserId,
    _itrk9fro.AccountResetKind? kind,
    DateTime? takesEffectAt,
    DateTime? heldOutUntil = const _is.$UndefinedDateTime(),
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.AccountReset',
      if (id != null) 'id': id,
      'authUserId': authUserId.toJson(),
      'kind': kind.toJson(),
      'takesEffectAt': takesEffectAt.toJson(),
      if (heldOutUntil != null) 'heldOutUntil': heldOutUntil?.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static AccountResetInclude include() {
    return AccountResetInclude._();
  }

  static AccountResetIncludeList includeList({
    _is.WhereExpressionBuilder<AccountResetTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AccountResetTable>? orderBy,
    _is.OrderByListBuilder<AccountResetTable>? orderByList,
    AccountResetInclude? include,
  }) {
    return AccountResetIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(AccountReset.t),
      orderByList: orderByList?.call(AccountReset.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AccountResetImpl extends AccountReset {
  _AccountResetImpl({
    int? id,
    required _is.UuidValue authUserId,
    required _itrk9fro.AccountResetKind kind,
    required DateTime takesEffectAt,
    DateTime? heldOutUntil,
    required DateTime createdAt,
  }) : super._(
         id: id,
         authUserId: authUserId,
         kind: kind,
         takesEffectAt: takesEffectAt,
         heldOutUntil: heldOutUntil,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [AccountReset]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  AccountReset copyWith({
    Object? id = _Undefined,
    _is.UuidValue? authUserId,
    _itrk9fro.AccountResetKind? kind,
    DateTime? takesEffectAt,
    DateTime? heldOutUntil = const _is.$UndefinedDateTime(),
    DateTime? createdAt,
  }) {
    return AccountReset(
      id: id is int? ? id : this.id,
      authUserId: authUserId ?? this.authUserId,
      kind: kind ?? this.kind,
      takesEffectAt: takesEffectAt ?? this.takesEffectAt,
      heldOutUntil: heldOutUntil is _is.UndefinedSentinel
          ? this.heldOutUntil
          : heldOutUntil,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class AccountResetUpdateTable extends _is.UpdateTable<AccountResetTable> {
  AccountResetUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<_itrk9fro.AccountResetKind, _itrk9fro.AccountResetKind> kind(
    _itrk9fro.AccountResetKind value,
  ) => _is.ColumnValue(
    table.kind,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> takesEffectAt(DateTime value) =>
      _is.ColumnValue(
        table.takesEffectAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> heldOutUntil(DateTime? value) =>
      _is.ColumnValue(
        table.heldOutUntil,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class AccountResetTable extends _is.Table<int?> {
  AccountResetTable({super.tableRelation}) : super(tableName: 'account_reset') {
    updateTable = AccountResetUpdateTable(this);
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    kind = _is.ColumnEnum(
      'kind',
      this,
      _is.EnumSerialization.byName,
    );
    takesEffectAt = _is.ColumnDateTime(
      'takesEffectAt',
      this,
    );
    heldOutUntil = _is.ColumnDateTime(
      'heldOutUntil',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
    );
  }

  late final AccountResetUpdateTable updateTable;

  /// The account: its person's ID (deleted with them, `deletePerson`).
  late final _is.ColumnUuid authUserId;

  /// Which.
  late final _is.ColumnEnum<_itrk9fro.AccountResetKind> kind;

  /// When it may be carried out.
  late final _is.ColumnDateTime takesEffectAt;

  /// Until when its owner's hold-outs were counted (`pushOutResets`), so
  /// a hold-out moves it on only by the time no earlier one covered.
  late final _is.ColumnDateTime heldOutUntil;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    authUserId,
    kind,
    takesEffectAt,
    heldOutUntil,
    createdAt,
  ];
}

class AccountResetInclude extends _is.IncludeObject {
  AccountResetInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => AccountReset.t;
}

class AccountResetIncludeList extends _is.IncludeList {
  AccountResetIncludeList._({
    _is.WhereExpressionBuilder<AccountResetTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(AccountReset.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => AccountReset.t;
}

class AccountResetRepository {
  const AccountResetRepository._();

  /// Returns a list of [AccountReset]s matching the given query parameters.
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
  Future<List<AccountReset>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AccountResetTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AccountResetTable>? orderBy,
    _is.OrderByListBuilder<AccountResetTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<AccountReset>(
      where: where?.call(AccountReset.t),
      orderBy: orderBy?.call(AccountReset.t),
      orderByList: orderByList?.call(AccountReset.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [AccountReset]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `AccountReset.t`.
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
  _ida.Stream<List<AccountReset>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AccountResetTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AccountResetTable>? orderBy,
    _is.OrderByListBuilder<AccountResetTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<AccountReset>(
      where: where?.call(AccountReset.t),
      orderBy: orderBy?.call(AccountReset.t),
      orderByList: orderByList?.call(AccountReset.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [AccountReset] matching the given query parameters.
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
  Future<AccountReset?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AccountResetTable>? where,
    int? offset,
    _is.OrderByBuilder<AccountResetTable>? orderBy,
    _is.OrderByListBuilder<AccountResetTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<AccountReset>(
      where: where?.call(AccountReset.t),
      orderBy: orderBy?.call(AccountReset.t),
      orderByList: orderByList?.call(AccountReset.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [AccountReset] by its [id] or null if no such row exists.
  Future<AccountReset?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<AccountReset>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [AccountReset]s in the list and returns the inserted rows.
  ///
  /// The returned [AccountReset]s will have their `id` fields set.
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
  Future<List<AccountReset>> insert(
    _is.DatabaseSession session,
    List<AccountReset> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<AccountReset>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [AccountReset] and returns the inserted row.
  ///
  /// The returned [AccountReset] will have its `id` field set.
  Future<AccountReset> insertRow(
    _is.DatabaseSession session,
    AccountReset row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<AccountReset>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [AccountReset]s in the list and returns the resulting rows.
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
  /// The returned [AccountReset]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AccountReset>> upsert(
    _is.DatabaseSession session,
    List<AccountReset> rows, {
    required _is.ColumnSelections<AccountResetTable> conflictColumns,
    _is.ColumnSelections<AccountResetTable>? updateColumns,
    _is.WhereExpressionBuilder<AccountResetTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<AccountReset>(
      rows,
      conflictColumns: conflictColumns(AccountReset.t),
      updateColumns: updateColumns?.call(AccountReset.t),
      updateWhere: updateWhere?.call(AccountReset.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [AccountReset] and returns the resulting row.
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
  /// The returned [AccountReset] will have its `id` field set.
  Future<AccountReset?> upsertRow(
    _is.DatabaseSession session,
    AccountReset row, {
    required _is.ColumnSelections<AccountResetTable> conflictColumns,
    _is.ColumnSelections<AccountResetTable>? updateColumns,
    _is.WhereExpressionBuilder<AccountResetTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<AccountReset>(
      row,
      conflictColumns: conflictColumns(AccountReset.t),
      updateColumns: updateColumns?.call(AccountReset.t),
      updateWhere: updateWhere?.call(AccountReset.t),
      transaction: transaction,
    );
  }

  /// Updates all [AccountReset]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AccountReset>> update(
    _is.DatabaseSession session,
    List<AccountReset> rows, {
    _is.ColumnSelections<AccountResetTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<AccountReset>(
      rows,
      columns: columns?.call(AccountReset.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [AccountReset]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<AccountReset> updateRow(
    _is.DatabaseSession session,
    AccountReset row, {
    _is.ColumnSelections<AccountResetTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<AccountReset>(
      row,
      columns: columns?.call(AccountReset.t),
      transaction: transaction,
    );
  }

  /// Updates a single [AccountReset] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<AccountReset?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<AccountResetUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<AccountReset>(
      id,
      columnValues: columnValues(AccountReset.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [AccountReset]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AccountReset>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<AccountResetUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<AccountResetTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AccountResetTable>? orderBy,
    _is.OrderByListBuilder<AccountResetTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<AccountReset>(
      columnValues: columnValues(AccountReset.t.updateTable),
      where: where(AccountReset.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(AccountReset.t),
      orderByList: orderByList?.call(AccountReset.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [AccountReset]s in the list and returns the deleted rows.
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
  Future<List<AccountReset>> delete(
    _is.DatabaseSession session,
    List<AccountReset> rows, {
    _is.OrderByBuilder<AccountResetTable>? orderBy,
    _is.OrderByListBuilder<AccountResetTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<AccountReset>(
      rows,
      orderBy: orderBy?.call(AccountReset.t),
      orderByList: orderByList?.call(AccountReset.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [AccountReset].
  Future<AccountReset> deleteRow(
    _is.DatabaseSession session,
    AccountReset row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<AccountReset>(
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
  Future<List<AccountReset>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<AccountResetTable> where,
    _is.OrderByBuilder<AccountResetTable>? orderBy,
    _is.OrderByListBuilder<AccountResetTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<AccountReset>(
      where: where(AccountReset.t),
      orderBy: orderBy?.call(AccountReset.t),
      orderByList: orderByList?.call(AccountReset.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AccountResetTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<AccountReset>(
      where: where?.call(AccountReset.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [AccountReset] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<AccountResetTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<AccountReset>(
      where: where(AccountReset.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
