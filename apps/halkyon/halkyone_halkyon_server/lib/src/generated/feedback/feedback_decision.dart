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

/// What a published studyset's author decided about a thread of reports and
/// suggestions (FeedbackThread): 'closed', 'reopened', 'hidden', 'shown',
/// 'accepted' or 'declined' (a suggestion). Written in the author's own
/// space, and only the author's count; in a shared space, written in that
/// space, where only its Owner and Editors write (Halkyon's ADR 0044, D46); the latest of each pair (by its id,
/// a UUID v7) stands. Never changed. Synced.
abstract class FeedbackDecision
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  FeedbackDecision._({
    this.id,
    this.spaceId,
    required this.threadId,
    required this.decision,
  });

  factory FeedbackDecision({
    _is.UuidValue? id,
    int? spaceId,
    required _is.UuidValue threadId,
    required String decision,
  }) = _FeedbackDecisionImpl;

  factory FeedbackDecision.fromJson(Map<String, dynamic> jsonSerialization) {
    return FeedbackDecision(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      spaceId: jsonSerialization['spaceId'] as int?,
      threadId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['threadId'],
      ),
      decision: jsonSerialization['decision'] as String,
    );
  }

  static final t = FeedbackDecisionTable();

  static const db = FeedbackDecisionRepository._();

  @override
  _is.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  /// The thread decided on.
  _is.UuidValue threadId;

  /// What was decided.
  String decision;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [FeedbackDecision]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  FeedbackDecision copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    int? spaceId,
    _is.UuidValue? threadId,
    String? decision,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FeedbackDecision',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'threadId': threadId.toJson(),
      'decision': decision,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'FeedbackDecision',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'threadId': threadId.toJson(),
      'decision': decision,
    };
  }

  static FeedbackDecisionInclude include() {
    return FeedbackDecisionInclude._();
  }

  static FeedbackDecisionIncludeList includeList({
    _is.WhereExpressionBuilder<FeedbackDecisionTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FeedbackDecisionTable>? orderBy,
    _is.OrderByListBuilder<FeedbackDecisionTable>? orderByList,
    FeedbackDecisionInclude? include,
  }) {
    return FeedbackDecisionIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FeedbackDecision.t),
      orderByList: orderByList?.call(FeedbackDecision.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FeedbackDecisionImpl extends FeedbackDecision {
  _FeedbackDecisionImpl({
    _is.UuidValue? id,
    int? spaceId,
    required _is.UuidValue threadId,
    required String decision,
  }) : super._(
         id: id,
         spaceId: spaceId,
         threadId: threadId,
         decision: decision,
       );

  /// Returns a shallow copy of this [FeedbackDecision]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  FeedbackDecision copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    _is.UuidValue? threadId,
    String? decision,
  }) {
    return FeedbackDecision(
      id: id is _is.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      threadId: threadId ?? this.threadId,
      decision: decision ?? this.decision,
    );
  }
}

