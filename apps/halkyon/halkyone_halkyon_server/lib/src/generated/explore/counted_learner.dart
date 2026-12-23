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

/// A person who chose to be counted as learning the published studysets
/// their copies come from (ADR 0005, rule 8; ADR 0019): kept by the instance,
/// as their settings are encrypted. Never sent.
abstract class CountedLearner
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  CountedLearner._({
    this.id,
    required this.authUserId,
    required this.since,
  });

  factory CountedLearner({
    int? id,
    required _is.UuidValue authUserId,
    required DateTime since,
  }) = _CountedLearnerImpl;

  factory CountedLearner.fromJson(Map<String, dynamic> jsonSerialization) {
    return CountedLearner(
      id: jsonSerialization['id'] as int?,
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      since: _is.DateTimeJsonExtension.fromJson(jsonSerialization['since']),
    );
  }

  static final t = CountedLearnerTable();

  static const db = CountedLearnerRepository._();

  @override
  int? id;

  /// The person.
  _is.UuidValue authUserId;

  /// When they chose it, in UTC.
  DateTime since;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [CountedLearner]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  CountedLearner copyWith({
    int? id,
    _is.UuidValue? authUserId,
    DateTime? since,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'CountedLearner',
      if (id != null) 'id': id,
      'authUserId': authUserId.toJson(),
      'since': since.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static CountedLearnerInclude include() {
    return CountedLearnerInclude._();
  }

  static CountedLearnerIncludeList includeList({
    _is.WhereExpressionBuilder<CountedLearnerTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CountedLearnerTable>? orderBy,
    _is.OrderByListBuilder<CountedLearnerTable>? orderByList,
    CountedLearnerInclude? include,
  }) {
    return CountedLearnerIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(CountedLearner.t),
      orderByList: orderByList?.call(CountedLearner.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _CountedLearnerImpl extends CountedLearner {
  _CountedLearnerImpl({
    int? id,
    required _is.UuidValue authUserId,
    required DateTime since,
  }) : super._(
         id: id,
         authUserId: authUserId,
         since: since,
       );

  /// Returns a shallow copy of this [CountedLearner]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  CountedLearner copyWith({
    Object? id = _Undefined,
    _is.UuidValue? authUserId,
    DateTime? since,
  }) {
    return CountedLearner(
      id: id is int? ? id : this.id,
      authUserId: authUserId ?? this.authUserId,
      since: since ?? this.since,
    );
  }
}

class CountedLearnerUpdateTable extends _is.UpdateTable<CountedLearnerTable> {
  CountedLearnerUpdateTable(super.table);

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
}

class CountedLearnerTable extends _is.Table<int?> {
  CountedLearnerTable({super.tableRelation})
    : super(tableName: 'counted_learner') {
    updateTable = CountedLearnerUpdateTable(this);
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    since = _is.ColumnDateTime(
      'since',
      this,
    );
  }

  late final CountedLearnerUpdateTable updateTable;

  /// The person.
  late final _is.ColumnUuid authUserId;

  /// When they chose it, in UTC.
  late final _is.ColumnDateTime since;

  @override
  List<_is.Column> get columns => [
    id,
    authUserId,
    since,
  ];
}

class CountedLearnerInclude extends _is.IncludeObject {
  CountedLearnerInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => CountedLearner.t;
}

class CountedLearnerIncludeList extends _is.IncludeList {
  CountedLearnerIncludeList._({
    _is.WhereExpressionBuilder<CountedLearnerTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(CountedLearner.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => CountedLearner.t;
}

class CountedLearnerRepository {
  const CountedLearnerRepository._();

  /// Returns a list of [CountedLearner]s matching the given query parameters.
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
  Future<List<CountedLearner>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CountedLearnerTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CountedLearnerTable>? orderBy,
    _is.OrderByListBuilder<CountedLearnerTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<CountedLearner>(
      where: where?.call(CountedLearner.t),
      orderBy: orderBy?.call(CountedLearner.t),
      orderByList: orderByList?.call(CountedLearner.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [CountedLearner]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `CountedLearner.t`.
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
  _ida.Stream<List<CountedLearner>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CountedLearnerTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CountedLearnerTable>? orderBy,
    _is.OrderByListBuilder<CountedLearnerTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<CountedLearner>(
      where: where?.call(CountedLearner.t),
      orderBy: orderBy?.call(CountedLearner.t),
      orderByList: orderByList?.call(CountedLearner.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [CountedLearner] matching the given query parameters.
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
  Future<CountedLearner?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CountedLearnerTable>? where,
    int? offset,
    _is.OrderByBuilder<CountedLearnerTable>? orderBy,
    _is.OrderByListBuilder<CountedLearnerTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<CountedLearner>(
      where: where?.call(CountedLearner.t),
      orderBy: orderBy?.call(CountedLearner.t),
      orderByList: orderByList?.call(CountedLearner.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [CountedLearner] by its [id] or null if no such row exists.
  Future<CountedLearner?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<CountedLearner>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [CountedLearner]s in the list and returns the inserted rows.
  ///
  /// The returned [CountedLearner]s will have their `id` fields set.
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
  Future<List<CountedLearner>> insert(
    _is.DatabaseSession session,
    List<CountedLearner> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<CountedLearner>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [CountedLearner] and returns the inserted row.
  ///
  /// The returned [CountedLearner] will have its `id` field set.
  Future<CountedLearner> insertRow(
    _is.DatabaseSession session,
    CountedLearner row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<CountedLearner>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [CountedLearner]s in the list and returns the resulting rows.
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
  /// The returned [CountedLearner]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CountedLearner>> upsert(
    _is.DatabaseSession session,
    List<CountedLearner> rows, {
    required _is.ColumnSelections<CountedLearnerTable> conflictColumns,
    _is.ColumnSelections<CountedLearnerTable>? updateColumns,
    _is.WhereExpressionBuilder<CountedLearnerTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<CountedLearner>(
      rows,
      conflictColumns: conflictColumns(CountedLearner.t),
      updateColumns: updateColumns?.call(CountedLearner.t),
      updateWhere: updateWhere?.call(CountedLearner.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [CountedLearner] and returns the resulting row.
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
  /// The returned [CountedLearner] will have its `id` field set.
  Future<CountedLearner?> upsertRow(
    _is.DatabaseSession session,
    CountedLearner row, {
    required _is.ColumnSelections<CountedLearnerTable> conflictColumns,
    _is.ColumnSelections<CountedLearnerTable>? updateColumns,
    _is.WhereExpressionBuilder<CountedLearnerTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<CountedLearner>(
      row,
      conflictColumns: conflictColumns(CountedLearner.t),
      updateColumns: updateColumns?.call(CountedLearner.t),
      updateWhere: updateWhere?.call(CountedLearner.t),
      transaction: transaction,
    );
  }

  /// Updates all [CountedLearner]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CountedLearner>> update(
    _is.DatabaseSession session,
    List<CountedLearner> rows, {
    _is.ColumnSelections<CountedLearnerTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<CountedLearner>(
      rows,
      columns: columns?.call(CountedLearner.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [CountedLearner]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<CountedLearner> updateRow(
    _is.DatabaseSession session,
    CountedLearner row, {
    _is.ColumnSelections<CountedLearnerTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<CountedLearner>(
      row,
      columns: columns?.call(CountedLearner.t),
      transaction: transaction,
    );
  }

  /// Updates a single [CountedLearner] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<CountedLearner?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<CountedLearnerUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<CountedLearner>(
      id,
      columnValues: columnValues(CountedLearner.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [CountedLearner]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CountedLearner>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<CountedLearnerUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<CountedLearnerTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CountedLearnerTable>? orderBy,
    _is.OrderByListBuilder<CountedLearnerTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<CountedLearner>(
      columnValues: columnValues(CountedLearner.t.updateTable),
      where: where(CountedLearner.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(CountedLearner.t),
      orderByList: orderByList?.call(CountedLearner.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [CountedLearner]s in the list and returns the deleted rows.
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
  Future<List<CountedLearner>> delete(
    _is.DatabaseSession session,
    List<CountedLearner> rows, {
    _is.OrderByBuilder<CountedLearnerTable>? orderBy,
    _is.OrderByListBuilder<CountedLearnerTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<CountedLearner>(
      rows,
      orderBy: orderBy?.call(CountedLearner.t),
      orderByList: orderByList?.call(CountedLearner.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [CountedLearner].
  Future<CountedLearner> deleteRow(
    _is.DatabaseSession session,
    CountedLearner row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<CountedLearner>(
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
  Future<List<CountedLearner>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<CountedLearnerTable> where,
    _is.OrderByBuilder<CountedLearnerTable>? orderBy,
    _is.OrderByListBuilder<CountedLearnerTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<CountedLearner>(
      where: where(CountedLearner.t),
      orderBy: orderBy?.call(CountedLearner.t),
      orderByList: orderByList?.call(CountedLearner.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CountedLearnerTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<CountedLearner>(
      where: where?.call(CountedLearner.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [CountedLearner] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<CountedLearnerTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<CountedLearner>(
      where: where(CountedLearner.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
