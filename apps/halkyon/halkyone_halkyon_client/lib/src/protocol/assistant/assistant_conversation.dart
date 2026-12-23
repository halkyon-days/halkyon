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

/// A conversation with an assistant (ADR 0021, D13, D51): which assistant, what
/// it is about and its title, in the payload, sealed with the person's key; its
/// turns are AssistantTurn rows. Only ever written sealed: a device that can't
/// seal keeps no conversation (D52), and one that reaches it readable is never
/// shown. Synced; its space owns it.
abstract class AssistantConversation
    implements _isd.TableRow<_isc.UuidValue?>, _isc.ProtocolSerialization {
  AssistantConversation._({
    this.id,
    this.spaceId,
    this.keyId,
    required this.payload,
    this.nonce,
  });

  factory AssistantConversation({
    _isc.UuidValue? id,
    int? spaceId,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) = _AssistantConversationImpl;

  factory AssistantConversation.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return AssistantConversation(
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

  static final t = AssistantConversationTable();

  static const db = AssistantConversationRepository._();

  @override
  _isc.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  /// The key it is sealed with: the person's personal key.
  String? keyId;

  /// The content as UTF-8 JSON: {"schemaVersion", "title", "assistant",
  /// "scope"}.
  _idt.ByteData payload;

  /// The encryption nonce.
  _idt.ByteData? nonce;

  @override
  _isd.Table<_isc.UuidValue?> get table => t;

  /// Returns a shallow copy of this [AssistantConversation]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  AssistantConversation copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    int? spaceId,
    String? keyId,
    _idt.ByteData? payload,
    _idt.ByteData? nonce,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'AssistantConversation',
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
      '__className__': 'AssistantConversation',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  static AssistantConversationInclude include() {
    return AssistantConversationInclude._();
  }

  static AssistantConversationIncludeList includeList({
    _isd.WhereExpressionBuilder<AssistantConversationTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<AssistantConversationTable>? orderBy,
    _isd.OrderByListBuilder<AssistantConversationTable>? orderByList,
    AssistantConversationInclude? include,
  }) {
    return AssistantConversationIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(AssistantConversation.t),
      orderByList: orderByList?.call(AssistantConversation.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _AssistantConversationImpl extends AssistantConversation {
  _AssistantConversationImpl({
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

  /// Returns a shallow copy of this [AssistantConversation]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  AssistantConversation copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    Object? keyId = _Undefined,
    _idt.ByteData? payload,
    Object? nonce = _Undefined,
  }) {
    return AssistantConversation(
      id: id is _isc.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      keyId: keyId is String? ? keyId : this.keyId,
      payload: payload ?? this.payload.clone(),
      nonce: nonce is _idt.ByteData? ? nonce : this.nonce?.clone(),
    );
  }
}

class AssistantConversationUpdateTable
    extends _isd.UpdateTable<AssistantConversationTable> {
  AssistantConversationUpdateTable(super.table);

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

class AssistantConversationTable extends _isd.Table<_isc.UuidValue?> {
  AssistantConversationTable({super.tableRelation})
    : super(tableName: 'assistant_conversation') {
    updateTable = AssistantConversationUpdateTable(this);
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

  late final AssistantConversationUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _isd.ColumnInt spaceId;

  /// The key it is sealed with: the person's personal key.
  late final _isd.ColumnString keyId;

  /// The content as UTF-8 JSON: {"schemaVersion", "title", "assistant",
  /// "scope"}.
  late final _isd.ColumnByteData payload;

  /// The encryption nonce.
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

class AssistantConversationInclude extends _isd.IncludeObject {
  AssistantConversationInclude._();

  @override
  Map<String, _isd.Include?> get includes => {};

  @override
  _isd.Table<_isc.UuidValue?> get table => AssistantConversation.t;
}

class AssistantConversationIncludeList extends _isd.IncludeList {
  AssistantConversationIncludeList._({
    _isd.WhereExpressionBuilder<AssistantConversationTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(AssistantConversation.t);
  }

  @override
  Map<String, _isd.Include?> get includes => include?.includes ?? {};

  @override
  _isd.Table<_isc.UuidValue?> get table => AssistantConversation.t;
}

class AssistantConversationRepository {
  const AssistantConversationRepository._();

  /// Returns a list of [AssistantConversation]s matching the given query parameters.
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
  Future<List<AssistantConversation>> find(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<AssistantConversationTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<AssistantConversationTable>? orderBy,
    _isd.OrderByListBuilder<AssistantConversationTable>? orderByList,
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<AssistantConversation>(
      where: where?.call(AssistantConversation.t),
      orderBy: orderBy?.call(AssistantConversation.t),
      orderByList: orderByList?.call(AssistantConversation.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [AssistantConversation]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `AssistantConversation.t`.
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
  _ida.Stream<List<AssistantConversation>> watch(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<AssistantConversationTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<AssistantConversationTable>? orderBy,
    _isd.OrderByListBuilder<AssistantConversationTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_isd.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<AssistantConversation>(
      where: where?.call(AssistantConversation.t),
      orderBy: orderBy?.call(AssistantConversation.t),
      orderByList: orderByList?.call(AssistantConversation.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [AssistantConversation] matching the given query parameters.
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
  Future<AssistantConversation?> findFirstRow(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<AssistantConversationTable>? where,
    int? offset,
    _isd.OrderByBuilder<AssistantConversationTable>? orderBy,
    _isd.OrderByListBuilder<AssistantConversationTable>? orderByList,
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<AssistantConversation>(
      where: where?.call(AssistantConversation.t),
      orderBy: orderBy?.call(AssistantConversation.t),
      orderByList: orderByList?.call(AssistantConversation.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [AssistantConversation] by its [id] or null if no such row exists.
  Future<AssistantConversation?> findById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<AssistantConversation>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [AssistantConversation]s in the list and returns the inserted rows.
  ///
  /// The returned [AssistantConversation]s will have their `id` fields set.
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
  Future<List<AssistantConversation>> insert(
    _isd.DatabaseSession session,
    List<AssistantConversation> rows, {
    _isd.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<AssistantConversation>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [AssistantConversation] and returns the inserted row.
  ///
  /// The returned [AssistantConversation] will have its `id` field set.
  Future<AssistantConversation> insertRow(
    _isd.DatabaseSession session,
    AssistantConversation row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.insertRow<AssistantConversation>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [AssistantConversation]s in the list and returns the resulting rows.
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
  /// The returned [AssistantConversation]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AssistantConversation>> upsert(
    _isd.DatabaseSession session,
    List<AssistantConversation> rows, {
    required _isd.ColumnSelections<AssistantConversationTable> conflictColumns,
    _isd.ColumnSelections<AssistantConversationTable>? updateColumns,
    _isd.WhereExpressionBuilder<AssistantConversationTable>? updateWhere,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<AssistantConversation>(
      rows,
      conflictColumns: conflictColumns(AssistantConversation.t),
      updateColumns: updateColumns?.call(AssistantConversation.t),
      updateWhere: updateWhere?.call(AssistantConversation.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [AssistantConversation] and returns the resulting row.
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
  /// The returned [AssistantConversation] will have its `id` field set.
  Future<AssistantConversation?> upsertRow(
    _isd.DatabaseSession session,
    AssistantConversation row, {
    required _isd.ColumnSelections<AssistantConversationTable> conflictColumns,
    _isd.ColumnSelections<AssistantConversationTable>? updateColumns,
    _isd.WhereExpressionBuilder<AssistantConversationTable>? updateWhere,
    _isd.Transaction? transaction,
  }) async {
    return session.db.upsertRow<AssistantConversation>(
      row,
      conflictColumns: conflictColumns(AssistantConversation.t),
      updateColumns: updateColumns?.call(AssistantConversation.t),
      updateWhere: updateWhere?.call(AssistantConversation.t),
      transaction: transaction,
    );
  }

  /// Updates all [AssistantConversation]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AssistantConversation>> update(
    _isd.DatabaseSession session,
    List<AssistantConversation> rows, {
    _isd.ColumnSelections<AssistantConversationTable>? columns,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<AssistantConversation>(
      rows,
      columns: columns?.call(AssistantConversation.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [AssistantConversation]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<AssistantConversation> updateRow(
    _isd.DatabaseSession session,
    AssistantConversation row, {
    _isd.ColumnSelections<AssistantConversationTable>? columns,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateRow<AssistantConversation>(
      row,
      columns: columns?.call(AssistantConversation.t),
      transaction: transaction,
    );
  }

  /// Updates a single [AssistantConversation] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<AssistantConversation?> updateById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    required _isd.ColumnValueListBuilder<AssistantConversationUpdateTable>
    columnValues,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateById<AssistantConversation>(
      id,
      columnValues: columnValues(AssistantConversation.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [AssistantConversation]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<AssistantConversation>> updateWhere(
    _isd.DatabaseSession session, {
    required _isd.ColumnValueListBuilder<AssistantConversationUpdateTable>
    columnValues,
    required _isd.WhereExpressionBuilder<AssistantConversationTable> where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<AssistantConversationTable>? orderBy,
    _isd.OrderByListBuilder<AssistantConversationTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<AssistantConversation>(
      columnValues: columnValues(AssistantConversation.t.updateTable),
      where: where(AssistantConversation.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(AssistantConversation.t),
      orderByList: orderByList?.call(AssistantConversation.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [AssistantConversation]s in the list and returns the deleted rows.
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
  Future<List<AssistantConversation>> delete(
    _isd.DatabaseSession session,
    List<AssistantConversation> rows, {
    _isd.OrderByBuilder<AssistantConversationTable>? orderBy,
    _isd.OrderByListBuilder<AssistantConversationTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<AssistantConversation>(
      rows,
      orderBy: orderBy?.call(AssistantConversation.t),
      orderByList: orderByList?.call(AssistantConversation.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [AssistantConversation].
  Future<AssistantConversation> deleteRow(
    _isd.DatabaseSession session,
    AssistantConversation row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.deleteRow<AssistantConversation>(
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
  Future<List<AssistantConversation>> deleteWhere(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<AssistantConversationTable> where,
    _isd.OrderByBuilder<AssistantConversationTable>? orderBy,
    _isd.OrderByListBuilder<AssistantConversationTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<AssistantConversation>(
      where: where(AssistantConversation.t),
      orderBy: orderBy?.call(AssistantConversation.t),
      orderByList: orderByList?.call(AssistantConversation.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<AssistantConversationTable>? where,
    int? limit,
    _isd.Transaction? transaction,
  }) async {
    return session.db.count<AssistantConversation>(
      where: where?.call(AssistantConversation.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [AssistantConversation] rows matching the [where] expression.
  Future<void> lockRows(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<AssistantConversationTable> where,
    required _isd.LockMode lockMode,
    required _isd.Transaction transaction,
    _isd.LockBehavior lockBehavior = _isd.LockBehavior.wait,
  }) async {
    return session.db.lockRows<AssistantConversation>(
      where: where(AssistantConversation.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
