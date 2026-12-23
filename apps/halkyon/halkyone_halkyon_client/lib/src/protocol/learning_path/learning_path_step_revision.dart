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

import '../learning_path/learning_path_step.dart' as _i0qbf905;

/// One version of a step's content, never changed once written (ADR 0001,
/// rule 2), merged as a card's revisions are (ADR 0003): editing appends a
/// revision whose parents are the versions the edit started from. Deleting a step
/// blanks every revision's payload first (ADR 0002, rule 2).
abstract class LearningPathStepRevision
    implements _isd.TableRow<_isc.UuidValue?>, _isc.ProtocolSerialization {
  LearningPathStepRevision._({
    this.id,
    this.spaceId,
    required this.stepId,
    this.step,
    required this.parents,
    required this.authorId,
    this.reportId,
    this.keyId,
    required this.payload,
    this.nonce,
  });

  factory LearningPathStepRevision({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue stepId,
    _i0qbf905.LearningPathStep? step,
    required List<_isc.UuidValue> parents,
    required _isc.UuidValue authorId,
    _isc.UuidValue? reportId,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) = _LearningPathStepRevisionImpl;

  factory LearningPathStepRevision.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return LearningPathStepRevision(
      id: jsonSerialization['id'] == null
          ? null
          : _isc.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      spaceId: jsonSerialization['spaceId'] as int?,
      stepId: _isc.UuidValueJsonExtension.fromJson(jsonSerialization['stepId']),
      step: jsonSerialization['step'] == null
          ? null
          : _it1aqsy8.Protocol().deserialize<_i0qbf905.LearningPathStep>(
              jsonSerialization['step'],
            ),
      parents: _it1aqsy8.Protocol().deserialize<List<_isc.UuidValue>>(
        jsonSerialization['parents'],
      ),
      authorId: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['authorId'],
      ),
      reportId: jsonSerialization['reportId'] == null
          ? null
          : _isc.UuidValueJsonExtension.fromJson(jsonSerialization['reportId']),
      keyId: jsonSerialization['keyId'] as String?,
      payload: _isc.ByteDataJsonExtension.fromJson(
        jsonSerialization['payload'],
      ),
      nonce: jsonSerialization['nonce'] == null
          ? null
          : _isc.ByteDataJsonExtension.fromJson(jsonSerialization['nonce']),
    );
  }

  static final t = LearningPathStepRevisionTable();

  static const db = LearningPathStepRevisionRepository._();

  @override
  _isc.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  _isc.UuidValue stepId;

  /// The step this is a version of; its revisions go with it.
  _i0qbf905.LearningPathStep? step;

  /// The revisions this one replaces: none for a step's first, several when it
  /// resolves a conflict. Plain ids, since revisions can arrive in any order.
  List<_isc.UuidValue> parents;

  /// Who wrote it: the AuthUser's id (a synced table can't relate to the
  /// server-only AuthUser).
  _isc.UuidValue authorId;

  /// The report this revision answers, once reports exist; null otherwise.
  _isc.UuidValue? reportId;

  /// The encryption key's id; always null (ADR 0002, rule 6).
  String? keyId;

  /// The content as UTF-8 JSON: {"schemaVersion", "title", "body", "exercise",
  /// "rightFeedback", "wrongFeedback", "sources"}; the app's
  /// learning_path_step_payload.dart describes each schema.
  _idt.ByteData payload;

  /// The encryption nonce; always null, like keyId.
  _idt.ByteData? nonce;

  @override
  _isd.Table<_isc.UuidValue?> get table => t;

  /// Returns a shallow copy of this [LearningPathStepRevision]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  LearningPathStepRevision copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    int? spaceId,
    _isc.UuidValue? stepId,
    _i0qbf905.LearningPathStep? step =
        const _UndefinedLearningPathStepRevision$step(),
    List<_isc.UuidValue>? parents,
    _isc.UuidValue? authorId,
    _isc.UuidValue? reportId = const _isc.$UndefinedUuidValue(),
    String? keyId,
    _idt.ByteData? payload,
    _idt.ByteData? nonce,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'LearningPathStepRevision',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'stepId': stepId.toJson(),
      if (step != null) 'step': step?.toJson(),
      'parents': parents.toJson(valueToJson: (v) => v.toJson()),
      'authorId': authorId.toJson(),
      if (reportId != null) 'reportId': reportId?.toJson(),
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'LearningPathStepRevision',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'stepId': stepId.toJson(),
      if (step != null) 'step': step?.toJsonForProtocol(),
      'parents': parents.toJson(valueToJson: (v) => v.toJson()),
      'authorId': authorId.toJson(),
      if (reportId != null) 'reportId': reportId?.toJson(),
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  static LearningPathStepRevisionInclude include({
    _i0qbf905.LearningPathStepInclude? step,
  }) {
    return LearningPathStepRevisionInclude._(step: step);
  }

  static LearningPathStepRevisionIncludeList includeList({
    _isd.WhereExpressionBuilder<LearningPathStepRevisionTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<LearningPathStepRevisionTable>? orderBy,
    _isd.OrderByListBuilder<LearningPathStepRevisionTable>? orderByList,
    LearningPathStepRevisionInclude? include,
  }) {
    return LearningPathStepRevisionIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(LearningPathStepRevision.t),
      orderByList: orderByList?.call(LearningPathStepRevision.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedLearningPathStepRevision$step extends _isc.UndefinedSentinel
    implements _i0qbf905.LearningPathStep {
  const _UndefinedLearningPathStepRevision$step();
}

class _LearningPathStepRevisionImpl extends LearningPathStepRevision {
  _LearningPathStepRevisionImpl({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue stepId,
    _i0qbf905.LearningPathStep? step,
    required List<_isc.UuidValue> parents,
    required _isc.UuidValue authorId,
    _isc.UuidValue? reportId,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) : super._(
         id: id,
         spaceId: spaceId,
         stepId: stepId,
         step: step,
         parents: parents,
         authorId: authorId,
         reportId: reportId,
         keyId: keyId,
         payload: payload,
         nonce: nonce,
       );

  /// Returns a shallow copy of this [LearningPathStepRevision]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  LearningPathStepRevision copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    _isc.UuidValue? stepId,
    _i0qbf905.LearningPathStep? step =
        const _UndefinedLearningPathStepRevision$step(),
    List<_isc.UuidValue>? parents,
    _isc.UuidValue? authorId,
    _isc.UuidValue? reportId = const _isc.$UndefinedUuidValue(),
    Object? keyId = _Undefined,
    _idt.ByteData? payload,
    Object? nonce = _Undefined,
  }) {
    return LearningPathStepRevision(
      id: id is _isc.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      stepId: stepId ?? this.stepId,
      step: step is _isc.UndefinedSentinel ? this.step?.copyWith() : step,
      parents: parents ?? this.parents.map((e0) => e0).toList(),
      authorId: authorId ?? this.authorId,
      reportId: reportId is _isc.UndefinedSentinel ? this.reportId : reportId,
      keyId: keyId is String? ? keyId : this.keyId,
      payload: payload ?? this.payload.clone(),
      nonce: nonce is _idt.ByteData? ? nonce : this.nonce?.clone(),
    );
  }
}

class LearningPathStepRevisionUpdateTable
    extends _isd.UpdateTable<LearningPathStepRevisionTable> {
  LearningPathStepRevisionUpdateTable(super.table);

  _isd.ColumnValue<int, int> spaceId(int? value) => _isd.ColumnValue(
    table.spaceId,
    value,
  );

  _isd.ColumnValue<_isc.UuidValue, _isc.UuidValue> stepId(
    _isc.UuidValue value,
  ) => _isd.ColumnValue(
    table.stepId,
    value,
  );

  _isd.ColumnValue<List<_isc.UuidValue>, List<_isc.UuidValue>> parents(
    List<_isc.UuidValue> value,
  ) => _isd.ColumnValue(
    table.parents,
    value,
  );

  _isd.ColumnValue<_isc.UuidValue, _isc.UuidValue> authorId(
    _isc.UuidValue value,
  ) => _isd.ColumnValue(
    table.authorId,
    value,
  );

  _isd.ColumnValue<_isc.UuidValue, _isc.UuidValue> reportId(
    _isc.UuidValue? value,
  ) => _isd.ColumnValue(
    table.reportId,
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

class LearningPathStepRevisionTable extends _isd.Table<_isc.UuidValue?> {
  LearningPathStepRevisionTable({super.tableRelation})
    : super(tableName: 'learning_path_step_revision') {
    updateTable = LearningPathStepRevisionUpdateTable(this);
    spaceId = _isd.ColumnInt(
      'spaceId',
      this,
    );
    stepId = _isd.ColumnUuid(
      'stepId',
      this,
    );
    parents = _isd.ColumnSerializable<List<_isc.UuidValue>>(
      'parents',
      this,
    );
    authorId = _isd.ColumnUuid(
      'authorId',
      this,
    );
    reportId = _isd.ColumnUuid(
      'reportId',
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

  late final LearningPathStepRevisionUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _isd.ColumnInt spaceId;

  late final _isd.ColumnUuid stepId;

  /// The step this is a version of; its revisions go with it.
  _i0qbf905.LearningPathStepTable? _step;

  /// The revisions this one replaces: none for a step's first, several when it
  /// resolves a conflict. Plain ids, since revisions can arrive in any order.
  late final _isd.ColumnSerializable<List<_isc.UuidValue>> parents;

  /// Who wrote it: the AuthUser's id (a synced table can't relate to the
  /// server-only AuthUser).
  late final _isd.ColumnUuid authorId;

  /// The report this revision answers, once reports exist; null otherwise.
  late final _isd.ColumnUuid reportId;

  /// The encryption key's id; always null (ADR 0002, rule 6).
  late final _isd.ColumnString keyId;

  /// The content as UTF-8 JSON: {"schemaVersion", "title", "body", "exercise",
  /// "rightFeedback", "wrongFeedback", "sources"}; the app's
  /// learning_path_step_payload.dart describes each schema.
  late final _isd.ColumnByteData payload;

  /// The encryption nonce; always null, like keyId.
  late final _isd.ColumnByteData nonce;

  _i0qbf905.LearningPathStepTable get step {
    if (_step != null) return _step!;
    _step = _isd.createRelationTable(
      relationFieldName: 'step',
      field: LearningPathStepRevision.t.stepId,
      foreignField: _i0qbf905.LearningPathStep.t.id,
      tableRelation: tableRelation,
      createTable: (foreignTableRelation) =>
          _i0qbf905.LearningPathStepTable(tableRelation: foreignTableRelation),
    );
    return _step!;
  }

  @override
  List<_isd.Column> get columns => [
    id,
    spaceId,
    stepId,
    parents,
    authorId,
    reportId,
    keyId,
    payload,
    nonce,
  ];

  @override
  _isd.Table? getRelationTable(String relationField) {
    if (relationField == 'step') {
      return step;
    }
    return null;
  }
}

class LearningPathStepRevisionInclude extends _isd.IncludeObject {
  LearningPathStepRevisionInclude._({_i0qbf905.LearningPathStepInclude? step}) {
    _step = step;
  }

  _i0qbf905.LearningPathStepInclude? _step;

  @override
  Map<String, _isd.Include?> get includes => {'step': _step};

  @override
  _isd.Table<_isc.UuidValue?> get table => LearningPathStepRevision.t;
}

class LearningPathStepRevisionIncludeList extends _isd.IncludeList {
  LearningPathStepRevisionIncludeList._({
    _isd.WhereExpressionBuilder<LearningPathStepRevisionTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(LearningPathStepRevision.t);
  }

  @override
  Map<String, _isd.Include?> get includes => include?.includes ?? {};

  @override
  _isd.Table<_isc.UuidValue?> get table => LearningPathStepRevision.t;
}

class LearningPathStepRevisionRepository {
  const LearningPathStepRevisionRepository._();

  final attachRow = const LearningPathStepRevisionAttachRowRepository._();

  /// Returns a list of [LearningPathStepRevision]s matching the given query parameters.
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
  Future<List<LearningPathStepRevision>> find(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<LearningPathStepRevisionTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<LearningPathStepRevisionTable>? orderBy,
    _isd.OrderByListBuilder<LearningPathStepRevisionTable>? orderByList,
    _isd.Transaction? transaction,
    LearningPathStepRevisionInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<LearningPathStepRevision>(
      where: where?.call(LearningPathStepRevision.t),
      orderBy: orderBy?.call(LearningPathStepRevision.t),
      orderByList: orderByList?.call(LearningPathStepRevision.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [LearningPathStepRevision]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `LearningPathStepRevision.t`.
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
  _ida.Stream<List<LearningPathStepRevision>> watch(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<LearningPathStepRevisionTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<LearningPathStepRevisionTable>? orderBy,
    _isd.OrderByListBuilder<LearningPathStepRevisionTable>? orderByList,
    LearningPathStepRevisionInclude? include,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_isd.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<LearningPathStepRevision>(
      where: where?.call(LearningPathStepRevision.t),
      orderBy: orderBy?.call(LearningPathStepRevision.t),
      orderByList: orderByList?.call(LearningPathStepRevision.t),
      limit: limit,
      offset: offset,
      include: include,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [LearningPathStepRevision] matching the given query parameters.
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
  Future<LearningPathStepRevision?> findFirstRow(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<LearningPathStepRevisionTable>? where,
    int? offset,
    _isd.OrderByBuilder<LearningPathStepRevisionTable>? orderBy,
    _isd.OrderByListBuilder<LearningPathStepRevisionTable>? orderByList,
    _isd.Transaction? transaction,
    LearningPathStepRevisionInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<LearningPathStepRevision>(
      where: where?.call(LearningPathStepRevision.t),
      orderBy: orderBy?.call(LearningPathStepRevision.t),
      orderByList: orderByList?.call(LearningPathStepRevision.t),
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [LearningPathStepRevision] by its [id] or null if no such row exists.
  Future<LearningPathStepRevision?> findById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    _isd.Transaction? transaction,
    LearningPathStepRevisionInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<LearningPathStepRevision>(
      id,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [LearningPathStepRevision]s in the list and returns the inserted rows.
  ///
  /// The returned [LearningPathStepRevision]s will have their `id` fields set.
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
  Future<List<LearningPathStepRevision>> insert(
    _isd.DatabaseSession session,
    List<LearningPathStepRevision> rows, {
    _isd.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<LearningPathStepRevision>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [LearningPathStepRevision] and returns the inserted row.
  ///
  /// The returned [LearningPathStepRevision] will have its `id` field set.
  Future<LearningPathStepRevision> insertRow(
    _isd.DatabaseSession session,
    LearningPathStepRevision row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.insertRow<LearningPathStepRevision>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [LearningPathStepRevision]s in the list and returns the resulting rows.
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
  /// The returned [LearningPathStepRevision]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<LearningPathStepRevision>> upsert(
    _isd.DatabaseSession session,
    List<LearningPathStepRevision> rows, {
    required _isd.ColumnSelections<LearningPathStepRevisionTable>
    conflictColumns,
    _isd.ColumnSelections<LearningPathStepRevisionTable>? updateColumns,
    _isd.WhereExpressionBuilder<LearningPathStepRevisionTable>? updateWhere,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<LearningPathStepRevision>(
      rows,
      conflictColumns: conflictColumns(LearningPathStepRevision.t),
      updateColumns: updateColumns?.call(LearningPathStepRevision.t),
      updateWhere: updateWhere?.call(LearningPathStepRevision.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [LearningPathStepRevision] and returns the resulting row.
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
  /// The returned [LearningPathStepRevision] will have its `id` field set.
  Future<LearningPathStepRevision?> upsertRow(
    _isd.DatabaseSession session,
    LearningPathStepRevision row, {
    required _isd.ColumnSelections<LearningPathStepRevisionTable>
    conflictColumns,
    _isd.ColumnSelections<LearningPathStepRevisionTable>? updateColumns,
    _isd.WhereExpressionBuilder<LearningPathStepRevisionTable>? updateWhere,
    _isd.Transaction? transaction,
  }) async {
    return session.db.upsertRow<LearningPathStepRevision>(
      row,
      conflictColumns: conflictColumns(LearningPathStepRevision.t),
      updateColumns: updateColumns?.call(LearningPathStepRevision.t),
      updateWhere: updateWhere?.call(LearningPathStepRevision.t),
      transaction: transaction,
    );
  }

  /// Updates all [LearningPathStepRevision]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<LearningPathStepRevision>> update(
    _isd.DatabaseSession session,
    List<LearningPathStepRevision> rows, {
    _isd.ColumnSelections<LearningPathStepRevisionTable>? columns,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<LearningPathStepRevision>(
      rows,
      columns: columns?.call(LearningPathStepRevision.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [LearningPathStepRevision]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<LearningPathStepRevision> updateRow(
    _isd.DatabaseSession session,
    LearningPathStepRevision row, {
    _isd.ColumnSelections<LearningPathStepRevisionTable>? columns,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateRow<LearningPathStepRevision>(
      row,
      columns: columns?.call(LearningPathStepRevision.t),
      transaction: transaction,
    );
  }

  /// Updates a single [LearningPathStepRevision] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<LearningPathStepRevision?> updateById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    required _isd.ColumnValueListBuilder<LearningPathStepRevisionUpdateTable>
    columnValues,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateById<LearningPathStepRevision>(
      id,
      columnValues: columnValues(LearningPathStepRevision.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [LearningPathStepRevision]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<LearningPathStepRevision>> updateWhere(
    _isd.DatabaseSession session, {
    required _isd.ColumnValueListBuilder<LearningPathStepRevisionUpdateTable>
    columnValues,
    required _isd.WhereExpressionBuilder<LearningPathStepRevisionTable> where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<LearningPathStepRevisionTable>? orderBy,
    _isd.OrderByListBuilder<LearningPathStepRevisionTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<LearningPathStepRevision>(
      columnValues: columnValues(LearningPathStepRevision.t.updateTable),
      where: where(LearningPathStepRevision.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(LearningPathStepRevision.t),
      orderByList: orderByList?.call(LearningPathStepRevision.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [LearningPathStepRevision]s in the list and returns the deleted rows.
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
  Future<List<LearningPathStepRevision>> delete(
    _isd.DatabaseSession session,
    List<LearningPathStepRevision> rows, {
    _isd.OrderByBuilder<LearningPathStepRevisionTable>? orderBy,
    _isd.OrderByListBuilder<LearningPathStepRevisionTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<LearningPathStepRevision>(
      rows,
      orderBy: orderBy?.call(LearningPathStepRevision.t),
      orderByList: orderByList?.call(LearningPathStepRevision.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [LearningPathStepRevision].
  Future<LearningPathStepRevision> deleteRow(
    _isd.DatabaseSession session,
    LearningPathStepRevision row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.deleteRow<LearningPathStepRevision>(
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
  Future<List<LearningPathStepRevision>> deleteWhere(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<LearningPathStepRevisionTable> where,
    _isd.OrderByBuilder<LearningPathStepRevisionTable>? orderBy,
    _isd.OrderByListBuilder<LearningPathStepRevisionTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<LearningPathStepRevision>(
      where: where(LearningPathStepRevision.t),
      orderBy: orderBy?.call(LearningPathStepRevision.t),
      orderByList: orderByList?.call(LearningPathStepRevision.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<LearningPathStepRevisionTable>? where,
    int? limit,
    _isd.Transaction? transaction,
  }) async {
    return session.db.count<LearningPathStepRevision>(
      where: where?.call(LearningPathStepRevision.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [LearningPathStepRevision] rows matching the [where] expression.
  Future<void> lockRows(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<LearningPathStepRevisionTable> where,
    required _isd.LockMode lockMode,
    required _isd.Transaction transaction,
    _isd.LockBehavior lockBehavior = _isd.LockBehavior.wait,
  }) async {
    return session.db.lockRows<LearningPathStepRevision>(
      where: where(LearningPathStepRevision.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}

class LearningPathStepRevisionAttachRowRepository {
  const LearningPathStepRevisionAttachRowRepository._();

  /// Creates a relation between the given [LearningPathStepRevision] and [LearningPathStep]
  /// by setting the [LearningPathStepRevision]'s foreign key `stepId` to refer to the [LearningPathStep].
  Future<void> step(
    _isd.DatabaseSession session,
    LearningPathStepRevision learningPathStepRevision,
    _i0qbf905.LearningPathStep step, {
    _isd.Transaction? transaction,
  }) async {
    if (learningPathStepRevision.id == null) {
      throw ArgumentError.notNull('learningPathStepRevision.id');
    }
    if (step.id == null) {
      throw ArgumentError.notNull('step.id');
    }

    var $learningPathStepRevision = learningPathStepRevision.copyWith(
      stepId: step.id,
    );
    await session.db.updateRow<LearningPathStepRevision>(
      $learningPathStepRevision,
      columns: [LearningPathStepRevision.t.stepId],
      transaction: transaction,
    );
  }
}
