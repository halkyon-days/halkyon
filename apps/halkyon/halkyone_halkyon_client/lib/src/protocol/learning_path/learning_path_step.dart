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

import 'package:halkyone_halkyon_client/src/protocol/protocol.dart'
    as _it1aqsy8;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'package:serverpod_database/serverpod_database.dart' as _isd;

import '../learning_path/learning_path.dart' as _ixd0fbzl;

/// A step of a learning path: something to read, or an exercise to answer. Its
/// content lives in its revisions (LearningPathStepRevision), never in this row:
/// content is append-only (ADR 0001, rule 2), as a card's is. Synced; its space
/// owns it.
abstract class LearningPathStep
    implements _isd.TableRow<_isc.UuidValue?>, _isc.ProtocolSerialization {
  LearningPathStep._({
    this.id,
    this.spaceId,
    required this.pathId,
    this.path,
    required this.position,
    required this.kind,
  });

  factory LearningPathStep({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue pathId,
    _ixd0fbzl.LearningPath? path,
    required String position,
    required String kind,
  }) = _LearningPathStepImpl;

  factory LearningPathStep.fromJson(Map<String, dynamic> jsonSerialization) {
    return LearningPathStep(
      id: jsonSerialization['id'] == null
          ? null
          : _isc.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      spaceId: jsonSerialization['spaceId'] as int?,
      pathId: _isc.UuidValueJsonExtension.fromJson(jsonSerialization['pathId']),
      path: jsonSerialization['path'] == null
          ? null
          : _it1aqsy8.Protocol().deserialize<_ixd0fbzl.LearningPath>(
              jsonSerialization['path'],
            ),
      position: jsonSerialization['position'] as String,
      kind: jsonSerialization['kind'] as String,
    );
  }

  static final t = LearningPathStepTable();

  static const db = LearningPathStepRepository._();

  @override
  _isc.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  _isc.UuidValue pathId;

  /// The path the step belongs to; the step goes with it.
  _ixd0fbzl.LearningPath? path;

  /// Where the step stands in its path: a fractional index; last writer wins.
  String position;

  /// What kind of step it is: 'info', 'singleChoice', 'multipleChoice',
  /// 'dragAndDrop' or 'fillInTheBlank' (decided 2026-10-02). Fixed once created,
  /// so a column rather than content; a kind this app doesn't know is skipped.
  String kind;

  @override
  _isd.Table<_isc.UuidValue?> get table => t;

  /// Returns a shallow copy of this [LearningPathStep]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  LearningPathStep copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    int? spaceId,
    _isc.UuidValue? pathId,
    _ixd0fbzl.LearningPath? path = const _UndefinedLearningPathStep$path(),
    String? position,
    String? kind,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'LearningPathStep',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'pathId': pathId.toJson(),
      if (path != null) 'path': path?.toJson(),
      'position': position,
      'kind': kind,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'LearningPathStep',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'pathId': pathId.toJson(),
      if (path != null) 'path': path?.toJsonForProtocol(),
      'position': position,
      'kind': kind,
    };
  }

  static LearningPathStepInclude include({
    _ixd0fbzl.LearningPathInclude? path,
  }) {
    return LearningPathStepInclude._(path: path);
  }

  static LearningPathStepIncludeList includeList({
    _isd.WhereExpressionBuilder<LearningPathStepTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<LearningPathStepTable>? orderBy,
    _isd.OrderByListBuilder<LearningPathStepTable>? orderByList,
    LearningPathStepInclude? include,
  }) {
    return LearningPathStepIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(LearningPathStep.t),
      orderByList: orderByList?.call(LearningPathStep.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedLearningPathStep$path extends _isc.UndefinedSentinel
    implements _ixd0fbzl.LearningPath {
  const _UndefinedLearningPathStep$path();
}

class _LearningPathStepImpl extends LearningPathStep {
  _LearningPathStepImpl({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue pathId,
    _ixd0fbzl.LearningPath? path,
    required String position,
    required String kind,
  }) : super._(
         id: id,
         spaceId: spaceId,
         pathId: pathId,
         path: path,
         position: position,
         kind: kind,
       );

  /// Returns a shallow copy of this [LearningPathStep]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  LearningPathStep copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    _isc.UuidValue? pathId,
    _ixd0fbzl.LearningPath? path = const _UndefinedLearningPathStep$path(),
    String? position,
    String? kind,
  }) {
    return LearningPathStep(
      id: id is _isc.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      pathId: pathId ?? this.pathId,
      path: path is _isc.UndefinedSentinel ? this.path?.copyWith() : path,
      position: position ?? this.position,
      kind: kind ?? this.kind,
    );
  }
}

