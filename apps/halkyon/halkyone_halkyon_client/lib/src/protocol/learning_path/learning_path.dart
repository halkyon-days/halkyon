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

import 'package:halkyone_halkyon_client/src/protocol/protocol.dart'
    as _it1aqsy8;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'package:serverpod_database/serverpod_database.dart' as _isd;

import '../studyset/studyset.dart' as _ie5k1jc2;

/// A learning path in a studyset: one lesson, an ordered sequence of steps the
/// person works through. Synced; its space owns it.
///
/// Its own content (title, secondary title, description) lives in the payload,
/// last writer wins, as a studyset's: rarely edited on two devices at once. The
/// steps' content is revisions of their own (LearningPathStepRevision).
abstract class LearningPath
    implements _isd.TableRow<_isc.UuidValue?>, _isc.ProtocolSerialization {
  LearningPath._({
    this.id,
    this.spaceId,
    required this.studysetId,
    this.studyset,
    required this.position,
    this.keyId,
    required this.payload,
    this.nonce,
  });

  factory LearningPath({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue studysetId,
    _ie5k1jc2.Studyset? studyset,
    required String position,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) = _LearningPathImpl;

  factory LearningPath.fromJson(Map<String, dynamic> jsonSerialization) {
    return LearningPath(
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
      position: jsonSerialization['position'] as String,
      keyId: jsonSerialization['keyId'] as String?,
      payload: _isc.ByteDataJsonExtension.fromJson(
        jsonSerialization['payload'],
      ),
      nonce: jsonSerialization['nonce'] == null
          ? null
          : _isc.ByteDataJsonExtension.fromJson(jsonSerialization['nonce']),
    );
  }

  static final t = LearningPathTable();

  static const db = LearningPathRepository._();

  @override
  _isc.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  _isc.UuidValue studysetId;

  /// The studyset the path belongs to; the path goes with it.
  _ie5k1jc2.Studyset? studyset;

  /// Where the path stands among its studyset's paths: a fractional index, as a
  /// card's position; last writer wins.
  String position;

  /// The encryption key's id; always null (ADR 0002, rule 6).
  String? keyId;

  /// The content as UTF-8 JSON: {"schemaVersion", "title", "secondaryTitle",
  /// "description"}; the app's learning_path_payload.dart describes each schema.
  _idt.ByteData payload;

  /// The encryption nonce; always null, like keyId.
  _idt.ByteData? nonce;

  @override
  _isd.Table<_isc.UuidValue?> get table => t;

  /// Returns a shallow copy of this [LearningPath]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  LearningPath copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    int? spaceId,
    _isc.UuidValue? studysetId,
    _ie5k1jc2.Studyset? studyset = const _UndefinedLearningPath$studyset(),
    String? position,
    String? keyId,
    _idt.ByteData? payload,
    _idt.ByteData? nonce,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'LearningPath',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'studysetId': studysetId.toJson(),
      if (studyset != null) 'studyset': studyset?.toJson(),
      'position': position,
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'LearningPath',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'studysetId': studysetId.toJson(),
      if (studyset != null) 'studyset': studyset?.toJsonForProtocol(),
      'position': position,
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  static LearningPathInclude include({_ie5k1jc2.StudysetInclude? studyset}) {
    return LearningPathInclude._(studyset: studyset);
  }

  static LearningPathIncludeList includeList({
    _isd.WhereExpressionBuilder<LearningPathTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<LearningPathTable>? orderBy,
    _isd.OrderByListBuilder<LearningPathTable>? orderByList,
    LearningPathInclude? include,
  }) {
    return LearningPathIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(LearningPath.t),
      orderByList: orderByList?.call(LearningPath.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedLearningPath$studyset extends _isc.UndefinedSentinel
    implements _ie5k1jc2.Studyset {
  const _UndefinedLearningPath$studyset();
}

class _LearningPathImpl extends LearningPath {
  _LearningPathImpl({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue studysetId,
    _ie5k1jc2.Studyset? studyset,
    required String position,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) : super._(
         id: id,
         spaceId: spaceId,
         studysetId: studysetId,
         studyset: studyset,
         position: position,
         keyId: keyId,
         payload: payload,
         nonce: nonce,
       );

  /// Returns a shallow copy of this [LearningPath]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  LearningPath copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    _isc.UuidValue? studysetId,
    _ie5k1jc2.Studyset? studyset = const _UndefinedLearningPath$studyset(),
    String? position,
    Object? keyId = _Undefined,
    _idt.ByteData? payload,
    Object? nonce = _Undefined,
  }) {
    return LearningPath(
      id: id is _isc.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      studysetId: studysetId ?? this.studysetId,
      studyset: studyset is _isc.UndefinedSentinel
          ? this.studyset?.copyWith()
          : studyset,
      position: position ?? this.position,
      keyId: keyId is String? ? keyId : this.keyId,
      payload: payload ?? this.payload.clone(),
      nonce: nonce is _idt.ByteData? ? nonce : this.nonce?.clone(),
    );
  }
}

class LearningPathUpdateTable extends _isd.UpdateTable<LearningPathTable> {
  LearningPathUpdateTable(super.table);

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

  _isd.ColumnValue<String, String> position(String value) => _isd.ColumnValue(
    table.position,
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

class LearningPathTable extends _isd.Table<_isc.UuidValue?> {
  LearningPathTable({super.tableRelation}) : super(tableName: 'learning_path') {
    updateTable = LearningPathUpdateTable(this);
    spaceId = _isd.ColumnInt(
      'spaceId',
      this,
    );
    studysetId = _isd.ColumnUuid(
      'studysetId',
      this,
    );
    position = _isd.ColumnString(
      'position',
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

  late final LearningPathUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _isd.ColumnInt spaceId;

  late final _isd.ColumnUuid studysetId;

  /// The studyset the path belongs to; the path goes with it.
  _ie5k1jc2.StudysetTable? _studyset;

  /// Where the path stands among its studyset's paths: a fractional index, as a
  /// card's position; last writer wins.
  late final _isd.ColumnString position;

  /// The encryption key's id; always null (ADR 0002, rule 6).
  late final _isd.ColumnString keyId;

  /// The content as UTF-8 JSON: {"schemaVersion", "title", "secondaryTitle",
  /// "description"}; the app's learning_path_payload.dart describes each schema.
  late final _isd.ColumnByteData payload;

  /// The encryption nonce; always null, like keyId.
  late final _isd.ColumnByteData nonce;

  _ie5k1jc2.StudysetTable get studyset {
    if (_studyset != null) return _studyset!;
    _studyset = _isd.createRelationTable(
      relationFieldName: 'studyset',
      field: LearningPath.t.studysetId,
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
    position,
    keyId,
    payload,
    nonce,
  ];

  @override
  _isd.Table? getRelationTable(String relationField) {
    if (relationField == 'studyset') {
      return studyset;
    }
    return null;
  }
}

class LearningPathInclude extends _isd.IncludeObject {
  LearningPathInclude._({_ie5k1jc2.StudysetInclude? studyset}) {
    _studyset = studyset;
  }

  _ie5k1jc2.StudysetInclude? _studyset;

  @override
  Map<String, _isd.Include?> get includes => {'studyset': _studyset};

  @override
  _isd.Table<_isc.UuidValue?> get table => LearningPath.t;
}

class LearningPathIncludeList extends _isd.IncludeList {
  LearningPathIncludeList._({
    _isd.WhereExpressionBuilder<LearningPathTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(LearningPath.t);
  }

  @override
  Map<String, _isd.Include?> get includes => include?.includes ?? {};

  @override
  _isd.Table<_isc.UuidValue?> get table => LearningPath.t;
}

class LearningPathRepository {
  const LearningPathRepository._();

  final attachRow = const LearningPathAttachRowRepository._();

  /// Returns a list of [LearningPath]s matching the given query parameters.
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
  Future<List<LearningPath>> find(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<LearningPathTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<LearningPathTable>? orderBy,
    _isd.OrderByListBuilder<LearningPathTable>? orderByList,
    _isd.Transaction? transaction,
    LearningPathInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<LearningPath>(
      where: where?.call(LearningPath.t),
      orderBy: orderBy?.call(LearningPath.t),
      orderByList: orderByList?.call(LearningPath.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [LearningPath]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `LearningPath.t`.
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
  _ida.Stream<List<LearningPath>> watch(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<LearningPathTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<LearningPathTable>? orderBy,
    _isd.OrderByListBuilder<LearningPathTable>? orderByList,
    LearningPathInclude? include,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_isd.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<LearningPath>(
      where: where?.call(LearningPath.t),
      orderBy: orderBy?.call(LearningPath.t),
      orderByList: orderByList?.call(LearningPath.t),
      limit: limit,
      offset: offset,
      include: include,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [LearningPath] matching the given query parameters.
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
  Future<LearningPath?> findFirstRow(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<LearningPathTable>? where,
    int? offset,
    _isd.OrderByBuilder<LearningPathTable>? orderBy,
    _isd.OrderByListBuilder<LearningPathTable>? orderByList,
    _isd.Transaction? transaction,
    LearningPathInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<LearningPath>(
      where: where?.call(LearningPath.t),
      orderBy: orderBy?.call(LearningPath.t),
      orderByList: orderByList?.call(LearningPath.t),
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [LearningPath] by its [id] or null if no such row exists.
  Future<LearningPath?> findById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    _isd.Transaction? transaction,
    LearningPathInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<LearningPath>(
      id,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [LearningPath]s in the list and returns the inserted rows.
  ///
  /// The returned [LearningPath]s will have their `id` fields set.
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
  Future<List<LearningPath>> insert(
    _isd.DatabaseSession session,
    List<LearningPath> rows, {
    _isd.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<LearningPath>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [LearningPath] and returns the inserted row.
  ///
  /// The returned [LearningPath] will have its `id` field set.
  Future<LearningPath> insertRow(
    _isd.DatabaseSession session,
    LearningPath row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.insertRow<LearningPath>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [LearningPath]s in the list and returns the resulting rows.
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
  /// The returned [LearningPath]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<LearningPath>> upsert(
    _isd.DatabaseSession session,
    List<LearningPath> rows, {
    required _isd.ColumnSelections<LearningPathTable> conflictColumns,
    _isd.ColumnSelections<LearningPathTable>? updateColumns,
    _isd.WhereExpressionBuilder<LearningPathTable>? updateWhere,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<LearningPath>(
      rows,
      conflictColumns: conflictColumns(LearningPath.t),
      updateColumns: updateColumns?.call(LearningPath.t),
      updateWhere: updateWhere?.call(LearningPath.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [LearningPath] and returns the resulting row.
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
  /// The returned [LearningPath] will have its `id` field set.
  Future<LearningPath?> upsertRow(
    _isd.DatabaseSession session,
    LearningPath row, {
    required _isd.ColumnSelections<LearningPathTable> conflictColumns,
    _isd.ColumnSelections<LearningPathTable>? updateColumns,
    _isd.WhereExpressionBuilder<LearningPathTable>? updateWhere,
    _isd.Transaction? transaction,
  }) async {
    return session.db.upsertRow<LearningPath>(
      row,
      conflictColumns: conflictColumns(LearningPath.t),
      updateColumns: updateColumns?.call(LearningPath.t),
      updateWhere: updateWhere?.call(LearningPath.t),
      transaction: transaction,
    );
  }

  /// Updates all [LearningPath]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<LearningPath>> update(
    _isd.DatabaseSession session,
    List<LearningPath> rows, {
    _isd.ColumnSelections<LearningPathTable>? columns,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<LearningPath>(
      rows,
      columns: columns?.call(LearningPath.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [LearningPath]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<LearningPath> updateRow(
    _isd.DatabaseSession session,
    LearningPath row, {
    _isd.ColumnSelections<LearningPathTable>? columns,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateRow<LearningPath>(
      row,
      columns: columns?.call(LearningPath.t),
      transaction: transaction,
    );
  }

  /// Updates a single [LearningPath] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<LearningPath?> updateById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    required _isd.ColumnValueListBuilder<LearningPathUpdateTable> columnValues,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateById<LearningPath>(
      id,
      columnValues: columnValues(LearningPath.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [LearningPath]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<LearningPath>> updateWhere(
    _isd.DatabaseSession session, {
    required _isd.ColumnValueListBuilder<LearningPathUpdateTable> columnValues,
    required _isd.WhereExpressionBuilder<LearningPathTable> where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<LearningPathTable>? orderBy,
    _isd.OrderByListBuilder<LearningPathTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<LearningPath>(
      columnValues: columnValues(LearningPath.t.updateTable),
      where: where(LearningPath.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(LearningPath.t),
      orderByList: orderByList?.call(LearningPath.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [LearningPath]s in the list and returns the deleted rows.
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
  Future<List<LearningPath>> delete(
    _isd.DatabaseSession session,
    List<LearningPath> rows, {
    _isd.OrderByBuilder<LearningPathTable>? orderBy,
    _isd.OrderByListBuilder<LearningPathTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<LearningPath>(
      rows,
      orderBy: orderBy?.call(LearningPath.t),
      orderByList: orderByList?.call(LearningPath.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [LearningPath].
  Future<LearningPath> deleteRow(
    _isd.DatabaseSession session,
    LearningPath row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.deleteRow<LearningPath>(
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
  Future<List<LearningPath>> deleteWhere(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<LearningPathTable> where,
    _isd.OrderByBuilder<LearningPathTable>? orderBy,
    _isd.OrderByListBuilder<LearningPathTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<LearningPath>(
      where: where(LearningPath.t),
      orderBy: orderBy?.call(LearningPath.t),
      orderByList: orderByList?.call(LearningPath.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<LearningPathTable>? where,
    int? limit,
    _isd.Transaction? transaction,
  }) async {
    return session.db.count<LearningPath>(
      where: where?.call(LearningPath.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [LearningPath] rows matching the [where] expression.
  Future<void> lockRows(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<LearningPathTable> where,
    required _isd.LockMode lockMode,
    required _isd.Transaction transaction,
    _isd.LockBehavior lockBehavior = _isd.LockBehavior.wait,
  }) async {
    return session.db.lockRows<LearningPath>(
      where: where(LearningPath.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}

class LearningPathAttachRowRepository {
  const LearningPathAttachRowRepository._();

  /// Creates a relation between the given [LearningPath] and [Studyset]
  /// by setting the [LearningPath]'s foreign key `studysetId` to refer to the [Studyset].
  Future<void> studyset(
    _isd.DatabaseSession session,
    LearningPath learningPath,
    _ie5k1jc2.Studyset studyset, {
    _isd.Transaction? transaction,
  }) async {
    if (learningPath.id == null) {
      throw ArgumentError.notNull('learningPath.id');
    }
    if (studyset.id == null) {
      throw ArgumentError.notNull('studyset.id');
    }

    var $learningPath = learningPath.copyWith(studysetId: studyset.id);
    await session.db.updateRow<LearningPath>(
      $learningPath,
      columns: [LearningPath.t.studysetId],
      transaction: transaction,
    );
  }
}
