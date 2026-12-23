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

/// A planned route (ADR 0030, D44): its name, activity, profile, waypoints
/// and the route BRouter planned through them, in its sealed payload (D7);
/// the instance sees that it exists, its size and when it changed. Changed
/// when edited, the last writer winning. Synced.
abstract class SavedRoute
    implements _isd.TableRow<_isc.UuidValue?>, _isc.ProtocolSerialization {
  SavedRoute._({
    this.id,
    this.spaceId,
    this.keyId,
    required this.payload,
    this.nonce,
  });

  factory SavedRoute({
    _isc.UuidValue? id,
    int? spaceId,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) = _SavedRouteImpl;

  factory SavedRoute.fromJson(Map<String, dynamic> jsonSerialization) {
    return SavedRoute(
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

  static final t = SavedRouteTable();

  static const db = SavedRouteRepository._();

  @override
  _isc.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  /// The key it is sealed with (ADR 0002's envelope); never null in Taygete.
  String? keyId;

  /// The content, sealed: UTF-8 JSON with a `schemaVersion` once opened.
  _idt.ByteData payload;

  /// The sealing's nonce (ADR 0002's envelope).
  _idt.ByteData? nonce;

  @override
  _isd.Table<_isc.UuidValue?> get table => t;

  /// Returns a shallow copy of this [SavedRoute]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  SavedRoute copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    int? spaceId,
    String? keyId,
    _idt.ByteData? payload,
    _idt.ByteData? nonce,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'SavedRoute',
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
      '__className__': 'SavedRoute',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  static SavedRouteInclude include() {
    return SavedRouteInclude._();
  }

  static SavedRouteIncludeList includeList({
    _isd.WhereExpressionBuilder<SavedRouteTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<SavedRouteTable>? orderBy,
    _isd.OrderByListBuilder<SavedRouteTable>? orderByList,
    SavedRouteInclude? include,
  }) {
    return SavedRouteIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(SavedRoute.t),
      orderByList: orderByList?.call(SavedRoute.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _SavedRouteImpl extends SavedRoute {
  _SavedRouteImpl({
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

  /// Returns a shallow copy of this [SavedRoute]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  SavedRoute copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    Object? keyId = _Undefined,
    _idt.ByteData? payload,
    Object? nonce = _Undefined,
  }) {
    return SavedRoute(
      id: id is _isc.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      keyId: keyId is String? ? keyId : this.keyId,
      payload: payload ?? this.payload.clone(),
      nonce: nonce is _idt.ByteData? ? nonce : this.nonce?.clone(),
    );
  }
}

class SavedRouteUpdateTable extends _isd.UpdateTable<SavedRouteTable> {
  SavedRouteUpdateTable(super.table);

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

class SavedRouteTable extends _isd.Table<_isc.UuidValue?> {
  SavedRouteTable({super.tableRelation}) : super(tableName: 'route') {
    updateTable = SavedRouteUpdateTable(this);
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

  late final SavedRouteUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _isd.ColumnInt spaceId;

  /// The key it is sealed with (ADR 0002's envelope); never null in Taygete.
  late final _isd.ColumnString keyId;

  /// The content, sealed: UTF-8 JSON with a `schemaVersion` once opened.
  late final _isd.ColumnByteData payload;

  /// The sealing's nonce (ADR 0002's envelope).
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

class SavedRouteInclude extends _isd.IncludeObject {
  SavedRouteInclude._();

  @override
  Map<String, _isd.Include?> get includes => {};

  @override
  _isd.Table<_isc.UuidValue?> get table => SavedRoute.t;
}

class SavedRouteIncludeList extends _isd.IncludeList {
  SavedRouteIncludeList._({
    _isd.WhereExpressionBuilder<SavedRouteTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(SavedRoute.t);
  }

  @override
  Map<String, _isd.Include?> get includes => include?.includes ?? {};

  @override
  _isd.Table<_isc.UuidValue?> get table => SavedRoute.t;
}

class SavedRouteRepository {
  const SavedRouteRepository._();

  /// Returns a list of [SavedRoute]s matching the given query parameters.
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
  Future<List<SavedRoute>> find(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<SavedRouteTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<SavedRouteTable>? orderBy,
    _isd.OrderByListBuilder<SavedRouteTable>? orderByList,
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<SavedRoute>(
      where: where?.call(SavedRoute.t),
      orderBy: orderBy?.call(SavedRoute.t),
      orderByList: orderByList?.call(SavedRoute.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [SavedRoute]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `SavedRoute.t`.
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
  _ida.Stream<List<SavedRoute>> watch(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<SavedRouteTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<SavedRouteTable>? orderBy,
    _isd.OrderByListBuilder<SavedRouteTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_isd.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<SavedRoute>(
      where: where?.call(SavedRoute.t),
      orderBy: orderBy?.call(SavedRoute.t),
      orderByList: orderByList?.call(SavedRoute.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [SavedRoute] matching the given query parameters.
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
  Future<SavedRoute?> findFirstRow(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<SavedRouteTable>? where,
    int? offset,
    _isd.OrderByBuilder<SavedRouteTable>? orderBy,
    _isd.OrderByListBuilder<SavedRouteTable>? orderByList,
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<SavedRoute>(
      where: where?.call(SavedRoute.t),
      orderBy: orderBy?.call(SavedRoute.t),
      orderByList: orderByList?.call(SavedRoute.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [SavedRoute] by its [id] or null if no such row exists.
  Future<SavedRoute?> findById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<SavedRoute>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [SavedRoute]s in the list and returns the inserted rows.
  ///
  /// The returned [SavedRoute]s will have their `id` fields set.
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
  Future<List<SavedRoute>> insert(
    _isd.DatabaseSession session,
    List<SavedRoute> rows, {
    _isd.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<SavedRoute>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [SavedRoute] and returns the inserted row.
  ///
  /// The returned [SavedRoute] will have its `id` field set.
  Future<SavedRoute> insertRow(
    _isd.DatabaseSession session,
    SavedRoute row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.insertRow<SavedRoute>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [SavedRoute]s in the list and returns the resulting rows.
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
  /// The returned [SavedRoute]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SavedRoute>> upsert(
    _isd.DatabaseSession session,
    List<SavedRoute> rows, {
    required _isd.ColumnSelections<SavedRouteTable> conflictColumns,
    _isd.ColumnSelections<SavedRouteTable>? updateColumns,
    _isd.WhereExpressionBuilder<SavedRouteTable>? updateWhere,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<SavedRoute>(
      rows,
      conflictColumns: conflictColumns(SavedRoute.t),
      updateColumns: updateColumns?.call(SavedRoute.t),
      updateWhere: updateWhere?.call(SavedRoute.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [SavedRoute] and returns the resulting row.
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
  /// The returned [SavedRoute] will have its `id` field set.
  Future<SavedRoute?> upsertRow(
    _isd.DatabaseSession session,
    SavedRoute row, {
    required _isd.ColumnSelections<SavedRouteTable> conflictColumns,
    _isd.ColumnSelections<SavedRouteTable>? updateColumns,
    _isd.WhereExpressionBuilder<SavedRouteTable>? updateWhere,
    _isd.Transaction? transaction,
  }) async {
    return session.db.upsertRow<SavedRoute>(
      row,
      conflictColumns: conflictColumns(SavedRoute.t),
      updateColumns: updateColumns?.call(SavedRoute.t),
      updateWhere: updateWhere?.call(SavedRoute.t),
      transaction: transaction,
    );
  }

  /// Updates all [SavedRoute]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SavedRoute>> update(
    _isd.DatabaseSession session,
    List<SavedRoute> rows, {
    _isd.ColumnSelections<SavedRouteTable>? columns,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<SavedRoute>(
      rows,
      columns: columns?.call(SavedRoute.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [SavedRoute]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<SavedRoute> updateRow(
    _isd.DatabaseSession session,
    SavedRoute row, {
    _isd.ColumnSelections<SavedRouteTable>? columns,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateRow<SavedRoute>(
      row,
      columns: columns?.call(SavedRoute.t),
      transaction: transaction,
    );
  }

  /// Updates a single [SavedRoute] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<SavedRoute?> updateById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    required _isd.ColumnValueListBuilder<SavedRouteUpdateTable> columnValues,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateById<SavedRoute>(
      id,
      columnValues: columnValues(SavedRoute.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [SavedRoute]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SavedRoute>> updateWhere(
    _isd.DatabaseSession session, {
    required _isd.ColumnValueListBuilder<SavedRouteUpdateTable> columnValues,
    required _isd.WhereExpressionBuilder<SavedRouteTable> where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<SavedRouteTable>? orderBy,
    _isd.OrderByListBuilder<SavedRouteTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<SavedRoute>(
      columnValues: columnValues(SavedRoute.t.updateTable),
      where: where(SavedRoute.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(SavedRoute.t),
      orderByList: orderByList?.call(SavedRoute.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [SavedRoute]s in the list and returns the deleted rows.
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
  Future<List<SavedRoute>> delete(
    _isd.DatabaseSession session,
    List<SavedRoute> rows, {
    _isd.OrderByBuilder<SavedRouteTable>? orderBy,
    _isd.OrderByListBuilder<SavedRouteTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<SavedRoute>(
      rows,
      orderBy: orderBy?.call(SavedRoute.t),
      orderByList: orderByList?.call(SavedRoute.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [SavedRoute].
  Future<SavedRoute> deleteRow(
    _isd.DatabaseSession session,
    SavedRoute row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.deleteRow<SavedRoute>(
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
  Future<List<SavedRoute>> deleteWhere(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<SavedRouteTable> where,
    _isd.OrderByBuilder<SavedRouteTable>? orderBy,
    _isd.OrderByListBuilder<SavedRouteTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<SavedRoute>(
      where: where(SavedRoute.t),
      orderBy: orderBy?.call(SavedRoute.t),
      orderByList: orderByList?.call(SavedRoute.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<SavedRouteTable>? where,
    int? limit,
    _isd.Transaction? transaction,
  }) async {
    return session.db.count<SavedRoute>(
      where: where?.call(SavedRoute.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [SavedRoute] rows matching the [where] expression.
  Future<void> lockRows(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<SavedRouteTable> where,
    required _isd.LockMode lockMode,
    required _isd.Transaction transaction,
    _isd.LockBehavior lockBehavior = _isd.LockBehavior.wait,
  }) async {
    return session.db.lockRows<SavedRoute>(
      where: where(SavedRoute.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
