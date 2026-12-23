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

/// The proofs a signed-in session sent in a row without one accepted
/// (`OwnerProof`, the password and a code; ADR 0017, the third reading):
/// every change of how an account is secured. They count per session,
/// never toward the account's waits (whoever holds a session or knows the
/// password would hold its owner out of their codes), and the tenth wrong in
/// a row ends the session. The row goes once a proof is accepted, with the
/// session, or with the person.
abstract class SessionCodeFailures
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  SessionCodeFailures._({
    this.id,
    required this.sessionId,
    required this.authUserId,
    required this.failures,
    required this.updatedAt,
  });

  factory SessionCodeFailures({
    int? id,
    required _is.UuidValue sessionId,
    required _is.UuidValue authUserId,
    required int failures,
    required DateTime updatedAt,
  }) = _SessionCodeFailuresImpl;

  factory SessionCodeFailures.fromJson(Map<String, dynamic> jsonSerialization) {
    return SessionCodeFailures(
      id: jsonSerialization['id'] as int?,
      sessionId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['sessionId'],
      ),
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      failures: jsonSerialization['failures'] as int,
      updatedAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['updatedAt'],
      ),
    );
  }

  static final t = SessionCodeFailuresTable();

  static const db = SessionCodeFailuresRepository._();

  @override
  int? id;

  /// The server-side session's ID (its `authId`).
  _is.UuidValue sessionId;

  /// Its person (deleted with them, `deletePerson`).
  _is.UuidValue authUserId;

  /// Proofs sent in a row since the last accepted, counted before each is
  /// checked.
  int failures;

  DateTime updatedAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [SessionCodeFailures]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  SessionCodeFailures copyWith({
    int? id,
    _is.UuidValue? sessionId,
    _is.UuidValue? authUserId,
    int? failures,
    DateTime? updatedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.SessionCodeFailures',
      if (id != null) 'id': id,
      'sessionId': sessionId.toJson(),
      'authUserId': authUserId.toJson(),
      'failures': failures,
      'updatedAt': updatedAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static SessionCodeFailuresInclude include() {
    return SessionCodeFailuresInclude._();
  }

  static SessionCodeFailuresIncludeList includeList({
    _is.WhereExpressionBuilder<SessionCodeFailuresTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SessionCodeFailuresTable>? orderBy,
    _is.OrderByListBuilder<SessionCodeFailuresTable>? orderByList,
    SessionCodeFailuresInclude? include,
  }) {
    return SessionCodeFailuresIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(SessionCodeFailures.t),
      orderByList: orderByList?.call(SessionCodeFailures.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _SessionCodeFailuresImpl extends SessionCodeFailures {
  _SessionCodeFailuresImpl({
    int? id,
    required _is.UuidValue sessionId,
    required _is.UuidValue authUserId,
    required int failures,
    required DateTime updatedAt,
  }) : super._(
         id: id,
         sessionId: sessionId,
         authUserId: authUserId,
         failures: failures,
         updatedAt: updatedAt,
       );

  /// Returns a shallow copy of this [SessionCodeFailures]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  SessionCodeFailures copyWith({
    Object? id = _Undefined,
    _is.UuidValue? sessionId,
    _is.UuidValue? authUserId,
    int? failures,
    DateTime? updatedAt,
  }) {
    return SessionCodeFailures(
      id: id is int? ? id : this.id,
      sessionId: sessionId ?? this.sessionId,
      authUserId: authUserId ?? this.authUserId,
      failures: failures ?? this.failures,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class SessionCodeFailuresUpdateTable
    extends _is.UpdateTable<SessionCodeFailuresTable> {
  SessionCodeFailuresUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> sessionId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.sessionId,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<int, int> failures(int value) => _is.ColumnValue(
    table.failures,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> updatedAt(DateTime value) =>
      _is.ColumnValue(
        table.updatedAt,
        value,
      );
}

class SessionCodeFailuresTable extends _is.Table<int?> {
  SessionCodeFailuresTable({super.tableRelation})
    : super(tableName: 'session_code_failures') {
    updateTable = SessionCodeFailuresUpdateTable(this);
    sessionId = _is.ColumnUuid(
      'sessionId',
      this,
    );
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    failures = _is.ColumnInt(
      'failures',
      this,
    );
    updatedAt = _is.ColumnDateTime(
      'updatedAt',
      this,
    );
  }

  late final SessionCodeFailuresUpdateTable updateTable;

  /// The server-side session's ID (its `authId`).
  late final _is.ColumnUuid sessionId;

  /// Its person (deleted with them, `deletePerson`).
  late final _is.ColumnUuid authUserId;

  /// Proofs sent in a row since the last accepted, counted before each is
  /// checked.
  late final _is.ColumnInt failures;

  late final _is.ColumnDateTime updatedAt;

  @override
  List<_is.Column> get columns => [
    id,
    sessionId,
    authUserId,
    failures,
    updatedAt,
  ];
}

class SessionCodeFailuresInclude extends _is.IncludeObject {
  SessionCodeFailuresInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => SessionCodeFailures.t;
}

class SessionCodeFailuresIncludeList extends _is.IncludeList {
  SessionCodeFailuresIncludeList._({
    _is.WhereExpressionBuilder<SessionCodeFailuresTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(SessionCodeFailures.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => SessionCodeFailures.t;
}

class SessionCodeFailuresRepository {
  const SessionCodeFailuresRepository._();

  /// Returns a list of [SessionCodeFailures]s matching the given query parameters.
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
  Future<List<SessionCodeFailures>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SessionCodeFailuresTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SessionCodeFailuresTable>? orderBy,
    _is.OrderByListBuilder<SessionCodeFailuresTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<SessionCodeFailures>(
      where: where?.call(SessionCodeFailures.t),
      orderBy: orderBy?.call(SessionCodeFailures.t),
      orderByList: orderByList?.call(SessionCodeFailures.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [SessionCodeFailures]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `SessionCodeFailures.t`.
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
  _ida.Stream<List<SessionCodeFailures>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SessionCodeFailuresTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SessionCodeFailuresTable>? orderBy,
    _is.OrderByListBuilder<SessionCodeFailuresTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<SessionCodeFailures>(
      where: where?.call(SessionCodeFailures.t),
      orderBy: orderBy?.call(SessionCodeFailures.t),
      orderByList: orderByList?.call(SessionCodeFailures.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [SessionCodeFailures] matching the given query parameters.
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
  Future<SessionCodeFailures?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SessionCodeFailuresTable>? where,
    int? offset,
    _is.OrderByBuilder<SessionCodeFailuresTable>? orderBy,
    _is.OrderByListBuilder<SessionCodeFailuresTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<SessionCodeFailures>(
      where: where?.call(SessionCodeFailures.t),
      orderBy: orderBy?.call(SessionCodeFailures.t),
      orderByList: orderByList?.call(SessionCodeFailures.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [SessionCodeFailures] by its [id] or null if no such row exists.
  Future<SessionCodeFailures?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<SessionCodeFailures>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [SessionCodeFailures]s in the list and returns the inserted rows.
  ///
  /// The returned [SessionCodeFailures]s will have their `id` fields set.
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
  Future<List<SessionCodeFailures>> insert(
    _is.DatabaseSession session,
    List<SessionCodeFailures> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<SessionCodeFailures>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [SessionCodeFailures] and returns the inserted row.
  ///
  /// The returned [SessionCodeFailures] will have its `id` field set.
  Future<SessionCodeFailures> insertRow(
    _is.DatabaseSession session,
    SessionCodeFailures row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<SessionCodeFailures>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [SessionCodeFailures]s in the list and returns the resulting rows.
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
  /// The returned [SessionCodeFailures]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SessionCodeFailures>> upsert(
    _is.DatabaseSession session,
    List<SessionCodeFailures> rows, {
    required _is.ColumnSelections<SessionCodeFailuresTable> conflictColumns,
    _is.ColumnSelections<SessionCodeFailuresTable>? updateColumns,
    _is.WhereExpressionBuilder<SessionCodeFailuresTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<SessionCodeFailures>(
      rows,
      conflictColumns: conflictColumns(SessionCodeFailures.t),
      updateColumns: updateColumns?.call(SessionCodeFailures.t),
      updateWhere: updateWhere?.call(SessionCodeFailures.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [SessionCodeFailures] and returns the resulting row.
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
  /// The returned [SessionCodeFailures] will have its `id` field set.
  Future<SessionCodeFailures?> upsertRow(
    _is.DatabaseSession session,
    SessionCodeFailures row, {
    required _is.ColumnSelections<SessionCodeFailuresTable> conflictColumns,
    _is.ColumnSelections<SessionCodeFailuresTable>? updateColumns,
    _is.WhereExpressionBuilder<SessionCodeFailuresTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<SessionCodeFailures>(
      row,
      conflictColumns: conflictColumns(SessionCodeFailures.t),
      updateColumns: updateColumns?.call(SessionCodeFailures.t),
      updateWhere: updateWhere?.call(SessionCodeFailures.t),
      transaction: transaction,
    );
  }

  /// Updates all [SessionCodeFailures]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SessionCodeFailures>> update(
    _is.DatabaseSession session,
    List<SessionCodeFailures> rows, {
    _is.ColumnSelections<SessionCodeFailuresTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<SessionCodeFailures>(
      rows,
      columns: columns?.call(SessionCodeFailures.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [SessionCodeFailures]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<SessionCodeFailures> updateRow(
    _is.DatabaseSession session,
    SessionCodeFailures row, {
    _is.ColumnSelections<SessionCodeFailuresTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<SessionCodeFailures>(
      row,
      columns: columns?.call(SessionCodeFailures.t),
      transaction: transaction,
    );
  }

  /// Updates a single [SessionCodeFailures] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<SessionCodeFailures?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<SessionCodeFailuresUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<SessionCodeFailures>(
      id,
      columnValues: columnValues(SessionCodeFailures.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [SessionCodeFailures]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SessionCodeFailures>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<SessionCodeFailuresUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<SessionCodeFailuresTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SessionCodeFailuresTable>? orderBy,
    _is.OrderByListBuilder<SessionCodeFailuresTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<SessionCodeFailures>(
      columnValues: columnValues(SessionCodeFailures.t.updateTable),
      where: where(SessionCodeFailures.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(SessionCodeFailures.t),
      orderByList: orderByList?.call(SessionCodeFailures.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [SessionCodeFailures]s in the list and returns the deleted rows.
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
  Future<List<SessionCodeFailures>> delete(
    _is.DatabaseSession session,
    List<SessionCodeFailures> rows, {
    _is.OrderByBuilder<SessionCodeFailuresTable>? orderBy,
    _is.OrderByListBuilder<SessionCodeFailuresTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<SessionCodeFailures>(
      rows,
      orderBy: orderBy?.call(SessionCodeFailures.t),
      orderByList: orderByList?.call(SessionCodeFailures.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [SessionCodeFailures].
  Future<SessionCodeFailures> deleteRow(
    _is.DatabaseSession session,
    SessionCodeFailures row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<SessionCodeFailures>(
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
  Future<List<SessionCodeFailures>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<SessionCodeFailuresTable> where,
    _is.OrderByBuilder<SessionCodeFailuresTable>? orderBy,
    _is.OrderByListBuilder<SessionCodeFailuresTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<SessionCodeFailures>(
      where: where(SessionCodeFailures.t),
      orderBy: orderBy?.call(SessionCodeFailures.t),
      orderByList: orderByList?.call(SessionCodeFailures.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SessionCodeFailuresTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<SessionCodeFailures>(
      where: where?.call(SessionCodeFailures.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [SessionCodeFailures] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<SessionCodeFailuresTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<SessionCodeFailures>(
      where: where(SessionCodeFailures.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
