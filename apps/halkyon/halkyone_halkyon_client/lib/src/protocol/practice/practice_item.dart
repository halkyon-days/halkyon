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

import '../studyset/studyset.dart' as _ie5k1jc2;

/// A practice item of a studyset (ADR 0082, D4; ADR 0084, D15): an environment, a
/// VM with a subject's tools, or a scenario, a challenge in one. Its content lives
/// in its revisions (PracticeItemRevision), as a card's does. Synced; its space owns
/// it.
abstract class PracticeItem
    implements _isd.TableRow<_isc.UuidValue?>, _isc.ProtocolSerialization {
  PracticeItem._({
    this.id,
    this.spaceId,
    required this.studysetId,
    this.studyset,
    required this.kind,
    required this.position,
    this.environmentId,
  });

  factory PracticeItem({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue studysetId,
    _ie5k1jc2.Studyset? studyset,
    required String kind,
    required String position,
    _isc.UuidValue? environmentId,
  }) = _PracticeItemImpl;

  factory PracticeItem.fromJson(Map<String, dynamic> jsonSerialization) {
    return PracticeItem(
      id: jsonSerialization['id'] == null
          ? null
          : _isc.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      spaceId: jsonSerialization['spaceId'] as int?,
      studysetId: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['studysetId'],
      ),
      studyset: jsonSerialization['studyset'] == null
          ? null
          : _it1aqsy8.Protocol().deserialize<_ie5k1jc2.Studyset>(
              jsonSerialization['studyset'],
            ),
      kind: jsonSerialization['kind'] as String,
      position: jsonSerialization['position'] as String,
      environmentId: jsonSerialization['environmentId'] == null
          ? null
          : _isc.UuidValueJsonExtension.fromJson(
              jsonSerialization['environmentId'],
            ),
    );
  }

  static final t = PracticeItemTable();

  static const db = PracticeItemRepository._();

  @override
  _isc.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  _isc.UuidValue studysetId;

  /// The studyset the item belongs to; the item goes with it.
  _ie5k1jc2.Studyset? studyset;

  /// 'environment' or 'scenario'; never changes.
  String kind;

  /// Where the item stands among its studyset's items of its kind: a fractional
  /// index, last writer wins.
  String position;

  /// A scenario's environment, by its ID; null for an environment. Without a
  /// relation, as a scenario may come before its environment in a sync.
  _isc.UuidValue? environmentId;

  @override
  _isd.Table<_isc.UuidValue?> get table => t;

  /// Returns a shallow copy of this [PracticeItem]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  PracticeItem copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    int? spaceId,
    _isc.UuidValue? studysetId,
    _ie5k1jc2.Studyset? studyset = const _UndefinedPracticeItem$studyset(),
    String? kind,
    String? position,
    _isc.UuidValue? environmentId = const _isc.$UndefinedUuidValue(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'PracticeItem',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'studysetId': studysetId.toJson(),
      if (studyset != null) 'studyset': studyset?.toJson(),
      'kind': kind,
      'position': position,
      if (environmentId != null) 'environmentId': environmentId?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'PracticeItem',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'studysetId': studysetId.toJson(),
      if (studyset != null) 'studyset': studyset?.toJsonForProtocol(),
      'kind': kind,
      'position': position,
      if (environmentId != null) 'environmentId': environmentId?.toJson(),
    };
  }

  static PracticeItemInclude include({_ie5k1jc2.StudysetInclude? studyset}) {
    return PracticeItemInclude._(studyset: studyset);
  }

  static PracticeItemIncludeList includeList({
    _isd.WhereExpressionBuilder<PracticeItemTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<PracticeItemTable>? orderBy,
    _isd.OrderByListBuilder<PracticeItemTable>? orderByList,
    PracticeItemInclude? include,
  }) {
    return PracticeItemIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(PracticeItem.t),
      orderByList: orderByList?.call(PracticeItem.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedPracticeItem$studyset extends _isc.UndefinedSentinel
    implements _ie5k1jc2.Studyset {
  const _UndefinedPracticeItem$studyset();
}

class _PracticeItemImpl extends PracticeItem {
  _PracticeItemImpl({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue studysetId,
    _ie5k1jc2.Studyset? studyset,
    required String kind,
    required String position,
    _isc.UuidValue? environmentId,
  }) : super._(
         id: id,
         spaceId: spaceId,
         studysetId: studysetId,
         studyset: studyset,
         kind: kind,
         position: position,
         environmentId: environmentId,
       );

  /// Returns a shallow copy of this [PracticeItem]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  PracticeItem copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    _isc.UuidValue? studysetId,
    _ie5k1jc2.Studyset? studyset = const _UndefinedPracticeItem$studyset(),
    String? kind,
    String? position,
    _isc.UuidValue? environmentId = const _isc.$UndefinedUuidValue(),
  }) {
    return PracticeItem(
      id: id is _isc.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      studysetId: studysetId ?? this.studysetId,
      studyset: studyset is _isc.UndefinedSentinel
          ? this.studyset?.copyWith()
          : studyset,
      kind: kind ?? this.kind,
      position: position ?? this.position,
      environmentId: environmentId is _isc.UndefinedSentinel
          ? this.environmentId
          : environmentId,
    );
  }
}

