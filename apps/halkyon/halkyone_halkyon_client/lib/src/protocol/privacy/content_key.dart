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

/// A data key of the person's (ADR 0019): a private studyset's, which encrypts
/// everything in its tree, or their personal key, which encrypts their tags
/// and settings. Sealed on a device to the account's X25519 key and signed by
/// it (halkyone_keys' `sealDataKey`), so only the person's devices open it;
/// the instance keeps it as it is. Synced, so keys arrive with the data, work
/// offline and go with the space. Never updated: a studyset made private again
/// gets a new key.
abstract class ContentKey
    implements _isd.TableRow<_isc.UuidValue?>, _isc.ProtocolSerialization {
  ContentKey._({
    this.id,
    this.spaceId,
    required this.dataKeyId,
    required this.kind,
    this.studysetId,
    required this.sealedKey,
    required this.createdAt,
  });

  factory ContentKey({
    _isc.UuidValue? id,
    int? spaceId,
    required String dataKeyId,
    required String kind,
    _isc.UuidValue? studysetId,
    required _idt.ByteData sealedKey,
    required DateTime createdAt,
  }) = _ContentKeyImpl;

  factory ContentKey.fromJson(Map<String, dynamic> jsonSerialization) {
    return ContentKey(
      id: jsonSerialization['id'] == null
          ? null
          : _isc.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      spaceId: jsonSerialization['spaceId'] as int?,
      dataKeyId: jsonSerialization['dataKeyId'] as String,
      kind: jsonSerialization['kind'] as String,
      studysetId: jsonSerialization['studysetId'] == null
          ? null
          : _isc.UuidValueJsonExtension.fromJson(
              jsonSerialization['studysetId'],
            ),
      sealedKey: _isc.ByteDataJsonExtension.fromJson(
        jsonSerialization['sealedKey'],
      ),
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
    );
  }

  static final t = ContentKeyTable();

  static const db = ContentKeyRepository._();

  @override
  _isc.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  /// The key's ID, which the rows it encrypts name in their `keyId`.
  String dataKeyId;

  /// 'studyset' for a private studyset's key, 'personal' for the person's.
  String kind;

  /// The top-level studyset a studyset key is of; null for the personal key.
  /// A plain id: the key outlives nothing it encrypts, and arrives in any
  /// order.
  _isc.UuidValue? studysetId;

  /// The sealed key: the sealer's Ed25519 signature, then the sealed box.
  _idt.ByteData sealedKey;

  /// When it was made, in UTC.
  DateTime createdAt;

  @override
  _isd.Table<_isc.UuidValue?> get table => t;

  /// Returns a shallow copy of this [ContentKey]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ContentKey copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    int? spaceId,
    String? dataKeyId,
    String? kind,
    _isc.UuidValue? studysetId = const _isc.$UndefinedUuidValue(),
    _idt.ByteData? sealedKey,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ContentKey',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'dataKeyId': dataKeyId,
      'kind': kind,
      if (studysetId != null) 'studysetId': studysetId?.toJson(),
      'sealedKey': sealedKey.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ContentKey',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'dataKeyId': dataKeyId,
      'kind': kind,
      if (studysetId != null) 'studysetId': studysetId?.toJson(),
      'sealedKey': sealedKey.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  static ContentKeyInclude include() {
    return ContentKeyInclude._();
  }

  static ContentKeyIncludeList includeList({
    _isd.WhereExpressionBuilder<ContentKeyTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<ContentKeyTable>? orderBy,
    _isd.OrderByListBuilder<ContentKeyTable>? orderByList,
    ContentKeyInclude? include,
  }) {
    return ContentKeyIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ContentKey.t),
      orderByList: orderByList?.call(ContentKey.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ContentKeyImpl extends ContentKey {
  _ContentKeyImpl({
    _isc.UuidValue? id,
    int? spaceId,
    required String dataKeyId,
    required String kind,
    _isc.UuidValue? studysetId,
    required _idt.ByteData sealedKey,
    required DateTime createdAt,
  }) : super._(
         id: id,
         spaceId: spaceId,
         dataKeyId: dataKeyId,
         kind: kind,
         studysetId: studysetId,
         sealedKey: sealedKey,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [ContentKey]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ContentKey copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    String? dataKeyId,
    String? kind,
    _isc.UuidValue? studysetId = const _isc.$UndefinedUuidValue(),
    _idt.ByteData? sealedKey,
    DateTime? createdAt,
  }) {
    return ContentKey(
      id: id is _isc.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      dataKeyId: dataKeyId ?? this.dataKeyId,
      kind: kind ?? this.kind,
      studysetId: studysetId is _isc.UndefinedSentinel
          ? this.studysetId
          : studysetId,
      sealedKey: sealedKey ?? this.sealedKey.clone(),
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class ContentKeyUpdateTable extends _isd.UpdateTable<ContentKeyTable> {
  ContentKeyUpdateTable(super.table);

  _isd.ColumnValue<int, int> spaceId(int? value) => _isd.ColumnValue(
    table.spaceId,
    value,
  );

  _isd.ColumnValue<String, String> dataKeyId(String value) => _isd.ColumnValue(
    table.dataKeyId,
    value,
  );

  _isd.ColumnValue<String, String> kind(String value) => _isd.ColumnValue(
    table.kind,
    value,
  );

  _isd.ColumnValue<_isc.UuidValue, _isc.UuidValue> studysetId(
    _isc.UuidValue? value,
  ) => _isd.ColumnValue(
    table.studysetId,
    value,
  );

  _isd.ColumnValue<_idt.ByteData, _idt.ByteData> sealedKey(
    _idt.ByteData value,
  ) => _isd.ColumnValue(
    table.sealedKey,
    value,
  );

  _isd.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _isd.ColumnValue(
        table.createdAt,
        value,
      );
}

class ContentKeyTable extends _isd.Table<_isc.UuidValue?> {
  ContentKeyTable({super.tableRelation}) : super(tableName: 'content_key') {
    updateTable = ContentKeyUpdateTable(this);
    spaceId = _isd.ColumnInt(
      'spaceId',
      this,
    );
    dataKeyId = _isd.ColumnString(
      'dataKeyId',
      this,
    );
    kind = _isd.ColumnString(
      'kind',
      this,
    );
    studysetId = _isd.ColumnUuid(
      'studysetId',
      this,
    );
    sealedKey = _isd.ColumnByteData(
      'sealedKey',
      this,
    );
    createdAt = _isd.ColumnDateTime(
      'createdAt',
      this,
    );
  }

  late final ContentKeyUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _isd.ColumnInt spaceId;

  /// The key's ID, which the rows it encrypts name in their `keyId`.
  late final _isd.ColumnString dataKeyId;

  /// 'studyset' for a private studyset's key, 'personal' for the person's.
  late final _isd.ColumnString kind;

  /// The top-level studyset a studyset key is of; null for the personal key.
  /// A plain id: the key outlives nothing it encrypts, and arrives in any
  /// order.
  late final _isd.ColumnUuid studysetId;

  /// The sealed key: the sealer's Ed25519 signature, then the sealed box.
  late final _isd.ColumnByteData sealedKey;

  /// When it was made, in UTC.
  late final _isd.ColumnDateTime createdAt;

  @override
  List<_isd.Column> get columns => [
    id,
    spaceId,
    dataKeyId,
    kind,
    studysetId,
    sealedKey,
    createdAt,
  ];
}

class ContentKeyInclude extends _isd.IncludeObject {
  ContentKeyInclude._();

  @override
  Map<String, _isd.Include?> get includes => {};

  @override
  _isd.Table<_isc.UuidValue?> get table => ContentKey.t;
}

class ContentKeyIncludeList extends _isd.IncludeList {
  ContentKeyIncludeList._({
    _isd.WhereExpressionBuilder<ContentKeyTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(ContentKey.t);
  }

  @override
  Map<String, _isd.Include?> get includes => include?.includes ?? {};

  @override
  _isd.Table<_isc.UuidValue?> get table => ContentKey.t;
}

class ContentKeyRepository {
  const ContentKeyRepository._();

  /// Returns a list of [ContentKey]s matching the given query parameters.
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
  Future<List<ContentKey>> find(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<ContentKeyTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<ContentKeyTable>? orderBy,
    _isd.OrderByListBuilder<ContentKeyTable>? orderByList,
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<ContentKey>(
      where: where?.call(ContentKey.t),
      orderBy: orderBy?.call(ContentKey.t),
      orderByList: orderByList?.call(ContentKey.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [ContentKey]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `ContentKey.t`.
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
  _ida.Stream<List<ContentKey>> watch(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<ContentKeyTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<ContentKeyTable>? orderBy,
    _isd.OrderByListBuilder<ContentKeyTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_isd.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<ContentKey>(
      where: where?.call(ContentKey.t),
      orderBy: orderBy?.call(ContentKey.t),
      orderByList: orderByList?.call(ContentKey.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [ContentKey] matching the given query parameters.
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
  Future<ContentKey?> findFirstRow(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<ContentKeyTable>? where,
    int? offset,
    _isd.OrderByBuilder<ContentKeyTable>? orderBy,
    _isd.OrderByListBuilder<ContentKeyTable>? orderByList,
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<ContentKey>(
      where: where?.call(ContentKey.t),
      orderBy: orderBy?.call(ContentKey.t),
      orderByList: orderByList?.call(ContentKey.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [ContentKey] by its [id] or null if no such row exists.
  Future<ContentKey?> findById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<ContentKey>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [ContentKey]s in the list and returns the inserted rows.
  ///
  /// The returned [ContentKey]s will have their `id` fields set.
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
  Future<List<ContentKey>> insert(
    _isd.DatabaseSession session,
    List<ContentKey> rows, {
    _isd.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<ContentKey>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [ContentKey] and returns the inserted row.
  ///
  /// The returned [ContentKey] will have its `id` field set.
  Future<ContentKey> insertRow(
    _isd.DatabaseSession session,
    ContentKey row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.insertRow<ContentKey>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [ContentKey]s in the list and returns the resulting rows.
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
  /// The returned [ContentKey]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ContentKey>> upsert(
    _isd.DatabaseSession session,
    List<ContentKey> rows, {
    required _isd.ColumnSelections<ContentKeyTable> conflictColumns,
    _isd.ColumnSelections<ContentKeyTable>? updateColumns,
    _isd.WhereExpressionBuilder<ContentKeyTable>? updateWhere,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<ContentKey>(
      rows,
      conflictColumns: conflictColumns(ContentKey.t),
      updateColumns: updateColumns?.call(ContentKey.t),
      updateWhere: updateWhere?.call(ContentKey.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [ContentKey] and returns the resulting row.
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
  /// The returned [ContentKey] will have its `id` field set.
  Future<ContentKey?> upsertRow(
    _isd.DatabaseSession session,
    ContentKey row, {
    required _isd.ColumnSelections<ContentKeyTable> conflictColumns,
    _isd.ColumnSelections<ContentKeyTable>? updateColumns,
    _isd.WhereExpressionBuilder<ContentKeyTable>? updateWhere,
    _isd.Transaction? transaction,
  }) async {
    return session.db.upsertRow<ContentKey>(
      row,
      conflictColumns: conflictColumns(ContentKey.t),
      updateColumns: updateColumns?.call(ContentKey.t),
      updateWhere: updateWhere?.call(ContentKey.t),
      transaction: transaction,
    );
  }

  /// Updates all [ContentKey]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ContentKey>> update(
    _isd.DatabaseSession session,
    List<ContentKey> rows, {
    _isd.ColumnSelections<ContentKeyTable>? columns,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<ContentKey>(
      rows,
      columns: columns?.call(ContentKey.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [ContentKey]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<ContentKey> updateRow(
    _isd.DatabaseSession session,
    ContentKey row, {
    _isd.ColumnSelections<ContentKeyTable>? columns,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateRow<ContentKey>(
      row,
      columns: columns?.call(ContentKey.t),
      transaction: transaction,
    );
  }

  /// Updates a single [ContentKey] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<ContentKey?> updateById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    required _isd.ColumnValueListBuilder<ContentKeyUpdateTable> columnValues,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateById<ContentKey>(
      id,
      columnValues: columnValues(ContentKey.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [ContentKey]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ContentKey>> updateWhere(
    _isd.DatabaseSession session, {
    required _isd.ColumnValueListBuilder<ContentKeyUpdateTable> columnValues,
    required _isd.WhereExpressionBuilder<ContentKeyTable> where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<ContentKeyTable>? orderBy,
    _isd.OrderByListBuilder<ContentKeyTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<ContentKey>(
      columnValues: columnValues(ContentKey.t.updateTable),
      where: where(ContentKey.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ContentKey.t),
      orderByList: orderByList?.call(ContentKey.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [ContentKey]s in the list and returns the deleted rows.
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
  Future<List<ContentKey>> delete(
    _isd.DatabaseSession session,
    List<ContentKey> rows, {
    _isd.OrderByBuilder<ContentKeyTable>? orderBy,
    _isd.OrderByListBuilder<ContentKeyTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<ContentKey>(
      rows,
      orderBy: orderBy?.call(ContentKey.t),
      orderByList: orderByList?.call(ContentKey.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [ContentKey].
  Future<ContentKey> deleteRow(
    _isd.DatabaseSession session,
    ContentKey row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.deleteRow<ContentKey>(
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
  Future<List<ContentKey>> deleteWhere(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<ContentKeyTable> where,
    _isd.OrderByBuilder<ContentKeyTable>? orderBy,
    _isd.OrderByListBuilder<ContentKeyTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<ContentKey>(
      where: where(ContentKey.t),
      orderBy: orderBy?.call(ContentKey.t),
      orderByList: orderByList?.call(ContentKey.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<ContentKeyTable>? where,
    int? limit,
    _isd.Transaction? transaction,
  }) async {
    return session.db.count<ContentKey>(
      where: where?.call(ContentKey.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [ContentKey] rows matching the [where] expression.
  Future<void> lockRows(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<ContentKeyTable> where,
    required _isd.LockMode lockMode,
    required _isd.Transaction transaction,
    _isd.LockBehavior lockBehavior = _isd.LockBehavior.wait,
  }) async {
    return session.db.lockRows<ContentKey>(
      where: where(ContentKey.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
