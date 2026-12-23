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

/// A studyset of a counted person's that is a copy of a published one, as
/// their device reports it (ADR 0019, D3): the instance can't read a private
/// copy's origin. Replaced with each report; gone once they stop being
/// counted. Never sent.
abstract class LearningCopy
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  LearningCopy._({
    this.id,
    required this.authUserId,
    required this.publicationId,
    required this.studysetId,
  });

  factory LearningCopy({
    int? id,
    required _is.UuidValue authUserId,
    required String publicationId,
    required _is.UuidValue studysetId,
  }) = _LearningCopyImpl;

  factory LearningCopy.fromJson(Map<String, dynamic> jsonSerialization) {
    return LearningCopy(
      id: jsonSerialization['id'] as int?,
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      publicationId: jsonSerialization['publicationId'] as String,
      studysetId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['studysetId'],
      ),
    );
  }

  static final t = LearningCopyTable();

  static const db = LearningCopyRepository._();

  @override
  int? id;

  /// Whose copy it is.
  _is.UuidValue authUserId;

  /// The publication's public id.
  String publicationId;

  /// The person's studyset that is part of the copy.
  _is.UuidValue studysetId;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [LearningCopy]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  LearningCopy copyWith({
    int? id,
    _is.UuidValue? authUserId,
    String? publicationId,
    _is.UuidValue? studysetId,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'LearningCopy',
      if (id != null) 'id': id,
      'authUserId': authUserId.toJson(),
      'publicationId': publicationId,
      'studysetId': studysetId.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static LearningCopyInclude include() {
    return LearningCopyInclude._();
  }

  static LearningCopyIncludeList includeList({
    _is.WhereExpressionBuilder<LearningCopyTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<LearningCopyTable>? orderBy,
    _is.OrderByListBuilder<LearningCopyTable>? orderByList,
    LearningCopyInclude? include,
  }) {
    return LearningCopyIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(LearningCopy.t),
      orderByList: orderByList?.call(LearningCopy.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _LearningCopyImpl extends LearningCopy {
  _LearningCopyImpl({
    int? id,
    required _is.UuidValue authUserId,
    required String publicationId,
    required _is.UuidValue studysetId,
  }) : super._(
         id: id,
         authUserId: authUserId,
         publicationId: publicationId,
         studysetId: studysetId,
       );

  /// Returns a shallow copy of this [LearningCopy]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  LearningCopy copyWith({
    Object? id = _Undefined,
    _is.UuidValue? authUserId,
    String? publicationId,
    _is.UuidValue? studysetId,
  }) {
    return LearningCopy(
      id: id is int? ? id : this.id,
      authUserId: authUserId ?? this.authUserId,
      publicationId: publicationId ?? this.publicationId,
      studysetId: studysetId ?? this.studysetId,
    );
  }
}

class LearningCopyUpdateTable extends _is.UpdateTable<LearningCopyTable> {
  LearningCopyUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<String, String> publicationId(String value) =>
      _is.ColumnValue(
        table.publicationId,
        value,
      );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> studysetId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.studysetId,
    value,
  );
}

class LearningCopyTable extends _is.Table<int?> {
  LearningCopyTable({super.tableRelation}) : super(tableName: 'learning_copy') {
    updateTable = LearningCopyUpdateTable(this);
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    publicationId = _is.ColumnString(
      'publicationId',
      this,
    );
    studysetId = _is.ColumnUuid(
      'studysetId',
      this,
    );
  }

  late final LearningCopyUpdateTable updateTable;

  /// Whose copy it is.
  late final _is.ColumnUuid authUserId;

  /// The publication's public id.
  late final _is.ColumnString publicationId;

  /// The person's studyset that is part of the copy.
  late final _is.ColumnUuid studysetId;

  @override
  List<_is.Column> get columns => [
    id,
    authUserId,
    publicationId,
    studysetId,
  ];
}

class LearningCopyInclude extends _is.IncludeObject {
  LearningCopyInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => LearningCopy.t;
}

class LearningCopyIncludeList extends _is.IncludeList {
  LearningCopyIncludeList._({
    _is.WhereExpressionBuilder<LearningCopyTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(LearningCopy.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => LearningCopy.t;
}

class LearningCopyRepository {
  const LearningCopyRepository._();

  /// Returns a list of [LearningCopy]s matching the given query parameters.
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
  Future<List<LearningCopy>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<LearningCopyTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<LearningCopyTable>? orderBy,
    _is.OrderByListBuilder<LearningCopyTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<LearningCopy>(
      where: where?.call(LearningCopy.t),
      orderBy: orderBy?.call(LearningCopy.t),
      orderByList: orderByList?.call(LearningCopy.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [LearningCopy]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `LearningCopy.t`.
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
  _ida.Stream<List<LearningCopy>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<LearningCopyTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<LearningCopyTable>? orderBy,
    _is.OrderByListBuilder<LearningCopyTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<LearningCopy>(
      where: where?.call(LearningCopy.t),
      orderBy: orderBy?.call(LearningCopy.t),
      orderByList: orderByList?.call(LearningCopy.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [LearningCopy] matching the given query parameters.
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
  Future<LearningCopy?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<LearningCopyTable>? where,
    int? offset,
    _is.OrderByBuilder<LearningCopyTable>? orderBy,
    _is.OrderByListBuilder<LearningCopyTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<LearningCopy>(
      where: where?.call(LearningCopy.t),
      orderBy: orderBy?.call(LearningCopy.t),
      orderByList: orderByList?.call(LearningCopy.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [LearningCopy] by its [id] or null if no such row exists.
  Future<LearningCopy?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<LearningCopy>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [LearningCopy]s in the list and returns the inserted rows.
  ///
  /// The returned [LearningCopy]s will have their `id` fields set.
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
  Future<List<LearningCopy>> insert(
    _is.DatabaseSession session,
    List<LearningCopy> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<LearningCopy>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [LearningCopy] and returns the inserted row.
  ///
  /// The returned [LearningCopy] will have its `id` field set.
  Future<LearningCopy> insertRow(
    _is.DatabaseSession session,
    LearningCopy row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<LearningCopy>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [LearningCopy]s in the list and returns the resulting rows.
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
  /// The returned [LearningCopy]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<LearningCopy>> upsert(
    _is.DatabaseSession session,
    List<LearningCopy> rows, {
    required _is.ColumnSelections<LearningCopyTable> conflictColumns,
    _is.ColumnSelections<LearningCopyTable>? updateColumns,
    _is.WhereExpressionBuilder<LearningCopyTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<LearningCopy>(
      rows,
      conflictColumns: conflictColumns(LearningCopy.t),
      updateColumns: updateColumns?.call(LearningCopy.t),
      updateWhere: updateWhere?.call(LearningCopy.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [LearningCopy] and returns the resulting row.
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
  /// The returned [LearningCopy] will have its `id` field set.
  Future<LearningCopy?> upsertRow(
    _is.DatabaseSession session,
    LearningCopy row, {
    required _is.ColumnSelections<LearningCopyTable> conflictColumns,
    _is.ColumnSelections<LearningCopyTable>? updateColumns,
    _is.WhereExpressionBuilder<LearningCopyTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<LearningCopy>(
      row,
      conflictColumns: conflictColumns(LearningCopy.t),
      updateColumns: updateColumns?.call(LearningCopy.t),
      updateWhere: updateWhere?.call(LearningCopy.t),
      transaction: transaction,
    );
  }

  /// Updates all [LearningCopy]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<LearningCopy>> update(
    _is.DatabaseSession session,
    List<LearningCopy> rows, {
    _is.ColumnSelections<LearningCopyTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<LearningCopy>(
      rows,
      columns: columns?.call(LearningCopy.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [LearningCopy]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<LearningCopy> updateRow(
    _is.DatabaseSession session,
    LearningCopy row, {
    _is.ColumnSelections<LearningCopyTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<LearningCopy>(
      row,
      columns: columns?.call(LearningCopy.t),
      transaction: transaction,
    );
  }

  /// Updates a single [LearningCopy] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<LearningCopy?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<LearningCopyUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<LearningCopy>(
      id,
      columnValues: columnValues(LearningCopy.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [LearningCopy]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<LearningCopy>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<LearningCopyUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<LearningCopyTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<LearningCopyTable>? orderBy,
    _is.OrderByListBuilder<LearningCopyTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<LearningCopy>(
      columnValues: columnValues(LearningCopy.t.updateTable),
      where: where(LearningCopy.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(LearningCopy.t),
      orderByList: orderByList?.call(LearningCopy.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [LearningCopy]s in the list and returns the deleted rows.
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
  Future<List<LearningCopy>> delete(
    _is.DatabaseSession session,
    List<LearningCopy> rows, {
    _is.OrderByBuilder<LearningCopyTable>? orderBy,
    _is.OrderByListBuilder<LearningCopyTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<LearningCopy>(
      rows,
      orderBy: orderBy?.call(LearningCopy.t),
      orderByList: orderByList?.call(LearningCopy.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [LearningCopy].
  Future<LearningCopy> deleteRow(
    _is.DatabaseSession session,
    LearningCopy row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<LearningCopy>(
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
  Future<List<LearningCopy>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<LearningCopyTable> where,
    _is.OrderByBuilder<LearningCopyTable>? orderBy,
    _is.OrderByListBuilder<LearningCopyTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<LearningCopy>(
      where: where(LearningCopy.t),
      orderBy: orderBy?.call(LearningCopy.t),
      orderByList: orderByList?.call(LearningCopy.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<LearningCopyTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<LearningCopy>(
      where: where?.call(LearningCopy.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [LearningCopy] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<LearningCopyTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<LearningCopy>(
      where: where(LearningCopy.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
