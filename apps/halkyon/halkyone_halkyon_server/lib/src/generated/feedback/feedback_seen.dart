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

/// When a person last read a thread of reports and suggestions, for their
/// inbox to count what is new. Server only.
abstract class FeedbackSeen
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  FeedbackSeen._({
    this.id,
    required this.authUserId,
    required this.threadId,
    required this.seenAt,
  });

  factory FeedbackSeen({
    int? id,
    required _is.UuidValue authUserId,
    required _is.UuidValue threadId,
    required DateTime seenAt,
  }) = _FeedbackSeenImpl;

  factory FeedbackSeen.fromJson(Map<String, dynamic> jsonSerialization) {
    return FeedbackSeen(
      id: jsonSerialization['id'] as int?,
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      threadId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['threadId'],
      ),
      seenAt: _is.DateTimeJsonExtension.fromJson(jsonSerialization['seenAt']),
    );
  }

  static final t = FeedbackSeenTable();

  static const db = FeedbackSeenRepository._();

  @override
  int? id;

  _is.UuidValue authUserId;

  _is.UuidValue threadId;

  /// When, in UTC.
  DateTime seenAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [FeedbackSeen]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  FeedbackSeen copyWith({
    int? id,
    _is.UuidValue? authUserId,
    _is.UuidValue? threadId,
    DateTime? seenAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FeedbackSeen',
      if (id != null) 'id': id,
      'authUserId': authUserId.toJson(),
      'threadId': threadId.toJson(),
      'seenAt': seenAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static FeedbackSeenInclude include() {
    return FeedbackSeenInclude._();
  }

  static FeedbackSeenIncludeList includeList({
    _is.WhereExpressionBuilder<FeedbackSeenTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FeedbackSeenTable>? orderBy,
    _is.OrderByListBuilder<FeedbackSeenTable>? orderByList,
    FeedbackSeenInclude? include,
  }) {
    return FeedbackSeenIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FeedbackSeen.t),
      orderByList: orderByList?.call(FeedbackSeen.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FeedbackSeenImpl extends FeedbackSeen {
  _FeedbackSeenImpl({
    int? id,
    required _is.UuidValue authUserId,
    required _is.UuidValue threadId,
    required DateTime seenAt,
  }) : super._(
         id: id,
         authUserId: authUserId,
         threadId: threadId,
         seenAt: seenAt,
       );

  /// Returns a shallow copy of this [FeedbackSeen]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  FeedbackSeen copyWith({
    Object? id = _Undefined,
    _is.UuidValue? authUserId,
    _is.UuidValue? threadId,
    DateTime? seenAt,
  }) {
    return FeedbackSeen(
      id: id is int? ? id : this.id,
      authUserId: authUserId ?? this.authUserId,
      threadId: threadId ?? this.threadId,
      seenAt: seenAt ?? this.seenAt,
    );
  }
}

class FeedbackSeenUpdateTable extends _is.UpdateTable<FeedbackSeenTable> {
  FeedbackSeenUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> threadId(_is.UuidValue value) =>
      _is.ColumnValue(
        table.threadId,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> seenAt(DateTime value) => _is.ColumnValue(
    table.seenAt,
    value,
  );
}

class FeedbackSeenTable extends _is.Table<int?> {
  FeedbackSeenTable({super.tableRelation}) : super(tableName: 'feedback_seen') {
    updateTable = FeedbackSeenUpdateTable(this);
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    threadId = _is.ColumnUuid(
      'threadId',
      this,
    );
    seenAt = _is.ColumnDateTime(
      'seenAt',
      this,
    );
  }

  late final FeedbackSeenUpdateTable updateTable;

  late final _is.ColumnUuid authUserId;

  late final _is.ColumnUuid threadId;

  /// When, in UTC.
  late final _is.ColumnDateTime seenAt;

  @override
  List<_is.Column> get columns => [
    id,
    authUserId,
    threadId,
    seenAt,
  ];
}

class FeedbackSeenInclude extends _is.IncludeObject {
  FeedbackSeenInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => FeedbackSeen.t;
}

class FeedbackSeenIncludeList extends _is.IncludeList {
  FeedbackSeenIncludeList._({
    _is.WhereExpressionBuilder<FeedbackSeenTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(FeedbackSeen.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => FeedbackSeen.t;
}

class FeedbackSeenRepository {
  const FeedbackSeenRepository._();

  /// Returns a list of [FeedbackSeen]s matching the given query parameters.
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
  Future<List<FeedbackSeen>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FeedbackSeenTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FeedbackSeenTable>? orderBy,
    _is.OrderByListBuilder<FeedbackSeenTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<FeedbackSeen>(
      where: where?.call(FeedbackSeen.t),
      orderBy: orderBy?.call(FeedbackSeen.t),
      orderByList: orderByList?.call(FeedbackSeen.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [FeedbackSeen]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `FeedbackSeen.t`.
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
  _ida.Stream<List<FeedbackSeen>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FeedbackSeenTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FeedbackSeenTable>? orderBy,
    _is.OrderByListBuilder<FeedbackSeenTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<FeedbackSeen>(
      where: where?.call(FeedbackSeen.t),
      orderBy: orderBy?.call(FeedbackSeen.t),
      orderByList: orderByList?.call(FeedbackSeen.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [FeedbackSeen] matching the given query parameters.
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
  Future<FeedbackSeen?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FeedbackSeenTable>? where,
    int? offset,
    _is.OrderByBuilder<FeedbackSeenTable>? orderBy,
    _is.OrderByListBuilder<FeedbackSeenTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<FeedbackSeen>(
      where: where?.call(FeedbackSeen.t),
      orderBy: orderBy?.call(FeedbackSeen.t),
      orderByList: orderByList?.call(FeedbackSeen.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [FeedbackSeen] by its [id] or null if no such row exists.
  Future<FeedbackSeen?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<FeedbackSeen>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [FeedbackSeen]s in the list and returns the inserted rows.
  ///
  /// The returned [FeedbackSeen]s will have their `id` fields set.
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
  Future<List<FeedbackSeen>> insert(
    _is.DatabaseSession session,
    List<FeedbackSeen> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<FeedbackSeen>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [FeedbackSeen] and returns the inserted row.
  ///
  /// The returned [FeedbackSeen] will have its `id` field set.
  Future<FeedbackSeen> insertRow(
    _is.DatabaseSession session,
    FeedbackSeen row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<FeedbackSeen>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [FeedbackSeen]s in the list and returns the resulting rows.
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
  /// The returned [FeedbackSeen]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FeedbackSeen>> upsert(
    _is.DatabaseSession session,
    List<FeedbackSeen> rows, {
    required _is.ColumnSelections<FeedbackSeenTable> conflictColumns,
    _is.ColumnSelections<FeedbackSeenTable>? updateColumns,
    _is.WhereExpressionBuilder<FeedbackSeenTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<FeedbackSeen>(
      rows,
      conflictColumns: conflictColumns(FeedbackSeen.t),
      updateColumns: updateColumns?.call(FeedbackSeen.t),
      updateWhere: updateWhere?.call(FeedbackSeen.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [FeedbackSeen] and returns the resulting row.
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
  /// The returned [FeedbackSeen] will have its `id` field set.
  Future<FeedbackSeen?> upsertRow(
    _is.DatabaseSession session,
    FeedbackSeen row, {
    required _is.ColumnSelections<FeedbackSeenTable> conflictColumns,
    _is.ColumnSelections<FeedbackSeenTable>? updateColumns,
    _is.WhereExpressionBuilder<FeedbackSeenTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<FeedbackSeen>(
      row,
      conflictColumns: conflictColumns(FeedbackSeen.t),
      updateColumns: updateColumns?.call(FeedbackSeen.t),
      updateWhere: updateWhere?.call(FeedbackSeen.t),
      transaction: transaction,
    );
  }

  /// Updates all [FeedbackSeen]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FeedbackSeen>> update(
    _is.DatabaseSession session,
    List<FeedbackSeen> rows, {
    _is.ColumnSelections<FeedbackSeenTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<FeedbackSeen>(
      rows,
      columns: columns?.call(FeedbackSeen.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [FeedbackSeen]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<FeedbackSeen> updateRow(
    _is.DatabaseSession session,
    FeedbackSeen row, {
    _is.ColumnSelections<FeedbackSeenTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<FeedbackSeen>(
      row,
      columns: columns?.call(FeedbackSeen.t),
      transaction: transaction,
    );
  }

  /// Updates a single [FeedbackSeen] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<FeedbackSeen?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<FeedbackSeenUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<FeedbackSeen>(
      id,
      columnValues: columnValues(FeedbackSeen.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [FeedbackSeen]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FeedbackSeen>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<FeedbackSeenUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<FeedbackSeenTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FeedbackSeenTable>? orderBy,
    _is.OrderByListBuilder<FeedbackSeenTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<FeedbackSeen>(
      columnValues: columnValues(FeedbackSeen.t.updateTable),
      where: where(FeedbackSeen.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FeedbackSeen.t),
      orderByList: orderByList?.call(FeedbackSeen.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [FeedbackSeen]s in the list and returns the deleted rows.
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
  Future<List<FeedbackSeen>> delete(
    _is.DatabaseSession session,
    List<FeedbackSeen> rows, {
    _is.OrderByBuilder<FeedbackSeenTable>? orderBy,
    _is.OrderByListBuilder<FeedbackSeenTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<FeedbackSeen>(
      rows,
      orderBy: orderBy?.call(FeedbackSeen.t),
      orderByList: orderByList?.call(FeedbackSeen.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [FeedbackSeen].
  Future<FeedbackSeen> deleteRow(
    _is.DatabaseSession session,
    FeedbackSeen row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<FeedbackSeen>(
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
  Future<List<FeedbackSeen>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FeedbackSeenTable> where,
    _is.OrderByBuilder<FeedbackSeenTable>? orderBy,
    _is.OrderByListBuilder<FeedbackSeenTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<FeedbackSeen>(
      where: where(FeedbackSeen.t),
      orderBy: orderBy?.call(FeedbackSeen.t),
      orderByList: orderByList?.call(FeedbackSeen.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FeedbackSeenTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<FeedbackSeen>(
      where: where?.call(FeedbackSeen.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [FeedbackSeen] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FeedbackSeenTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<FeedbackSeen>(
      where: where(FeedbackSeen.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
