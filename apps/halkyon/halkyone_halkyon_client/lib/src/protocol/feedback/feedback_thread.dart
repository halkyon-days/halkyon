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

/// A report or a suggestion on a published studyset (ADR 0005, rule 6):
/// written in its writer's own space, so it works offline; the server gathers
/// each publication's for its author's inbox and for everyone learning it to
/// read (public unless the author hides it). What it says is in its payload:
/// what it is about (the studyset, or one of its cards, notes or steps, by
/// its id in the release, and the release), a report's category and text, a
/// suggestion's message and the content it proposes, and the files that
/// content names. Never changed but to blank it. Synced.
abstract class FeedbackThread
    implements _isd.TableRow<_isc.UuidValue?>, _isc.ProtocolSerialization {
  FeedbackThread._({
    this.id,
    this.spaceId,
    required this.publicationId,
    required this.kind,
    this.keyId,
    required this.payload,
    this.nonce,
  });

  factory FeedbackThread({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue publicationId,
    required String kind,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) = _FeedbackThreadImpl;

  factory FeedbackThread.fromJson(Map<String, dynamic> jsonSerialization) {
    return FeedbackThread(
      id: jsonSerialization['id'] == null
          ? null
          : _isc.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      spaceId: jsonSerialization['spaceId'] as int?,
      publicationId: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['publicationId'],
      ),
      kind: jsonSerialization['kind'] as String,
      keyId: jsonSerialization['keyId'] as String?,
      payload: _isc.ByteDataJsonExtension.fromJson(
        jsonSerialization['payload'],
      ),
      nonce: jsonSerialization['nonce'] == null
          ? null
          : _isc.ByteDataJsonExtension.fromJson(jsonSerialization['nonce']),
    );
  }

  static final t = FeedbackThreadTable();

  static const db = FeedbackThreadRepository._();

  @override
  _isc.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  /// The published studyset it is on (its public id): a column, for the
  /// server to gather by; for a thread in a shared space, the space's id
  /// (Halkyon's ADR 0044, D46).
  _isc.UuidValue publicationId;

  /// 'report' or 'suggestion'; 'space-report' or 'space-suggestion' in a
  /// shared space, sealed with its studyset's key where that is private.
  /// A kind an app doesn't know is skipped.
  String kind;

  /// The encryption key's id; null, plaintext, but in a private shared
  /// studyset (ADR 0002, ADR 0019).
  String? keyId;

  /// Its content: UTF-8 JSON with a `schemaVersion`.
  _idt.ByteData payload;

  /// The encryption nonce, or a readable row's signature; null, as for
  /// keyId.
  _idt.ByteData? nonce;

  @override
  _isd.Table<_isc.UuidValue?> get table => t;

  /// Returns a shallow copy of this [FeedbackThread]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  FeedbackThread copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    int? spaceId,
    _isc.UuidValue? publicationId,
    String? kind,
    String? keyId,
    _idt.ByteData? payload,
    _idt.ByteData? nonce,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'FeedbackThread',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'publicationId': publicationId.toJson(),
      'kind': kind,
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'FeedbackThread',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'publicationId': publicationId.toJson(),
      'kind': kind,
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  static FeedbackThreadInclude include() {
    return FeedbackThreadInclude._();
  }

  static FeedbackThreadIncludeList includeList({
    _isd.WhereExpressionBuilder<FeedbackThreadTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<FeedbackThreadTable>? orderBy,
    _isd.OrderByListBuilder<FeedbackThreadTable>? orderByList,
    FeedbackThreadInclude? include,
  }) {
    return FeedbackThreadIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FeedbackThread.t),
      orderByList: orderByList?.call(FeedbackThread.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _FeedbackThreadImpl extends FeedbackThread {
  _FeedbackThreadImpl({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue publicationId,
    required String kind,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) : super._(
         id: id,
         spaceId: spaceId,
         publicationId: publicationId,
         kind: kind,
         keyId: keyId,
         payload: payload,
         nonce: nonce,
       );

  /// Returns a shallow copy of this [FeedbackThread]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  FeedbackThread copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    _isc.UuidValue? publicationId,
    String? kind,
    Object? keyId = _Undefined,
    _idt.ByteData? payload,
    Object? nonce = _Undefined,
  }) {
    return FeedbackThread(
      id: id is _isc.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      publicationId: publicationId ?? this.publicationId,
      kind: kind ?? this.kind,
      keyId: keyId is String? ? keyId : this.keyId,
      payload: payload ?? this.payload.clone(),
      nonce: nonce is _idt.ByteData? ? nonce : this.nonce?.clone(),
    );
  }
}

class FeedbackThreadUpdateTable extends _isd.UpdateTable<FeedbackThreadTable> {
  FeedbackThreadUpdateTable(super.table);

  _isd.ColumnValue<int, int> spaceId(int? value) => _isd.ColumnValue(
    table.spaceId,
    value,
  );

  _isd.ColumnValue<_isc.UuidValue, _isc.UuidValue> publicationId(
    _isc.UuidValue value,
  ) => _isd.ColumnValue(
    table.publicationId,
    value,
  );

  _isd.ColumnValue<String, String> kind(String value) => _isd.ColumnValue(
    table.kind,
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

class FeedbackThreadTable extends _isd.Table<_isc.UuidValue?> {
  FeedbackThreadTable({super.tableRelation})
    : super(tableName: 'feedback_thread') {
    updateTable = FeedbackThreadUpdateTable(this);
    spaceId = _isd.ColumnInt(
      'spaceId',
      this,
    );
    publicationId = _isd.ColumnUuid(
      'publicationId',
      this,
    );
    kind = _isd.ColumnString(
      'kind',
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

  late final FeedbackThreadUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _isd.ColumnInt spaceId;

  /// The published studyset it is on (its public id): a column, for the
  /// server to gather by; for a thread in a shared space, the space's id
  /// (Halkyon's ADR 0044, D46).
  late final _isd.ColumnUuid publicationId;

  /// 'report' or 'suggestion'; 'space-report' or 'space-suggestion' in a
  /// shared space, sealed with its studyset's key where that is private.
  /// A kind an app doesn't know is skipped.
  late final _isd.ColumnString kind;

  /// The encryption key's id; null, plaintext, but in a private shared
  /// studyset (ADR 0002, ADR 0019).
  late final _isd.ColumnString keyId;

  /// Its content: UTF-8 JSON with a `schemaVersion`.
  late final _isd.ColumnByteData payload;

  /// The encryption nonce, or a readable row's signature; null, as for
  /// keyId.
  late final _isd.ColumnByteData nonce;

  @override
  List<_isd.Column> get columns => [
    id,
    spaceId,
    publicationId,
    kind,
    keyId,
    payload,
    nonce,
  ];
}

class FeedbackThreadInclude extends _isd.IncludeObject {
  FeedbackThreadInclude._();

  @override
  Map<String, _isd.Include?> get includes => {};

  @override
  _isd.Table<_isc.UuidValue?> get table => FeedbackThread.t;
}

class FeedbackThreadIncludeList extends _isd.IncludeList {
  FeedbackThreadIncludeList._({
    _isd.WhereExpressionBuilder<FeedbackThreadTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(FeedbackThread.t);
  }

  @override
  Map<String, _isd.Include?> get includes => include?.includes ?? {};

  @override
  _isd.Table<_isc.UuidValue?> get table => FeedbackThread.t;
}

class FeedbackThreadRepository {
  const FeedbackThreadRepository._();

  /// Returns a list of [FeedbackThread]s matching the given query parameters.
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
  Future<List<FeedbackThread>> find(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<FeedbackThreadTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<FeedbackThreadTable>? orderBy,
    _isd.OrderByListBuilder<FeedbackThreadTable>? orderByList,
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<FeedbackThread>(
      where: where?.call(FeedbackThread.t),
      orderBy: orderBy?.call(FeedbackThread.t),
      orderByList: orderByList?.call(FeedbackThread.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [FeedbackThread]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `FeedbackThread.t`.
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
  _ida.Stream<List<FeedbackThread>> watch(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<FeedbackThreadTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<FeedbackThreadTable>? orderBy,
    _isd.OrderByListBuilder<FeedbackThreadTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_isd.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<FeedbackThread>(
      where: where?.call(FeedbackThread.t),
      orderBy: orderBy?.call(FeedbackThread.t),
      orderByList: orderByList?.call(FeedbackThread.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [FeedbackThread] matching the given query parameters.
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
  Future<FeedbackThread?> findFirstRow(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<FeedbackThreadTable>? where,
    int? offset,
    _isd.OrderByBuilder<FeedbackThreadTable>? orderBy,
    _isd.OrderByListBuilder<FeedbackThreadTable>? orderByList,
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<FeedbackThread>(
      where: where?.call(FeedbackThread.t),
      orderBy: orderBy?.call(FeedbackThread.t),
      orderByList: orderByList?.call(FeedbackThread.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [FeedbackThread] by its [id] or null if no such row exists.
  Future<FeedbackThread?> findById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<FeedbackThread>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [FeedbackThread]s in the list and returns the inserted rows.
  ///
  /// The returned [FeedbackThread]s will have their `id` fields set.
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
  Future<List<FeedbackThread>> insert(
    _isd.DatabaseSession session,
    List<FeedbackThread> rows, {
    _isd.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<FeedbackThread>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [FeedbackThread] and returns the inserted row.
  ///
  /// The returned [FeedbackThread] will have its `id` field set.
  Future<FeedbackThread> insertRow(
    _isd.DatabaseSession session,
    FeedbackThread row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.insertRow<FeedbackThread>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [FeedbackThread]s in the list and returns the resulting rows.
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
  /// The returned [FeedbackThread]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FeedbackThread>> upsert(
    _isd.DatabaseSession session,
    List<FeedbackThread> rows, {
    required _isd.ColumnSelections<FeedbackThreadTable> conflictColumns,
    _isd.ColumnSelections<FeedbackThreadTable>? updateColumns,
    _isd.WhereExpressionBuilder<FeedbackThreadTable>? updateWhere,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<FeedbackThread>(
      rows,
      conflictColumns: conflictColumns(FeedbackThread.t),
      updateColumns: updateColumns?.call(FeedbackThread.t),
      updateWhere: updateWhere?.call(FeedbackThread.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [FeedbackThread] and returns the resulting row.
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
  /// The returned [FeedbackThread] will have its `id` field set.
  Future<FeedbackThread?> upsertRow(
    _isd.DatabaseSession session,
    FeedbackThread row, {
    required _isd.ColumnSelections<FeedbackThreadTable> conflictColumns,
    _isd.ColumnSelections<FeedbackThreadTable>? updateColumns,
    _isd.WhereExpressionBuilder<FeedbackThreadTable>? updateWhere,
    _isd.Transaction? transaction,
  }) async {
    return session.db.upsertRow<FeedbackThread>(
      row,
      conflictColumns: conflictColumns(FeedbackThread.t),
      updateColumns: updateColumns?.call(FeedbackThread.t),
      updateWhere: updateWhere?.call(FeedbackThread.t),
      transaction: transaction,
    );
  }

  /// Updates all [FeedbackThread]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FeedbackThread>> update(
    _isd.DatabaseSession session,
    List<FeedbackThread> rows, {
    _isd.ColumnSelections<FeedbackThreadTable>? columns,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<FeedbackThread>(
      rows,
      columns: columns?.call(FeedbackThread.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [FeedbackThread]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<FeedbackThread> updateRow(
    _isd.DatabaseSession session,
    FeedbackThread row, {
    _isd.ColumnSelections<FeedbackThreadTable>? columns,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateRow<FeedbackThread>(
      row,
      columns: columns?.call(FeedbackThread.t),
      transaction: transaction,
    );
  }

  /// Updates a single [FeedbackThread] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<FeedbackThread?> updateById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    required _isd.ColumnValueListBuilder<FeedbackThreadUpdateTable>
    columnValues,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateById<FeedbackThread>(
      id,
      columnValues: columnValues(FeedbackThread.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [FeedbackThread]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<FeedbackThread>> updateWhere(
    _isd.DatabaseSession session, {
    required _isd.ColumnValueListBuilder<FeedbackThreadUpdateTable>
    columnValues,
    required _isd.WhereExpressionBuilder<FeedbackThreadTable> where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<FeedbackThreadTable>? orderBy,
    _isd.OrderByListBuilder<FeedbackThreadTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<FeedbackThread>(
      columnValues: columnValues(FeedbackThread.t.updateTable),
      where: where(FeedbackThread.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(FeedbackThread.t),
      orderByList: orderByList?.call(FeedbackThread.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [FeedbackThread]s in the list and returns the deleted rows.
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
  Future<List<FeedbackThread>> delete(
    _isd.DatabaseSession session,
    List<FeedbackThread> rows, {
    _isd.OrderByBuilder<FeedbackThreadTable>? orderBy,
    _isd.OrderByListBuilder<FeedbackThreadTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<FeedbackThread>(
      rows,
      orderBy: orderBy?.call(FeedbackThread.t),
      orderByList: orderByList?.call(FeedbackThread.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [FeedbackThread].
  Future<FeedbackThread> deleteRow(
    _isd.DatabaseSession session,
    FeedbackThread row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.deleteRow<FeedbackThread>(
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
  Future<List<FeedbackThread>> deleteWhere(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<FeedbackThreadTable> where,
    _isd.OrderByBuilder<FeedbackThreadTable>? orderBy,
    _isd.OrderByListBuilder<FeedbackThreadTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<FeedbackThread>(
      where: where(FeedbackThread.t),
      orderBy: orderBy?.call(FeedbackThread.t),
      orderByList: orderByList?.call(FeedbackThread.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<FeedbackThreadTable>? where,
    int? limit,
    _isd.Transaction? transaction,
  }) async {
    return session.db.count<FeedbackThread>(
      where: where?.call(FeedbackThread.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [FeedbackThread] rows matching the [where] expression.
  Future<void> lockRows(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<FeedbackThreadTable> where,
    required _isd.LockMode lockMode,
    required _isd.Transaction transaction,
    _isd.LockBehavior lockBehavior = _isd.LockBehavior.wait,
  }) async {
    return session.db.lockRows<FeedbackThread>(
      where: where(FeedbackThread.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
