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

import 'package:serverpod/serverpod.dart' as _is;

/// One answer to a step of a learning path, never changed once written: where a
/// person stands in a path isn't stored but derived from these, as a card's
/// schedule is from its reviews, so answers from different devices never
/// conflict (decided 2026-10-02). Synced; the answer goes with its step.
abstract class LearningPathAnswer
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  LearningPathAnswer._({
    this.id,
    this.spaceId,
    required this.stepId,
    required this.answeredAt,
    required this.outcome,
    this.answer,
    this.keyId,
    this.nonce,
  });

  factory LearningPathAnswer({
    _is.UuidValue? id,
    int? spaceId,
    required _is.UuidValue stepId,
    required DateTime answeredAt,
    required String outcome,
    String? answer,
    String? keyId,
    _idt.ByteData? nonce,
  }) = _LearningPathAnswerImpl;

  factory LearningPathAnswer.fromJson(Map<String, dynamic> jsonSerialization) {
    return LearningPathAnswer(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      spaceId: jsonSerialization['spaceId'] as int?,
      stepId: _is.UuidValueJsonExtension.fromJson(jsonSerialization['stepId']),
      answeredAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['answeredAt'],
      ),
      outcome: jsonSerialization['outcome'] as String,
      answer: jsonSerialization['answer'] as String?,
      keyId: jsonSerialization['keyId'] as String?,
      nonce: jsonSerialization['nonce'] == null
          ? null
          : _is.ByteDataJsonExtension.fromJson(jsonSerialization['nonce']),
    );
  }

  static final t = LearningPathAnswerTable();

  static const db = LearningPathAnswerRepository._();

  @override
  _is.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  /// The step answered.
  _is.UuidValue stepId;

  /// When, in UTC.
  DateTime answeredAt;

  /// 'right' or 'wrong' for an exercise; 'continued' for an info step passed;
  /// 'reset' for no answer but a fresh start of the step: its progress replays
  /// only what follows. A step is done once answered right (an info step,
  /// continued) since its last fresh start.
  String outcome;

  /// What was answered, as JSON in the step's exercise schema (the choices made,
  /// the pairing, the words placed); null for 'continued' and 'reset'. In a
  /// private studyset (ADR 0019), its sealed form in base64: the signature,
  /// then the ciphertext.
  String? answer;

  /// The key the answer is encrypted with (ADR 0019); null when readable.
  String? keyId;

  /// The encryption nonce; null when readable, like keyId.
  _idt.ByteData? nonce;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [LearningPathAnswer]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  LearningPathAnswer copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    int? spaceId,
    _is.UuidValue? stepId,
    DateTime? answeredAt,
    String? outcome,
    String? answer,
    String? keyId,
    _idt.ByteData? nonce,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'LearningPathAnswer',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'stepId': stepId.toJson(),
      'answeredAt': answeredAt.toJson(),
      'outcome': outcome,
      if (answer != null) 'answer': answer,
      if (keyId != null) 'keyId': keyId,
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'LearningPathAnswer',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'stepId': stepId.toJson(),
      'answeredAt': answeredAt.toJson(),
      'outcome': outcome,
      if (answer != null) 'answer': answer,
      if (keyId != null) 'keyId': keyId,
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  static LearningPathAnswerInclude include() {
    return LearningPathAnswerInclude._();
  }

  static LearningPathAnswerIncludeList includeList({
    _is.WhereExpressionBuilder<LearningPathAnswerTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<LearningPathAnswerTable>? orderBy,
    _is.OrderByListBuilder<LearningPathAnswerTable>? orderByList,
    LearningPathAnswerInclude? include,
  }) {
    return LearningPathAnswerIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(LearningPathAnswer.t),
      orderByList: orderByList?.call(LearningPathAnswer.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _LearningPathAnswerImpl extends LearningPathAnswer {
  _LearningPathAnswerImpl({
    _is.UuidValue? id,
    int? spaceId,
    required _is.UuidValue stepId,
    required DateTime answeredAt,
    required String outcome,
    String? answer,
    String? keyId,
    _idt.ByteData? nonce,
  }) : super._(
         id: id,
         spaceId: spaceId,
         stepId: stepId,
         answeredAt: answeredAt,
         outcome: outcome,
         answer: answer,
         keyId: keyId,
         nonce: nonce,
       );

  /// Returns a shallow copy of this [LearningPathAnswer]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  LearningPathAnswer copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    _is.UuidValue? stepId,
    DateTime? answeredAt,
    String? outcome,
    Object? answer = _Undefined,
    Object? keyId = _Undefined,
    Object? nonce = _Undefined,
  }) {
    return LearningPathAnswer(
      id: id is _is.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      stepId: stepId ?? this.stepId,
      answeredAt: answeredAt ?? this.answeredAt,
      outcome: outcome ?? this.outcome,
      answer: answer is String? ? answer : this.answer,
      keyId: keyId is String? ? keyId : this.keyId,
      nonce: nonce is _idt.ByteData? ? nonce : this.nonce?.clone(),
    );
  }
}

