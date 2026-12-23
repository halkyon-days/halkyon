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

import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'package:serverpod_database/serverpod_database.dart' as _isd;

/// The person's mark that a course is archived (Halkyon's ADR 0079, A6): theirs
/// alone, in their own space, whoever else follows the course. One row a mark,
/// deleted when it leaves the archive. Synced.
abstract class CourseArchived
    implements _isd.TableRow<_isc.UuidValue?>, _isc.ProtocolSerialization {
  CourseArchived._({
    this.id,
    this.spaceId,
    required this.courseId,
    required this.archivedAt,
  });

  factory CourseArchived({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue courseId,
    required DateTime archivedAt,
  }) = _CourseArchivedImpl;

  factory CourseArchived.fromJson(Map<String, dynamic> jsonSerialization) {
    return CourseArchived(
      id: jsonSerialization['id'] == null
          ? null
          : _isc.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      spaceId: jsonSerialization['spaceId'] as int?,
      courseId: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['courseId'],
      ),
      archivedAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['archivedAt'],
      ),
    );
  }

  static final t = CourseArchivedTable();

  static const db = CourseArchivedRepository._();

  @override
  _isc.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  /// The course.
  _isc.UuidValue courseId;

  /// When it was archived, in UTC. Two devices archiving at once make two rows:
  /// the latest counts.
  DateTime archivedAt;

  @override
  _isd.Table<_isc.UuidValue?> get table => t;

  /// Returns a shallow copy of this [CourseArchived]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  CourseArchived copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    int? spaceId,
    _isc.UuidValue? courseId,
    DateTime? archivedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'CourseArchived',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'courseId': courseId.toJson(),
      'archivedAt': archivedAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'CourseArchived',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'courseId': courseId.toJson(),
      'archivedAt': archivedAt.toJson(),
    };
  }

  static CourseArchivedInclude include() {
    return CourseArchivedInclude._();
  }

  static CourseArchivedIncludeList includeList({
    _isd.WhereExpressionBuilder<CourseArchivedTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<CourseArchivedTable>? orderBy,
    _isd.OrderByListBuilder<CourseArchivedTable>? orderByList,
    CourseArchivedInclude? include,
  }) {
    return CourseArchivedIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(CourseArchived.t),
      orderByList: orderByList?.call(CourseArchived.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _CourseArchivedImpl extends CourseArchived {
  _CourseArchivedImpl({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue courseId,
    required DateTime archivedAt,
  }) : super._(
         id: id,
         spaceId: spaceId,
         courseId: courseId,
         archivedAt: archivedAt,
       );

  /// Returns a shallow copy of this [CourseArchived]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  CourseArchived copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    _isc.UuidValue? courseId,
    DateTime? archivedAt,
  }) {
    return CourseArchived(
      id: id is _isc.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      courseId: courseId ?? this.courseId,
      archivedAt: archivedAt ?? this.archivedAt,
    );
  }
}

class CourseArchivedUpdateTable extends _isd.UpdateTable<CourseArchivedTable> {
  CourseArchivedUpdateTable(super.table);

  _isd.ColumnValue<int, int> spaceId(int? value) => _isd.ColumnValue(
    table.spaceId,
    value,
  );

  _isd.ColumnValue<_isc.UuidValue, _isc.UuidValue> courseId(
    _isc.UuidValue value,
  ) => _isd.ColumnValue(
    table.courseId,
    value,
  );

  _isd.ColumnValue<DateTime, DateTime> archivedAt(DateTime value) =>
      _isd.ColumnValue(
        table.archivedAt,
        value,
      );
}

class CourseArchivedTable extends _isd.Table<_isc.UuidValue?> {
  CourseArchivedTable({super.tableRelation})
    : super(tableName: 'course_archived') {
    updateTable = CourseArchivedUpdateTable(this);
    spaceId = _isd.ColumnInt(
      'spaceId',
      this,
    );
    courseId = _isd.ColumnUuid(
      'courseId',
      this,
    );
    archivedAt = _isd.ColumnDateTime(
      'archivedAt',
      this,
    );
  }

