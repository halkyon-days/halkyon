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

/// A reply in a thread of reports and suggestions (FeedbackThread): by the
/// thread's writer or by the published studyset's author, in their own
/// space, so it works offline; the server gathers the replies of both. The
/// thread is named by its id, as it may be another person's (so no foreign
/// key: a device holds only its person's rows). Never changed but to blank
/// it. Synced.
abstract class FeedbackMessage
    implements _isd.TableRow<_isc.UuidValue?>, _isc.ProtocolSerialization {
  FeedbackMessage._({
    this.id,
    this.spaceId,
    required this.threadId,
    this.keyId,
    required this.payload,
    this.nonce,
  });

  factory FeedbackMessage({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue threadId,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) = _FeedbackMessageImpl;

  factory FeedbackMessage.fromJson(Map<String, dynamic> jsonSerialization) {
    return FeedbackMessage(
      id: jsonSerialization['id'] == null
          ? null
          : _isc.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      spaceId: jsonSerialization['spaceId'] as int?,
      threadId: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['threadId'],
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

  static final t = FeedbackMessageTable();

  static const db = FeedbackMessageRepository._();

  @override
  _isc.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  /// The thread replied in.
  _isc.UuidValue threadId;

  /// The encryption key's id; null, plaintext, but in a private shared
  /// studyset (ADR 0002, ADR 0019).
  String? keyId;

  /// Its content: UTF-8 JSON with a `schemaVersion` and its text.
  _idt.ByteData payload;

  /// The encryption nonce, or a readable row's signature; null, as for
  /// keyId.
  _idt.ByteData? nonce;

  @override
  _isd.Table<_isc.UuidValue?> get table => t;

  /// Returns a shallow copy of this [FeedbackMessage]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  FeedbackMessage copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    int? spaceId,
    _isc.UuidValue? threadId,
    String? keyId,
    _idt.ByteData? payload,
    _idt.ByteData? nonce,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FeedbackMessage',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'threadId': threadId.toJson(),
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'FeedbackMessage',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'threadId': threadId.toJson(),
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  static FeedbackMessageInclude include() {
    return FeedbackMessageInclude._();
  }

  static FeedbackMessageIncludeList includeList({
    _isd.WhereExpressionBuilder<FeedbackMessageTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<FeedbackMessageTable>? orderBy,
    _isd.OrderByListBuilder<FeedbackMessageTable>? orderByList,
    FeedbackMessageInclude? include,
  }) {
    return FeedbackMessageIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FeedbackMessage.t),
      orderByList: orderByList?.call(FeedbackMessage.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FeedbackMessageImpl extends FeedbackMessage {
  _FeedbackMessageImpl({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue threadId,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) : super._(
         id: id,
         spaceId: spaceId,
         threadId: threadId,
         keyId: keyId,
         payload: payload,
         nonce: nonce,
       );

  /// Returns a shallow copy of this [FeedbackMessage]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  FeedbackMessage copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    _isc.UuidValue? threadId,
    Object? keyId = _Undefined,
    _idt.ByteData? payload,
    Object? nonce = _Undefined,
  }) {
    return FeedbackMessage(
      id: id is _isc.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      threadId: threadId ?? this.threadId,
      keyId: keyId is String? ? keyId : this.keyId,
      payload: payload ?? this.payload.clone(),
      nonce: nonce is _idt.ByteData? ? nonce : this.nonce?.clone(),
    );
  }
}

class FeedbackMessageUpdateTable
    extends _isd.UpdateTable<FeedbackMessageTable> {
  FeedbackMessageUpdateTable(super.table);

  _isd.ColumnValue<int, int> spaceId(int? value) => _isd.ColumnValue(
    table.spaceId,
    value,
  );

  _isd.ColumnValue<_isc.UuidValue, _isc.UuidValue> threadId(
    _isc.UuidValue value,
  ) => _isd.ColumnValue(
    table.threadId,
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

class FeedbackMessageTable extends _isd.Table<_isc.UuidValue?> {
  FeedbackMessageTable({super.tableRelation})
    : super(tableName: 'feedback_message') {
    updateTable = FeedbackMessageUpdateTable(this);
    spaceId = _isd.ColumnInt(
      'spaceId',
      this,
    );
    threadId = _isd.ColumnUuid(
      'threadId',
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

  late final FeedbackMessageUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _isd.ColumnInt spaceId;

  /// The thread replied in.
  late final _isd.ColumnUuid threadId;

  /// The encryption key's id; null, plaintext, but in a private shared
  /// studyset (ADR 0002, ADR 0019).
  late final _isd.ColumnString keyId;

  /// Its content: UTF-8 JSON with a `schemaVersion` and its text.
  late final _isd.ColumnByteData payload;

  /// The encryption nonce, or a readable row's signature; null, as for
  /// keyId.
  late final _isd.ColumnByteData nonce;

  @override
  List<_isd.Column> get columns => [
    id,
    spaceId,
    threadId,
    keyId,
    payload,
    nonce,
  ];
}

class FeedbackMessageInclude extends _isd.IncludeObject {
  FeedbackMessageInclude._();

  @override
  Map<String, _isd.Include?> get includes => {};

  @override
  _isd.Table<_isc.UuidValue?> get table => FeedbackMessage.t;
}

class FeedbackMessageIncludeList extends _isd.IncludeList {
  FeedbackMessageIncludeList._({
    _isd.WhereExpressionBuilder<FeedbackMessageTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(FeedbackMessage.t);
  }

  @override
  Map<String, _isd.Include?> get includes => include?.includes ?? {};

  @override
  _isd.Table<_isc.UuidValue?> get table => FeedbackMessage.t;
}

class FeedbackMessageRepository {
  const FeedbackMessageRepository._();

  /// Returns a list of [FeedbackMessage]s matching the given query parameters.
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
  Future<List<FeedbackMessage>> find(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<FeedbackMessageTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<FeedbackMessageTable>? orderBy,
    _isd.OrderByListBuilder<FeedbackMessageTable>? orderByList,
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<FeedbackMessage>(
      where: where?.call(FeedbackMessage.t),
      orderBy: orderBy?.call(FeedbackMessage.t),
      orderByList: orderByList?.call(FeedbackMessage.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [FeedbackMessage]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `FeedbackMessage.t`.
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
  _ida.Stream<List<FeedbackMessage>> watch(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<FeedbackMessageTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<FeedbackMessageTable>? orderBy,
    _isd.OrderByListBuilder<FeedbackMessageTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_isd.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<FeedbackMessage>(
      where: where?.call(FeedbackMessage.t),
      orderBy: orderBy?.call(FeedbackMessage.t),
      orderByList: orderByList?.call(FeedbackMessage.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [FeedbackMessage] matching the given query parameters.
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
  Future<FeedbackMessage?> findFirstRow(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<FeedbackMessageTable>? where,
    int? offset,
    _isd.OrderByBuilder<FeedbackMessageTable>? orderBy,
    _isd.OrderByListBuilder<FeedbackMessageTable>? orderByList,
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<FeedbackMessage>(
      where: where?.call(FeedbackMessage.t),
      orderBy: orderBy?.call(FeedbackMessage.t),
      orderByList: orderByList?.call(FeedbackMessage.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [FeedbackMessage] by its [id] or null if no such row exists.
  Future<FeedbackMessage?> findById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<FeedbackMessage>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [FeedbackMessage]s in the list and returns the inserted rows.
  ///
  /// The returned [FeedbackMessage]s will have their `id` fields set.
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
  Future<List<FeedbackMessage>> insert(
    _isd.DatabaseSession session,
    List<FeedbackMessage> rows, {
    _isd.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<FeedbackMessage>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [FeedbackMessage] and returns the inserted row.
  ///
  /// The returned [FeedbackMessage] will have its `id` field set.
  Future<FeedbackMessage> insertRow(
    _isd.DatabaseSession session,
    FeedbackMessage row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.insertRow<FeedbackMessage>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [FeedbackMessage]s in the list and returns the resulting rows.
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
  /// The returned [FeedbackMessage]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FeedbackMessage>> upsert(
    _isd.DatabaseSession session,
    List<FeedbackMessage> rows, {
    required _isd.ColumnSelections<FeedbackMessageTable> conflictColumns,
    _isd.ColumnSelections<FeedbackMessageTable>? updateColumns,
    _isd.WhereExpressionBuilder<FeedbackMessageTable>? updateWhere,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<FeedbackMessage>(
      rows,
      conflictColumns: conflictColumns(FeedbackMessage.t),
      updateColumns: updateColumns?.call(FeedbackMessage.t),
      updateWhere: updateWhere?.call(FeedbackMessage.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [FeedbackMessage] and returns the resulting row.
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
  /// The returned [FeedbackMessage] will have its `id` field set.
  Future<FeedbackMessage?> upsertRow(
    _isd.DatabaseSession session,
    FeedbackMessage row, {
    required _isd.ColumnSelections<FeedbackMessageTable> conflictColumns,
    _isd.ColumnSelections<FeedbackMessageTable>? updateColumns,
    _isd.WhereExpressionBuilder<FeedbackMessageTable>? updateWhere,
    _isd.Transaction? transaction,
  }) async {
    return session.db.upsertRow<FeedbackMessage>(
      row,
      conflictColumns: conflictColumns(FeedbackMessage.t),
      updateColumns: updateColumns?.call(FeedbackMessage.t),
      updateWhere: updateWhere?.call(FeedbackMessage.t),
      transaction: transaction,
    );
  }

  /// Updates all [FeedbackMessage]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FeedbackMessage>> update(
    _isd.DatabaseSession session,
    List<FeedbackMessage> rows, {
    _isd.ColumnSelections<FeedbackMessageTable>? columns,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<FeedbackMessage>(
      rows,
      columns: columns?.call(FeedbackMessage.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [FeedbackMessage]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<FeedbackMessage> updateRow(
    _isd.DatabaseSession session,
    FeedbackMessage row, {
    _isd.ColumnSelections<FeedbackMessageTable>? columns,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateRow<FeedbackMessage>(
      row,
      columns: columns?.call(FeedbackMessage.t),
      transaction: transaction,
    );
  }

  /// Updates a single [FeedbackMessage] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<FeedbackMessage?> updateById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    required _isd.ColumnValueListBuilder<FeedbackMessageUpdateTable>
    columnValues,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateById<FeedbackMessage>(
      id,
      columnValues: columnValues(FeedbackMessage.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [FeedbackMessage]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FeedbackMessage>> updateWhere(
    _isd.DatabaseSession session, {
    required _isd.ColumnValueListBuilder<FeedbackMessageUpdateTable>
    columnValues,
    required _isd.WhereExpressionBuilder<FeedbackMessageTable> where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<FeedbackMessageTable>? orderBy,
    _isd.OrderByListBuilder<FeedbackMessageTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<FeedbackMessage>(
      columnValues: columnValues(FeedbackMessage.t.updateTable),
      where: where(FeedbackMessage.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FeedbackMessage.t),
      orderByList: orderByList?.call(FeedbackMessage.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [FeedbackMessage]s in the list and returns the deleted rows.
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
  Future<List<FeedbackMessage>> delete(
    _isd.DatabaseSession session,
    List<FeedbackMessage> rows, {
    _isd.OrderByBuilder<FeedbackMessageTable>? orderBy,
    _isd.OrderByListBuilder<FeedbackMessageTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<FeedbackMessage>(
      rows,
      orderBy: orderBy?.call(FeedbackMessage.t),
      orderByList: orderByList?.call(FeedbackMessage.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [FeedbackMessage].
  Future<FeedbackMessage> deleteRow(
    _isd.DatabaseSession session,
    FeedbackMessage row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.deleteRow<FeedbackMessage>(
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
  Future<List<FeedbackMessage>> deleteWhere(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<FeedbackMessageTable> where,
    _isd.OrderByBuilder<FeedbackMessageTable>? orderBy,
    _isd.OrderByListBuilder<FeedbackMessageTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<FeedbackMessage>(
      where: where(FeedbackMessage.t),
      orderBy: orderBy?.call(FeedbackMessage.t),
      orderByList: orderByList?.call(FeedbackMessage.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<FeedbackMessageTable>? where,
    int? limit,
    _isd.Transaction? transaction,
  }) async {
    return session.db.count<FeedbackMessage>(
      where: where?.call(FeedbackMessage.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [FeedbackMessage] rows matching the [where] expression.
  Future<void> lockRows(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<FeedbackMessageTable> where,
    required _isd.LockMode lockMode,
    required _isd.Transaction transaction,
    _isd.LockBehavior lockBehavior = _isd.LockBehavior.wait,
  }) async {
    return session.db.lockRows<FeedbackMessage>(
      where: where(FeedbackMessage.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