class FeedbackDecisionUpdateTable
    extends _is.UpdateTable<FeedbackDecisionTable> {
  FeedbackDecisionUpdateTable(super.table);

  _is.ColumnValue<int, int> spaceId(int? value) => _is.ColumnValue(
    table.spaceId,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> threadId(_is.UuidValue value) =>
      _is.ColumnValue(
        table.threadId,
        value,
      );

  _is.ColumnValue<String, String> decision(String value) => _is.ColumnValue(
    table.decision,
    value,
  );
}

class FeedbackDecisionTable extends _is.Table<_is.UuidValue?> {
  FeedbackDecisionTable({super.tableRelation})
    : super(tableName: 'feedback_decision') {
    updateTable = FeedbackDecisionUpdateTable(this);
    spaceId = _is.ColumnInt(
      'spaceId',
      this,
    );
    threadId = _is.ColumnUuid(
      'threadId',
      this,
    );
    decision = _is.ColumnString(
      'decision',
      this,
    );
  }

  late final FeedbackDecisionUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _is.ColumnInt spaceId;

  /// The thread decided on.
  late final _is.ColumnUuid threadId;

  /// What was decided.
  late final _is.ColumnString decision;

  @override
  List<_is.Column> get columns => [
    id,
    spaceId,
    threadId,
    decision,
  ];
}

class FeedbackDecisionInclude extends _is.IncludeObject {
  FeedbackDecisionInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<_is.UuidValue?> get table => FeedbackDecision.t;
}

class FeedbackDecisionIncludeList extends _is.IncludeList {
  FeedbackDecisionIncludeList._({
    _is.WhereExpressionBuilder<FeedbackDecisionTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(FeedbackDecision.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => FeedbackDecision.t;
}

class FeedbackDecisionRepository {
  const FeedbackDecisionRepository._();

  /// Returns a list of [FeedbackDecision]s matching the given query parameters.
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
  Future<List<FeedbackDecision>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FeedbackDecisionTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FeedbackDecisionTable>? orderBy,
    _is.OrderByListBuilder<FeedbackDecisionTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<FeedbackDecision>(
      where: where?.call(FeedbackDecision.t),
      orderBy: orderBy?.call(FeedbackDecision.t),
      orderByList: orderByList?.call(FeedbackDecision.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [FeedbackDecision]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `FeedbackDecision.t`.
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
  _ida.Stream<List<FeedbackDecision>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FeedbackDecisionTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FeedbackDecisionTable>? orderBy,
    _is.OrderByListBuilder<FeedbackDecisionTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<FeedbackDecision>(
      where: where?.call(FeedbackDecision.t),
      orderBy: orderBy?.call(FeedbackDecision.t),
      orderByList: orderByList?.call(FeedbackDecision.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [FeedbackDecision] matching the given query parameters.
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
  Future<FeedbackDecision?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FeedbackDecisionTable>? where,
    int? offset,
    _is.OrderByBuilder<FeedbackDecisionTable>? orderBy,
    _is.OrderByListBuilder<FeedbackDecisionTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<FeedbackDecision>(
      where: where?.call(FeedbackDecision.t),
      orderBy: orderBy?.call(FeedbackDecision.t),
      orderByList: orderByList?.call(FeedbackDecision.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [FeedbackDecision] by its [id] or null if no such row exists.
  Future<FeedbackDecision?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<FeedbackDecision>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [FeedbackDecision]s in the list and returns the inserted rows.
  ///
  /// The returned [FeedbackDecision]s will have their `id` fields set.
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
  Future<List<FeedbackDecision>> insert(
    _is.DatabaseSession session,
    List<FeedbackDecision> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<FeedbackDecision>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [FeedbackDecision] and returns the inserted row.
  ///
  /// The returned [FeedbackDecision] will have its `id` field set.
  Future<FeedbackDecision> insertRow(
    _is.DatabaseSession session,
    FeedbackDecision row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<FeedbackDecision>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [FeedbackDecision]s in the list and returns the resulting rows.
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
  /// The returned [FeedbackDecision]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FeedbackDecision>> upsert(
    _is.DatabaseSession session,
    List<FeedbackDecision> rows, {
    required _is.ColumnSelections<FeedbackDecisionTable> conflictColumns,
    _is.ColumnSelections<FeedbackDecisionTable>? updateColumns,
    _is.WhereExpressionBuilder<FeedbackDecisionTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<FeedbackDecision>(
      rows,
      conflictColumns: conflictColumns(FeedbackDecision.t),
      updateColumns: updateColumns?.call(FeedbackDecision.t),
      updateWhere: updateWhere?.call(FeedbackDecision.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [FeedbackDecision] and returns the resulting row.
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
  /// The returned [FeedbackDecision] will have its `id` field set.
  Future<FeedbackDecision?> upsertRow(
    _is.DatabaseSession session,
    FeedbackDecision row, {
    required _is.ColumnSelections<FeedbackDecisionTable> conflictColumns,
    _is.ColumnSelections<FeedbackDecisionTable>? updateColumns,
    _is.WhereExpressionBuilder<FeedbackDecisionTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<FeedbackDecision>(
      row,
      conflictColumns: conflictColumns(FeedbackDecision.t),
      updateColumns: updateColumns?.call(FeedbackDecision.t),
      updateWhere: updateWhere?.call(FeedbackDecision.t),
      transaction: transaction,
    );
  }

  /// Updates all [FeedbackDecision]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FeedbackDecision>> update(
    _is.DatabaseSession session,
    List<FeedbackDecision> rows, {
    _is.ColumnSelections<FeedbackDecisionTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<FeedbackDecision>(
      rows,
      columns: columns?.call(FeedbackDecision.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [FeedbackDecision]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<FeedbackDecision> updateRow(
    _is.DatabaseSession session,
    FeedbackDecision row, {
    _is.ColumnSelections<FeedbackDecisionTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<FeedbackDecision>(
      row,
      columns: columns?.call(FeedbackDecision.t),
      transaction: transaction,
    );
  }

  /// Updates a single [FeedbackDecision] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<FeedbackDecision?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<FeedbackDecisionUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<FeedbackDecision>(
      id,
      columnValues: columnValues(FeedbackDecision.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [FeedbackDecision]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FeedbackDecision>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<FeedbackDecisionUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<FeedbackDecisionTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FeedbackDecisionTable>? orderBy,
    _is.OrderByListBuilder<FeedbackDecisionTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<FeedbackDecision>(
      columnValues: columnValues(FeedbackDecision.t.updateTable),
      where: where(FeedbackDecision.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FeedbackDecision.t),
      orderByList: orderByList?.call(FeedbackDecision.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [FeedbackDecision]s in the list and returns the deleted rows.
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
  Future<List<FeedbackDecision>> delete(
    _is.DatabaseSession session,
    List<FeedbackDecision> rows, {
    _is.OrderByBuilder<FeedbackDecisionTable>? orderBy,
    _is.OrderByListBuilder<FeedbackDecisionTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<FeedbackDecision>(
      rows,
      orderBy: orderBy?.call(FeedbackDecision.t),
      orderByList: orderByList?.call(FeedbackDecision.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [FeedbackDecision].
  Future<FeedbackDecision> deleteRow(
    _is.DatabaseSession session,
    FeedbackDecision row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<FeedbackDecision>(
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
  Future<List<FeedbackDecision>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FeedbackDecisionTable> where,
    _is.OrderByBuilder<FeedbackDecisionTable>? orderBy,
    _is.OrderByListBuilder<FeedbackDecisionTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<FeedbackDecision>(
      where: where(FeedbackDecision.t),
      orderBy: orderBy?.call(FeedbackDecision.t),
      orderByList: orderByList?.call(FeedbackDecision.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FeedbackDecisionTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<FeedbackDecision>(
      where: where?.call(FeedbackDecision.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [FeedbackDecision] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FeedbackDecisionTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<FeedbackDecision>(
      where: where(FeedbackDecision.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
