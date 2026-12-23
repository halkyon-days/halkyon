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

/// How far a PDF has been read, as an entry that is never changed once written:
/// the furthest page isn't stored but derived from these, as a card's schedule
/// is from its reviews, so reading on two devices never conflicts. An entry is
/// written only when the furthest page grows, so a PDF has at most an entry per
/// page per fresh start. Synced; the entry goes with its PDF.
abstract class PdfReading
    implements _isd.TableRow<_isc.UuidValue?>, _isc.ProtocolSerialization {
  PdfReading._({
    this.id,
    this.spaceId,
    required this.pdfSourceId,
    required this.readAt,
    required this.kind,
    required this.page,
  });

  factory PdfReading({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue pdfSourceId,
    required DateTime readAt,
    required String kind,
    required int page,
  }) = _PdfReadingImpl;

  factory PdfReading.fromJson(Map<String, dynamic> jsonSerialization) {
    return PdfReading(
      id: jsonSerialization['id'] == null
          ? null
          : _isc.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      spaceId: jsonSerialization['spaceId'] as int?,
      pdfSourceId: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['pdfSourceId'],
      ),
      readAt: _isc.DateTimeJsonExtension.fromJson(jsonSerialization['readAt']),
      kind: jsonSerialization['kind'] as String,
      page: jsonSerialization['page'] as int,
    );
  }

  static final t = PdfReadingTable();

  static const db = PdfReadingRepository._();

  @override
  _isc.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  /// The PDF read.
  _isc.UuidValue pdfSourceId;

  /// When, in UTC.
  DateTime readAt;

  /// 'reached' for a page reached (marking the PDF finished reaches its last
  /// page); 'reset' for a fresh start: the furthest page is the furthest
  /// reached since the last one.
  String kind;

  /// The page reached, from 1; 0 for 'reset'.
  int page;

  @override
  _isd.Table<_isc.UuidValue?> get table => t;

  /// Returns a shallow copy of this [PdfReading]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  PdfReading copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    int? spaceId,
    _isc.UuidValue? pdfSourceId,
    DateTime? readAt,
    String? kind,
    int? page,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'PdfReading',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'pdfSourceId': pdfSourceId.toJson(),
      'readAt': readAt.toJson(),
      'kind': kind,
      'page': page,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'PdfReading',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'pdfSourceId': pdfSourceId.toJson(),
      'readAt': readAt.toJson(),
      'kind': kind,
      'page': page,
    };
  }

  static PdfReadingInclude include() {
    return PdfReadingInclude._();
  }

  static PdfReadingIncludeList includeList({
    _isd.WhereExpressionBuilder<PdfReadingTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<PdfReadingTable>? orderBy,
    _isd.OrderByListBuilder<PdfReadingTable>? orderByList,
    PdfReadingInclude? include,
  }) {
    return PdfReadingIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(PdfReading.t),
      orderByList: orderByList?.call(PdfReading.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _PdfReadingImpl extends PdfReading {
  _PdfReadingImpl({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue pdfSourceId,
    required DateTime readAt,
    required String kind,
    required int page,
  }) : super._(
         id: id,
         spaceId: spaceId,
         pdfSourceId: pdfSourceId,
         readAt: readAt,
         kind: kind,
         page: page,
       );

  /// Returns a shallow copy of this [PdfReading]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  PdfReading copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    _isc.UuidValue? pdfSourceId,
    DateTime? readAt,
    String? kind,
    int? page,
  }) {
    return PdfReading(
      id: id is _isc.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      pdfSourceId: pdfSourceId ?? this.pdfSourceId,
      readAt: readAt ?? this.readAt,
      kind: kind ?? this.kind,
      page: page ?? this.page,
    );
  }
}

class PdfReadingUpdateTable extends _isd.UpdateTable<PdfReadingTable> {
  PdfReadingUpdateTable(super.table);

  _isd.ColumnValue<int, int> spaceId(int? value) => _isd.ColumnValue(
    table.spaceId,
    value,
  );

  _isd.ColumnValue<_isc.UuidValue, _isc.UuidValue> pdfSourceId(
    _isc.UuidValue value,
  ) => _isd.ColumnValue(
    table.pdfSourceId,
    value,
  );

  _isd.ColumnValue<DateTime, DateTime> readAt(DateTime value) =>
      _isd.ColumnValue(
        table.readAt,
        value,
      );

