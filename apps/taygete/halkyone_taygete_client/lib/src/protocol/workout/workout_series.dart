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

import 'package:halkyone_taygete_client/src/protocol/protocol.dart'
    as _ie0iqqum;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'package:serverpod_database/serverpod_database.dart' as _isd;

import '../workout/workout.dart' as _ickoe38i;

/// A chunk of one of a workout's series (ADR 0030, D14): up to 10 minutes of
/// positions, heart rate, strokes or pauses, written once as the workout is
/// saved and never changed, as Learn's review log. Its kind, its time and
/// its samples are in its sealed payload (D7): gzipped JSON, each column a
/// list of whole-number differences from the value before, sealed for its
/// workout (`bound`), so the instance can't move it to another. Synced; it
/// goes with its workout.
abstract class WorkoutSeries
    implements _isd.TableRow<_isc.UuidValue?>, _isc.ProtocolSerialization {
  WorkoutSeries._({
    this.id,
    this.spaceId,
    required this.workoutId,
    this.workout,
    this.keyId,
    required this.payload,
    this.nonce,
  });

  factory WorkoutSeries({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue workoutId,
    _ickoe38i.Workout? workout,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) = _WorkoutSeriesImpl;

  factory WorkoutSeries.fromJson(Map<String, dynamic> jsonSerialization) {
    return WorkoutSeries(
      id: jsonSerialization['id'] == null
          ? null
          : _isc.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      spaceId: jsonSerialization['spaceId'] as int?,
      workoutId: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['workoutId'],
      ),
      workout: jsonSerialization['workout'] == null
          ? null
          : _ie0iqqum.Protocol().deserialize<_ickoe38i.Workout>(
              jsonSerialization['workout'],
            ),
      keyId: jsonSerialization['keyId'] as String?,
      payload: _isc.ByteDataJsonExtension.fromJson(
        jsonSerialization['payload'],
      ),
      nonce: jsonSerialization['nonce'] == null
          ? null
          : _isc.ByteDataJsonExtension.fromJson(jsonSerialization['nonce']),
    );
  }

  static final t = WorkoutSeriesTable();

  static const db = WorkoutSeriesRepository._();

  @override
  _isc.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  _isc.UuidValue workoutId;

  /// The workout it is part of.
  _ickoe38i.Workout? workout;

  /// The key it is sealed with (ADR 0002's envelope); never null in Taygete.
  String? keyId;

  /// The content, sealed: gzipped UTF-8 JSON with a `schemaVersion` once
  /// opened.
  _idt.ByteData payload;

  /// The sealing's nonce (ADR 0002's envelope).
  _idt.ByteData? nonce;

  @override
  _isd.Table<_isc.UuidValue?> get table => t;

  /// Returns a shallow copy of this [WorkoutSeries]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  WorkoutSeries copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    int? spaceId,
    _isc.UuidValue? workoutId,
    _ickoe38i.Workout? workout = const _UndefinedWorkoutSeries$workout(),
    String? keyId,
    _idt.ByteData? payload,
    _idt.ByteData? nonce,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'WorkoutSeries',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'workoutId': workoutId.toJson(),
      if (workout != null) 'workout': workout?.toJson(),
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'WorkoutSeries',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'workoutId': workoutId.toJson(),
      if (workout != null) 'workout': workout?.toJsonForProtocol(),
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  static WorkoutSeriesInclude include({_ickoe38i.WorkoutInclude? workout}) {
    return WorkoutSeriesInclude._(workout: workout);
  }

  static WorkoutSeriesIncludeList includeList({
    _isd.WhereExpressionBuilder<WorkoutSeriesTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<WorkoutSeriesTable>? orderBy,
    _isd.OrderByListBuilder<WorkoutSeriesTable>? orderByList,
    WorkoutSeriesInclude? include,
  }) {
    return WorkoutSeriesIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(WorkoutSeries.t),
      orderByList: orderByList?.call(WorkoutSeries.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedWorkoutSeries$workout extends _isc.UndefinedSentinel
    implements _ickoe38i.Workout {
  const _UndefinedWorkoutSeries$workout();
}

class _WorkoutSeriesImpl extends WorkoutSeries {
  _WorkoutSeriesImpl({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue workoutId,
    _ickoe38i.Workout? workout,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) : super._(
         id: id,
         spaceId: spaceId,
         workoutId: workoutId,
         workout: workout,
         keyId: keyId,
         payload: payload,
         nonce: nonce,
       );

  /// Returns a shallow copy of this [WorkoutSeries]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  WorkoutSeries copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    _isc.UuidValue? workoutId,
    _ickoe38i.Workout? workout = const _UndefinedWorkoutSeries$workout(),
    Object? keyId = _Undefined,
    _idt.ByteData? payload,
    Object? nonce = _Undefined,
  }) {
    return WorkoutSeries(
      id: id is _isc.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      workoutId: workoutId ?? this.workoutId,
      workout: workout is _isc.UndefinedSentinel
          ? this.workout?.copyWith()
          : workout,
      keyId: keyId is String? ? keyId : this.keyId,
      payload: payload ?? this.payload.clone(),
      nonce: nonce is _idt.ByteData? ? nonce : this.nonce?.clone(),
    );
  }
}

class WorkoutSeriesUpdateTable extends _isd.UpdateTable<WorkoutSeriesTable> {
  WorkoutSeriesUpdateTable(super.table);

  _isd.ColumnValue<int, int> spaceId(int? value) => _isd.ColumnValue(
    table.spaceId,
    value,
  );

  _isd.ColumnValue<_isc.UuidValue, _isc.UuidValue> workoutId(
    _isc.UuidValue value,
  ) => _isd.ColumnValue(
    table.workoutId,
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

class WorkoutSeriesTable extends _isd.Table<_isc.UuidValue?> {
  WorkoutSeriesTable({super.tableRelation})
    : super(tableName: 'workout_series') {
    updateTable = WorkoutSeriesUpdateTable(this);
    spaceId = _isd.ColumnInt(
      'spaceId',
      this,
    );
    workoutId = _isd.ColumnUuid(
      'workoutId',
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

  late final WorkoutSeriesUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _isd.ColumnInt spaceId;

  late final _isd.ColumnUuid workoutId;

  /// The workout it is part of.
  _ickoe38i.WorkoutTable? _workout;

  /// The key it is sealed with (ADR 0002's envelope); never null in Taygete.
  late final _isd.ColumnString keyId;

  /// The content, sealed: gzipped UTF-8 JSON with a `schemaVersion` once
  /// opened.
  late final _isd.ColumnByteData payload;

  /// The sealing's nonce (ADR 0002's envelope).
  late final _isd.ColumnByteData nonce;

  _ickoe38i.WorkoutTable get workout {
    if (_workout != null) return _workout!;
    _workout = _isd.createRelationTable(
      relationFieldName: 'workout',
      field: WorkoutSeries.t.workoutId,
      foreignField: _ickoe38i.Workout.t.id,
      tableRelation: tableRelation,
      createTable: (foreignTableRelation) =>
          _ickoe38i.WorkoutTable(tableRelation: foreignTableRelation),
    );
    return _workout!;
  }

  @override
  List<_isd.Column> get columns => [
    id,
    spaceId,
    workoutId,
    keyId,
    payload,
    nonce,
  ];

  @override
  _isd.Table? getRelationTable(String relationField) {
    if (relationField == 'workout') {
      return workout;
    }
    return null;
  }
}

class WorkoutSeriesInclude extends _isd.IncludeObject {
  WorkoutSeriesInclude._({_ickoe38i.WorkoutInclude? workout}) {
    _workout = workout;
  }

  _ickoe38i.WorkoutInclude? _workout;

  @override
  Map<String, _isd.Include?> get includes => {'workout': _workout};

  @override
  _isd.Table<_isc.UuidValue?> get table => WorkoutSeries.t;
}

class WorkoutSeriesIncludeList extends _isd.IncludeList {
  WorkoutSeriesIncludeList._({
    _isd.WhereExpressionBuilder<WorkoutSeriesTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(WorkoutSeries.t);
  }

  @override
  Map<String, _isd.Include?> get includes => include?.includes ?? {};

  @override
  _isd.Table<_isc.UuidValue?> get table => WorkoutSeries.t;
}

class WorkoutSeriesRepository {
  const WorkoutSeriesRepository._();

  final attachRow = const WorkoutSeriesAttachRowRepository._();

  /// Returns a list of [WorkoutSeries]s matching the given query parameters.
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
  Future<List<WorkoutSeries>> find(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<WorkoutSeriesTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<WorkoutSeriesTable>? orderBy,
    _isd.OrderByListBuilder<WorkoutSeriesTable>? orderByList,
    _isd.Transaction? transaction,
    WorkoutSeriesInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<WorkoutSeries>(
      where: where?.call(WorkoutSeries.t),
      orderBy: orderBy?.call(WorkoutSeries.t),
      orderByList: orderByList?.call(WorkoutSeries.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [WorkoutSeries]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `WorkoutSeries.t`.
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
  _ida.Stream<List<WorkoutSeries>> watch(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<WorkoutSeriesTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<WorkoutSeriesTable>? orderBy,
    _isd.OrderByListBuilder<WorkoutSeriesTable>? orderByList,
    WorkoutSeriesInclude? include,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_isd.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<WorkoutSeries>(
      where: where?.call(WorkoutSeries.t),
      orderBy: orderBy?.call(WorkoutSeries.t),
      orderByList: orderByList?.call(WorkoutSeries.t),
      limit: limit,
      offset: offset,
      include: include,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [WorkoutSeries] matching the given query parameters.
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
  Future<WorkoutSeries?> findFirstRow(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<WorkoutSeriesTable>? where,
    int? offset,
    _isd.OrderByBuilder<WorkoutSeriesTable>? orderBy,
    _isd.OrderByListBuilder<WorkoutSeriesTable>? orderByList,
    _isd.Transaction? transaction,
    WorkoutSeriesInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<WorkoutSeries>(
      where: where?.call(WorkoutSeries.t),
      orderBy: orderBy?.call(WorkoutSeries.t),
      orderByList: orderByList?.call(WorkoutSeries.t),
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [WorkoutSeries] by its [id] or null if no such row exists.
  Future<WorkoutSeries?> findById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    _isd.Transaction? transaction,
    WorkoutSeriesInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<WorkoutSeries>(
      id,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [WorkoutSeries]s in the list and returns the inserted rows.
  ///
  /// The returned [WorkoutSeries]s will have their `id` fields set.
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
  Future<List<WorkoutSeries>> insert(
    _isd.DatabaseSession session,
    List<WorkoutSeries> rows, {
    _isd.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<WorkoutSeries>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [WorkoutSeries] and returns the inserted row.
  ///
  /// The returned [WorkoutSeries] will have its `id` field set.
  Future<WorkoutSeries> insertRow(
    _isd.DatabaseSession session,
    WorkoutSeries row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.insertRow<WorkoutSeries>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [WorkoutSeries]s in the list and returns the resulting rows.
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
  /// The returned [WorkoutSeries]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<WorkoutSeries>> upsert(
    _isd.DatabaseSession session,
    List<WorkoutSeries> rows, {
    required _isd.ColumnSelections<WorkoutSeriesTable> conflictColumns,
    _isd.ColumnSelections<WorkoutSeriesTable>? updateColumns,
    _isd.WhereExpressionBuilder<WorkoutSeriesTable>? updateWhere,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<WorkoutSeries>(
      rows,
      conflictColumns: conflictColumns(WorkoutSeries.t),
      updateColumns: updateColumns?.call(WorkoutSeries.t),
      updateWhere: updateWhere?.call(WorkoutSeries.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [WorkoutSeries] and returns the resulting row.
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
  /// The returned [WorkoutSeries] will have its `id` field set.
  Future<WorkoutSeries?> upsertRow(
    _isd.DatabaseSession session,
    WorkoutSeries row, {
    required _isd.ColumnSelections<WorkoutSeriesTable> conflictColumns,
    _isd.ColumnSelections<WorkoutSeriesTable>? updateColumns,
    _isd.WhereExpressionBuilder<WorkoutSeriesTable>? updateWhere,
    _isd.Transaction? transaction,
  }) async {
    return session.db.upsertRow<WorkoutSeries>(
      row,
      conflictColumns: conflictColumns(WorkoutSeries.t),
      updateColumns: updateColumns?.call(WorkoutSeries.t),
      updateWhere: updateWhere?.call(WorkoutSeries.t),
      transaction: transaction,
    );
  }

  /// Updates all [WorkoutSeries]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<WorkoutSeries>> update(
    _isd.DatabaseSession session,
    List<WorkoutSeries> rows, {
    _isd.ColumnSelections<WorkoutSeriesTable>? columns,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<WorkoutSeries>(
      rows,
      columns: columns?.call(WorkoutSeries.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [WorkoutSeries]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<WorkoutSeries> updateRow(
    _isd.DatabaseSession session,
    WorkoutSeries row, {
    _isd.ColumnSelections<WorkoutSeriesTable>? columns,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateRow<WorkoutSeries>(
      row,
      columns: columns?.call(WorkoutSeries.t),
      transaction: transaction,
    );
  }

  /// Updates a single [WorkoutSeries] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<WorkoutSeries?> updateById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    required _isd.ColumnValueListBuilder<WorkoutSeriesUpdateTable> columnValues,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateById<WorkoutSeries>(
      id,
      columnValues: columnValues(WorkoutSeries.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [WorkoutSeries]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<WorkoutSeries>> updateWhere(
    _isd.DatabaseSession session, {
    required _isd.ColumnValueListBuilder<WorkoutSeriesUpdateTable> columnValues,
    required _isd.WhereExpressionBuilder<WorkoutSeriesTable> where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<WorkoutSeriesTable>? orderBy,
    _isd.OrderByListBuilder<WorkoutSeriesTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<WorkoutSeries>(
      columnValues: columnValues(WorkoutSeries.t.updateTable),
      where: where(WorkoutSeries.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(WorkoutSeries.t),
      orderByList: orderByList?.call(WorkoutSeries.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [WorkoutSeries]s in the list and returns the deleted rows.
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
  Future<List<WorkoutSeries>> delete(
    _isd.DatabaseSession session,
    List<WorkoutSeries> rows, {
    _isd.OrderByBuilder<WorkoutSeriesTable>? orderBy,
    _isd.OrderByListBuilder<WorkoutSeriesTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<WorkoutSeries>(
      rows,
      orderBy: orderBy?.call(WorkoutSeries.t),
      orderByList: orderByList?.call(WorkoutSeries.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [WorkoutSeries].
  Future<WorkoutSeries> deleteRow(
    _isd.DatabaseSession session,
    WorkoutSeries row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.deleteRow<WorkoutSeries>(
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
  Future<List<WorkoutSeries>> deleteWhere(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<WorkoutSeriesTable> where,
    _isd.OrderByBuilder<WorkoutSeriesTable>? orderBy,
    _isd.OrderByListBuilder<WorkoutSeriesTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<WorkoutSeries>(
      where: where(WorkoutSeries.t),
      orderBy: orderBy?.call(WorkoutSeries.t),
      orderByList: orderByList?.call(WorkoutSeries.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<WorkoutSeriesTable>? where,
    int? limit,
    _isd.Transaction? transaction,
  }) async {
    return session.db.count<WorkoutSeries>(
      where: where?.call(WorkoutSeries.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [WorkoutSeries] rows matching the [where] expression.
  Future<void> lockRows(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<WorkoutSeriesTable> where,
    required _isd.LockMode lockMode,
    required _isd.Transaction transaction,
    _isd.LockBehavior lockBehavior = _isd.LockBehavior.wait,
  }) async {
    return session.db.lockRows<WorkoutSeries>(
      where: where(WorkoutSeries.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}

class WorkoutSeriesAttachRowRepository {
  const WorkoutSeriesAttachRowRepository._();

  /// Creates a relation between the given [WorkoutSeries] and [Workout]
  /// by setting the [WorkoutSeries]'s foreign key `workoutId` to refer to the [Workout].
  Future<void> workout(
    _isd.DatabaseSession session,
    WorkoutSeries workoutSeries,
    _ickoe38i.Workout workout, {
    _isd.Transaction? transaction,
  }) async {
    if (workoutSeries.id == null) {
      throw ArgumentError.notNull('workoutSeries.id');
    }
    if (workout.id == null) {
      throw ArgumentError.notNull('workout.id');
    }

    var $workoutSeries = workoutSeries.copyWith(workoutId: workout.id);
    await session.db.updateRow<WorkoutSeries>(
      $workoutSeries,
      columns: [WorkoutSeries.t.workoutId],
      transaction: transaction,
    );
  }
}
