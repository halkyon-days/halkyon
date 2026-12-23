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

/// When a person last read a discussion, for their inbox to say what is new.
/// Server only.
abstract class DiscussionSeen
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  DiscussionSeen._({
    this.id,
    required this.authUserId,
    required this.questionId,
    required this.seenAt,
  });

  factory DiscussionSeen({
    int? id,
    required _is.UuidValue authUserId,
    required _is.UuidValue questionId,
    required DateTime seenAt,
  }) = _DiscussionSeenImpl;

  factory DiscussionSeen.fromJson(Map<String, dynamic> jsonSerialization) {
    return DiscussionSeen(
      id: jsonSerialization['id'] as int?,
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      questionId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['questionId'],
      ),
      seenAt: _is.DateTimeJsonExtension.fromJson(jsonSerialization['seenAt']),
    );
  }

  static final t = DiscussionSeenTable();

  static const db = DiscussionSeenRepository._();

  @override
  int? id;

  _is.UuidValue authUserId;

  /// The question; the row goes with it.
  _is.UuidValue questionId;

  /// When, in UTC.
  DateTime seenAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [DiscussionSeen]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  DiscussionSeen copyWith({
    int? id,
    _is.UuidValue? authUserId,
    _is.UuidValue? questionId,
    DateTime? seenAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'DiscussionSeen',
      if (id != null) 'id': id,
      'authUserId': authUserId.toJson(),
      'questionId': questionId.toJson(),
      'seenAt': seenAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static DiscussionSeenInclude include() {
    return DiscussionSeenInclude._();
  }

  static DiscussionSeenIncludeList includeList({
    _is.WhereExpressionBuilder<DiscussionSeenTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DiscussionSeenTable>? orderBy,
    _is.OrderByListBuilder<DiscussionSeenTable>? orderByList,
    DiscussionSeenInclude? include,
  }) {
    return DiscussionSeenIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(DiscussionSeen.t),
      orderByList: orderByList?.call(DiscussionSeen.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _DiscussionSeenImpl extends DiscussionSeen {
  _DiscussionSeenImpl({
    int? id,
    required _is.UuidValue authUserId,
    required _is.UuidValue questionId,
    required DateTime seenAt,
  }) : super._(
         id: id,
         authUserId: authUserId,
         questionId: questionId,
         seenAt: seenAt,
       );

  /// Returns a shallow copy of this [DiscussionSeen]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  DiscussionSeen copyWith({
    Object? id = _Undefined,
    _is.UuidValue? authUserId,
    _is.UuidValue? questionId,
    DateTime? seenAt,
  }) {
    return DiscussionSeen(
      id: id is int? ? id : this.id,
      authUserId: authUserId ?? this.authUserId,
      questionId: questionId ?? this.questionId,
      seenAt: seenAt ?? this.seenAt,
    );
  }
}

class DiscussionSeenUpdateTable extends _is.UpdateTable<DiscussionSeenTable> {
  DiscussionSeenUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> questionId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.questionId,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> seenAt(DateTime value) => _is.ColumnValue(
    table.seenAt,
    value,
  );
}

class DiscussionSeenTable extends _is.Table<int?> {
  DiscussionSeenTable({super.tableRelation})
    : super(tableName: 'discussion_seen') {
    updateTable = DiscussionSeenUpdateTable(this);
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    questionId = _is.ColumnUuid(
      'questionId',
      this,
    );
    seenAt = _is.ColumnDateTime(
      'seenAt',
      this,
    );
  }

  late final DiscussionSeenUpdateTable updateTable;

  late final _is.ColumnUuid authUserId;

  /// The question; the row goes with it.
  late final _is.ColumnUuid questionId;

  /// When, in UTC.
  late final _is.ColumnDateTime seenAt;

  @override
  List<_is.Column> get columns => [
    id,
    authUserId,
    questionId,
    seenAt,
  ];
}

class DiscussionSeenInclude extends _is.IncludeObject {
  DiscussionSeenInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => DiscussionSeen.t;
}

class DiscussionSeenIncludeList extends _is.IncludeList {
  DiscussionSeenIncludeList._({
    _is.WhereExpressionBuilder<DiscussionSeenTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(DiscussionSeen.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => DiscussionSeen.t;
}

class DiscussionSeenRepository {
  const DiscussionSeenRepository._();

  /// Returns a list of [DiscussionSeen]s matching the given query parameters.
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
  Future<List<DiscussionSeen>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DiscussionSeenTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DiscussionSeenTable>? orderBy,
    _is.OrderByListBuilder<DiscussionSeenTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<DiscussionSeen>(
      where: where?.call(DiscussionSeen.t),
      orderBy: orderBy?.call(DiscussionSeen.t),
      orderByList: orderByList?.call(DiscussionSeen.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [DiscussionSeen]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `DiscussionSeen.t`.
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
  _ida.Stream<List<DiscussionSeen>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DiscussionSeenTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DiscussionSeenTable>? orderBy,
    _is.OrderByListBuilder<DiscussionSeenTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<DiscussionSeen>(
      where: where?.call(DiscussionSeen.t),
      orderBy: orderBy?.call(DiscussionSeen.t),
      orderByList: orderByList?.call(DiscussionSeen.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [DiscussionSeen] matching the given query parameters.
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
  Future<DiscussionSeen?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DiscussionSeenTable>? where,
    int? offset,
    _is.OrderByBuilder<DiscussionSeenTable>? orderBy,
    _is.OrderByListBuilder<DiscussionSeenTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<DiscussionSeen>(
      where: where?.call(DiscussionSeen.t),
      orderBy: orderBy?.call(DiscussionSeen.t),
      orderByList: orderByList?.call(DiscussionSeen.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [DiscussionSeen] by its [id] or null if no such row exists.
  Future<DiscussionSeen?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<DiscussionSeen>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [DiscussionSeen]s in the list and returns the inserted rows.
  ///
  /// The returned [DiscussionSeen]s will have their `id` fields set.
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
  Future<List<DiscussionSeen>> insert(
    _is.DatabaseSession session,
    List<DiscussionSeen> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<DiscussionSeen>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [DiscussionSeen] and returns the inserted row.
  ///
  /// The returned [DiscussionSeen] will have its `id` field set.
  Future<DiscussionSeen> insertRow(
    _is.DatabaseSession session,
    DiscussionSeen row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<DiscussionSeen>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [DiscussionSeen]s in the list and returns the resulting rows.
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
  /// The returned [DiscussionSeen]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<DiscussionSeen>> upsert(
    _is.DatabaseSession session,
    List<DiscussionSeen> rows, {
    required _is.ColumnSelections<DiscussionSeenTable> conflictColumns,
    _is.ColumnSelections<DiscussionSeenTable>? updateColumns,
    _is.WhereExpressionBuilder<DiscussionSeenTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<DiscussionSeen>(
      rows,
      conflictColumns: conflictColumns(DiscussionSeen.t),
      updateColumns: updateColumns?.call(DiscussionSeen.t),
      updateWhere: updateWhere?.call(DiscussionSeen.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [DiscussionSeen] and returns the resulting row.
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
  /// The returned [DiscussionSeen] will have its `id` field set.
  Future<DiscussionSeen?> upsertRow(
    _is.DatabaseSession session,
    DiscussionSeen row, {
    required _is.ColumnSelections<DiscussionSeenTable> conflictColumns,
    _is.ColumnSelections<DiscussionSeenTable>? updateColumns,
    _is.WhereExpressionBuilder<DiscussionSeenTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<DiscussionSeen>(
      row,
      conflictColumns: conflictColumns(DiscussionSeen.t),
      updateColumns: updateColumns?.call(DiscussionSeen.t),
      updateWhere: updateWhere?.call(DiscussionSeen.t),
      transaction: transaction,
    );
  }

  /// Updates all [DiscussionSeen]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<DiscussionSeen>> update(
    _is.DatabaseSession session,
    List<DiscussionSeen> rows, {
    _is.ColumnSelections<DiscussionSeenTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<DiscussionSeen>(
      rows,
      columns: columns?.call(DiscussionSeen.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [DiscussionSeen]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<DiscussionSeen> updateRow(
    _is.DatabaseSession session,
    DiscussionSeen row, {
    _is.ColumnSelections<DiscussionSeenTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<DiscussionSeen>(
      row,
      columns: columns?.call(DiscussionSeen.t),
      transaction: transaction,
    );
  }

  /// Updates a single [DiscussionSeen] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<DiscussionSeen?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<DiscussionSeenUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<DiscussionSeen>(
      id,
      columnValues: columnValues(DiscussionSeen.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [DiscussionSeen]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<DiscussionSeen>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<DiscussionSeenUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<DiscussionSeenTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DiscussionSeenTable>? orderBy,
    _is.OrderByListBuilder<DiscussionSeenTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<DiscussionSeen>(
      columnValues: columnValues(DiscussionSeen.t.updateTable),
      where: where(DiscussionSeen.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(DiscussionSeen.t),
      orderByList: orderByList?.call(DiscussionSeen.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [DiscussionSeen]s in the list and returns the deleted rows.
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
  Future<List<DiscussionSeen>> delete(
    _is.DatabaseSession session,
    List<DiscussionSeen> rows, {
    _is.OrderByBuilder<DiscussionSeenTable>? orderBy,
    _is.OrderByListBuilder<DiscussionSeenTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<DiscussionSeen>(
      rows,
      orderBy: orderBy?.call(DiscussionSeen.t),
      orderByList: orderByList?.call(DiscussionSeen.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [DiscussionSeen].
  Future<DiscussionSeen> deleteRow(
    _is.DatabaseSession session,
    DiscussionSeen row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<DiscussionSeen>(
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
  Future<List<DiscussionSeen>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<DiscussionSeenTable> where,
    _is.OrderByBuilder<DiscussionSeenTable>? orderBy,
    _is.OrderByListBuilder<DiscussionSeenTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<DiscussionSeen>(
      where: where(DiscussionSeen.t),
      orderBy: orderBy?.call(DiscussionSeen.t),
      orderByList: orderByList?.call(DiscussionSeen.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DiscussionSeenTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<DiscussionSeen>(
      where: where?.call(DiscussionSeen.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [DiscussionSeen] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<DiscussionSeenTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<DiscussionSeen>(
      where: where(DiscussionSeen.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