class LearningPathStepUpdateTable
    extends _isd.UpdateTable<LearningPathStepTable> {
  LearningPathStepUpdateTable(super.table);

  _isd.ColumnValue<int, int> spaceId(int? value) => _isd.ColumnValue(
    table.spaceId,
    value,
  );

  _isd.ColumnValue<_isc.UuidValue, _isc.UuidValue> pathId(
    _isc.UuidValue value,
  ) => _isd.ColumnValue(
    table.pathId,
    value,
  );

  _isd.ColumnValue<String, String> position(String value) => _isd.ColumnValue(
    table.position,
    value,
  );

  _isd.ColumnValue<String, String> kind(String value) => _isd.ColumnValue(
    table.kind,
    value,
  );
}

class LearningPathStepTable extends _isd.Table<_isc.UuidValue?> {
  LearningPathStepTable({super.tableRelation})
    : super(tableName: 'learning_path_step') {
    updateTable = LearningPathStepUpdateTable(this);
    spaceId = _isd.ColumnInt(
      'spaceId',
      this,
    );
    pathId = _isd.ColumnUuid(
      'pathId',
      this,
    );
    position = _isd.ColumnString(
      'position',
      this,
    );
    kind = _isd.ColumnString(
      'kind',
      this,
    );
  }

  late final LearningPathStepUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _isd.ColumnInt spaceId;

  late final _isd.ColumnUuid pathId;

  /// The path the step belongs to; the step goes with it.
  _ixd0fbzl.LearningPathTable? _path;

  /// Where the step stands in its path: a fractional index; last writer wins.
  late final _isd.ColumnString position;

  /// What kind of step it is: 'info', 'singleChoice', 'multipleChoice',
  /// 'dragAndDrop' or 'fillInTheBlank' (decided 2026-10-02). Fixed once created,
  /// so a column rather than content; a kind this app doesn't know is skipped.
  late final _isd.ColumnString kind;

  _ixd0fbzl.LearningPathTable get path {
    if (_path != null) return _path!;
    _path = _isd.createRelationTable(
      relationFieldName: 'path',
      field: LearningPathStep.t.pathId,
      foreignField: _ixd0fbzl.LearningPath.t.id,
      tableRelation: tableRelation,
      createTable: (foreignTableRelation) =>
          _ixd0fbzl.LearningPathTable(tableRelation: foreignTableRelation),
    );
    return _path!;
  }

  @override
  List<_isd.Column> get columns => [
    id,
    spaceId,
    pathId,
    position,
    kind,
  ];

  @override
  _isd.Table? getRelationTable(String relationField) {
    if (relationField == 'path') {
      return path;
    }
    return null;
  }
}

class LearningPathStepInclude extends _isd.IncludeObject {
  LearningPathStepInclude._({_ixd0fbzl.LearningPathInclude? path}) {
    _path = path;
  }

  _ixd0fbzl.LearningPathInclude? _path;

  @override
  Map<String, _isd.Include?> get includes => {'path': _path};

  @override
  _isd.Table<_isc.UuidValue?> get table => LearningPathStep.t;
}

class LearningPathStepIncludeList extends _isd.IncludeList {
  LearningPathStepIncludeList._({
    _isd.WhereExpressionBuilder<LearningPathStepTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(LearningPathStep.t);
  }

  @override
  Map<String, _isd.Include?> get includes => include?.includes ?? {};

  @override
  _isd.Table<_isc.UuidValue?> get table => LearningPathStep.t;
}

class LearningPathStepRepository {
  const LearningPathStepRepository._();

