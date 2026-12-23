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

/// What one person used of one assistant on one UTC day (Halkyon Learn's
/// ADR 0021, D3, point 8, D41 and D42): never what they asked, nor the
/// answer. Kept 3 months, deleted with the person. Kept by the register
/// alone.
abstract class AssistantFigures
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  AssistantFigures._({
    this.id,
    required this.authUserId,
    required this.assistant,
    required this.day,
    required this.requests,
    required this.inputTokens,
    required this.outputTokens,
    required this.costMicros,
  });

  factory AssistantFigures({
    int? id,
    required _is.UuidValue authUserId,
    required String assistant,
    required DateTime day,
    required int requests,
    required int inputTokens,
    required int outputTokens,
    required int costMicros,
  }) = _AssistantFiguresImpl;

  factory AssistantFigures.fromJson(Map<String, dynamic> jsonSerialization) {
    return AssistantFigures(
      id: jsonSerialization['id'] as int?,
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      assistant: jsonSerialization['assistant'] as String,
      day: _is.DateTimeJsonExtension.fromJson(jsonSerialization['day']),
      requests: jsonSerialization['requests'] as int,
      inputTokens: jsonSerialization['inputTokens'] as int,
      outputTokens: jsonSerialization['outputTokens'] as int,
      costMicros: jsonSerialization['costMicros'] as int,
    );
  }

  static final t = AssistantFiguresTable();

  static const db = AssistantFiguresRepository._();

  @override
  int? id;

  /// The person: their ID (deleted with them, `deletePerson`).
  _is.UuidValue authUserId;

  /// The assistant's ID.
  String assistant;

  /// The UTC day, at its midnight.
  DateTime day;

  /// The requests forwarded.
  int requests;

  /// The input tokens the provider counted.
  int inputTokens;

  /// The output tokens the provider counted, thinking included.
  int outputTokens;

  /// What it cost at the prices of the time, in millionths of the
  /// currency; 0 where the assistant had no prices.
  int costMicros;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [AssistantFigures]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  AssistantFigures copyWith({
    int? id,
    _is.UuidValue? authUserId,
    String? assistant,
    DateTime? day,
    int? requests,
    int? inputTokens,
    int? outputTokens,
    int? costMicros,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.AssistantFigures',
      if (id != null) 'id': id,
      'authUserId': authUserId.toJson(),
      'assistant': assistant,
      'day': day.toJson(),
      'requests': requests,
      'inputTokens': inputTokens,
      'outputTokens': outputTokens,
      'costMicros': costMicros,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static AssistantFiguresInclude include() {
    return AssistantFiguresInclude._();
  }

  static AssistantFiguresIncludeList includeList({
    _is.WhereExpressionBuilder<AssistantFiguresTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AssistantFiguresTable>? orderBy,
    _is.OrderByListBuilder<AssistantFiguresTable>? orderByList,
    AssistantFiguresInclude? include,
  }) {
    return AssistantFiguresIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(AssistantFigures.t),
      orderByList: orderByList?.call(AssistantFigures.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AssistantFiguresImpl extends AssistantFigures {
  _AssistantFiguresImpl({
    int? id,
    required _is.UuidValue authUserId,
    required String assistant,
    required DateTime day,
    required int requests,
    required int inputTokens,
    required int outputTokens,
    required int costMicros,
  }) : super._(
         id: id,
         authUserId: authUserId,
         assistant: assistant,
         day: day,
         requests: requests,
         inputTokens: inputTokens,
         outputTokens: outputTokens,
         costMicros: costMicros,
       );

  /// Returns a shallow copy of this [AssistantFigures]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  AssistantFigures copyWith({
    Object? id = _Undefined,
    _is.UuidValue? authUserId,
    String? assistant,
    DateTime? day,
    int? requests,
    int? inputTokens,
    int? outputTokens,
    int? costMicros,
  }) {
    return AssistantFigures(
      id: id is int? ? id : this.id,
      authUserId: authUserId ?? this.authUserId,
      assistant: assistant ?? this.assistant,
      day: day ?? this.day,
      requests: requests ?? this.requests,
      inputTokens: inputTokens ?? this.inputTokens,
      outputTokens: outputTokens ?? this.outputTokens,
      costMicros: costMicros ?? this.costMicros,
    );
  }
}

class AssistantFiguresUpdateTable
    extends _is.UpdateTable<AssistantFiguresTable> {
  AssistantFiguresUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<String, String> assistant(String value) => _is.ColumnValue(
    table.assistant,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> day(DateTime value) => _is.ColumnValue(
    table.day,
    value,
  );

  _is.ColumnValue<int, int> requests(int value) => _is.ColumnValue(
    table.requests,
    value,
  );

  _is.ColumnValue<int, int> inputTokens(int value) => _is.ColumnValue(
    table.inputTokens,
    value,
  );

  _is.ColumnValue<int, int> outputTokens(int value) => _is.ColumnValue(
    table.outputTokens,
    value,
  );

  _is.ColumnValue<int, int> costMicros(int value) => _is.ColumnValue(
    table.costMicros,
    value,
  );
}

class AssistantFiguresTable extends _is.Table<int?> {
  AssistantFiguresTable({super.tableRelation})
    : super(tableName: 'assistant_figures') {
    updateTable = AssistantFiguresUpdateTable(this);
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    assistant = _is.ColumnString(
      'assistant',
      this,
    );
    day = _is.ColumnDateTime(
      'day',
      this,
    );
    requests = _is.ColumnInt(
      'requests',
      this,
    );
    inputTokens = _is.ColumnInt(
      'inputTokens',
      this,
    );
    outputTokens = _is.ColumnInt(
      'outputTokens',
      this,
    );
    costMicros = _is.ColumnInt(
      'costMicros',
      this,
    );
  }

  late final AssistantFiguresUpdateTable updateTable;

  /// The person: their ID (deleted with them, `deletePerson`).
  late final _is.ColumnUuid authUserId;

  /// The assistant's ID.
  late final _is.ColumnString assistant;

  /// The UTC day, at its midnight.
  late final _is.ColumnDateTime day;

  /// The requests forwarded.
  late final _is.ColumnInt requests;

  /// The input tokens the provider counted.
  late final _is.ColumnInt inputTokens;

  /// The output tokens the provider counted, thinking included.
  late final _is.ColumnInt outputTokens;

  /// What it cost at the prices of the time, in millionths of the
  /// currency; 0 where the assistant had no prices.
  late final _is.ColumnInt costMicros;

  @override
  List<_is.Column> get columns => [
    id,
    authUserId,
    assistant,
    day,
    requests,
    inputTokens,
    outputTokens,
    costMicros,
  ];
}

class AssistantFiguresInclude extends _is.IncludeObject {
  AssistantFiguresInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => AssistantFigures.t;
}

class AssistantFiguresIncludeList extends _is.IncludeList {
  AssistantFiguresIncludeList._({
    _is.WhereExpressionBuilder<AssistantFiguresTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(AssistantFigures.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => AssistantFigures.t;
}

class AssistantFiguresRepository {
  const AssistantFiguresRepository._();

  /// Returns a list of [AssistantFigures]s matching the given query parameters.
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
  Future<List<AssistantFigures>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AssistantFiguresTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AssistantFiguresTable>? orderBy,
    _is.OrderByListBuilder<AssistantFiguresTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<AssistantFigures>(
      where: where?.call(AssistantFigures.t),
      orderBy: orderBy?.call(AssistantFigures.t),
      orderByList: orderByList?.call(AssistantFigures.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [AssistantFigures]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `AssistantFigures.t`.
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
  _ida.Stream<List<AssistantFigures>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AssistantFiguresTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AssistantFiguresTable>? orderBy,
    _is.OrderByListBuilder<AssistantFiguresTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<AssistantFigures>(
      where: where?.call(AssistantFigures.t),
      orderBy: orderBy?.call(AssistantFigures.t),
      orderByList: orderByList?.call(AssistantFigures.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [AssistantFigures] matching the given query parameters.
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
  Future<AssistantFigures?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AssistantFiguresTable>? where,
    int? offset,
    _is.OrderByBuilder<AssistantFiguresTable>? orderBy,
    _is.OrderByListBuilder<AssistantFiguresTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<AssistantFigures>(
      where: where?.call(AssistantFigures.t),
      orderBy: orderBy?.call(AssistantFigures.t),
      orderByList: orderByList?.call(AssistantFigures.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [AssistantFigures] by its [id] or null if no such row exists.
  Future<AssistantFigures?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<AssistantFigures>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [AssistantFigures]s in the list and returns the inserted rows.
  ///
  /// The returned [AssistantFigures]s will have their `id` fields set.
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
  Future<List<AssistantFigures>> insert(
    _is.DatabaseSession session,
    List<AssistantFigures> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<AssistantFigures>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [AssistantFigures] and returns the inserted row.
  ///
  /// The returned [AssistantFigures] will have its `id` field set.
  Future<AssistantFigures> insertRow(
    _is.DatabaseSession session,
    AssistantFigures row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<AssistantFigures>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [AssistantFigures]s in the list and returns the resulting rows.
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
  /// The returned [AssistantFigures]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AssistantFigures>> upsert(
    _is.DatabaseSession session,
    List<AssistantFigures> rows, {
    required _is.ColumnSelections<AssistantFiguresTable> conflictColumns,
    _is.ColumnSelections<AssistantFiguresTable>? updateColumns,
    _is.WhereExpressionBuilder<AssistantFiguresTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<AssistantFigures>(
      rows,
      conflictColumns: conflictColumns(AssistantFigures.t),
      updateColumns: updateColumns?.call(AssistantFigures.t),
      updateWhere: updateWhere?.call(AssistantFigures.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [AssistantFigures] and returns the resulting row.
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
  /// The returned [AssistantFigures] will have its `id` field set.
  Future<AssistantFigures?> upsertRow(
    _is.DatabaseSession session,
    AssistantFigures row, {
    required _is.ColumnSelections<AssistantFiguresTable> conflictColumns,
    _is.ColumnSelections<AssistantFiguresTable>? updateColumns,
    _is.WhereExpressionBuilder<AssistantFiguresTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<AssistantFigures>(
      row,
      conflictColumns: conflictColumns(AssistantFigures.t),
      updateColumns: updateColumns?.call(AssistantFigures.t),
      updateWhere: updateWhere?.call(AssistantFigures.t),
      transaction: transaction,
    );
  }

  /// Updates all [AssistantFigures]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AssistantFigures>> update(
    _is.DatabaseSession session,
    List<AssistantFigures> rows, {
    _is.ColumnSelections<AssistantFiguresTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<AssistantFigures>(
      rows,
      columns: columns?.call(AssistantFigures.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [AssistantFigures]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<AssistantFigures> updateRow(
    _is.DatabaseSession session,
    AssistantFigures row, {
    _is.ColumnSelections<AssistantFiguresTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<AssistantFigures>(
      row,
      columns: columns?.call(AssistantFigures.t),
      transaction: transaction,
    );
  }

  /// Updates a single [AssistantFigures] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<AssistantFigures?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<AssistantFiguresUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<AssistantFigures>(
      id,
      columnValues: columnValues(AssistantFigures.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [AssistantFigures]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AssistantFigures>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<AssistantFiguresUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<AssistantFiguresTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AssistantFiguresTable>? orderBy,
    _is.OrderByListBuilder<AssistantFiguresTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<AssistantFigures>(
      columnValues: columnValues(AssistantFigures.t.updateTable),
      where: where(AssistantFigures.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(AssistantFigures.t),
      orderByList: orderByList?.call(AssistantFigures.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [AssistantFigures]s in the list and returns the deleted rows.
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
  Future<List<AssistantFigures>> delete(
    _is.DatabaseSession session,
    List<AssistantFigures> rows, {
    _is.OrderByBuilder<AssistantFiguresTable>? orderBy,
    _is.OrderByListBuilder<AssistantFiguresTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<AssistantFigures>(
      rows,
      orderBy: orderBy?.call(AssistantFigures.t),
      orderByList: orderByList?.call(AssistantFigures.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [AssistantFigures].
  Future<AssistantFigures> deleteRow(
    _is.DatabaseSession session,
    AssistantFigures row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<AssistantFigures>(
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
  Future<List<AssistantFigures>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<AssistantFiguresTable> where,
    _is.OrderByBuilder<AssistantFiguresTable>? orderBy,
    _is.OrderByListBuilder<AssistantFiguresTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<AssistantFigures>(
      where: where(AssistantFigures.t),
      orderBy: orderBy?.call(AssistantFigures.t),
      orderByList: orderByList?.call(AssistantFigures.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AssistantFiguresTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<AssistantFigures>(
      where: where?.call(AssistantFigures.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [AssistantFigures] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<AssistantFiguresTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<AssistantFigures>(
      where: where(AssistantFigures.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
