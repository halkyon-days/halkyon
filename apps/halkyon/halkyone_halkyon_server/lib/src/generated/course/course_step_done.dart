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

/// The person's mark that a course's step is done (Halkyon's ADR 0079, A5): theirs
/// alone, in their own space. One row a mark, deleted when the step is no longer
/// done. Synced.
abstract class CourseStepDone
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  CourseStepDone._({
    this.id,
    this.spaceId,
    required this.stepId,
    required this.day,
  });

  factory CourseStepDone({
    _is.UuidValue? id,
    int? spaceId,
    required _is.UuidValue stepId,
    required DateTime day,
  }) = _CourseStepDoneImpl;

  factory CourseStepDone.fromJson(Map<String, dynamic> jsonSerialization) {
    return CourseStepDone(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      spaceId: jsonSerialization['spaceId'] as int?,
      stepId: _is.UuidValueJsonExtension.fromJson(jsonSerialization['stepId']),
      day: _is.DateTimeJsonExtension.fromJson(jsonSerialization['day']),
    );
  }

  static final t = CourseStepDoneTable();

  static const db = CourseStepDoneRepository._();

  @override
  _is.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  /// The step.
  _is.UuidValue stepId;

  /// The local day it was done on, as midnight in UTC. Two devices marking at once
  /// make two rows: the latest counts.
  DateTime day;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [CourseStepDone]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  CourseStepDone copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    int? spaceId,
    _is.UuidValue? stepId,
    DateTime? day,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'CourseStepDone',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'stepId': stepId.toJson(),
      'day': day.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'CourseStepDone',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'stepId': stepId.toJson(),
      'day': day.toJson(),
    };
  }

  static CourseStepDoneInclude include() {
    return CourseStepDoneInclude._();
  }

  static CourseStepDoneIncludeList includeList({
    _is.WhereExpressionBuilder<CourseStepDoneTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CourseStepDoneTable>? orderBy,
    _is.OrderByListBuilder<CourseStepDoneTable>? orderByList,
    CourseStepDoneInclude? include,
  }) {
    return CourseStepDoneIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(CourseStepDone.t),
      orderByList: orderByList?.call(CourseStepDone.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _CourseStepDoneImpl extends CourseStepDone {
  _CourseStepDoneImpl({
    _is.UuidValue? id,
    int? spaceId,
    required _is.UuidValue stepId,
    required DateTime day,
  }) : super._(
         id: id,
         spaceId: spaceId,
         stepId: stepId,
         day: day,
       );

  /// Returns a shallow copy of this [CourseStepDone]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  CourseStepDone copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    _is.UuidValue? stepId,
    DateTime? day,
  }) {
    return CourseStepDone(
      id: id is _is.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      stepId: stepId ?? this.stepId,
      day: day ?? this.day,
    );
  }
}

class CourseStepDoneUpdateTable extends _is.UpdateTable<CourseStepDoneTable> {
  CourseStepDoneUpdateTable(super.table);