  final attachRow = const LearningPathStepAttachRowRepository._();

  /// Returns a list of [LearningPathStep]s matching the given query parameters.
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
  Future<List<LearningPathStep>> find(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<LearningPathStepTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<LearningPathStepTable>? orderBy,
    _isd.OrderByListBuilder<LearningPathStepTable>? orderByList,
    _isd.Transaction? transaction,
    LearningPathStepInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<LearningPathStep>(
      where: where?.call(LearningPathStep.t),
      orderBy: orderBy?.call(LearningPathStep.t),
      orderByList: orderByList?.call(LearningPathStep.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [LearningPathStep]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `LearningPathStep.t`.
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
  _ida.Stream<List<LearningPathStep>> watch(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<LearningPathStepTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<LearningPathStepTable>? orderBy,
    _isd.OrderByListBuilder<LearningPathStepTable>? orderByList,
    LearningPathStepInclude? include,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_isd.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<LearningPathStep>(
      where: where?.call(LearningPathStep.t),
      orderBy: orderBy?.call(LearningPathStep.t),
      orderByList: orderByList?.call(LearningPathStep.t),
      limit: limit,
      offset: offset,
      include: include,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [LearningPathStep] matching the given query parameters.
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
  Future<LearningPathStep?> findFirstRow(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<LearningPathStepTable>? where,
    int? offset,
    _isd.OrderByBuilder<LearningPathStepTable>? orderBy,
    _isd.OrderByListBuilder<LearningPathStepTable>? orderByList,
    _isd.Transaction? transaction,
    LearningPathStepInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<LearningPathStep>(
      where: where?.call(LearningPathStep.t),
      orderBy: orderBy?.call(LearningPathStep.t),
      orderByList: orderByList?.call(LearningPathStep.t),
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [LearningPathStep] by its [id] or null if no such row exists.
  Future<LearningPathStep?> findById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    _isd.Transaction? transaction,
    LearningPathStepInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<LearningPathStep>(
      id,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [LearningPathStep]s in the list and returns the inserted rows.
  ///
  /// The returned [LearningPathStep]s will have their `id` fields set.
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
  Future<List<LearningPathStep>> insert(
    _isd.DatabaseSession session,
    List<LearningPathStep> rows, {
    _isd.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<LearningPathStep>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [LearningPathStep] and returns the inserted row.
  ///
  /// The returned [LearningPathStep] will have its `id` field set.
  Future<LearningPathStep> insertRow(
    _isd.DatabaseSession session,
    LearningPathStep row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.insertRow<LearningPathStep>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [LearningPathStep]s in the list and returns the resulting rows.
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
  /// The returned [LearningPathStep]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<LearningPathStep>> upsert(
    _isd.DatabaseSession session,
    List<LearningPathStep> rows, {
    required _isd.ColumnSelections<LearningPathStepTable> conflictColumns,
    _isd.ColumnSelections<LearningPathStepTable>? updateColumns,
    _isd.WhereExpressionBuilder<LearningPathStepTable>? updateWhere,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<LearningPathStep>(
      rows,
      conflictColumns: conflictColumns(LearningPathStep.t),
      updateColumns: updateColumns?.call(LearningPathStep.t),
      updateWhere: updateWhere?.call(LearningPathStep.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [LearningPathStep] and returns the resulting row.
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
  /// The returned [LearningPathStep] will have its `id` field set.
  Future<LearningPathStep?> upsertRow(
    _isd.DatabaseSession session,
    LearningPathStep row, {
    required _isd.ColumnSelections<LearningPathStepTable> conflictColumns,
    _isd.ColumnSelections<LearningPathStepTable>? updateColumns,
    _isd.WhereExpressionBuilder<LearningPathStepTable>? updateWhere,
    _isd.Transaction? transaction,
  }) async {
    return session.db.upsertRow<LearningPathStep>(
      row,
      conflictColumns: conflictColumns(LearningPathStep.t),
      updateColumns: updateColumns?.call(LearningPathStep.t),
      updateWhere: updateWhere?.call(LearningPathStep.t),
      transaction: transaction,
    );
  }

  /// Updates all [LearningPathStep]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<LearningPathStep>> update(
    _isd.DatabaseSession session,
    List<LearningPathStep> rows, {
    _isd.ColumnSelections<LearningPathStepTable>? columns,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<LearningPathStep>(
      rows,
      columns: columns?.call(LearningPathStep.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [LearningPathStep]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<LearningPathStep> updateRow(
    _isd.DatabaseSession session,
    LearningPathStep row, {
    _isd.ColumnSelections<LearningPathStepTable>? columns,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateRow<LearningPathStep>(
      row,
      columns: columns?.call(LearningPathStep.t),
      transaction: transaction,
    );
  }

  /// Updates a single [LearningPathStep] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<LearningPathStep?> updateById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    required _isd.ColumnValueListBuilder<LearningPathStepUpdateTable>
    columnValues,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateById<LearningPathStep>(
      id,
      columnValues: columnValues(LearningPathStep.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [LearningPathStep]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<LearningPathStep>> updateWhere(
    _isd.DatabaseSession session, {
    required _isd.ColumnValueListBuilder<LearningPathStepUpdateTable>
    columnValues,
    required _isd.WhereExpressionBuilder<LearningPathStepTable> where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<LearningPathStepTable>? orderBy,
    _isd.OrderByListBuilder<LearningPathStepTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<LearningPathStep>(
      columnValues: columnValues(LearningPathStep.t.updateTable),
      where: where(LearningPathStep.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(LearningPathStep.t),
      orderByList: orderByList?.call(LearningPathStep.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [LearningPathStep]s in the list and returns the deleted rows.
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
  Future<List<LearningPathStep>> delete(
    _isd.DatabaseSession session,
    List<LearningPathStep> rows, {
    _isd.OrderByBuilder<LearningPathStepTable>? orderBy,
    _isd.OrderByListBuilder<LearningPathStepTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<LearningPathStep>(
      rows,
      orderBy: orderBy?.call(LearningPathStep.t),
      orderByList: orderByList?.call(LearningPathStep.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [LearningPathStep].
  Future<LearningPathStep> deleteRow(
    _isd.DatabaseSession session,
    LearningPathStep row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.deleteRow<LearningPathStep>(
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
  Future<List<LearningPathStep>> deleteWhere(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<LearningPathStepTable> where,
    _isd.OrderByBuilder<LearningPathStepTable>? orderBy,
    _isd.OrderByListBuilder<LearningPathStepTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<LearningPathStep>(
      where: where(LearningPathStep.t),
      orderBy: orderBy?.call(LearningPathStep.t),
      orderByList: orderByList?.call(LearningPathStep.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<LearningPathStepTable>? where,
    int? limit,
    _isd.Transaction? transaction,
  }) async {
    return session.db.count<LearningPathStep>(
      where: where?.call(LearningPathStep.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [LearningPathStep] rows matching the [where] expression.
  Future<void> lockRows(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<LearningPathStepTable> where,
    required _isd.LockMode lockMode,
    required _isd.Transaction transaction,
    _isd.LockBehavior lockBehavior = _isd.LockBehavior.wait,
  }) async {
    return session.db.lockRows<LearningPathStep>(
      where: where(LearningPathStep.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}

class LearningPathStepAttachRowRepository {
  const LearningPathStepAttachRowRepository._();

  /// Creates a relation between the given [LearningPathStep] and [LearningPath]
  /// by setting the [LearningPathStep]'s foreign key `pathId` to refer to the [LearningPath].
  Future<void> path(
    _isd.DatabaseSession session,
    LearningPathStep learningPathStep,
    _ixd0fbzl.LearningPath path, {
    _isd.Transaction? transaction,
  }) async {
    if (learningPathStep.id == null) {
      throw ArgumentError.notNull('learningPathStep.id');
    }
    if (path.id == null) {
      throw ArgumentError.notNull('path.id');
    }

    var $learningPathStep = learningPathStep.copyWith(pathId: path.id);
    await session.db.updateRow<LearningPathStep>(
      $learningPathStep,
      columns: [LearningPathStep.t.pathId],
      transaction: transaction,
    );
  }
}