class LearningPathAnswerUpdateTable
    extends _is.UpdateTable<LearningPathAnswerTable> {
  LearningPathAnswerUpdateTable(super.table);

  _is.ColumnValue<int, int> spaceId(int? value) => _is.ColumnValue(
    table.spaceId,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> stepId(_is.UuidValue value) =>
      _is.ColumnValue(
        table.stepId,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> answeredAt(DateTime value) =>
      _is.ColumnValue(
        table.answeredAt,
        value,
      );

  _is.ColumnValue<String, String> outcome(String value) => _is.ColumnValue(
    table.outcome,
    value,
  );

  _is.ColumnValue<String, String> answer(String? value) => _is.ColumnValue(
    table.answer,
    value,
  );

  _is.ColumnValue<String, String> keyId(String? value) => _is.ColumnValue(
    table.keyId,
    value,
  );

  _is.ColumnValue<_idt.ByteData, _idt.ByteData> nonce(_idt.ByteData? value) =>
      _is.ColumnValue(
        table.nonce,
        value,
      );
}

class LearningPathAnswerTable extends _is.Table<_is.UuidValue?> {
  LearningPathAnswerTable({super.tableRelation})
    : super(tableName: 'learning_path_answer') {
    updateTable = LearningPathAnswerUpdateTable(this);
    spaceId = _is.ColumnInt(
      'spaceId',
      this,
    );
    stepId = _is.ColumnUuid(
      'stepId',
      this,
    );
    answeredAt = _is.ColumnDateTime(
      'answeredAt',
      this,
    );
    outcome = _is.ColumnString(
      'outcome',
      this,
    );
    answer = _is.ColumnString(
      'answer',
      this,
    );
    keyId = _is.ColumnString(
      'keyId',
      this,
    );
    nonce = _is.ColumnByteData(
      'nonce',
      this,
    );
  }

  late final LearningPathAnswerUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _is.ColumnInt spaceId;

  /// The step answered.
  late final _is.ColumnUuid stepId;

  /// When, in UTC.
  late final _is.ColumnDateTime answeredAt;

  /// 'right' or 'wrong' for an exercise; 'continued' for an info step passed;
  /// 'reset' for no answer but a fresh start of the step: its progress replays
  /// only what follows. A step is done once answered right (an info step,
  /// continued) since its last fresh start.
  late final _is.ColumnString outcome;

  /// What was answered, as JSON in the step's exercise schema (the choices made,
  /// the pairing, the words placed); null for 'continued' and 'reset'. In a
  /// private studyset (ADR 0019), its sealed form in base64: the signature,
  /// then the ciphertext.
  late final _is.ColumnString answer;

  /// The key the answer is encrypted with (ADR 0019); null when readable.
  late final _is.ColumnString keyId;

  /// The encryption nonce; null when readable, like keyId.
  late final _is.ColumnByteData nonce;

  @override
  List<_is.Column> get columns => [
    id,
    spaceId,
    stepId,
    answeredAt,
    outcome,
    answer,
    keyId,
    nonce,
  ];
}

class LearningPathAnswerInclude extends _is.IncludeObject {
  LearningPathAnswerInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<_is.UuidValue?> get table => LearningPathAnswer.t;
}

class LearningPathAnswerIncludeList extends _is.IncludeList {
  LearningPathAnswerIncludeList._({
    _is.WhereExpressionBuilder<LearningPathAnswerTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(LearningPathAnswer.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => LearningPathAnswer.t;
}

class LearningPathAnswerRepository {
  const LearningPathAnswerRepository._();

  /// Returns a list of [LearningPathAnswer]s matching the given query parameters.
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
  Future<List<LearningPathAnswer>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<LearningPathAnswerTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<LearningPathAnswerTable>? orderBy,
    _is.OrderByListBuilder<LearningPathAnswerTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<LearningPathAnswer>(
      where: where?.call(LearningPathAnswer.t),
      orderBy: orderBy?.call(LearningPathAnswer.t),
      orderByList: orderByList?.call(LearningPathAnswer.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [LearningPathAnswer]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `LearningPathAnswer.t`.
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
  _ida.Stream<List<LearningPathAnswer>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<LearningPathAnswerTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<LearningPathAnswerTable>? orderBy,
    _is.OrderByListBuilder<LearningPathAnswerTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<LearningPathAnswer>(
      where: where?.call(LearningPathAnswer.t),
      orderBy: orderBy?.call(LearningPathAnswer.t),
      orderByList: orderByList?.call(LearningPathAnswer.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [LearningPathAnswer] matching the given query parameters.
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
  Future<LearningPathAnswer?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<LearningPathAnswerTable>? where,
    int? offset,
    _is.OrderByBuilder<LearningPathAnswerTable>? orderBy,
    _is.OrderByListBuilder<LearningPathAnswerTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<LearningPathAnswer>(
      where: where?.call(LearningPathAnswer.t),
      orderBy: orderBy?.call(LearningPathAnswer.t),
      orderByList: orderByList?.call(LearningPathAnswer.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [LearningPathAnswer] by its [id] or null if no such row exists.
  Future<LearningPathAnswer?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<LearningPathAnswer>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [LearningPathAnswer]s in the list and returns the inserted rows.
  ///
  /// The returned [LearningPathAnswer]s will have their `id` fields set.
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
  Future<List<LearningPathAnswer>> insert(
    _is.DatabaseSession session,
    List<LearningPathAnswer> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<LearningPathAnswer>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [LearningPathAnswer] and returns the inserted row.
  ///
  /// The returned [LearningPathAnswer] will have its `id` field set.
  Future<LearningPathAnswer> insertRow(
    _is.DatabaseSession session,
    LearningPathAnswer row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<LearningPathAnswer>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [LearningPathAnswer]s in the list and returns the resulting rows.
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
  /// The returned [LearningPathAnswer]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<LearningPathAnswer>> upsert(
    _is.DatabaseSession session,
    List<LearningPathAnswer> rows, {
    required _is.ColumnSelections<LearningPathAnswerTable> conflictColumns,
    _is.ColumnSelections<LearningPathAnswerTable>? updateColumns,
    _is.WhereExpressionBuilder<LearningPathAnswerTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<LearningPathAnswer>(
      rows,
      conflictColumns: conflictColumns(LearningPathAnswer.t),
      updateColumns: updateColumns?.call(LearningPathAnswer.t),
      updateWhere: updateWhere?.call(LearningPathAnswer.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [LearningPathAnswer] and returns the resulting row.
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
  /// The returned [LearningPathAnswer] will have its `id` field set.
  Future<LearningPathAnswer?> upsertRow(
    _is.DatabaseSession session,
    LearningPathAnswer row, {
    required _is.ColumnSelections<LearningPathAnswerTable> conflictColumns,
    _is.ColumnSelections<LearningPathAnswerTable>? updateColumns,
    _is.WhereExpressionBuilder<LearningPathAnswerTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<LearningPathAnswer>(
      row,
      conflictColumns: conflictColumns(LearningPathAnswer.t),
      updateColumns: updateColumns?.call(LearningPathAnswer.t),
      updateWhere: updateWhere?.call(LearningPathAnswer.t),
      transaction: transaction,
    );
  }

  /// Updates all [LearningPathAnswer]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<LearningPathAnswer>> update(
    _is.DatabaseSession session,
    List<LearningPathAnswer> rows, {
    _is.ColumnSelections<LearningPathAnswerTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<LearningPathAnswer>(
      rows,
      columns: columns?.call(LearningPathAnswer.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [LearningPathAnswer]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<LearningPathAnswer> updateRow(
    _is.DatabaseSession session,
    LearningPathAnswer row, {
    _is.ColumnSelections<LearningPathAnswerTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<LearningPathAnswer>(
      row,
      columns: columns?.call(LearningPathAnswer.t),
      transaction: transaction,
    );
  }

  /// Updates a single [LearningPathAnswer] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<LearningPathAnswer?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<LearningPathAnswerUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<LearningPathAnswer>(
      id,
      columnValues: columnValues(LearningPathAnswer.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [LearningPathAnswer]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<LearningPathAnswer>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<LearningPathAnswerUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<LearningPathAnswerTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<LearningPathAnswerTable>? orderBy,
    _is.OrderByListBuilder<LearningPathAnswerTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<LearningPathAnswer>(
      columnValues: columnValues(LearningPathAnswer.t.updateTable),
      where: where(LearningPathAnswer.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(LearningPathAnswer.t),
      orderByList: orderByList?.call(LearningPathAnswer.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [LearningPathAnswer]s in the list and returns the deleted rows.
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
  Future<List<LearningPathAnswer>> delete(
    _is.DatabaseSession session,
    List<LearningPathAnswer> rows, {
    _is.OrderByBuilder<LearningPathAnswerTable>? orderBy,
    _is.OrderByListBuilder<LearningPathAnswerTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<LearningPathAnswer>(
      rows,
      orderBy: orderBy?.call(LearningPathAnswer.t),
      orderByList: orderByList?.call(LearningPathAnswer.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [LearningPathAnswer].
  Future<LearningPathAnswer> deleteRow(
    _is.DatabaseSession session,
    LearningPathAnswer row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<LearningPathAnswer>(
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
  Future<List<LearningPathAnswer>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<LearningPathAnswerTable> where,
    _is.OrderByBuilder<LearningPathAnswerTable>? orderBy,
    _is.OrderByListBuilder<LearningPathAnswerTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<LearningPathAnswer>(
      where: where(LearningPathAnswer.t),
      orderBy: orderBy?.call(LearningPathAnswer.t),
      orderByList: orderByList?.call(LearningPathAnswer.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<LearningPathAnswerTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<LearningPathAnswer>(
      where: where?.call(LearningPathAnswer.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [LearningPathAnswer] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<LearningPathAnswerTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<LearningPathAnswer>(
      where: where(LearningPathAnswer.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
