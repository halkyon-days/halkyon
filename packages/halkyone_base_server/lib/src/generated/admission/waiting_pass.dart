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

/// A waiting account's pass on one device (Halkyon's ADR 0021, D31):
/// handed out where a session would have been, it opens the wait screen's
/// calls alone. Only its hash is kept.
abstract class WaitingPass
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  WaitingPass._({
    this.id,
    required this.authUserId,
    required this.passHash,
    required this.madeAt,
  });

  factory WaitingPass({
    int? id,
    required _is.UuidValue authUserId,
    required String passHash,
    required DateTime madeAt,
  }) = _WaitingPassImpl;

  factory WaitingPass.fromJson(Map<String, dynamic> jsonSerialization) {
    return WaitingPass(
      id: jsonSerialization['id'] as int?,
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      passHash: jsonSerialization['passHash'] as String,
      madeAt: _is.DateTimeJsonExtension.fromJson(jsonSerialization['madeAt']),
    );
  }

  static final t = WaitingPassTable();

  static const db = WaitingPassRepository._();

  @override
  int? id;

  /// The account: its person's ID (deleted with them, `deletePerson`).
  _is.UuidValue authUserId;

  /// SHA-256 of the pass, in hex.
  String passHash;

  /// When it was handed out; it holds for 30 days.
  DateTime madeAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [WaitingPass]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  WaitingPass copyWith({
    int? id,
    _is.UuidValue? authUserId,
    String? passHash,
    DateTime? madeAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.WaitingPass',
      if (id != null) 'id': id,
      'authUserId': authUserId.toJson(),
      'passHash': passHash,
      'madeAt': madeAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static WaitingPassInclude include() {
    return WaitingPassInclude._();
  }

  static WaitingPassIncludeList includeList({
    _is.WhereExpressionBuilder<WaitingPassTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<WaitingPassTable>? orderBy,
    _is.OrderByListBuilder<WaitingPassTable>? orderByList,
    WaitingPassInclude? include,
  }) {
    return WaitingPassIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(WaitingPass.t),
      orderByList: orderByList?.call(WaitingPass.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _WaitingPassImpl extends WaitingPass {
  _WaitingPassImpl({
    int? id,
    required _is.UuidValue authUserId,
    required String passHash,
    required DateTime madeAt,
  }) : super._(
         id: id,
         authUserId: authUserId,
         passHash: passHash,
         madeAt: madeAt,
       );

  /// Returns a shallow copy of this [WaitingPass]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  WaitingPass copyWith({
    Object? id = _Undefined,
    _is.UuidValue? authUserId,
    String? passHash,
    DateTime? madeAt,
  }) {
    return WaitingPass(
      id: id is int? ? id : this.id,
      authUserId: authUserId ?? this.authUserId,
      passHash: passHash ?? this.passHash,
      madeAt: madeAt ?? this.madeAt,
    );
  }
}

class WaitingPassUpdateTable extends _is.UpdateTable<WaitingPassTable> {
  WaitingPassUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<String, String> passHash(String value) => _is.ColumnValue(
    table.passHash,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> madeAt(DateTime value) => _is.ColumnValue(
    table.madeAt,
    value,
  );
}

class WaitingPassTable extends _is.Table<int?> {
  WaitingPassTable({super.tableRelation}) : super(tableName: 'waiting_pass') {
    updateTable = WaitingPassUpdateTable(this);
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    passHash = _is.ColumnString(
      'passHash',
      this,
    );
    madeAt = _is.ColumnDateTime(
      'madeAt',
      this,
    );
  }

  late final WaitingPassUpdateTable updateTable;

  /// The account: its person's ID (deleted with them, `deletePerson`).
  late final _is.ColumnUuid authUserId;

  /// SHA-256 of the pass, in hex.
  late final _is.ColumnString passHash;

  /// When it was handed out; it holds for 30 days.
  late final _is.ColumnDateTime madeAt;

  @override
  List<_is.Column> get columns => [
    id,
    authUserId,
    passHash,
    madeAt,
  ];
}

class WaitingPassInclude extends _is.IncludeObject {
  WaitingPassInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => WaitingPass.t;
}

class WaitingPassIncludeList extends _is.IncludeList {
  WaitingPassIncludeList._({
    _is.WhereExpressionBuilder<WaitingPassTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(WaitingPass.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => WaitingPass.t;
}

class WaitingPassRepository {
  const WaitingPassRepository._();

  /// Returns a list of [WaitingPass]s matching the given query parameters.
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
  Future<List<WaitingPass>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<WaitingPassTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<WaitingPassTable>? orderBy,
    _is.OrderByListBuilder<WaitingPassTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<WaitingPass>(
      where: where?.call(WaitingPass.t),
      orderBy: orderBy?.call(WaitingPass.t),
      orderByList: orderByList?.call(WaitingPass.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [WaitingPass]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `WaitingPass.t`.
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
  _ida.Stream<List<WaitingPass>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<WaitingPassTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<WaitingPassTable>? orderBy,
    _is.OrderByListBuilder<WaitingPassTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<WaitingPass>(
      where: where?.call(WaitingPass.t),
      orderBy: orderBy?.call(WaitingPass.t),
      orderByList: orderByList?.call(WaitingPass.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [WaitingPass] matching the given query parameters.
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
  Future<WaitingPass?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<WaitingPassTable>? where,
    int? offset,
    _is.OrderByBuilder<WaitingPassTable>? orderBy,
    _is.OrderByListBuilder<WaitingPassTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<WaitingPass>(
      where: where?.call(WaitingPass.t),
      orderBy: orderBy?.call(WaitingPass.t),
      orderByList: orderByList?.call(WaitingPass.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [WaitingPass] by its [id] or null if no such row exists.
  Future<WaitingPass?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<WaitingPass>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [WaitingPass]s in the list and returns the inserted rows.
  ///
  /// The returned [WaitingPass]s will have their `id` fields set.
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
  Future<List<WaitingPass>> insert(
    _is.DatabaseSession session,
    List<WaitingPass> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<WaitingPass>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [WaitingPass] and returns the inserted row.
  ///
  /// The returned [WaitingPass] will have its `id` field set.
  Future<WaitingPass> insertRow(
    _is.DatabaseSession session,
    WaitingPass row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<WaitingPass>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [WaitingPass]s in the list and returns the resulting rows.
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
  /// The returned [WaitingPass]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<WaitingPass>> upsert(
    _is.DatabaseSession session,
    List<WaitingPass> rows, {
    required _is.ColumnSelections<WaitingPassTable> conflictColumns,
    _is.ColumnSelections<WaitingPassTable>? updateColumns,
    _is.WhereExpressionBuilder<WaitingPassTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<WaitingPass>(
      rows,
      conflictColumns: conflictColumns(WaitingPass.t),
      updateColumns: updateColumns?.call(WaitingPass.t),
      updateWhere: updateWhere?.call(WaitingPass.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [WaitingPass] and returns the resulting row.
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
  /// The returned [WaitingPass] will have its `id` field set.
  Future<WaitingPass?> upsertRow(
    _is.DatabaseSession session,
    WaitingPass row, {
    required _is.ColumnSelections<WaitingPassTable> conflictColumns,
    _is.ColumnSelections<WaitingPassTable>? updateColumns,
    _is.WhereExpressionBuilder<WaitingPassTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<WaitingPass>(
      row,
      conflictColumns: conflictColumns(WaitingPass.t),
      updateColumns: updateColumns?.call(WaitingPass.t),
      updateWhere: updateWhere?.call(WaitingPass.t),
      transaction: transaction,
    );
  }

  /// Updates all [WaitingPass]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<WaitingPass>> update(
    _is.DatabaseSession session,
    List<WaitingPass> rows, {
    _is.ColumnSelections<WaitingPassTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<WaitingPass>(
      rows,
      columns: columns?.call(WaitingPass.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [WaitingPass]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<WaitingPass> updateRow(
    _is.DatabaseSession session,
    WaitingPass row, {
    _is.ColumnSelections<WaitingPassTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<WaitingPass>(
      row,
      columns: columns?.call(WaitingPass.t),
      transaction: transaction,
    );
  }

  /// Updates a single [WaitingPass] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<WaitingPass?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<WaitingPassUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<WaitingPass>(
      id,
      columnValues: columnValues(WaitingPass.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [WaitingPass]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<WaitingPass>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<WaitingPassUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<WaitingPassTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<WaitingPassTable>? orderBy,
    _is.OrderByListBuilder<WaitingPassTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<WaitingPass>(
      columnValues: columnValues(WaitingPass.t.updateTable),
      where: where(WaitingPass.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(WaitingPass.t),
      orderByList: orderByList?.call(WaitingPass.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [WaitingPass]s in the list and returns the deleted rows.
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
  Future<List<WaitingPass>> delete(
    _is.DatabaseSession session,
    List<WaitingPass> rows, {
    _is.OrderByBuilder<WaitingPassTable>? orderBy,
    _is.OrderByListBuilder<WaitingPassTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<WaitingPass>(
      rows,
      orderBy: orderBy?.call(WaitingPass.t),
      orderByList: orderByList?.call(WaitingPass.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [WaitingPass].
  Future<WaitingPass> deleteRow(
    _is.DatabaseSession session,
    WaitingPass row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<WaitingPass>(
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
  Future<List<WaitingPass>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<WaitingPassTable> where,
    _is.OrderByBuilder<WaitingPassTable>? orderBy,
    _is.OrderByListBuilder<WaitingPassTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<WaitingPass>(
      where: where(WaitingPass.t),
      orderBy: orderBy?.call(WaitingPass.t),
      orderByList: orderByList?.call(WaitingPass.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<WaitingPassTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<WaitingPass>(
      where: where?.call(WaitingPass.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [WaitingPass] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<WaitingPassTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<WaitingPass>(
      where: where(WaitingPass.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