class PracticeItemUpdateTable extends _isd.UpdateTable<PracticeItemTable> {
  PracticeItemUpdateTable(super.table);

  _isd.ColumnValue<int, int> spaceId(int? value) => _isd.ColumnValue(
    table.spaceId,
    value,
  );

  _isd.ColumnValue<_isc.UuidValue, _isc.UuidValue> studysetId(
    _isc.UuidValue value,
  ) => _isd.ColumnValue(
    table.studysetId,
    value,
  );

  _isd.ColumnValue<String, String> kind(String value) => _isd.ColumnValue(
    table.kind,
    value,
  );

  _isd.ColumnValue<String, String> position(String value) => _isd.ColumnValue(
    table.position,
    value,
  );

  _isd.ColumnValue<_isc.UuidValue, _isc.UuidValue> environmentId(
    _isc.UuidValue? value,
  ) => _isd.ColumnValue(
    table.environmentId,
    value,
  );
}

class PracticeItemTable extends _isd.Table<_isc.UuidValue?> {
  PracticeItemTable({super.tableRelation}) : super(tableName: 'practice_item') {
    updateTable = PracticeItemUpdateTable(this);
    spaceId = _isd.ColumnInt(
      'spaceId',
      this,
    );
    studysetId = _isd.ColumnUuid(
      'studysetId',
      this,
    );
    kind = _isd.ColumnString(
      'kind',
      this,
    );
    position = _isd.ColumnString(
      'position',
      this,
    );
    environmentId = _isd.ColumnUuid(
      'environmentId',
      this,
    );
  }

  late final PracticeItemUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _isd.ColumnInt spaceId;

  late final _isd.ColumnUuid studysetId;

  /// The studyset the item belongs to; the item goes with it.
  _ie5k1jc2.StudysetTable? _studyset;

  /// 'environment' or 'scenario'; never changes.
  late final _isd.ColumnString kind;

  /// Where the item stands among its studyset's items of its kind: a fractional
  /// index, last writer wins.
  late final _isd.ColumnString position;

  /// A scenario's environment, by its ID; null for an environment. Without a
  /// relation, as a scenario may come before its environment in a sync.
  late final _isd.ColumnUuid environmentId;

  _ie5k1jc2.StudysetTable get studyset {
    if (_studyset != null) return _studyset!;
    _studyset = _isd.createRelationTable(
      relationFieldName: 'studyset',
      field: PracticeItem.t.studysetId,
      foreignField: _ie5k1jc2.Studyset.t.id,
      tableRelation: tableRelation,
      createTable: (foreignTableRelation) =>
          _ie5k1jc2.StudysetTable(tableRelation: foreignTableRelation),
    );
    return _studyset!;
  }

  @override
  List<_isd.Column> get columns => [
    id,
    spaceId,
    studysetId,
    kind,
    position,
    environmentId,
  ];

  @override
  _isd.Table? getRelationTable(String relationField) {
    if (relationField == 'studyset') {
      return studyset;
    }
    return null;
  }
}

class PracticeItemInclude extends _isd.IncludeObject {
  PracticeItemInclude._({_ie5k1jc2.StudysetInclude? studyset}) {
    _studyset = studyset;
  }

  _ie5k1jc2.StudysetInclude? _studyset;

