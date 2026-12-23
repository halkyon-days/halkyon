/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member
// ignore_for_file: dead_code, unnecessary_null_comparison

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'dart:async' as _ida;
import 'dart:typed_data' as _idt;

import 'package:halkyone_taygete_server/src/generated/protocol.dart'
    as _i1zngwsy;
import 'package:serverpod/serverpod.dart' as _is;

import '../day/day.dart' as _irdxguic;

/// A chunk of a day's 24/7 heart rate from the Polar Loop (ADR 0030, D37):
/// up to three hours of samples, in its sealed payload (D7) as a workout's
/// series are, sealed for its day (`bound`). Its ID is made from its day's and
/// its place in the day, so the day read again rewrites the same chunks.
/// Synced; it goes with its day.
abstract class DaySeries
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  DaySeries._({
    this.id,
    this.spaceId,
    required this.dayId,
    this.day,
    this.keyId,
    required this.payload,
    this.nonce,
  });

  factory DaySeries({
    _is.UuidValue? id,
    int? spaceId,
    required _is.UuidValue dayId,
    _irdxguic.Day? day,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) = _DaySeriesImpl;

  factory DaySeries.fromJson(Map<String, dynamic> jsonSerialization) {
    return DaySeries(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      spaceId: jsonSerialization['spaceId'] as int?,
      dayId: _is.UuidValueJsonExtension.fromJson(jsonSerialization['dayId']),
      day: jsonSerialization['day'] == null
          ? null
          : _i1zngwsy.Protocol().deserialize<_irdxguic.Day>(
              jsonSerialization['day'],
            ),
      keyId: jsonSerialization['keyId'] as String?,
      payload: _is.ByteDataJsonExtension.fromJson(jsonSerialization['payload']),
      nonce: jsonSerialization['nonce'] == null
          ? null
          : _is.ByteDataJsonExtension.fromJson(jsonSerialization['nonce']),
    );
  }

  static final t = DaySeriesTable();

  static const db = DaySeriesRepository._();

  @override
  _is.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  _is.UuidValue dayId;

  /// The day it is part of.
  _irdxguic.Day? day;

  /// The key it is sealed with (ADR 0002's envelope); never null in Taygete.
  String? keyId;

  /// The content, sealed: gzipped UTF-8 JSON with a `schemaVersion` once
  /// opened.
  _idt.ByteData payload;

  /// The sealing's nonce (ADR 0002's envelope).
  _idt.ByteData? nonce;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [DaySeries]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  DaySeries copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    int? spaceId,
    _is.UuidValue? dayId,
    _irdxguic.Day? day = const _UndefinedDaySeries$day(),
    String? keyId,
    _idt.ByteData? payload,
    _idt.ByteData? nonce,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'DaySeries',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'dayId': dayId.toJson(),
      if (day != null) 'day': day?.toJson(),
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'DaySeries',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'dayId': dayId.toJson(),
      if (day != null) 'day': day?.toJsonForProtocol(),
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  static DaySeriesInclude include({_irdxguic.DayInclude? day}) {
    return DaySeriesInclude._(day: day);
  }

  static DaySeriesIncludeList includeList({
    _is.WhereExpressionBuilder<DaySeriesTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DaySeriesTable>? orderBy,
    _is.OrderByListBuilder<DaySeriesTable>? orderByList,
    DaySeriesInclude? include,
  }) {
    return DaySeriesIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(DaySeries.t),
      orderByList: orderByList?.call(DaySeries.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedDaySeries$day extends _is.UndefinedSentinel
    implements _irdxguic.Day {
  const _UndefinedDaySeries$day();
}

class _DaySeriesImpl extends DaySeries {
  _DaySeriesImpl({
    _is.UuidValue? id,
    int? spaceId,
    required _is.UuidValue dayId,
    _irdxguic.Day? day,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) : super._(
         id: id,
         spaceId: spaceId,
         dayId: dayId,
         day: day,
         keyId: keyId,
         payload: payload,
         nonce: nonce,
       );

  /// Returns a shallow copy of this [DaySeries]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  DaySeries copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    _is.UuidValue? dayId,
    _irdxguic.Day? day = const _UndefinedDaySeries$day(),
    Object? keyId = _Undefined,
    _idt.ByteData? payload,
    Object? nonce = _Undefined,
  }) {
    return DaySeries(
      id: id is _is.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      dayId: dayId ?? this.dayId,
      day: day is _is.UndefinedSentinel ? this.day?.copyWith() : day,
      keyId: keyId is String? ? keyId : this.keyId,
      payload: payload ?? this.payload.clone(),
      nonce: nonce is _idt.ByteData? ? nonce : this.nonce?.clone(),
    );
  }
}

class DaySeriesUpdateTable extends _is.UpdateTable<DaySeriesTable> {
  DaySeriesUpdateTable(super.table);

  _is.ColumnValue<int, int> spaceId(int? value) => _is.ColumnValue(
    table.spaceId,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> dayId(_is.UuidValue value) =>
      _is.ColumnValue(
        table.dayId,
        value,
      );

  _is.ColumnValue<String, String> keyId(String? value) => _is.ColumnValue(
    table.keyId,
    value,
  );

  _is.ColumnValue<_idt.ByteData, _idt.ByteData> payload(_idt.ByteData value) =>
      _is.ColumnValue(
        table.payload,
        value,
      );

  _is.ColumnValue<_idt.ByteData, _idt.ByteData> nonce(_idt.ByteData? value) =>
      _is.ColumnValue(
        table.nonce,
        value,
      );
}

class DaySeriesTable extends _is.Table<_is.UuidValue?> {
  DaySeriesTable({super.tableRelation}) : super(tableName: 'day_series') {
    updateTable = DaySeriesUpdateTable(this);
    spaceId = _is.ColumnInt(
      'spaceId',
      this,
    );
    dayId = _is.ColumnUuid(
      'dayId',
      this,
    );
    keyId = _is.ColumnString(
      'keyId',
      this,
    );
    payload = _is.ColumnByteData(
      'payload',
      this,
    );
    nonce = _is.ColumnByteData(
      'nonce',
      this,
    );
  }

  late final DaySeriesUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _is.ColumnInt spaceId;

  late final _is.ColumnUuid dayId;

  /// The day it is part of.
  _irdxguic.DayTable? _day;

  /// The key it is sealed with (ADR 0002's envelope); never null in Taygete.
  late final _is.ColumnString keyId;

  /// The content, sealed: gzipped UTF-8 JSON with a `schemaVersion` once
  /// opened.
  late final _is.ColumnByteData payload;

  /// The sealing's nonce (ADR 0002's envelope).
  late final _is.ColumnByteData nonce;

  _irdxguic.DayTable get day {
    if (_day != null) return _day!;
    _day = _is.createRelationTable(
      relationFieldName: 'day',
      field: DaySeries.t.dayId,
      foreignField: _irdxguic.Day.t.id,
      tableRelation: tableRelation,
      createTable: (foreignTableRelation) =>
          _irdxguic.DayTable(tableRelation: foreignTableRelation),
    );
    return _day!;
  }

  @override
  List<_is.Column> get columns => [
    id,
    spaceId,
    dayId,
    keyId,
    payload,
    nonce,
  ];

  @override
  _is.Table? getRelationTable(String relationField) {
    if (relationField == 'day') {
      return day;
    }
    return null;
  }
}

class DaySeriesInclude extends _is.IncludeObject {
  DaySeriesInclude._({_irdxguic.DayInclude? day}) {
    _day = day;
  }

  _irdxguic.DayInclude? _day;

  @override
  Map<String, _is.Include?> get includes => {'day': _day};

  @override
  _is.Table<_is.UuidValue?> get table => DaySeries.t;
}

class DaySeriesIncludeList extends _is.IncludeList {
  DaySeriesIncludeList._({
    _is.WhereExpressionBuilder<DaySeriesTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(DaySeries.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => DaySeries.t;
}

class DaySeriesRepository {
  const DaySeriesRepository._();

  final attachRow = const DaySeriesAttachRowRepository._();

  /// Returns a list of [DaySeries]s matching the given query parameters.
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
  Future<List<DaySeries>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DaySeriesTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DaySeriesTable>? orderBy,
    _is.OrderByListBuilder<DaySeriesTable>? orderByList,
    _is.Transaction? transaction,
    DaySeriesInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<DaySeries>(
      where: where?.call(DaySeries.t),
      orderBy: orderBy?.call(DaySeries.t),
      orderByList: orderByList?.call(DaySeries.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [DaySeries]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `DaySeries.t`.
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
  _ida.Stream<List<DaySeries>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DaySeriesTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DaySeriesTable>? orderBy,
    _is.OrderByListBuilder<DaySeriesTable>? orderByList,
    DaySeriesInclude? include,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<DaySeries>(
      where: where?.call(DaySeries.t),
      orderBy: orderBy?.call(DaySeries.t),
      orderByList: orderByList?.call(DaySeries.t),
      limit: limit,
      offset: offset,
      include: include,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [DaySeries] matching the given query parameters.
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
  Future<DaySeries?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DaySeriesTable>? where,
    int? offset,
    _is.OrderByBuilder<DaySeriesTable>? orderBy,
    _is.OrderByListBuilder<DaySeriesTable>? orderByList,
    _is.Transaction? transaction,
    DaySeriesInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<DaySeries>(
      where: where?.call(DaySeries.t),
      orderBy: orderBy?.call(DaySeries.t),
      orderByList: orderByList?.call(DaySeries.t),
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [DaySeries] by its [id] or null if no such row exists.
  Future<DaySeries?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    DaySeriesInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<DaySeries>(
      id,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [DaySeries]s in the list and returns the inserted rows.
  ///
  /// The returned [DaySeries]s will have their `id` fields set.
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
  Future<List<DaySeries>> insert(
    _is.DatabaseSession session,
    List<DaySeries> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<DaySeries>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [DaySeries] and returns the inserted row.
  ///
  /// The returned [DaySeries] will have its `id` field set.
  Future<DaySeries> insertRow(
    _is.DatabaseSession session,
    DaySeries row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<DaySeries>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [DaySeries]s in the list and returns the resulting rows.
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
  /// The returned [DaySeries]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<DaySeries>> upsert(
    _is.DatabaseSession session,
    List<DaySeries> rows, {
    required _is.ColumnSelections<DaySeriesTable> conflictColumns,
    _is.ColumnSelections<DaySeriesTable>? updateColumns,
    _is.WhereExpressionBuilder<DaySeriesTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<DaySeries>(
      rows,
      conflictColumns: conflictColumns(DaySeries.t),
      updateColumns: updateColumns?.call(DaySeries.t),
      updateWhere: updateWhere?.call(DaySeries.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [DaySeries] and returns the resulting row.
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
  /// The returned [DaySeries] will have its `id` field set.
  Future<DaySeries?> upsertRow(
    _is.DatabaseSession session,
    DaySeries row, {
    required _is.ColumnSelections<DaySeriesTable> conflictColumns,
    _is.ColumnSelections<DaySeriesTable>? updateColumns,
    _is.WhereExpressionBuilder<DaySeriesTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<DaySeries>(
      row,
      conflictColumns: conflictColumns(DaySeries.t),
      updateColumns: updateColumns?.call(DaySeries.t),
      updateWhere: updateWhere?.call(DaySeries.t),
      transaction: transaction,
    );
  }

  /// Updates all [DaySeries]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<DaySeries>> update(
    _is.DatabaseSession session,
    List<DaySeries> rows, {
    _is.ColumnSelections<DaySeriesTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<DaySeries>(
      rows,
      columns: columns?.call(DaySeries.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [DaySeries]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<DaySeries> updateRow(
    _is.DatabaseSession session,
    DaySeries row, {
    _is.ColumnSelections<DaySeriesTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<DaySeries>(
      row,
      columns: columns?.call(DaySeries.t),
      transaction: transaction,
    );
  }

  /// Updates a single [DaySeries] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<DaySeries?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<DaySeriesUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<DaySeries>(
      id,
      columnValues: columnValues(DaySeries.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [DaySeries]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<DaySeries>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<DaySeriesUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<DaySeriesTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DaySeriesTable>? orderBy,
    _is.OrderByListBuilder<DaySeriesTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<DaySeries>(
      columnValues: columnValues(DaySeries.t.updateTable),
      where: where(DaySeries.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(DaySeries.t),
      orderByList: orderByList?.call(DaySeries.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [DaySeries]s in the list and returns the deleted rows.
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
  Future<List<DaySeries>> delete(
    _is.DatabaseSession session,
    List<DaySeries> rows, {
    _is.OrderByBuilder<DaySeriesTable>? orderBy,
    _is.OrderByListBuilder<DaySeriesTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<DaySeries>(
      rows,
      orderBy: orderBy?.call(DaySeries.t),
      orderByList: orderByList?.call(DaySeries.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [DaySeries].
  Future<DaySeries> deleteRow(
    _is.DatabaseSession session,
    DaySeries row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<DaySeries>(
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
  Future<List<DaySeries>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<DaySeriesTable> where,
    _is.OrderByBuilder<DaySeriesTable>? orderBy,
    _is.OrderByListBuilder<DaySeriesTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<DaySeries>(
      where: where(DaySeries.t),
      orderBy: orderBy?.call(DaySeries.t),
      orderByList: orderByList?.call(DaySeries.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DaySeriesTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<DaySeries>(
      where: where?.call(DaySeries.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [DaySeries] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<DaySeriesTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<DaySeries>(
      where: where(DaySeries.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}

class DaySeriesAttachRowRepository {
  const DaySeriesAttachRowRepository._();

  /// Creates a relation between the given [DaySeries] and [Day]
  /// by setting the [DaySeries]'s foreign key `dayId` to refer to the [Day].
  Future<void> day(
    _is.DatabaseSession session,
    DaySeries daySeries,
    _irdxguic.Day day, {
    _is.Transaction? transaction,
  }) async {
    if (daySeries.id == null) {
      throw ArgumentError.notNull('daySeries.id');
    }
    if (day.id == null) {
      throw ArgumentError.notNull('day.id');
    }

    var $daySeries = daySeries.copyWith(dayId: day.id);
    await session.db.updateRow<DaySeries>(
      $daySeries,
      columns: [DaySeries.t.dayId],
      transaction: transaction,
    );
  }
}
