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

/// One of an account's recovery codes (ADR 0017), standing in for a TOTP
/// code once: HMAC-SHA256 of the code under the instance's
/// `recoveryCodeKey`, never the code. Using it deletes it.
abstract class RecoveryCode
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  RecoveryCode._({
    this.id,
    required this.authUserId,
    required this.hash,
  });

  factory RecoveryCode({
    int? id,
    required _is.UuidValue authUserId,
    required String hash,
  }) = _RecoveryCodeImpl;

  factory RecoveryCode.fromJson(Map<String, dynamic> jsonSerialization) {
    return RecoveryCode(
      id: jsonSerialization['id'] as int?,
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      hash: jsonSerialization['hash'] as String,
    );
  }

  static final t = RecoveryCodeTable();

  static const db = RecoveryCodeRepository._();

  @override
  int? id;

  /// The account: its person's ID (deleted with them, `deletePerson`).
  _is.UuidValue authUserId;

  /// The code's keyed hash, in hex.
  String hash;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [RecoveryCode]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  RecoveryCode copyWith({
    int? id,
    _is.UuidValue? authUserId,
    String? hash,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.RecoveryCode',
      if (id != null) 'id': id,
      'authUserId': authUserId.toJson(),
      'hash': hash,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static RecoveryCodeInclude include() {
    return RecoveryCodeInclude._();
  }

  static RecoveryCodeIncludeList includeList({
    _is.WhereExpressionBuilder<RecoveryCodeTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<RecoveryCodeTable>? orderBy,
    _is.OrderByListBuilder<RecoveryCodeTable>? orderByList,
    RecoveryCodeInclude? include,
  }) {
    return RecoveryCodeIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(RecoveryCode.t),
      orderByList: orderByList?.call(RecoveryCode.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _RecoveryCodeImpl extends RecoveryCode {
  _RecoveryCodeImpl({
    int? id,
    required _is.UuidValue authUserId,
    required String hash,
  }) : super._(
         id: id,
         authUserId: authUserId,
         hash: hash,
       );

  /// Returns a shallow copy of this [RecoveryCode]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  RecoveryCode copyWith({
    Object? id = _Undefined,
    _is.UuidValue? authUserId,
    String? hash,
  }) {
    return RecoveryCode(
      id: id is int? ? id : this.id,
      authUserId: authUserId ?? this.authUserId,
      hash: hash ?? this.hash,
    );
  }
}

class RecoveryCodeUpdateTable extends _is.UpdateTable<RecoveryCodeTable> {
  RecoveryCodeUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<String, String> hash(String value) => _is.ColumnValue(
    table.hash,
    value,
  );
}

class RecoveryCodeTable extends _is.Table<int?> {
  RecoveryCodeTable({super.tableRelation}) : super(tableName: 'recovery_code') {
    updateTable = RecoveryCodeUpdateTable(this);
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    hash = _is.ColumnString(
      'hash',
      this,
    );
  }

  late final RecoveryCodeUpdateTable updateTable;

  /// The account: its person's ID (deleted with them, `deletePerson`).
  late final _is.ColumnUuid authUserId;

  /// The code's keyed hash, in hex.
  late final _is.ColumnString hash;

  @override
  List<_is.Column> get columns => [
    id,
    authUserId,
    hash,
  ];
}

class RecoveryCodeInclude extends _is.IncludeObject {
  RecoveryCodeInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => RecoveryCode.t;
}

class RecoveryCodeIncludeList extends _is.IncludeList {
  RecoveryCodeIncludeList._({
    _is.WhereExpressionBuilder<RecoveryCodeTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(RecoveryCode.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => RecoveryCode.t;
}

class RecoveryCodeRepository {
  const RecoveryCodeRepository._();

  /// Returns a list of [RecoveryCode]s matching the given query parameters.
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
  Future<List<RecoveryCode>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<RecoveryCodeTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<RecoveryCodeTable>? orderBy,
    _is.OrderByListBuilder<RecoveryCodeTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<RecoveryCode>(
      where: where?.call(RecoveryCode.t),
      orderBy: orderBy?.call(RecoveryCode.t),
      orderByList: orderByList?.call(RecoveryCode.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [RecoveryCode]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `RecoveryCode.t`.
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
  _ida.Stream<List<RecoveryCode>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<RecoveryCodeTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<RecoveryCodeTable>? orderBy,
    _is.OrderByListBuilder<RecoveryCodeTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<RecoveryCode>(
      where: where?.call(RecoveryCode.t),
      orderBy: orderBy?.call(RecoveryCode.t),
      orderByList: orderByList?.call(RecoveryCode.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [RecoveryCode] matching the given query parameters.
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
  Future<RecoveryCode?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<RecoveryCodeTable>? where,
    int? offset,
    _is.OrderByBuilder<RecoveryCodeTable>? orderBy,
    _is.OrderByListBuilder<RecoveryCodeTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<RecoveryCode>(
      where: where?.call(RecoveryCode.t),
      orderBy: orderBy?.call(RecoveryCode.t),
      orderByList: orderByList?.call(RecoveryCode.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [RecoveryCode] by its [id] or null if no such row exists.
  Future<RecoveryCode?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<RecoveryCode>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [RecoveryCode]s in the list and returns the inserted rows.
  ///
  /// The returned [RecoveryCode]s will have their `id` fields set.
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
  Future<List<RecoveryCode>> insert(
    _is.DatabaseSession session,
    List<RecoveryCode> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<RecoveryCode>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [RecoveryCode] and returns the inserted row.
  ///
  /// The returned [RecoveryCode] will have its `id` field set.
  Future<RecoveryCode> insertRow(
    _is.DatabaseSession session,
    RecoveryCode row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<RecoveryCode>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [RecoveryCode]s in the list and returns the resulting rows.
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
  /// The returned [RecoveryCode]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<RecoveryCode>> upsert(
    _is.DatabaseSession session,
    List<RecoveryCode> rows, {
    required _is.ColumnSelections<RecoveryCodeTable> conflictColumns,
    _is.ColumnSelections<RecoveryCodeTable>? updateColumns,
    _is.WhereExpressionBuilder<RecoveryCodeTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<RecoveryCode>(
      rows,
      conflictColumns: conflictColumns(RecoveryCode.t),
      updateColumns: updateColumns?.call(RecoveryCode.t),
      updateWhere: updateWhere?.call(RecoveryCode.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [RecoveryCode] and returns the resulting row.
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
  /// The returned [RecoveryCode] will have its `id` field set.
  Future<RecoveryCode?> upsertRow(
    _is.DatabaseSession session,
    RecoveryCode row, {
    required _is.ColumnSelections<RecoveryCodeTable> conflictColumns,
    _is.ColumnSelections<RecoveryCodeTable>? updateColumns,
    _is.WhereExpressionBuilder<RecoveryCodeTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<RecoveryCode>(
      row,
      conflictColumns: conflictColumns(RecoveryCode.t),
      updateColumns: updateColumns?.call(RecoveryCode.t),
      updateWhere: updateWhere?.call(RecoveryCode.t),
      transaction: transaction,
    );
  }

  /// Updates all [RecoveryCode]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<RecoveryCode>> update(
    _is.DatabaseSession session,
    List<RecoveryCode> rows, {
    _is.ColumnSelections<RecoveryCodeTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<RecoveryCode>(
      rows,
      columns: columns?.call(RecoveryCode.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [RecoveryCode]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<RecoveryCode> updateRow(
    _is.DatabaseSession session,
    RecoveryCode row, {
    _is.ColumnSelections<RecoveryCodeTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<RecoveryCode>(
      row,
      columns: columns?.call(RecoveryCode.t),
      transaction: transaction,
    );
  }

  /// Updates a single [RecoveryCode] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<RecoveryCode?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<RecoveryCodeUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<RecoveryCode>(
      id,
      columnValues: columnValues(RecoveryCode.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [RecoveryCode]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<RecoveryCode>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<RecoveryCodeUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<RecoveryCodeTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<RecoveryCodeTable>? orderBy,
    _is.OrderByListBuilder<RecoveryCodeTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<RecoveryCode>(
      columnValues: columnValues(RecoveryCode.t.updateTable),
      where: where(RecoveryCode.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(RecoveryCode.t),
      orderByList: orderByList?.call(RecoveryCode.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [RecoveryCode]s in the list and returns the deleted rows.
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
  Future<List<RecoveryCode>> delete(
    _is.DatabaseSession session,
    List<RecoveryCode> rows, {
    _is.OrderByBuilder<RecoveryCodeTable>? orderBy,
    _is.OrderByListBuilder<RecoveryCodeTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<RecoveryCode>(
      rows,
      orderBy: orderBy?.call(RecoveryCode.t),
      orderByList: orderByList?.call(RecoveryCode.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [RecoveryCode].
  Future<RecoveryCode> deleteRow(
    _is.DatabaseSession session,
    RecoveryCode row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<RecoveryCode>(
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
  Future<List<RecoveryCode>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<RecoveryCodeTable> where,
    _is.OrderByBuilder<RecoveryCodeTable>? orderBy,
    _is.OrderByListBuilder<RecoveryCodeTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<RecoveryCode>(
      where: where(RecoveryCode.t),
      orderBy: orderBy?.call(RecoveryCode.t),
      orderByList: orderByList?.call(RecoveryCode.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<RecoveryCodeTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<RecoveryCode>(
      where: where?.call(RecoveryCode.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [RecoveryCode] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<RecoveryCodeTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<RecoveryCode>(
      where: where(RecoveryCode.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