  @override
  Map<String, _isd.Include?> get includes => {'studyset': _studyset};

  @override
  _isd.Table<_isc.UuidValue?> get table => PracticeItem.t;
}

class PracticeItemIncludeList extends _isd.IncludeList {
  PracticeItemIncludeList._({
    _isd.WhereExpressionBuilder<PracticeItemTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(PracticeItem.t);
  }

  @override
  Map<String, _isd.Include?> get includes => include?.includes ?? {};

  @override
  _isd.Table<_isc.UuidValue?> get table => PracticeItem.t;
}

class PracticeItemRepository {
  const PracticeItemRepository._();

  final attachRow = const PracticeItemAttachRowRepository._();

  /// Returns a list of [PracticeItem]s matching the given query parameters.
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
  Future<List<PracticeItem>> find(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<PracticeItemTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<PracticeItemTable>? orderBy,
    _isd.OrderByListBuilder<PracticeItemTable>? orderByList,
    _isd.Transaction? transaction,
    PracticeItemInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<PracticeItem>(
      where: where?.call(PracticeItem.t),
      orderBy: orderBy?.call(PracticeItem.t),
      orderByList: orderByList?.call(PracticeItem.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [PracticeItem]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `PracticeItem.t`.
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
  _ida.Stream<List<PracticeItem>> watch(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<PracticeItemTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<PracticeItemTable>? orderBy,
    _isd.OrderByListBuilder<PracticeItemTable>? orderByList,
    PracticeItemInclude? include,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_isd.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<PracticeItem>(
      where: where?.call(PracticeItem.t),
      orderBy: orderBy?.call(PracticeItem.t),
      orderByList: orderByList?.call(PracticeItem.t),
      limit: limit,
      offset: offset,
      include: include,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [PracticeItem] matching the given query parameters.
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
  Future<PracticeItem?> findFirstRow(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<PracticeItemTable>? where,
    int? offset,
    _isd.OrderByBuilder<PracticeItemTable>? orderBy,
    _isd.OrderByListBuilder<PracticeItemTable>? orderByList,
    _isd.Transaction? transaction,
    PracticeItemInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<PracticeItem>(
      where: where?.call(PracticeItem.t),
      orderBy: orderBy?.call(PracticeItem.t),
      orderByList: orderByList?.call(PracticeItem.t),
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [PracticeItem] by its [id] or null if no such row exists.
  Future<PracticeItem?> findById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    _isd.Transaction? transaction,
    PracticeItemInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<PracticeItem>(
      id,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [PracticeItem]s in the list and returns the inserted rows.
  ///
  /// The returned [PracticeItem]s will have their `id` fields set.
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
  Future<List<PracticeItem>> insert(
    _isd.DatabaseSession session,
    List<PracticeItem> rows, {
    _isd.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<PracticeItem>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [PracticeItem] and returns the inserted row.
  ///
  /// The returned [PracticeItem] will have its `id` field set.
  Future<PracticeItem> insertRow(
    _isd.DatabaseSession session,
    PracticeItem row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.insertRow<PracticeItem>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [PracticeItem]s in the list and returns the resulting rows.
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
  /// The returned [PracticeItem]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PracticeItem>> upsert(
    _isd.DatabaseSession session,
    List<PracticeItem> rows, {
    required _isd.ColumnSelections<PracticeItemTable> conflictColumns,
    _isd.ColumnSelections<PracticeItemTable>? updateColumns,
    _isd.WhereExpressionBuilder<PracticeItemTable>? updateWhere,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<PracticeItem>(
      rows,
      conflictColumns: conflictColumns(PracticeItem.t),
      updateColumns: updateColumns?.call(PracticeItem.t),
      updateWhere: updateWhere?.call(PracticeItem.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [PracticeItem] and returns the resulting row.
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
  /// The returned [PracticeItem] will have its `id` field set.
  Future<PracticeItem?> upsertRow(
    _isd.DatabaseSession session,
    PracticeItem row, {
    required _isd.ColumnSelections<PracticeItemTable> conflictColumns,
    _isd.ColumnSelections<PracticeItemTable>? updateColumns,
    _isd.WhereExpressionBuilder<PracticeItemTable>? updateWhere,
    _isd.Transaction? transaction,
  }) async {
    return session.db.upsertRow<PracticeItem>(
      row,
      conflictColumns: conflictColumns(PracticeItem.t),
      updateColumns: updateColumns?.call(PracticeItem.t),
      updateWhere: updateWhere?.call(PracticeItem.t),
      transaction: transaction,
    );
  }

  /// Updates all [PracticeItem]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PracticeItem>> update(
    _isd.DatabaseSession session,
    List<PracticeItem> rows, {
    _isd.ColumnSelections<PracticeItemTable>? columns,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<PracticeItem>(
      rows,
      columns: columns?.call(PracticeItem.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [PracticeItem]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<PracticeItem> updateRow(
    _isd.DatabaseSession session,
    PracticeItem row, {
    _isd.ColumnSelections<PracticeItemTable>? columns,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateRow<PracticeItem>(
      row,
      columns: columns?.call(PracticeItem.t),
      transaction: transaction,
    );
  }

  /// Updates a single [PracticeItem] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<PracticeItem?> updateById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    required _isd.ColumnValueListBuilder<PracticeItemUpdateTable> columnValues,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateById<PracticeItem>(
      id,
      columnValues: columnValues(PracticeItem.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [PracticeItem]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PracticeItem>> updateWhere(
    _isd.DatabaseSession session, {
    required _isd.ColumnValueListBuilder<PracticeItemUpdateTable> columnValues,
    required _isd.WhereExpressionBuilder<PracticeItemTable> where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<PracticeItemTable>? orderBy,
    _isd.OrderByListBuilder<PracticeItemTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<PracticeItem>(
      columnValues: columnValues(PracticeItem.t.updateTable),
      where: where(PracticeItem.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(PracticeItem.t),
      orderByList: orderByList?.call(PracticeItem.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [PracticeItem]s in the list and returns the deleted rows.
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
  Future<List<PracticeItem>> delete(
    _isd.DatabaseSession session,
    List<PracticeItem> rows, {
    _isd.OrderByBuilder<PracticeItemTable>? orderBy,
    _isd.OrderByListBuilder<PracticeItemTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<PracticeItem>(
      rows,
      orderBy: orderBy?.call(PracticeItem.t),
      orderByList: orderByList?.call(PracticeItem.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [PracticeItem].
  Future<PracticeItem> deleteRow(
    _isd.DatabaseSession session,
    PracticeItem row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.deleteRow<PracticeItem>(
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
  Future<List<PracticeItem>> deleteWhere(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<PracticeItemTable> where,
    _isd.OrderByBuilder<PracticeItemTable>? orderBy,
    _isd.OrderByListBuilder<PracticeItemTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<PracticeItem>(
      where: where(PracticeItem.t),
      orderBy: orderBy?.call(PracticeItem.t),
      orderByList: orderByList?.call(PracticeItem.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<PracticeItemTable>? where,
    int? limit,
    _isd.Transaction? transaction,
  }) async {
    return session.db.count<PracticeItem>(
      where: where?.call(PracticeItem.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [PracticeItem] rows matching the [where] expression.
  Future<void> lockRows(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<PracticeItemTable> where,
    required _isd.LockMode lockMode,
    required _isd.Transaction transaction,
    _isd.LockBehavior lockBehavior = _isd.LockBehavior.wait,
  }) async {
    return session.db.lockRows<PracticeItem>(
      where: where(PracticeItem.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}

class PracticeItemAttachRowRepository {
  const PracticeItemAttachRowRepository._();

  /// Creates a relation between the given [PracticeItem] and [Studyset]
  /// by setting the [PracticeItem]'s foreign key `studysetId` to refer to the [Studyset].
  Future<void> studyset(
    _isd.DatabaseSession session,
    PracticeItem practiceItem,
    _ie5k1jc2.Studyset studyset, {
    _isd.Transaction? transaction,
  }) async {
    if (practiceItem.id == null) {
      throw ArgumentError.notNull('practiceItem.id');
    }
    if (studyset.id == null) {
      throw ArgumentError.notNull('studyset.id');
    }

    var $practiceItem = practiceItem.copyWith(studysetId: studyset.id);
    await session.db.updateRow<PracticeItem>(
      $practiceItem,
      columns: [PracticeItem.t.studysetId],
      transaction: transaction,
    );
  }
}