  late final CourseArchivedUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _isd.ColumnInt spaceId;

  /// The course.
  late final _isd.ColumnUuid courseId;

  /// When it was archived, in UTC. Two devices archiving at once make two rows:
  /// the latest counts.
  late final _isd.ColumnDateTime archivedAt;

  @override
  List<_isd.Column> get columns => [
    id,
    spaceId,
    courseId,
    archivedAt,
  ];
}

class CourseArchivedInclude extends _isd.IncludeObject {
  CourseArchivedInclude._();

  @override
  Map<String, _isd.Include?> get includes => {};

  @override
  _isd.Table<_isc.UuidValue?> get table => CourseArchived.t;
}

class CourseArchivedIncludeList extends _isd.IncludeList {
  CourseArchivedIncludeList._({
    _isd.WhereExpressionBuilder<CourseArchivedTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(CourseArchived.t);
  }

  @override
  Map<String, _isd.Include?> get includes => include?.includes ?? {};

  @override
  _isd.Table<_isc.UuidValue?> get table => CourseArchived.t;
}

class CourseArchivedRepository {
  const CourseArchivedRepository._();

  /// Returns a list of [CourseArchived]s matching the given query parameters.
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
  Future<List<CourseArchived>> find(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<CourseArchivedTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<CourseArchivedTable>? orderBy,
    _isd.OrderByListBuilder<CourseArchivedTable>? orderByList,
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<CourseArchived>(
      where: where?.call(CourseArchived.t),
      orderBy: orderBy?.call(CourseArchived.t),
      orderByList: orderByList?.call(CourseArchived.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [CourseArchived]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `CourseArchived.t`.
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
  _ida.Stream<List<CourseArchived>> watch(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<CourseArchivedTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<CourseArchivedTable>? orderBy,
    _isd.OrderByListBuilder<CourseArchivedTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_isd.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<CourseArchived>(
      where: where?.call(CourseArchived.t),
      orderBy: orderBy?.call(CourseArchived.t),
      orderByList: orderByList?.call(CourseArchived.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [CourseArchived] matching the given query parameters.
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
  Future<CourseArchived?> findFirstRow(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<CourseArchivedTable>? where,
    int? offset,
    _isd.OrderByBuilder<CourseArchivedTable>? orderBy,
    _isd.OrderByListBuilder<CourseArchivedTable>? orderByList,
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<CourseArchived>(
      where: where?.call(CourseArchived.t),
      orderBy: orderBy?.call(CourseArchived.t),
      orderByList: orderByList?.call(CourseArchived.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [CourseArchived] by its [id] or null if no such row exists.
  Future<CourseArchived?> findById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<CourseArchived>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [CourseArchived]s in the list and returns the inserted rows.
  ///
  /// The returned [CourseArchived]s will have their `id` fields set.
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
  Future<List<CourseArchived>> insert(
    _isd.DatabaseSession session,
    List<CourseArchived> rows, {
    _isd.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<CourseArchived>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [CourseArchived] and returns the inserted row.
  ///
  /// The returned [CourseArchived] will have its `id` field set.
  Future<CourseArchived> insertRow(
    _isd.DatabaseSession session,
    CourseArchived row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.insertRow<CourseArchived>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [CourseArchived]s in the list and returns the resulting rows.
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
  /// The returned [CourseArchived]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CourseArchived>> upsert(
    _isd.DatabaseSession session,
    List<CourseArchived> rows, {
    required _isd.ColumnSelections<CourseArchivedTable> conflictColumns,
    _isd.ColumnSelections<CourseArchivedTable>? updateColumns,
    _isd.WhereExpressionBuilder<CourseArchivedTable>? updateWhere,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<CourseArchived>(
      rows,
      conflictColumns: conflictColumns(CourseArchived.t),
      updateColumns: updateColumns?.call(CourseArchived.t),
      updateWhere: updateWhere?.call(CourseArchived.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [CourseArchived] and returns the resulting row.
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
  /// The returned [CourseArchived] will have its `id` field set.
  Future<CourseArchived?> upsertRow(
    _isd.DatabaseSession session,
    CourseArchived row, {
    required _isd.ColumnSelections<CourseArchivedTable> conflictColumns,
    _isd.ColumnSelections<CourseArchivedTable>? updateColumns,
    _isd.WhereExpressionBuilder<CourseArchivedTable>? updateWhere,
    _isd.Transaction? transaction,
  }) async {
    return session.db.upsertRow<CourseArchived>(
      row,
      conflictColumns: conflictColumns(CourseArchived.t),
      updateColumns: updateColumns?.call(CourseArchived.t),
      updateWhere: updateWhere?.call(CourseArchived.t),
      transaction: transaction,
    );
  }

  /// Updates all [CourseArchived]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CourseArchived>> update(
    _isd.DatabaseSession session,
    List<CourseArchived> rows, {
    _isd.ColumnSelections<CourseArchivedTable>? columns,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<CourseArchived>(
      rows,
      columns: columns?.call(CourseArchived.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [CourseArchived]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<CourseArchived> updateRow(
    _isd.DatabaseSession session,
    CourseArchived row, {
    _isd.ColumnSelections<CourseArchivedTable>? columns,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateRow<CourseArchived>(
      row,
      columns: columns?.call(CourseArchived.t),
      transaction: transaction,
    );
  }

  /// Updates a single [CourseArchived] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<CourseArchived?> updateById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    required _isd.ColumnValueListBuilder<CourseArchivedUpdateTable>
    columnValues,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateById<CourseArchived>(
      id,
      columnValues: columnValues(CourseArchived.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [CourseArchived]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CourseArchived>> updateWhere(
    _isd.DatabaseSession session, {
    required _isd.ColumnValueListBuilder<CourseArchivedUpdateTable>
    columnValues,
    required _isd.WhereExpressionBuilder<CourseArchivedTable> where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<CourseArchivedTable>? orderBy,
    _isd.OrderByListBuilder<CourseArchivedTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<CourseArchived>(
      columnValues: columnValues(CourseArchived.t.updateTable),
      where: where(CourseArchived.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(CourseArchived.t),
      orderByList: orderByList?.call(CourseArchived.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [CourseArchived]s in the list and returns the deleted rows.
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
  Future<List<CourseArchived>> delete(
    _isd.DatabaseSession session,
    List<CourseArchived> rows, {
    _isd.OrderByBuilder<CourseArchivedTable>? orderBy,
    _isd.OrderByListBuilder<CourseArchivedTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<CourseArchived>(
      rows,
      orderBy: orderBy?.call(CourseArchived.t),
      orderByList: orderByList?.call(CourseArchived.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [CourseArchived].
  Future<CourseArchived> deleteRow(
    _isd.DatabaseSession session,
    CourseArchived row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.deleteRow<CourseArchived>(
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
  Future<List<CourseArchived>> deleteWhere(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<CourseArchivedTable> where,
    _isd.OrderByBuilder<CourseArchivedTable>? orderBy,
    _isd.OrderByListBuilder<CourseArchivedTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<CourseArchived>(
      where: where(CourseArchived.t),
      orderBy: orderBy?.call(CourseArchived.t),
      orderByList: orderByList?.call(CourseArchived.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<CourseArchivedTable>? where,
    int? limit,
    _isd.Transaction? transaction,
  }) async {
    return session.db.count<CourseArchived>(
      where: where?.call(CourseArchived.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [CourseArchived] rows matching the [where] expression.
  Future<void> lockRows(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<CourseArchivedTable> where,
    required _isd.LockMode lockMode,
    required _isd.Transaction transaction,
    _isd.LockBehavior lockBehavior = _isd.LockBehavior.wait,
  }) async {
    return session.db.lockRows<CourseArchived>(
      where: where(CourseArchived.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
