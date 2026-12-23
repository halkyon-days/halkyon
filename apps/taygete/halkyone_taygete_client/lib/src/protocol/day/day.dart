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
import 'dart:typed_data' as _idt;

import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'package:serverpod_database/serverpod_database.dart' as _isd;

/// A day as the person's Polar Loop counted it (ADR 0030, D37): its date, its
/// steps, distance, calories and time in each activity class, its Nightly
/// Recharge and skin temperature, all in its sealed payload (D7). One row per
/// person and date, its ID made from both on the device, so a day read again
/// (today, as it goes on) or on another phone writes the same row, the last
/// writer winning. Its heart rate is its series (`day_series`). Synced.
abstract class Day
    implements _isd.TableRow<_isc.UuidValue?>, _isc.ProtocolSerialization {
  Day._({
    this.id,
    this.spaceId,
    this.keyId,
    required this.payload,
    this.nonce,
  });

  factory Day({
    _isc.UuidValue? id,
    int? spaceId,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) = _DayImpl;

  factory Day.fromJson(Map<String, dynamic> jsonSerialization) {
    return Day(
      id: jsonSerialization['id'] == null
          ? null
          : _isc.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      spaceId: jsonSerialization['spaceId'] as int?,
      keyId: jsonSerialization['keyId'] as String?,
      payload: _isc.ByteDataJsonExtension.fromJson(
        jsonSerialization['payload'],
      ),
      nonce: jsonSerialization['nonce'] == null
          ? null
          : _isc.ByteDataJsonExtension.fromJson(jsonSerialization['nonce']),
    );
  }

  static final t = DayTable();

  static const db = DayRepository._();

  @override
  _isc.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  /// The key it is sealed with (ADR 0002's envelope); never null in Taygete.
  String? keyId;

  /// The content, sealed: gzipped UTF-8 JSON with a `schemaVersion` once
  /// opened.
  _idt.ByteData payload;

  /// The sealing's nonce (ADR 0002's envelope).
  _idt.ByteData? nonce;

  @override
  _isd.Table<_isc.UuidValue?> get table => t;

  /// Returns a shallow copy of this [Day]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  Day copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    int? spaceId,
    String? keyId,
    _idt.ByteData? payload,
    _idt.ByteData? nonce,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Day',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'Day',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  static DayInclude include() {
    return DayInclude._();
  }

  static DayIncludeList includeList({
    _isd.WhereExpressionBuilder<DayTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<DayTable>? orderBy,
    _isd.OrderByListBuilder<DayTable>? orderByList,
    DayInclude? include,
  }) {
    return DayIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Day.t),
      orderByList: orderByList?.call(Day.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _DayImpl extends Day {
  _DayImpl({
    _isc.UuidValue? id,
    int? spaceId,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) : super._(
         id: id,
         spaceId: spaceId,
         keyId: keyId,
         payload: payload,
         nonce: nonce,
       );

  /// Returns a shallow copy of this [Day]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  Day copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    Object? keyId = _Undefined,
    _idt.ByteData? payload,
    Object? nonce = _Undefined,
  }) {
    return Day(
      id: id is _isc.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      keyId: keyId is String? ? keyId : this.keyId,
      payload: payload ?? this.payload.clone(),
      nonce: nonce is _idt.ByteData? ? nonce : this.nonce?.clone(),
    );
  }
}

class DayUpdateTable extends _isd.UpdateTable<DayTable> {
  DayUpdateTable(super.table);

  _isd.ColumnValue<int, int> spaceId(int? value) => _isd.ColumnValue(
    table.spaceId,
    value,
  );

  _isd.ColumnValue<String, String> keyId(String? value) => _isd.ColumnValue(
    table.keyId,
    value,
  );

  _isd.ColumnValue<_idt.ByteData, _idt.ByteData> payload(_idt.ByteData value) =>
      _isd.ColumnValue(
        table.payload,
        value,
      );

  _isd.ColumnValue<_idt.ByteData, _idt.ByteData> nonce(_idt.ByteData? value) =>
      _isd.ColumnValue(
        table.nonce,
        value,
      );
}

class DayTable extends _isd.Table<_isc.UuidValue?> {
  DayTable({super.tableRelation}) : super(tableName: 'day') {
    updateTable = DayUpdateTable(this);
    spaceId = _isd.ColumnInt(
      'spaceId',
      this,
    );
    keyId = _isd.ColumnString(
      'keyId',
      this,
    );
    payload = _isd.ColumnByteData(
      'payload',
      this,
    );
    nonce = _isd.ColumnByteData(
      'nonce',
      this,
    );
  }

  late final DayUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _isd.ColumnInt spaceId;

  /// The key it is sealed with (ADR 0002's envelope); never null in Taygete.
  late final _isd.ColumnString keyId;

  /// The content, sealed: gzipped UTF-8 JSON with a `schemaVersion` once
  /// opened.
  late final _isd.ColumnByteData payload;

  /// The sealing's nonce (ADR 0002's envelope).
  late final _isd.ColumnByteData nonce;

  @override
  List<_isd.Column> get columns => [
    id,
    spaceId,
    keyId,
    payload,
    nonce,
  ];
}

class DayInclude extends _isd.IncludeObject {
  DayInclude._();

  @override
  Map<String, _isd.Include?> get includes => {};

  @override
  _isd.Table<_isc.UuidValue?> get table => Day.t;
}

class DayIncludeList extends _isd.IncludeList {
  DayIncludeList._({
    _isd.WhereExpressionBuilder<DayTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(Day.t);
  }

  @override
  Map<String, _isd.Include?> get includes => include?.includes ?? {};

  @override
  _isd.Table<_isc.UuidValue?> get table => Day.t;
}

class DayRepository {
  const DayRepository._();

  /// Returns a list of [Day]s matching the given query parameters.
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
  Future<List<Day>> find(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<DayTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<DayTable>? orderBy,
    _isd.OrderByListBuilder<DayTable>? orderByList,
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<Day>(
      where: where?.call(Day.t),
      orderBy: orderBy?.call(Day.t),
      orderByList: orderByList?.call(Day.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [Day]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `Day.t`.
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
  _ida.Stream<List<Day>> watch(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<DayTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<DayTable>? orderBy,
    _isd.OrderByListBuilder<DayTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_isd.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<Day>(
      where: where?.call(Day.t),
      orderBy: orderBy?.call(Day.t),
      orderByList: orderByList?.call(Day.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [Day] matching the given query parameters.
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
  Future<Day?> findFirstRow(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<DayTable>? where,
    int? offset,
    _isd.OrderByBuilder<DayTable>? orderBy,
    _isd.OrderByListBuilder<DayTable>? orderByList,
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<Day>(
      where: where?.call(Day.t),
      orderBy: orderBy?.call(Day.t),
      orderByList: orderByList?.call(Day.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [Day] by its [id] or null if no such row exists.
  Future<Day?> findById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<Day>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [Day]s in the list and returns the inserted rows.
  ///
  /// The returned [Day]s will have their `id` fields set.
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
  Future<List<Day>> insert(
    _isd.DatabaseSession session,
    List<Day> rows, {
    _isd.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<Day>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [Day] and returns the inserted row.
  ///
  /// The returned [Day] will have its `id` field set.
  Future<Day> insertRow(
    _isd.DatabaseSession session,
    Day row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.insertRow<Day>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [Day]s in the list and returns the resulting rows.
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
  /// The returned [Day]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Day>> upsert(
    _isd.DatabaseSession session,
    List<Day> rows, {
    required _isd.ColumnSelections<DayTable> conflictColumns,
    _isd.ColumnSelections<DayTable>? updateColumns,
    _isd.WhereExpressionBuilder<DayTable>? updateWhere,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<Day>(
      rows,
      conflictColumns: conflictColumns(Day.t),
      updateColumns: updateColumns?.call(Day.t),
      updateWhere: updateWhere?.call(Day.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [Day] and returns the resulting row.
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
  /// The returned [Day] will have its `id` field set.
  Future<Day?> upsertRow(
    _isd.DatabaseSession session,
    Day row, {
    required _isd.ColumnSelections<DayTable> conflictColumns,
    _isd.ColumnSelections<DayTable>? updateColumns,
    _isd.WhereExpressionBuilder<DayTable>? updateWhere,
    _isd.Transaction? transaction,
  }) async {
    return session.db.upsertRow<Day>(
      row,
      conflictColumns: conflictColumns(Day.t),
      updateColumns: updateColumns?.call(Day.t),
      updateWhere: updateWhere?.call(Day.t),
      transaction: transaction,
    );
  }

  /// Updates all [Day]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Day>> update(
    _isd.DatabaseSession session,
    List<Day> rows, {
    _isd.ColumnSelections<DayTable>? columns,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<Day>(
      rows,
      columns: columns?.call(Day.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [Day]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<Day> updateRow(
    _isd.DatabaseSession session,
    Day row, {
    _isd.ColumnSelections<DayTable>? columns,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateRow<Day>(
      row,
      columns: columns?.call(Day.t),
      transaction: transaction,
    );
  }

  /// Updates a single [Day] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<Day?> updateById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    required _isd.ColumnValueListBuilder<DayUpdateTable> columnValues,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateById<Day>(
      id,
      columnValues: columnValues(Day.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [Day]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Day>> updateWhere(
    _isd.DatabaseSession session, {
    required _isd.ColumnValueListBuilder<DayUpdateTable> columnValues,
    required _isd.WhereExpressionBuilder<DayTable> where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<DayTable>? orderBy,
    _isd.OrderByListBuilder<DayTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<Day>(
      columnValues: columnValues(Day.t.updateTable),
      where: where(Day.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Day.t),
      orderByList: orderByList?.call(Day.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [Day]s in the list and returns the deleted rows.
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
  Future<List<Day>> delete(
    _isd.DatabaseSession session,
    List<Day> rows, {
    _isd.OrderByBuilder<DayTable>? orderBy,
    _isd.OrderByListBuilder<DayTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<Day>(
      rows,
      orderBy: orderBy?.call(Day.t),
      orderByList: orderByList?.call(Day.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [Day].
  Future<Day> deleteRow(
    _isd.DatabaseSession session,
    Day row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.deleteRow<Day>(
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
  Future<List<Day>> deleteWhere(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<DayTable> where,
    _isd.OrderByBuilder<DayTable>? orderBy,
    _isd.OrderByListBuilder<DayTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<Day>(
      where: where(Day.t),
      orderBy: orderBy?.call(Day.t),
      orderByList: orderByList?.call(Day.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<DayTable>? where,
    int? limit,
    _isd.Transaction? transaction,
  }) async {
    return session.db.count<Day>(
      where: where?.call(Day.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [Day] rows matching the [where] expression.
  Future<void> lockRows(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<DayTable> where,
    required _isd.LockMode lockMode,
    required _isd.Transaction transaction,
    _isd.LockBehavior lockBehavior = _isd.LockBehavior.wait,
  }) async {
    return session.db.lockRows<Day>(
      where: where(Day.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