  _isd.ColumnValue<String, String> kind(String value) => _isd.ColumnValue(
    table.kind,
    value,
  );

  _isd.ColumnValue<int, int> page(int value) => _isd.ColumnValue(
    table.page,
    value,
  );
}

class PdfReadingTable extends _isd.Table<_isc.UuidValue?> {
  PdfReadingTable({super.tableRelation}) : super(tableName: 'pdf_reading') {
    updateTable = PdfReadingUpdateTable(this);
    spaceId = _isd.ColumnInt(
      'spaceId',
      this,
    );
    pdfSourceId = _isd.ColumnUuid(
      'pdfSourceId',
      this,
    );
    readAt = _isd.ColumnDateTime(
      'readAt',
      this,
    );
    kind = _isd.ColumnString(
      'kind',
      this,
    );
    page = _isd.ColumnInt(
      'page',
      this,
    );
  }

  late final PdfReadingUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _isd.ColumnInt spaceId;

  /// The PDF read.
  late final _isd.ColumnUuid pdfSourceId;

  /// When, in UTC.
  late final _isd.ColumnDateTime readAt;

  /// 'reached' for a page reached (marking the PDF finished reaches its last
  /// page); 'reset' for a fresh start: the furthest page is the furthest
  /// reached since the last one.
  late final _isd.ColumnString kind;

  /// The page reached, from 1; 0 for 'reset'.
  late final _isd.ColumnInt page;

  @override
  List<_isd.Column> get columns => [
    id,
    spaceId,
    pdfSourceId,
    readAt,
    kind,
    page,
  ];
}

class PdfReadingInclude extends _isd.IncludeObject {
  PdfReadingInclude._();

  @override
  Map<String, _isd.Include?> get includes => {};

  @override
  _isd.Table<_isc.UuidValue?> get table => PdfReading.t;
}

class PdfReadingIncludeList extends _isd.IncludeList {
  PdfReadingIncludeList._({
    _isd.WhereExpressionBuilder<PdfReadingTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(PdfReading.t);
  }

  @override
  Map<String, _isd.Include?> get includes => include?.includes ?? {};

  @override
  _isd.Table<_isc.UuidValue?> get table => PdfReading.t;
}

class PdfReadingRepository {
  const PdfReadingRepository._();

