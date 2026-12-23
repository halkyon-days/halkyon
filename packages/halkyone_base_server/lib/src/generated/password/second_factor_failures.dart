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

import '../password/second_factor_path.dart' as _iqz50kjy;

/// The codes an account's second factor refused in a row (ADR 0017; the
/// second reading's M4): whoever knows the password guesses codes, and
/// after every tenth refused in a row codes wait, an hour, then twice as
/// long each time. One row per account and way the codes came
/// (`SecondFactorPath`, the full reading's M3); the rows go once a code is
/// accepted.
abstract class SecondFactorFailures
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  SecondFactorFailures._({
    this.id,
    required this.authUserId,
    _iqz50kjy.SecondFactorPath? path,
    required this.failures,
    required this.waits,
    this.waitUntil,
    required this.updatedAt,
  }) : path = path ?? _iqz50kjy.SecondFactorPath.password;

  factory SecondFactorFailures({
    int? id,
    required _is.UuidValue authUserId,
    _iqz50kjy.SecondFactorPath? path,
    required int failures,
    required int waits,
    DateTime? waitUntil,
    required DateTime updatedAt,
  }) = _SecondFactorFailuresImpl;

  factory SecondFactorFailures.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return SecondFactorFailures(
      id: jsonSerialization['id'] as int?,
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      path: jsonSerialization['path'] == null
          ? null
          : _iqz50kjy.SecondFactorPath.fromJson(
              (jsonSerialization['path'] as String),
            ),
      failures: jsonSerialization['failures'] as int,
      waits: jsonSerialization['waits'] as int,
      waitUntil: jsonSerialization['waitUntil'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['waitUntil']),
      updatedAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['updatedAt'],
      ),
    );
  }

  static final t = SecondFactorFailuresTable();

  static const db = SecondFactorFailuresRepository._();

  @override
  int? id;

  /// The account: its person's ID (deleted with them, `deletePerson`).
  _is.UuidValue authUserId;

  /// Which way the codes came: after the password, or the phrase.
  _iqz50kjy.SecondFactorPath path;

  /// Codes refused in a row since the last accepted.
  int failures;

  /// How many waits began since the last accepted code: the next lasts an
  /// hour times two to their number, `longestCodeWait` at the most.
  int waits;

  /// Until when no code is taken; null before the first wait.
  DateTime? waitUntil;

  DateTime updatedAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [SecondFactorFailures]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  SecondFactorFailures copyWith({
    int? id,
    _is.UuidValue? authUserId,
    _iqz50kjy.SecondFactorPath? path,
    int? failures,
    int? waits,
    DateTime? waitUntil = const _is.$UndefinedDateTime(),
    DateTime? updatedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.SecondFactorFailures',
      if (id != null) 'id': id,
      'authUserId': authUserId.toJson(),
      'path': path.toJson(),
      'failures': failures,
      'waits': waits,
      if (waitUntil != null) 'waitUntil': waitUntil?.toJson(),
      'updatedAt': updatedAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static SecondFactorFailuresInclude include() {
    return SecondFactorFailuresInclude._();
  }

  static SecondFactorFailuresIncludeList includeList({
    _is.WhereExpressionBuilder<SecondFactorFailuresTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SecondFactorFailuresTable>? orderBy,
    _is.OrderByListBuilder<SecondFactorFailuresTable>? orderByList,
    SecondFactorFailuresInclude? include,
  }) {
    return SecondFactorFailuresIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(SecondFactorFailures.t),
      orderByList: orderByList?.call(SecondFactorFailures.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _SecondFactorFailuresImpl extends SecondFactorFailures {
  _SecondFactorFailuresImpl({
    int? id,
    required _is.UuidValue authUserId,
    _iqz50kjy.SecondFactorPath? path,
    required int failures,
    required int waits,
    DateTime? waitUntil,
    required DateTime updatedAt,
  }) : super._(
         id: id,
         authUserId: authUserId,
         path: path,
         failures: failures,
         waits: waits,
         waitUntil: waitUntil,
         updatedAt: updatedAt,
       );

  /// Returns a shallow copy of this [SecondFactorFailures]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  SecondFactorFailures copyWith({
    Object? id = _Undefined,
    _is.UuidValue? authUserId,
    _iqz50kjy.SecondFactorPath? path,
    int? failures,
    int? waits,
    DateTime? waitUntil = const _is.$UndefinedDateTime(),
    DateTime? updatedAt,
  }) {
    return SecondFactorFailures(
      id: id is int? ? id : this.id,
      authUserId: authUserId ?? this.authUserId,
      path: path ?? this.path,
      failures: failures ?? this.failures,
      waits: waits ?? this.waits,
      waitUntil: waitUntil is _is.UndefinedSentinel
          ? this.waitUntil
          : waitUntil,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class SecondFactorFailuresUpdateTable
    extends _is.UpdateTable<SecondFactorFailuresTable> {
  SecondFactorFailuresUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<_iqz50kjy.SecondFactorPath, _iqz50kjy.SecondFactorPath> path(
    _iqz50kjy.SecondFactorPath value,
  ) => _is.ColumnValue(
    table.path,
    value,
  );

  _is.ColumnValue<int, int> failures(int value) => _is.ColumnValue(
    table.failures,
    value,
  );

  _is.ColumnValue<int, int> waits(int value) => _is.ColumnValue(
    table.waits,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> waitUntil(DateTime? value) =>
      _is.ColumnValue(
        table.waitUntil,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> updatedAt(DateTime value) =>
      _is.ColumnValue(
        table.updatedAt,
        value,
      );
}

class SecondFactorFailuresTable extends _is.Table<int?> {
  SecondFactorFailuresTable({super.tableRelation})
    : super(tableName: 'second_factor_failures') {
    updateTable = SecondFactorFailuresUpdateTable(this);
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    path = _is.ColumnEnum(
      'path',
      this,
      _is.EnumSerialization.byName,
      hasDefault: true,
    );
    failures = _is.ColumnInt(
      'failures',
      this,
    );
    waits = _is.ColumnInt(
      'waits',
      this,
    );
    waitUntil = _is.ColumnDateTime(
      'waitUntil',
      this,
    );
    updatedAt = _is.ColumnDateTime(
      'updatedAt',
      this,
    );
  }

  late final SecondFactorFailuresUpdateTable updateTable;

  /// The account: its person's ID (deleted with them, `deletePerson`).
  late final _is.ColumnUuid authUserId;

  /// Which way the codes came: after the password, or the phrase.
  late final _is.ColumnEnum<_iqz50kjy.SecondFactorPath> path;

  /// Codes refused in a row since the last accepted.
  late final _is.ColumnInt failures;

  /// How many waits began since the last accepted code: the next lasts an
  /// hour times two to their number, `longestCodeWait` at the most.
  late final _is.ColumnInt waits;

  /// Until when no code is taken; null before the first wait.
  late final _is.ColumnDateTime waitUntil;

  late final _is.ColumnDateTime updatedAt;

  @override
  List<_is.Column> get columns => [
    id,
    authUserId,
    path,
    failures,
    waits,
    waitUntil,
    updatedAt,
  ];
}

class SecondFactorFailuresInclude extends _is.IncludeObject {
  SecondFactorFailuresInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => SecondFactorFailures.t;
}

class SecondFactorFailuresIncludeList extends _is.IncludeList {
  SecondFactorFailuresIncludeList._({
    _is.WhereExpressionBuilder<SecondFactorFailuresTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(SecondFactorFailures.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => SecondFactorFailures.t;
}

class SecondFactorFailuresRepository {
  const SecondFactorFailuresRepository._();

  /// Returns a list of [SecondFactorFailures]s matching the given query parameters.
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
  Future<List<SecondFactorFailures>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SecondFactorFailuresTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SecondFactorFailuresTable>? orderBy,
    _is.OrderByListBuilder<SecondFactorFailuresTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<SecondFactorFailures>(
      where: where?.call(SecondFactorFailures.t),
      orderBy: orderBy?.call(SecondFactorFailures.t),
      orderByList: orderByList?.call(SecondFactorFailures.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [SecondFactorFailures]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `SecondFactorFailures.t`.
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
  _ida.Stream<List<SecondFactorFailures>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SecondFactorFailuresTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SecondFactorFailuresTable>? orderBy,
    _is.OrderByListBuilder<SecondFactorFailuresTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<SecondFactorFailures>(
      where: where?.call(SecondFactorFailures.t),
      orderBy: orderBy?.call(SecondFactorFailures.t),
      orderByList: orderByList?.call(SecondFactorFailures.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [SecondFactorFailures] matching the given query parameters.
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
  Future<SecondFactorFailures?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SecondFactorFailuresTable>? where,
    int? offset,
    _is.OrderByBuilder<SecondFactorFailuresTable>? orderBy,
    _is.OrderByListBuilder<SecondFactorFailuresTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<SecondFactorFailures>(
      where: where?.call(SecondFactorFailures.t),
      orderBy: orderBy?.call(SecondFactorFailures.t),
      orderByList: orderByList?.call(SecondFactorFailures.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [SecondFactorFailures] by its [id] or null if no such row exists.
  Future<SecondFactorFailures?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<SecondFactorFailures>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [SecondFactorFailures]s in the list and returns the inserted rows.
  ///
  /// The returned [SecondFactorFailures]s will have their `id` fields set.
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
  Future<List<SecondFactorFailures>> insert(
    _is.DatabaseSession session,
    List<SecondFactorFailures> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<SecondFactorFailures>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [SecondFactorFailures] and returns the inserted row.
  ///
  /// The returned [SecondFactorFailures] will have its `id` field set.
  Future<SecondFactorFailures> insertRow(
    _is.DatabaseSession session,
    SecondFactorFailures row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<SecondFactorFailures>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [SecondFactorFailures]s in the list and returns the resulting rows.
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
  /// The returned [SecondFactorFailures]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SecondFactorFailures>> upsert(
    _is.DatabaseSession session,
    List<SecondFactorFailures> rows, {
    required _is.ColumnSelections<SecondFactorFailuresTable> conflictColumns,
    _is.ColumnSelections<SecondFactorFailuresTable>? updateColumns,
    _is.WhereExpressionBuilder<SecondFactorFailuresTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<SecondFactorFailures>(
      rows,
      conflictColumns: conflictColumns(SecondFactorFailures.t),
      updateColumns: updateColumns?.call(SecondFactorFailures.t),
      updateWhere: updateWhere?.call(SecondFactorFailures.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [SecondFactorFailures] and returns the resulting row.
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
  /// The returned [SecondFactorFailures] will have its `id` field set.
  Future<SecondFactorFailures?> upsertRow(
    _is.DatabaseSession session,
    SecondFactorFailures row, {
    required _is.ColumnSelections<SecondFactorFailuresTable> conflictColumns,
    _is.ColumnSelections<SecondFactorFailuresTable>? updateColumns,
    _is.WhereExpressionBuilder<SecondFactorFailuresTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<SecondFactorFailures>(
      row,
      conflictColumns: conflictColumns(SecondFactorFailures.t),
      updateColumns: updateColumns?.call(SecondFactorFailures.t),
      updateWhere: updateWhere?.call(SecondFactorFailures.t),
      transaction: transaction,
    );
  }

  /// Updates all [SecondFactorFailures]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SecondFactorFailures>> update(
    _is.DatabaseSession session,
    List<SecondFactorFailures> rows, {
    _is.ColumnSelections<SecondFactorFailuresTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<SecondFactorFailures>(
      rows,
      columns: columns?.call(SecondFactorFailures.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [SecondFactorFailures]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<SecondFactorFailures> updateRow(
    _is.DatabaseSession session,
    SecondFactorFailures row, {
    _is.ColumnSelections<SecondFactorFailuresTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<SecondFactorFailures>(
      row,
      columns: columns?.call(SecondFactorFailures.t),
      transaction: transaction,
    );
  }

  /// Updates a single [SecondFactorFailures] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<SecondFactorFailures?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<SecondFactorFailuresUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<SecondFactorFailures>(
      id,
      columnValues: columnValues(SecondFactorFailures.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [SecondFactorFailures]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SecondFactorFailures>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<SecondFactorFailuresUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<SecondFactorFailuresTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SecondFactorFailuresTable>? orderBy,
    _is.OrderByListBuilder<SecondFactorFailuresTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<SecondFactorFailures>(
      columnValues: columnValues(SecondFactorFailures.t.updateTable),
      where: where(SecondFactorFailures.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(SecondFactorFailures.t),
      orderByList: orderByList?.call(SecondFactorFailures.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [SecondFactorFailures]s in the list and returns the deleted rows.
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
  Future<List<SecondFactorFailures>> delete(
    _is.DatabaseSession session,
    List<SecondFactorFailures> rows, {
    _is.OrderByBuilder<SecondFactorFailuresTable>? orderBy,
    _is.OrderByListBuilder<SecondFactorFailuresTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<SecondFactorFailures>(
      rows,
      orderBy: orderBy?.call(SecondFactorFailures.t),
      orderByList: orderByList?.call(SecondFactorFailures.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [SecondFactorFailures].
  Future<SecondFactorFailures> deleteRow(
    _is.DatabaseSession session,
    SecondFactorFailures row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<SecondFactorFailures>(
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
  Future<List<SecondFactorFailures>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<SecondFactorFailuresTable> where,
    _is.OrderByBuilder<SecondFactorFailuresTable>? orderBy,
    _is.OrderByListBuilder<SecondFactorFailuresTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<SecondFactorFailures>(
      where: where(SecondFactorFailures.t),
      orderBy: orderBy?.call(SecondFactorFailures.t),
      orderByList: orderByList?.call(SecondFactorFailures.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SecondFactorFailuresTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<SecondFactorFailures>(
      where: where?.call(SecondFactorFailures.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [SecondFactorFailures] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<SecondFactorFailuresTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<SecondFactorFailures>(
      where: where(SecondFactorFailures.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
