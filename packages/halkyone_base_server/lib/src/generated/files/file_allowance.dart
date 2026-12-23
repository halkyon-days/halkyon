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

/// More room for one person's files than the instance's default (decided
/// 2026-10-02): the operator grants it on request, by adding a row. Only the
/// server reads it; deleting the person deletes it.
abstract class FileAllowance
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  FileAllowance._({
    this.id,
    required this.authUserId,
    required this.maxBytes,
    this.note,
  });

  factory FileAllowance({
    int? id,
    required _is.UuidValue authUserId,
    required int maxBytes,
    String? note,
  }) = _FileAllowanceImpl;

  factory FileAllowance.fromJson(Map<String, dynamic> jsonSerialization) {
    return FileAllowance(
      id: jsonSerialization['id'] as int?,
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      maxBytes: jsonSerialization['maxBytes'] as int,
      note: jsonSerialization['note'] as String?,
    );
  }

  static final t = FileAllowanceTable();

  static const db = FileAllowanceRepository._();

  @override
  int? id;

  /// The person: the AuthUser's id.
  _is.UuidValue authUserId;

  /// How many bytes of files they may keep.
  int maxBytes;

  /// Why, for the operator (e.g. "asked by mail, 2026-10-02").
  String? note;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [FileAllowance]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  FileAllowance copyWith({
    int? id,
    _is.UuidValue? authUserId,
    int? maxBytes,
    String? note,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.FileAllowance',
      if (id != null) 'id': id,
      'authUserId': authUserId.toJson(),
      'maxBytes': maxBytes,
      if (note != null) 'note': note,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'halkyone_base.FileAllowance',
      if (id != null) 'id': id,
      'authUserId': authUserId.toJson(),
      'maxBytes': maxBytes,
      if (note != null) 'note': note,
    };
  }

  static FileAllowanceInclude include() {
    return FileAllowanceInclude._();
  }

  static FileAllowanceIncludeList includeList({
    _is.WhereExpressionBuilder<FileAllowanceTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FileAllowanceTable>? orderBy,
    _is.OrderByListBuilder<FileAllowanceTable>? orderByList,
    FileAllowanceInclude? include,
  }) {
    return FileAllowanceIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FileAllowance.t),
      orderByList: orderByList?.call(FileAllowance.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FileAllowanceImpl extends FileAllowance {
  _FileAllowanceImpl({
    int? id,
    required _is.UuidValue authUserId,
    required int maxBytes,
    String? note,
  }) : super._(
         id: id,
         authUserId: authUserId,
         maxBytes: maxBytes,
         note: note,
       );

  /// Returns a shallow copy of this [FileAllowance]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  FileAllowance copyWith({
    Object? id = _Undefined,
    _is.UuidValue? authUserId,
    int? maxBytes,
    Object? note = _Undefined,
  }) {
    return FileAllowance(
      id: id is int? ? id : this.id,
      authUserId: authUserId ?? this.authUserId,
      maxBytes: maxBytes ?? this.maxBytes,
      note: note is String? ? note : this.note,
    );
  }
}

class FileAllowanceUpdateTable extends _is.UpdateTable<FileAllowanceTable> {
  FileAllowanceUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<int, int> maxBytes(int value) => _is.ColumnValue(
    table.maxBytes,
    value,
  );

  _is.ColumnValue<String, String> note(String? value) => _is.ColumnValue(
    table.note,
    value,
  );
}

class FileAllowanceTable extends _is.Table<int?> {
  FileAllowanceTable({super.tableRelation})
    : super(tableName: 'file_allowance') {
    updateTable = FileAllowanceUpdateTable(this);
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    maxBytes = _is.ColumnInt(
      'maxBytes',
      this,
    );
    note = _is.ColumnString(
      'note',
      this,
    );
  }

  late final FileAllowanceUpdateTable updateTable;

  /// The person: the AuthUser's id.
  late final _is.ColumnUuid authUserId;

  /// How many bytes of files they may keep.
  late final _is.ColumnInt maxBytes;

  /// Why, for the operator (e.g. "asked by mail, 2026-10-02").
  late final _is.ColumnString note;

  @override
  List<_is.Column> get columns => [
    id,
    authUserId,
    maxBytes,
    note,
  ];
}

class FileAllowanceInclude extends _is.IncludeObject {
  FileAllowanceInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => FileAllowance.t;
}