  /// Returns a list of [PdfReading]s matching the given query parameters.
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
  Future<List<PdfReading>> find(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<PdfReadingTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<PdfReadingTable>? orderBy,
    _isd.OrderByListBuilder<PdfReadingTable>? orderByList,
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<PdfReading>(
      where: where?.call(PdfReading.t),
      orderBy: orderBy?.call(PdfReading.t),
      orderByList: orderByList?.call(PdfReading.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [PdfReading]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `PdfReading.t`.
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
  _ida.Stream<List<PdfReading>> watch(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<PdfReadingTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<PdfReadingTable>? orderBy,
    _isd.OrderByListBuilder<PdfReadingTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_isd.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<PdfReading>(
      where: where?.call(PdfReading.t),
      orderBy: orderBy?.call(PdfReading.t),
      orderByList: orderByList?.call(PdfReading.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [PdfReading] matching the given query parameters.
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
  Future<PdfReading?> findFirstRow(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<PdfReadingTable>? where,
    int? offset,
    _isd.OrderByBuilder<PdfReadingTable>? orderBy,
    _isd.OrderByListBuilder<PdfReadingTable>? orderByList,
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<PdfReading>(
      where: where?.call(PdfReading.t),
      orderBy: orderBy?.call(PdfReading.t),
      orderByList: orderByList?.call(PdfReading.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [PdfReading] by its [id] or null if no such row exists.
  Future<PdfReading?> findById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<PdfReading>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [PdfReading]s in the list and returns the inserted rows.
  ///
  /// The returned [PdfReading]s will have their `id` fields set.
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
  Future<List<PdfReading>> insert(
    _isd.DatabaseSession session,
    List<PdfReading> rows, {
    _isd.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<PdfReading>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [PdfReading] and returns the inserted row.
  ///
  /// The returned [PdfReading] will have its `id` field set.
  Future<PdfReading> insertRow(
    _isd.DatabaseSession session,
    PdfReading row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.insertRow<PdfReading>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [PdfReading]s in the list and returns the resulting rows.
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
  /// The returned [PdfReading]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PdfReading>> upsert(
    _isd.DatabaseSession session,
    List<PdfReading> rows, {
    required _isd.ColumnSelections<PdfReadingTable> conflictColumns,
    _isd.ColumnSelections<PdfReadingTable>? updateColumns,
    _isd.WhereExpressionBuilder<PdfReadingTable>? updateWhere,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<PdfReading>(
      rows,
      conflictColumns: conflictColumns(PdfReading.t),
      updateColumns: updateColumns?.call(PdfReading.t),
      updateWhere: updateWhere?.call(PdfReading.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [PdfReading] and returns the resulting row.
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
  /// The returned [PdfReading] will have its `id` field set.
  Future<PdfReading?> upsertRow(
    _isd.DatabaseSession session,
    PdfReading row, {
    required _isd.ColumnSelections<PdfReadingTable> conflictColumns,
    _isd.ColumnSelections<PdfReadingTable>? updateColumns,
    _isd.WhereExpressionBuilder<PdfReadingTable>? updateWhere,
    _isd.Transaction? transaction,
  }) async {
    return session.db.upsertRow<PdfReading>(
      row,
      conflictColumns: conflictColumns(PdfReading.t),
      updateColumns: updateColumns?.call(PdfReading.t),
      updateWhere: updateWhere?.call(PdfReading.t),
      transaction: transaction,
    );
  }

  /// Updates all [PdfReading]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PdfReading>> update(
    _isd.DatabaseSession session,
    List<PdfReading> rows, {
    _isd.ColumnSelections<PdfReadingTable>? columns,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<PdfReading>(
      rows,
      columns: columns?.call(PdfReading.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [PdfReading]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<PdfReading> updateRow(
    _isd.DatabaseSession session,
    PdfReading row, {
    _isd.ColumnSelections<PdfReadingTable>? columns,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateRow<PdfReading>(
      row,
      columns: columns?.call(PdfReading.t),
      transaction: transaction,
    );
  }

  /// Updates a single [PdfReading] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<PdfReading?> updateById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    required _isd.ColumnValueListBuilder<PdfReadingUpdateTable> columnValues,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateById<PdfReading>(
      id,
      columnValues: columnValues(PdfReading.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [PdfReading]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PdfReading>> updateWhere(
    _isd.DatabaseSession session, {
    required _isd.ColumnValueListBuilder<PdfReadingUpdateTable> columnValues,
    required _isd.WhereExpressionBuilder<PdfReadingTable> where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<PdfReadingTable>? orderBy,
    _isd.OrderByListBuilder<PdfReadingTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<PdfReading>(
      columnValues: columnValues(PdfReading.t.updateTable),
      where: where(PdfReading.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(PdfReading.t),
      orderByList: orderByList?.call(PdfReading.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [PdfReading]s in the list and returns the deleted rows.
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
  Future<List<PdfReading>> delete(
    _isd.DatabaseSession session,
    List<PdfReading> rows, {
    _isd.OrderByBuilder<PdfReadingTable>? orderBy,
    _isd.OrderByListBuilder<PdfReadingTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<PdfReading>(
      rows,
      orderBy: orderBy?.call(PdfReading.t),
      orderByList: orderByList?.call(PdfReading.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [PdfReading].
  Future<PdfReading> deleteRow(
    _isd.DatabaseSession session,
    PdfReading row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.deleteRow<PdfReading>(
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
  Future<List<PdfReading>> deleteWhere(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<PdfReadingTable> where,
    _isd.OrderByBuilder<PdfReadingTable>? orderBy,
    _isd.OrderByListBuilder<PdfReadingTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<PdfReading>(
      where: where(PdfReading.t),
      orderBy: orderBy?.call(PdfReading.t),
      orderByList: orderByList?.call(PdfReading.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<PdfReadingTable>? where,
    int? limit,
    _isd.Transaction? transaction,
  }) async {
    return session.db.count<PdfReading>(
      where: where?.call(PdfReading.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [PdfReading] rows matching the [where] expression.
  Future<void> lockRows(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<PdfReadingTable> where,
    required _isd.LockMode lockMode,
    required _isd.Transaction transaction,
    _isd.LockBehavior lockBehavior = _isd.LockBehavior.wait,
  }) async {
    return session.db.lockRows<PdfReading>(
      where: where(PdfReading.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
