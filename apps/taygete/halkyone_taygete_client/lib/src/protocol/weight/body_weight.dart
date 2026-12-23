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

/// A weight the person measured (ADR 0030, D64): when, how heavy and where
/// it came from (entered in Taygete, or read from Health Connect with that
/// record's ID, so that it is read once), in its sealed payload (D7); the
/// instance sees that it exists, its size and when it changed. A row each
/// measurement. Synced.
abstract class BodyWeight
    implements _isd.TableRow<_isc.UuidValue?>, _isc.ProtocolSerialization {
  BodyWeight._({
    this.id,
    this.spaceId,
    this.keyId,
    required this.payload,
    this.nonce,
  });

  factory BodyWeight({
    _isc.UuidValue? id,
    int? spaceId,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) = _BodyWeightImpl;

  factory BodyWeight.fromJson(Map<String, dynamic> jsonSerialization) {
    return BodyWeight(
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

  static final t = BodyWeightTable();

  static const db = BodyWeightRepository._();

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

  /// Returns a shallow copy of this [BodyWeight]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  BodyWeight copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    int? spaceId,
    String? keyId,
    _idt.ByteData? payload,
    _idt.ByteData? nonce,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'BodyWeight',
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
      '__className__': 'BodyWeight',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  static BodyWeightInclude include() {
    return BodyWeightInclude._();
  }

  static BodyWeightIncludeList includeList({
    _isd.WhereExpressionBuilder<BodyWeightTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<BodyWeightTable>? orderBy,
    _isd.OrderByListBuilder<BodyWeightTable>? orderByList,
    BodyWeightInclude? include,
  }) {
    return BodyWeightIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(BodyWeight.t),
      orderByList: orderByList?.call(BodyWeight.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _BodyWeightImpl extends BodyWeight {
  _BodyWeightImpl({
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

  /// Returns a shallow copy of this [BodyWeight]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  BodyWeight copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    Object? keyId = _Undefined,
    _idt.ByteData? payload,
    Object? nonce = _Undefined,
  }) {
    return BodyWeight(
      id: id is _isc.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      keyId: keyId is String? ? keyId : this.keyId,
      payload: payload ?? this.payload.clone(),
      nonce: nonce is _idt.ByteData? ? nonce : this.nonce?.clone(),
    );
  }
}

class BodyWeightUpdateTable extends _isd.UpdateTable<BodyWeightTable> {
  BodyWeightUpdateTable(super.table);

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

class BodyWeightTable extends _isd.Table<_isc.UuidValue?> {
  BodyWeightTable({super.tableRelation}) : super(tableName: 'body_weight') {
    updateTable = BodyWeightUpdateTable(this);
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

  late final BodyWeightUpdateTable updateTable;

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

class BodyWeightInclude extends _isd.IncludeObject {
  BodyWeightInclude._();

  @override
  Map<String, _isd.Include?> get includes => {};

  @override
  _isd.Table<_isc.UuidValue?> get table => BodyWeight.t;
}

class BodyWeightIncludeList extends _isd.IncludeList {
  BodyWeightIncludeList._({
    _isd.WhereExpressionBuilder<BodyWeightTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(BodyWeight.t);
  }

  @override
  Map<String, _isd.Include?> get includes => include?.includes ?? {};

  @override
  _isd.Table<_isc.UuidValue?> get table => BodyWeight.t;
}

class BodyWeightRepository {
  const BodyWeightRepository._();

  /// Returns a list of [BodyWeight]s matching the given query parameters.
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
  Future<List<BodyWeight>> find(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<BodyWeightTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<BodyWeightTable>? orderBy,
    _isd.OrderByListBuilder<BodyWeightTable>? orderByList,
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<BodyWeight>(
      where: where?.call(BodyWeight.t),
      orderBy: orderBy?.call(BodyWeight.t),
      orderByList: orderByList?.call(BodyWeight.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [BodyWeight]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `BodyWeight.t`.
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
  _ida.Stream<List<BodyWeight>> watch(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<BodyWeightTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<BodyWeightTable>? orderBy,
    _isd.OrderByListBuilder<BodyWeightTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_isd.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<BodyWeight>(
      where: where?.call(BodyWeight.t),
      orderBy: orderBy?.call(BodyWeight.t),
      orderByList: orderByList?.call(BodyWeight.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [BodyWeight] matching the given query parameters.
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
  Future<BodyWeight?> findFirstRow(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<BodyWeightTable>? where,
    int? offset,
    _isd.OrderByBuilder<BodyWeightTable>? orderBy,
    _isd.OrderByListBuilder<BodyWeightTable>? orderByList,
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<BodyWeight>(
      where: where?.call(BodyWeight.t),
      orderBy: orderBy?.call(BodyWeight.t),
      orderByList: orderByList?.call(BodyWeight.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [BodyWeight] by its [id] or null if no such row exists.
  Future<BodyWeight?> findById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<BodyWeight>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [BodyWeight]s in the list and returns the inserted rows.
  ///
  /// The returned [BodyWeight]s will have their `id` fields set.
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
  Future<List<BodyWeight>> insert(
    _isd.DatabaseSession session,
    List<BodyWeight> rows, {
    _isd.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<BodyWeight>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [BodyWeight] and returns the inserted row.
  ///
  /// The returned [BodyWeight] will have its `id` field set.
  Future<BodyWeight> insertRow(
    _isd.DatabaseSession session,
    BodyWeight row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.insertRow<BodyWeight>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [BodyWeight]s in the list and returns the resulting rows.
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
  /// The returned [BodyWeight]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<BodyWeight>> upsert(
    _isd.DatabaseSession session,
    List<BodyWeight> rows, {
    required _isd.ColumnSelections<BodyWeightTable> conflictColumns,
    _isd.ColumnSelections<BodyWeightTable>? updateColumns,
    _isd.WhereExpressionBuilder<BodyWeightTable>? updateWhere,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<BodyWeight>(
      rows,
      conflictColumns: conflictColumns(BodyWeight.t),
      updateColumns: updateColumns?.call(BodyWeight.t),
      updateWhere: updateWhere?.call(BodyWeight.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [BodyWeight] and returns the resulting row.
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
  /// The returned [BodyWeight] will have its `id` field set.
  Future<BodyWeight?> upsertRow(
    _isd.DatabaseSession session,
    BodyWeight row, {
    required _isd.ColumnSelections<BodyWeightTable> conflictColumns,
    _isd.ColumnSelections<BodyWeightTable>? updateColumns,
    _isd.WhereExpressionBuilder<BodyWeightTable>? updateWhere,
    _isd.Transaction? transaction,
  }) async {
    return session.db.upsertRow<BodyWeight>(
      row,
      conflictColumns: conflictColumns(BodyWeight.t),
      updateColumns: updateColumns?.call(BodyWeight.t),
      updateWhere: updateWhere?.call(BodyWeight.t),
      transaction: transaction,
    );
  }

  /// Updates all [BodyWeight]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<BodyWeight>> update(
    _isd.DatabaseSession session,
    List<BodyWeight> rows, {
    _isd.ColumnSelections<BodyWeightTable>? columns,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<BodyWeight>(
      rows,
      columns: columns?.call(BodyWeight.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [BodyWeight]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<BodyWeight> updateRow(
    _isd.DatabaseSession session,
    BodyWeight row, {
    _isd.ColumnSelections<BodyWeightTable>? columns,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateRow<BodyWeight>(
      row,
      columns: columns?.call(BodyWeight.t),
      transaction: transaction,
    );
  }

  /// Updates a single [BodyWeight] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<BodyWeight?> updateById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    required _isd.ColumnValueListBuilder<BodyWeightUpdateTable> columnValues,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateById<BodyWeight>(
      id,
      columnValues: columnValues(BodyWeight.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [BodyWeight]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<BodyWeight>> updateWhere(
    _isd.DatabaseSession session, {
    required _isd.ColumnValueListBuilder<BodyWeightUpdateTable> columnValues,
    required _isd.WhereExpressionBuilder<BodyWeightTable> where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<BodyWeightTable>? orderBy,
    _isd.OrderByListBuilder<BodyWeightTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<BodyWeight>(
      columnValues: columnValues(BodyWeight.t.updateTable),
      where: where(BodyWeight.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(BodyWeight.t),
      orderByList: orderByList?.call(BodyWeight.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [BodyWeight]s in the list and returns the deleted rows.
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
  Future<List<BodyWeight>> delete(
    _isd.DatabaseSession session,
    List<BodyWeight> rows, {
    _isd.OrderByBuilder<BodyWeightTable>? orderBy,
    _isd.OrderByListBuilder<BodyWeightTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<BodyWeight>(
      rows,
      orderBy: orderBy?.call(BodyWeight.t),
      orderByList: orderByList?.call(BodyWeight.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [BodyWeight].
  Future<BodyWeight> deleteRow(
    _isd.DatabaseSession session,
    BodyWeight row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.deleteRow<BodyWeight>(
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
  Future<List<BodyWeight>> deleteWhere(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<BodyWeightTable> where,
    _isd.OrderByBuilder<BodyWeightTable>? orderBy,
    _isd.OrderByListBuilder<BodyWeightTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<BodyWeight>(
      where: where(BodyWeight.t),
      orderBy: orderBy?.call(BodyWeight.t),
      orderByList: orderByList?.call(BodyWeight.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<BodyWeightTable>? where,
    int? limit,
    _isd.Transaction? transaction,
  }) async {
    return session.db.count<BodyWeight>(
      where: where?.call(BodyWeight.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [BodyWeight] rows matching the [where] expression.
  Future<void> lockRows(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<BodyWeightTable> where,
    required _isd.LockMode lockMode,
    required _isd.Transaction transaction,
    _isd.LockBehavior lockBehavior = _isd.LockBehavior.wait,
  }) async {
    return session.db.lockRows<BodyWeight>(
      where: where(BodyWeight.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
