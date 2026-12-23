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

import 'package:halkyone_halkyon_server/src/generated/protocol.dart'
    as _ig104ati;
import 'package:serverpod/serverpod.dart' as _is;

import '../assistant/assistant_conversation.dart' as _ix0ywfho;

/// One turn of a conversation with an assistant: a question and everything up
/// to its answer (the lookups' calls and results too), never changed once
/// written (ADR 0001, rule 2; ADR 0021, D51), so two devices continuing a
/// conversation offline lose nothing. Sealed with the person's key, bound to its
/// conversation. Turns are read in the order of their UUID v7 ids (ADR 0001,
/// rule 7). Deleting a conversation blanks every turn's payload first (ADR 0002,
/// rule 2).
abstract class AssistantTurn
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  AssistantTurn._({
    this.id,
    this.spaceId,
    required this.conversationId,
    this.conversation,
    this.keyId,
    required this.payload,
    this.nonce,
  });

  factory AssistantTurn({
    _is.UuidValue? id,
    int? spaceId,
    required _is.UuidValue conversationId,
    _ix0ywfho.AssistantConversation? conversation,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) = _AssistantTurnImpl;

  factory AssistantTurn.fromJson(Map<String, dynamic> jsonSerialization) {
    return AssistantTurn(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      spaceId: jsonSerialization['spaceId'] as int?,
      conversationId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['conversationId'],
      ),
      conversation: jsonSerialization['conversation'] == null
          ? null
          : _ig104ati.Protocol().deserialize<_ix0ywfho.AssistantConversation>(
              jsonSerialization['conversation'],
            ),
      keyId: jsonSerialization['keyId'] as String?,
      payload: _is.ByteDataJsonExtension.fromJson(jsonSerialization['payload']),
      nonce: jsonSerialization['nonce'] == null
          ? null
          : _is.ByteDataJsonExtension.fromJson(jsonSerialization['nonce']),
    );
  }

  static final t = AssistantTurnTable();

  static const db = AssistantTurnRepository._();

  @override
  _is.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  _is.UuidValue conversationId;

  /// The conversation it is a turn of; its turns go with it.
  _ix0ywfho.AssistantConversation? conversation;

  /// The key it is sealed with: the person's personal key.
  String? keyId;

  /// The content as UTF-8 JSON: {"schemaVersion", "messages", "usage"}.
  _idt.ByteData payload;

  /// The encryption nonce.
  _idt.ByteData? nonce;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [AssistantTurn]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  AssistantTurn copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    int? spaceId,
    _is.UuidValue? conversationId,
    _ix0ywfho.AssistantConversation? conversation =
        const _UndefinedAssistantTurn$conversation(),
    String? keyId,
    _idt.ByteData? payload,
    _idt.ByteData? nonce,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AssistantTurn',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'conversationId': conversationId.toJson(),
      if (conversation != null) 'conversation': conversation?.toJson(),
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'AssistantTurn',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'conversationId': conversationId.toJson(),
      if (conversation != null)
        'conversation': conversation?.toJsonForProtocol(),
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  static AssistantTurnInclude include({
    _ix0ywfho.AssistantConversationInclude? conversation,
  }) {
    return AssistantTurnInclude._(conversation: conversation);
  }

  static AssistantTurnIncludeList includeList({
    _is.WhereExpressionBuilder<AssistantTurnTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AssistantTurnTable>? orderBy,
    _is.OrderByListBuilder<AssistantTurnTable>? orderByList,
    AssistantTurnInclude? include,
  }) {
    return AssistantTurnIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(AssistantTurn.t),
      orderByList: orderByList?.call(AssistantTurn.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedAssistantTurn$conversation extends _is.UndefinedSentinel
    implements _ix0ywfho.AssistantConversation {
  const _UndefinedAssistantTurn$conversation();
}

class _AssistantTurnImpl extends AssistantTurn {
  _AssistantTurnImpl({
    _is.UuidValue? id,
    int? spaceId,
    required _is.UuidValue conversationId,
    _ix0ywfho.AssistantConversation? conversation,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) : super._(
         id: id,
         spaceId: spaceId,
         conversationId: conversationId,
         conversation: conversation,
         keyId: keyId,
         payload: payload,
         nonce: nonce,
       );

  /// Returns a shallow copy of this [AssistantTurn]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  AssistantTurn copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    _is.UuidValue? conversationId,
    _ix0ywfho.AssistantConversation? conversation =
        const _UndefinedAssistantTurn$conversation(),
    Object? keyId = _Undefined,
    _idt.ByteData? payload,
    Object? nonce = _Undefined,
  }) {
    return AssistantTurn(
      id: id is _is.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      conversationId: conversationId ?? this.conversationId,
      conversation: conversation is _is.UndefinedSentinel
          ? this.conversation?.copyWith()
          : conversation,
      keyId: keyId is String? ? keyId : this.keyId,
      payload: payload ?? this.payload.clone(),
      nonce: nonce is _idt.ByteData? ? nonce : this.nonce?.clone(),
    );
  }
}

class AssistantTurnUpdateTable extends _is.UpdateTable<AssistantTurnTable> {
  AssistantTurnUpdateTable(super.table);

  _is.ColumnValue<int, int> spaceId(int? value) => _is.ColumnValue(
    table.spaceId,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> conversationId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.conversationId,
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

class AssistantTurnTable extends _is.Table<_is.UuidValue?> {
  AssistantTurnTable({super.tableRelation})
    : super(tableName: 'assistant_turn') {
    updateTable = AssistantTurnUpdateTable(this);
    spaceId = _is.ColumnInt(
      'spaceId',
      this,
    );
    conversationId = _is.ColumnUuid(
      'conversationId',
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

  late final AssistantTurnUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _is.ColumnInt spaceId;

  late final _is.ColumnUuid conversationId;

  /// The conversation it is a turn of; its turns go with it.
  _ix0ywfho.AssistantConversationTable? _conversation;

  /// The key it is sealed with: the person's personal key.
  late final _is.ColumnString keyId;

  /// The content as UTF-8 JSON: {"schemaVersion", "messages", "usage"}.
  late final _is.ColumnByteData payload;

  /// The encryption nonce.
  late final _is.ColumnByteData nonce;

  _ix0ywfho.AssistantConversationTable get conversation {
    if (_conversation != null) return _conversation!;
    _conversation = _is.createRelationTable(
      relationFieldName: 'conversation',
      field: AssistantTurn.t.conversationId,
      foreignField: _ix0ywfho.AssistantConversation.t.id,
      tableRelation: tableRelation,
      createTable: (foreignTableRelation) =>
          _ix0ywfho.AssistantConversationTable(
            tableRelation: foreignTableRelation,
          ),
    );
    return _conversation!;
  }

  @override
  List<_is.Column> get columns => [
    id,
    spaceId,
    conversationId,
    keyId,
    payload,
    nonce,
  ];

  @override
  _is.Table? getRelationTable(String relationField) {
    if (relationField == 'conversation') {
      return conversation;
    }
    return null;
  }
}

class AssistantTurnInclude extends _is.IncludeObject {
  AssistantTurnInclude._({
    _ix0ywfho.AssistantConversationInclude? conversation,
  }) {
    _conversation = conversation;
  }

  _ix0ywfho.AssistantConversationInclude? _conversation;

  @override
  Map<String, _is.Include?> get includes => {'conversation': _conversation};

  @override
  _is.Table<_is.UuidValue?> get table => AssistantTurn.t;
}

class AssistantTurnIncludeList extends _is.IncludeList {
  AssistantTurnIncludeList._({
    _is.WhereExpressionBuilder<AssistantTurnTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(AssistantTurn.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => AssistantTurn.t;
}

class AssistantTurnRepository {
  const AssistantTurnRepository._();

  final attachRow = const AssistantTurnAttachRowRepository._();

  /// Returns a list of [AssistantTurn]s matching the given query parameters.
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
  Future<List<AssistantTurn>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AssistantTurnTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AssistantTurnTable>? orderBy,
    _is.OrderByListBuilder<AssistantTurnTable>? orderByList,
    _is.Transaction? transaction,
    AssistantTurnInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<AssistantTurn>(
      where: where?.call(AssistantTurn.t),
      orderBy: orderBy?.call(AssistantTurn.t),
      orderByList: orderByList?.call(AssistantTurn.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [AssistantTurn]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `AssistantTurn.t`.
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
  _ida.Stream<List<AssistantTurn>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AssistantTurnTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AssistantTurnTable>? orderBy,
    _is.OrderByListBuilder<AssistantTurnTable>? orderByList,
    AssistantTurnInclude? include,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<AssistantTurn>(
      where: where?.call(AssistantTurn.t),
      orderBy: orderBy?.call(AssistantTurn.t),
      orderByList: orderByList?.call(AssistantTurn.t),
      limit: limit,
      offset: offset,
      include: include,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [AssistantTurn] matching the given query parameters.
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
  Future<AssistantTurn?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AssistantTurnTable>? where,
    int? offset,
    _is.OrderByBuilder<AssistantTurnTable>? orderBy,
    _is.OrderByListBuilder<AssistantTurnTable>? orderByList,
    _is.Transaction? transaction,
    AssistantTurnInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<AssistantTurn>(
      where: where?.call(AssistantTurn.t),
      orderBy: orderBy?.call(AssistantTurn.t),
      orderByList: orderByList?.call(AssistantTurn.t),
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [AssistantTurn] by its [id] or null if no such row exists.
  Future<AssistantTurn?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    AssistantTurnInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<AssistantTurn>(
      id,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [AssistantTurn]s in the list and returns the inserted rows.
  ///
  /// The returned [AssistantTurn]s will have their `id` fields set.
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
  Future<List<AssistantTurn>> insert(
    _is.DatabaseSession session,
    List<AssistantTurn> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<AssistantTurn>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [AssistantTurn] and returns the inserted row.
  ///
  /// The returned [AssistantTurn] will have its `id` field set.
  Future<AssistantTurn> insertRow(
    _is.DatabaseSession session,
    AssistantTurn row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<AssistantTurn>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [AssistantTurn]s in the list and returns the resulting rows.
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
  /// The returned [AssistantTurn]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AssistantTurn>> upsert(
    _is.DatabaseSession session,
    List<AssistantTurn> rows, {
    required _is.ColumnSelections<AssistantTurnTable> conflictColumns,
    _is.ColumnSelections<AssistantTurnTable>? updateColumns,
    _is.WhereExpressionBuilder<AssistantTurnTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<AssistantTurn>(
      rows,
      conflictColumns: conflictColumns(AssistantTurn.t),
      updateColumns: updateColumns?.call(AssistantTurn.t),
      updateWhere: updateWhere?.call(AssistantTurn.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [AssistantTurn] and returns the resulting row.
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
  /// The returned [AssistantTurn] will have its `id` field set.
  Future<AssistantTurn?> upsertRow(
    _is.DatabaseSession session,
    AssistantTurn row, {
    required _is.ColumnSelections<AssistantTurnTable> conflictColumns,
    _is.ColumnSelections<AssistantTurnTable>? updateColumns,
    _is.WhereExpressionBuilder<AssistantTurnTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<AssistantTurn>(
      row,
      conflictColumns: conflictColumns(AssistantTurn.t),
      updateColumns: updateColumns?.call(AssistantTurn.t),
      updateWhere: updateWhere?.call(AssistantTurn.t),
      transaction: transaction,
    );
  }

  /// Updates all [AssistantTurn]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AssistantTurn>> update(
    _is.DatabaseSession session,
    List<AssistantTurn> rows, {
    _is.ColumnSelections<AssistantTurnTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<AssistantTurn>(
      rows,
      columns: columns?.call(AssistantTurn.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [AssistantTurn]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<AssistantTurn> updateRow(
    _is.DatabaseSession session,
    AssistantTurn row, {
    _is.ColumnSelections<AssistantTurnTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<AssistantTurn>(
      row,
      columns: columns?.call(AssistantTurn.t),
      transaction: transaction,
    );
  }

  /// Updates a single [AssistantTurn] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<AssistantTurn?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<AssistantTurnUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<AssistantTurn>(
      id,
      columnValues: columnValues(AssistantTurn.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [AssistantTurn]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AssistantTurn>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<AssistantTurnUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<AssistantTurnTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<AssistantTurnTable>? orderBy,
    _is.OrderByListBuilder<AssistantTurnTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<AssistantTurn>(
      columnValues: columnValues(AssistantTurn.t.updateTable),
      where: where(AssistantTurn.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(AssistantTurn.t),
      orderByList: orderByList?.call(AssistantTurn.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [AssistantTurn]s in the list and returns the deleted rows.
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
  Future<List<AssistantTurn>> delete(
    _is.DatabaseSession session,
    List<AssistantTurn> rows, {
    _is.OrderByBuilder<AssistantTurnTable>? orderBy,
    _is.OrderByListBuilder<AssistantTurnTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<AssistantTurn>(
      rows,
      orderBy: orderBy?.call(AssistantTurn.t),
      orderByList: orderByList?.call(AssistantTurn.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [AssistantTurn].
  Future<AssistantTurn> deleteRow(
    _is.DatabaseSession session,
    AssistantTurn row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<AssistantTurn>(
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
  Future<List<AssistantTurn>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<AssistantTurnTable> where,
    _is.OrderByBuilder<AssistantTurnTable>? orderBy,
    _is.OrderByListBuilder<AssistantTurnTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<AssistantTurn>(
      where: where(AssistantTurn.t),
      orderBy: orderBy?.call(AssistantTurn.t),
      orderByList: orderByList?.call(AssistantTurn.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<AssistantTurnTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<AssistantTurn>(
      where: where?.call(AssistantTurn.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [AssistantTurn] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<AssistantTurnTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<AssistantTurn>(
      where: where(AssistantTurn.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}

class AssistantTurnAttachRowRepository {
  const AssistantTurnAttachRowRepository._();

  /// Creates a relation between the given [AssistantTurn] and [AssistantConversation]
  /// by setting the [AssistantTurn]'s foreign key `conversationId` to refer to the [AssistantConversation].
  Future<void> conversation(
    _is.DatabaseSession session,
    AssistantTurn assistantTurn,
    _ix0ywfho.AssistantConversation conversation, {
    _is.Transaction? transaction,
  }) async {
    if (assistantTurn.id == null) {
      throw ArgumentError.notNull('assistantTurn.id');
    }
    if (conversation.id == null) {
      throw ArgumentError.notNull('conversation.id');
    }

    var $assistantTurn = assistantTurn.copyWith(
      conversationId: conversation.id,
    );
    await session.db.updateRow<AssistantTurn>(
      $assistantTurn,
      columns: [AssistantTurn.t.conversationId],
      transaction: transaction,
    );
  }
}