class FileAllowanceIncludeList extends _is.IncludeList {
  FileAllowanceIncludeList._({
    _is.WhereExpressionBuilder<FileAllowanceTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(FileAllowance.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => FileAllowance.t;
}

class FileAllowanceRepository {
  const FileAllowanceRepository._();

  /// Returns a list of [FileAllowance]s matching the given query parameters.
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
  Future<List<FileAllowance>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FileAllowanceTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FileAllowanceTable>? orderBy,
    _is.OrderByListBuilder<FileAllowanceTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<FileAllowance>(
      where: where?.call(FileAllowance.t),
      orderBy: orderBy?.call(FileAllowance.t),
      orderByList: orderByList?.call(FileAllowance.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [FileAllowance]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `FileAllowance.t`.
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
  _ida.Stream<List<FileAllowance>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FileAllowanceTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FileAllowanceTable>? orderBy,
    _is.OrderByListBuilder<FileAllowanceTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<FileAllowance>(
      where: where?.call(FileAllowance.t),
      orderBy: orderBy?.call(FileAllowance.t),
      orderByList: orderByList?.call(FileAllowance.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [FileAllowance] matching the given query parameters.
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
  Future<FileAllowance?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FileAllowanceTable>? where,
    int? offset,
    _is.OrderByBuilder<FileAllowanceTable>? orderBy,
    _is.OrderByListBuilder<FileAllowanceTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<FileAllowance>(
      where: where?.call(FileAllowance.t),
      orderBy: orderBy?.call(FileAllowance.t),
      orderByList: orderByList?.call(FileAllowance.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [FileAllowance] by its [id] or null if no such row exists.
  Future<FileAllowance?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<FileAllowance>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [FileAllowance]s in the list and returns the inserted rows.
  ///
  /// The returned [FileAllowance]s will have their `id` fields set.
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
  Future<List<FileAllowance>> insert(
    _is.DatabaseSession session,
    List<FileAllowance> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<FileAllowance>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [FileAllowance] and returns the inserted row.
  ///
  /// The returned [FileAllowance] will have its `id` field set.
  Future<FileAllowance> insertRow(
    _is.DatabaseSession session,
    FileAllowance row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<FileAllowance>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [FileAllowance]s in the list and returns the resulting rows.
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
  /// The returned [FileAllowance]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FileAllowance>> upsert(
    _is.DatabaseSession session,
    List<FileAllowance> rows, {
    required _is.ColumnSelections<FileAllowanceTable> conflictColumns,
    _is.ColumnSelections<FileAllowanceTable>? updateColumns,
    _is.WhereExpressionBuilder<FileAllowanceTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<FileAllowance>(
      rows,
      conflictColumns: conflictColumns(FileAllowance.t),
      updateColumns: updateColumns?.call(FileAllowance.t),
      updateWhere: updateWhere?.call(FileAllowance.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [FileAllowance] and returns the resulting row.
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
  /// The returned [FileAllowance] will have its `id` field set.
  Future<FileAllowance?> upsertRow(
    _is.DatabaseSession session,
    FileAllowance row, {
    required _is.ColumnSelections<FileAllowanceTable> conflictColumns,
    _is.ColumnSelections<FileAllowanceTable>? updateColumns,
    _is.WhereExpressionBuilder<FileAllowanceTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<FileAllowance>(
      row,
      conflictColumns: conflictColumns(FileAllowance.t),
      updateColumns: updateColumns?.call(FileAllowance.t),
      updateWhere: updateWhere?.call(FileAllowance.t),
      transaction: transaction,
    );
  }

  /// Updates all [FileAllowance]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FileAllowance>> update(
    _is.DatabaseSession session,
    List<FileAllowance> rows, {
    _is.ColumnSelections<FileAllowanceTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<FileAllowance>(
      rows,
      columns: columns?.call(FileAllowance.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [FileAllowance]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<FileAllowance> updateRow(
    _is.DatabaseSession session,
    FileAllowance row, {
    _is.ColumnSelections<FileAllowanceTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<FileAllowance>(
      row,
      columns: columns?.call(FileAllowance.t),
      transaction: transaction,
    );
  }

  /// Updates a single [FileAllowance] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<FileAllowance?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<FileAllowanceUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<FileAllowance>(
      id,
      columnValues: columnValues(FileAllowance.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [FileAllowance]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FileAllowance>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<FileAllowanceUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<FileAllowanceTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<FileAllowanceTable>? orderBy,
    _is.OrderByListBuilder<FileAllowanceTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<FileAllowance>(
      columnValues: columnValues(FileAllowance.t.updateTable),
      where: where(FileAllowance.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FileAllowance.t),
      orderByList: orderByList?.call(FileAllowance.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [FileAllowance]s in the list and returns the deleted rows.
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
  Future<List<FileAllowance>> delete(
    _is.DatabaseSession session,
    List<FileAllowance> rows, {
    _is.OrderByBuilder<FileAllowanceTable>? orderBy,
    _is.OrderByListBuilder<FileAllowanceTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<FileAllowance>(
      rows,
      orderBy: orderBy?.call(FileAllowance.t),
      orderByList: orderByList?.call(FileAllowance.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [FileAllowance].
  Future<FileAllowance> deleteRow(
    _is.DatabaseSession session,
    FileAllowance row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<FileAllowance>(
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
  Future<List<FileAllowance>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FileAllowanceTable> where,
    _is.OrderByBuilder<FileAllowanceTable>? orderBy,
    _is.OrderByListBuilder<FileAllowanceTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<FileAllowance>(
      where: where(FileAllowance.t),
      orderBy: orderBy?.call(FileAllowance.t),
      orderByList: orderByList?.call(FileAllowance.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<FileAllowanceTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<FileAllowance>(
      where: where?.call(FileAllowance.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [FileAllowance] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<FileAllowanceTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<FileAllowance>(
      where: where(FileAllowance.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