  _is.ColumnValue<int, int> spaceId(int? value) => _is.ColumnValue(
    table.spaceId,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> stepId(_is.UuidValue value) =>
      _is.ColumnValue(
        table.stepId,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> day(DateTime value) => _is.ColumnValue(
    table.day,
    value,
  );
}

class CourseStepDoneTable extends _is.Table<_is.UuidValue?> {
  CourseStepDoneTable({super.tableRelation})
    : super(tableName: 'course_step_done') {
    updateTable = CourseStepDoneUpdateTable(this);
    spaceId = _is.ColumnInt(
      'spaceId',
      this,
    );
    stepId = _is.ColumnUuid(
      'stepId',
      this,
    );
    day = _is.ColumnDateTime(
      'day',
      this,
    );
  }

  late final CourseStepDoneUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _is.ColumnInt spaceId;

  /// The step.
  late final _is.ColumnUuid stepId;

  /// The local day it was done on, as midnight in UTC. Two devices marking at once
  /// make two rows: the latest counts.
  late final _is.ColumnDateTime day;

  @override
  List<_is.Column> get columns => [
    id,
    spaceId,
    stepId,
    day,
  ];
}

class CourseStepDoneInclude extends _is.IncludeObject {
  CourseStepDoneInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<_is.UuidValue?> get table => CourseStepDone.t;
}

class CourseStepDoneIncludeList extends _is.IncludeList {
  CourseStepDoneIncludeList._({
    _is.WhereExpressionBuilder<CourseStepDoneTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(CourseStepDone.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => CourseStepDone.t;
}

class CourseStepDoneRepository {
  const CourseStepDoneRepository._();

  /// Returns a list of [CourseStepDone]s matching the given query parameters.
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
  Future<List<CourseStepDone>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CourseStepDoneTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CourseStepDoneTable>? orderBy,
    _is.OrderByListBuilder<CourseStepDoneTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<CourseStepDone>(
      where: where?.call(CourseStepDone.t),
      orderBy: orderBy?.call(CourseStepDone.t),
      orderByList: orderByList?.call(CourseStepDone.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [CourseStepDone]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `CourseStepDone.t`.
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
  _ida.Stream<List<CourseStepDone>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CourseStepDoneTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CourseStepDoneTable>? orderBy,
    _is.OrderByListBuilder<CourseStepDoneTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<CourseStepDone>(
      where: where?.call(CourseStepDone.t),
      orderBy: orderBy?.call(CourseStepDone.t),
      orderByList: orderByList?.call(CourseStepDone.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [CourseStepDone] matching the given query parameters.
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
  Future<CourseStepDone?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CourseStepDoneTable>? where,
    int? offset,
    _is.OrderByBuilder<CourseStepDoneTable>? orderBy,
    _is.OrderByListBuilder<CourseStepDoneTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<CourseStepDone>(
      where: where?.call(CourseStepDone.t),
      orderBy: orderBy?.call(CourseStepDone.t),
      orderByList: orderByList?.call(CourseStepDone.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [CourseStepDone] by its [id] or null if no such row exists.
  Future<CourseStepDone?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<CourseStepDone>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [CourseStepDone]s in the list and returns the inserted rows.
  ///
  /// The returned [CourseStepDone]s will have their `id` fields set.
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
  Future<List<CourseStepDone>> insert(
    _is.DatabaseSession session,
    List<CourseStepDone> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<CourseStepDone>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [CourseStepDone] and returns the inserted row.
  ///
  /// The returned [CourseStepDone] will have its `id` field set.
  Future<CourseStepDone> insertRow(
    _is.DatabaseSession session,
    CourseStepDone row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<CourseStepDone>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [CourseStepDone]s in the list and returns the resulting rows.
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
  /// The returned [CourseStepDone]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CourseStepDone>> upsert(
    _is.DatabaseSession session,
    List<CourseStepDone> rows, {
    required _is.ColumnSelections<CourseStepDoneTable> conflictColumns,
    _is.ColumnSelections<CourseStepDoneTable>? updateColumns,
    _is.WhereExpressionBuilder<CourseStepDoneTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<CourseStepDone>(
      rows,
      conflictColumns: conflictColumns(CourseStepDone.t),
      updateColumns: updateColumns?.call(CourseStepDone.t),
      updateWhere: updateWhere?.call(CourseStepDone.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [CourseStepDone] and returns the resulting row.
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
  /// The returned [CourseStepDone] will have its `id` field set.
  Future<CourseStepDone?> upsertRow(
    _is.DatabaseSession session,
    CourseStepDone row, {
    required _is.ColumnSelections<CourseStepDoneTable> conflictColumns,
    _is.ColumnSelections<CourseStepDoneTable>? updateColumns,
    _is.WhereExpressionBuilder<CourseStepDoneTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<CourseStepDone>(
      row,
      conflictColumns: conflictColumns(CourseStepDone.t),
      updateColumns: updateColumns?.call(CourseStepDone.t),
      updateWhere: updateWhere?.call(CourseStepDone.t),
      transaction: transaction,
    );
  }

  /// Updates all [CourseStepDone]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CourseStepDone>> update(
    _is.DatabaseSession session,
    List<CourseStepDone> rows, {
    _is.ColumnSelections<CourseStepDoneTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<CourseStepDone>(
      rows,
      columns: columns?.call(CourseStepDone.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [CourseStepDone]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<CourseStepDone> updateRow(
    _is.DatabaseSession session,
    CourseStepDone row, {
    _is.ColumnSelections<CourseStepDoneTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<CourseStepDone>(
      row,
      columns: columns?.call(CourseStepDone.t),
      transaction: transaction,
    );
  }

  /// Updates a single [CourseStepDone] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<CourseStepDone?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<CourseStepDoneUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<CourseStepDone>(
      id,
      columnValues: columnValues(CourseStepDone.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [CourseStepDone]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CourseStepDone>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<CourseStepDoneUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<CourseStepDoneTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CourseStepDoneTable>? orderBy,
    _is.OrderByListBuilder<CourseStepDoneTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<CourseStepDone>(
      columnValues: columnValues(CourseStepDone.t.updateTable),
      where: where(CourseStepDone.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(CourseStepDone.t),
      orderByList: orderByList?.call(CourseStepDone.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [CourseStepDone]s in the list and returns the deleted rows.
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
  Future<List<CourseStepDone>> delete(
    _is.DatabaseSession session,
    List<CourseStepDone> rows, {
    _is.OrderByBuilder<CourseStepDoneTable>? orderBy,
    _is.OrderByListBuilder<CourseStepDoneTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<CourseStepDone>(
      rows,
      orderBy: orderBy?.call(CourseStepDone.t),
      orderByList: orderByList?.call(CourseStepDone.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [CourseStepDone].
  Future<CourseStepDone> deleteRow(
    _is.DatabaseSession session,
    CourseStepDone row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<CourseStepDone>(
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
  Future<List<CourseStepDone>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<CourseStepDoneTable> where,
    _is.OrderByBuilder<CourseStepDoneTable>? orderBy,
    _is.OrderByListBuilder<CourseStepDoneTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<CourseStepDone>(
      where: where(CourseStepDone.t),
      orderBy: orderBy?.call(CourseStepDone.t),
      orderByList: orderByList?.call(CourseStepDone.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CourseStepDoneTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<CourseStepDone>(
      where: where?.call(CourseStepDone.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [CourseStepDone] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<CourseStepDoneTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<CourseStepDone>(
      where: where(CourseStepDone.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
