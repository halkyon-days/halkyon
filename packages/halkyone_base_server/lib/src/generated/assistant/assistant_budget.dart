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

/// A person's budget for all their assistants together (Halkyon's ADR
/// 0021, D58 and D59), as `AssistantLimits` holds it; none: no limits. Kept
/// by the register alone, deleted with the person or their last grant.
abstract class AssistantBudget
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  AssistantBudget._({
    this.id,
    required this.authUserId,
    this.dailyCostMicros,
    this.monthlyCostMicros,
    this.dailyTokens,
    this.monthlyTokens,
  });

  factory AssistantBudget({
    int? id,
    required _is.UuidValue authUserId,
    int? dailyCostMicros,
    int? monthlyCostMicros,
    int? dailyTokens,
    int? monthlyTokens,
  }) = _AssistantBudgetImpl;

  factory AssistantBudget.fromJson(Map<String, dynamic> jsonSerialization) {
    return AssistantBudget(
      id: jsonSerialization['id'] as int?,
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      dailyCostMicros: jsonSerialization['dailyCostMicros'] as int?,
      monthlyCostMicros: jsonSerialization['monthlyCostMicros'] as int?,
      dailyTokens: jsonSerialization['dailyTokens'] as int?,
      monthlyTokens: jsonSerialization['monthlyTokens'] as int?,
    );
  }

  static final t = AssistantBudgetTable();

  static const db = AssistantBudgetRepository._();

  @override
  int? id;

  /// The person: their ID (deleted with them, `deletePerson`).
  _is.UuidValue authUserId;

  /// The most a UTC day may cost, in millionths of the currency; null for
  /// none.
  int? dailyCostMicros;

  /// The most a UTC month may cost, in millionths of the currency.
  int? monthlyCostMicros;

  /// The most tokens a UTC day may use, input and output together.
  int? dailyTokens;

  /// The most tokens a UTC month may use.
  int? monthlyTokens;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [AssistantBudget]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  AssistantBudget copyWith({
    int? id,
    _is.UuidValue? authUserId,
    int? dailyCostMicros,
    int? monthlyCostMicros,
    int? dailyTokens,
    int? monthlyTokens,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.AssistantBudget',
      if (id != null) 'id': id,
      'authUserId': authUserId.toJson(),
      if (dailyCostMicros != null) 'dailyCostMicros': dailyCostMicros,
      if (monthlyCostMicros != null) 'monthlyCostMicros': monthlyCostMicros,
      if (dailyTokens != null) 'dailyTokens': dailyTokens,
      if (monthlyTokens != null) 'monthlyTokens': monthlyTokens,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static AssistantBudgetInclude include() {
    return AssistantBudgetInclude._();
  }

  static AssistantBudgetIncludeList includeList({
    _is.WhereExpressionBuilder<AssistantBudgetTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AssistantBudgetTable>? orderBy,
    _is.OrderByListBuilder<AssistantBudgetTable>? orderByList,
    AssistantBudgetInclude? include,
  }) {
    return AssistantBudgetIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(AssistantBudget.t),
      orderByList: orderByList?.call(AssistantBudget.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AssistantBudgetImpl extends AssistantBudget {
  _AssistantBudgetImpl({
    int? id,
    required _is.UuidValue authUserId,
    int? dailyCostMicros,
    int? monthlyCostMicros,
    int? dailyTokens,
    int? monthlyTokens,
  }) : super._(
         id: id,
         authUserId: authUserId,
         dailyCostMicros: dailyCostMicros,
         monthlyCostMicros: monthlyCostMicros,
         dailyTokens: dailyTokens,
         monthlyTokens: monthlyTokens,
       );

  /// Returns a shallow copy of this [AssistantBudget]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  AssistantBudget copyWith({
    Object? id = _Undefined,
    _is.UuidValue? authUserId,
    Object? dailyCostMicros = _Undefined,
    Object? monthlyCostMicros = _Undefined,
    Object? dailyTokens = _Undefined,
    Object? monthlyTokens = _Undefined,
  }) {
    return AssistantBudget(
      id: id is int? ? id : this.id,
      authUserId: authUserId ?? this.authUserId,
      dailyCostMicros: dailyCostMicros is int?
          ? dailyCostMicros
          : this.dailyCostMicros,
      monthlyCostMicros: monthlyCostMicros is int?
          ? monthlyCostMicros
          : this.monthlyCostMicros,
      dailyTokens: dailyTokens is int? ? dailyTokens : this.dailyTokens,
      monthlyTokens: monthlyTokens is int? ? monthlyTokens : this.monthlyTokens,
    );
  }
}

class AssistantBudgetUpdateTable extends _is.UpdateTable<AssistantBudgetTable> {
  AssistantBudgetUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<int, int> dailyCostMicros(int? value) => _is.ColumnValue(
    table.dailyCostMicros,
    value,
  );

  _is.ColumnValue<int, int> monthlyCostMicros(int? value) => _is.ColumnValue(
    table.monthlyCostMicros,
    value,
  );

  _is.ColumnValue<int, int> dailyTokens(int? value) => _is.ColumnValue(
    table.dailyTokens,
    value,
  );

  _is.ColumnValue<int, int> monthlyTokens(int? value) => _is.ColumnValue(
    table.monthlyTokens,
    value,
  );
}

class AssistantBudgetTable extends _is.Table<int?> {
  AssistantBudgetTable({super.tableRelation})
    : super(tableName: 'assistant_budget') {
    updateTable = AssistantBudgetUpdateTable(this);
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    dailyCostMicros = _is.ColumnInt(
      'dailyCostMicros',
      this,
    );
    monthlyCostMicros = _is.ColumnInt(
      'monthlyCostMicros',
      this,
    );
    dailyTokens = _is.ColumnInt(
      'dailyTokens',
      this,
    );
    monthlyTokens = _is.ColumnInt(
      'monthlyTokens',
      this,
    );
  }

  late final AssistantBudgetUpdateTable updateTable;

  /// The person: their ID (deleted with them, `deletePerson`).
  late final _is.ColumnUuid authUserId;

  /// The most a UTC day may cost, in millionths of the currency; null for
  /// none.
  late final _is.ColumnInt dailyCostMicros;

  /// The most a UTC month may cost, in millionths of the currency.
  late final _is.ColumnInt monthlyCostMicros;

  /// The most tokens a UTC day may use, input and output together.
  late final _is.ColumnInt dailyTokens;

  /// The most tokens a UTC month may use.
  late final _is.ColumnInt monthlyTokens;

  @override
  List<_is.Column> get columns => [
    id,
    authUserId,
    dailyCostMicros,
    monthlyCostMicros,
    dailyTokens,
    monthlyTokens,
  ];
}

class AssistantBudgetInclude extends _is.IncludeObject {
  AssistantBudgetInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => AssistantBudget.t;
}

class AssistantBudgetIncludeList extends _is.IncludeList {
  AssistantBudgetIncludeList._({
    _is.WhereExpressionBuilder<AssistantBudgetTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(AssistantBudget.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => AssistantBudget.t;
}

class AssistantBudgetRepository {
  const AssistantBudgetRepository._();

  /// Returns a list of [AssistantBudget]s matching the given query parameters.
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
  Future<List<AssistantBudget>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AssistantBudgetTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AssistantBudgetTable>? orderBy,
    _is.OrderByListBuilder<AssistantBudgetTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<AssistantBudget>(
      where: where?.call(AssistantBudget.t),
      orderBy: orderBy?.call(AssistantBudget.t),
      orderByList: orderByList?.call(AssistantBudget.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [AssistantBudget]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `AssistantBudget.t`.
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
  _ida.Stream<List<AssistantBudget>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AssistantBudgetTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AssistantBudgetTable>? orderBy,
    _is.OrderByListBuilder<AssistantBudgetTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<AssistantBudget>(
      where: where?.call(AssistantBudget.t),
      orderBy: orderBy?.call(AssistantBudget.t),
      orderByList: orderByList?.call(AssistantBudget.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [AssistantBudget] matching the given query parameters.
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
  Future<AssistantBudget?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AssistantBudgetTable>? where,
    int? offset,
    _is.OrderByBuilder<AssistantBudgetTable>? orderBy,
    _is.OrderByListBuilder<AssistantBudgetTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<AssistantBudget>(
      where: where?.call(AssistantBudget.t),
      orderBy: orderBy?.call(AssistantBudget.t),
      orderByList: orderByList?.call(AssistantBudget.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [AssistantBudget] by its [id] or null if no such row exists.
  Future<AssistantBudget?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<AssistantBudget>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [AssistantBudget]s in the list and returns the inserted rows.
  ///
  /// The returned [AssistantBudget]s will have their `id` fields set.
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
  Future<List<AssistantBudget>> insert(
    _is.DatabaseSession session,
    List<AssistantBudget> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<AssistantBudget>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [AssistantBudget] and returns the inserted row.
  ///
  /// The returned [AssistantBudget] will have its `id` field set.
  Future<AssistantBudget> insertRow(
    _is.DatabaseSession session,
    AssistantBudget row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<AssistantBudget>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [AssistantBudget]s in the list and returns the resulting rows.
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
  /// The returned [AssistantBudget]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AssistantBudget>> upsert(
    _is.DatabaseSession session,
    List<AssistantBudget> rows, {
    required _is.ColumnSelections<AssistantBudgetTable> conflictColumns,
    _is.ColumnSelections<AssistantBudgetTable>? updateColumns,
    _is.WhereExpressionBuilder<AssistantBudgetTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<AssistantBudget>(
      rows,
      conflictColumns: conflictColumns(AssistantBudget.t),
      updateColumns: updateColumns?.call(AssistantBudget.t),
      updateWhere: updateWhere?.call(AssistantBudget.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [AssistantBudget] and returns the resulting row.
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
  /// The returned [AssistantBudget] will have its `id` field set.
  Future<AssistantBudget?> upsertRow(
    _is.DatabaseSession session,
    AssistantBudget row, {
    required _is.ColumnSelections<AssistantBudgetTable> conflictColumns,
    _is.ColumnSelections<AssistantBudgetTable>? updateColumns,
    _is.WhereExpressionBuilder<AssistantBudgetTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<AssistantBudget>(
      row,
      conflictColumns: conflictColumns(AssistantBudget.t),
      updateColumns: updateColumns?.call(AssistantBudget.t),
      updateWhere: updateWhere?.call(AssistantBudget.t),
      transaction: transaction,
    );
  }

  /// Updates all [AssistantBudget]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AssistantBudget>> update(
    _is.DatabaseSession session,
    List<AssistantBudget> rows, {
    _is.ColumnSelections<AssistantBudgetTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<AssistantBudget>(
      rows,
      columns: columns?.call(AssistantBudget.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [AssistantBudget]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<AssistantBudget> updateRow(
    _is.DatabaseSession session,
    AssistantBudget row, {
    _is.ColumnSelections<AssistantBudgetTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<AssistantBudget>(
      row,
      columns: columns?.call(AssistantBudget.t),
      transaction: transaction,
    );
  }

  /// Updates a single [AssistantBudget] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<AssistantBudget?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<AssistantBudgetUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<AssistantBudget>(
      id,
      columnValues: columnValues(AssistantBudget.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [AssistantBudget]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AssistantBudget>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<AssistantBudgetUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<AssistantBudgetTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AssistantBudgetTable>? orderBy,
    _is.OrderByListBuilder<AssistantBudgetTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<AssistantBudget>(
      columnValues: columnValues(AssistantBudget.t.updateTable),
      where: where(AssistantBudget.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(AssistantBudget.t),
      orderByList: orderByList?.call(AssistantBudget.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [AssistantBudget]s in the list and returns the deleted rows.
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
  Future<List<AssistantBudget>> delete(
    _is.DatabaseSession session,
    List<AssistantBudget> rows, {
    _is.OrderByBuilder<AssistantBudgetTable>? orderBy,
    _is.OrderByListBuilder<AssistantBudgetTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<AssistantBudget>(
      rows,
      orderBy: orderBy?.call(AssistantBudget.t),
      orderByList: orderByList?.call(AssistantBudget.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [AssistantBudget].
  Future<AssistantBudget> deleteRow(
    _is.DatabaseSession session,
    AssistantBudget row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<AssistantBudget>(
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
  Future<List<AssistantBudget>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<AssistantBudgetTable> where,
    _is.OrderByBuilder<AssistantBudgetTable>? orderBy,
    _is.OrderByListBuilder<AssistantBudgetTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<AssistantBudget>(
      where: where(AssistantBudget.t),
      orderBy: orderBy?.call(AssistantBudget.t),
      orderByList: orderByList?.call(AssistantBudget.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AssistantBudgetTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<AssistantBudget>(
      where: where?.call(AssistantBudget.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [AssistantBudget] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<AssistantBudgetTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<AssistantBudget>(
      where: where(AssistantBudget.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
