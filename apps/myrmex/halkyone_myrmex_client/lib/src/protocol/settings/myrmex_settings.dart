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

/// The person's settings of Todo's (ADR 0033, D17): one row of theirs, under
/// an ID keyed by their account, holding Upcoming's Display (and D4's
/// settings to come) in its sealed payload (D5); the instance sees that it
/// exists, its size and when it changed. The last writer wins. Synced.
abstract class MyrmexSettings
    implements _isd.TableRow<_isc.UuidValue?>, _isc.ProtocolSerialization {
  MyrmexSettings._({
    this.id,
    this.spaceId,
    this.keyId,
    required this.payload,
    this.nonce,
  });

  factory MyrmexSettings({
    _isc.UuidValue? id,
    int? spaceId,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) = _MyrmexSettingsImpl;

  factory MyrmexSettings.fromJson(Map<String, dynamic> jsonSerialization) {
    return MyrmexSettings(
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

  static final t = MyrmexSettingsTable();

  static const db = MyrmexSettingsRepository._();

  @override
  _isc.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  /// The key it is sealed with (ADR 0002's envelope); never null in Todo,
  /// where everything is sealed.
  String? keyId;

  /// The content, sealed: UTF-8 JSON with a `schemaVersion` once opened.
  _idt.ByteData payload;

  /// The sealing's nonce (ADR 0002's envelope).
  _idt.ByteData? nonce;

  @override
  _isd.Table<_isc.UuidValue?> get table => t;

  /// Returns a shallow copy of this [MyrmexSettings]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  MyrmexSettings copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    int? spaceId,
    String? keyId,
    _idt.ByteData? payload,
    _idt.ByteData? nonce,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'MyrmexSettings',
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
      '__className__': 'MyrmexSettings',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  static MyrmexSettingsInclude include() {
    return MyrmexSettingsInclude._();
  }

  static MyrmexSettingsIncludeList includeList({
    _isd.WhereExpressionBuilder<MyrmexSettingsTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<MyrmexSettingsTable>? orderBy,
    _isd.OrderByListBuilder<MyrmexSettingsTable>? orderByList,
    MyrmexSettingsInclude? include,
  }) {
    return MyrmexSettingsIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(MyrmexSettings.t),
      orderByList: orderByList?.call(MyrmexSettings.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _MyrmexSettingsImpl extends MyrmexSettings {
  _MyrmexSettingsImpl({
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

  /// Returns a shallow copy of this [MyrmexSettings]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  MyrmexSettings copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    Object? keyId = _Undefined,
    _idt.ByteData? payload,
    Object? nonce = _Undefined,
  }) {
    return MyrmexSettings(
      id: id is _isc.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      keyId: keyId is String? ? keyId : this.keyId,
      payload: payload ?? this.payload.clone(),
      nonce: nonce is _idt.ByteData? ? nonce : this.nonce?.clone(),
    );
  }
}

class MyrmexSettingsUpdateTable extends _isd.UpdateTable<MyrmexSettingsTable> {
  MyrmexSettingsUpdateTable(super.table);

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

class MyrmexSettingsTable extends _isd.Table<_isc.UuidValue?> {
  MyrmexSettingsTable({super.tableRelation})
    : super(tableName: 'todo_settings') {
    updateTable = MyrmexSettingsUpdateTable(this);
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

  late final MyrmexSettingsUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _isd.ColumnInt spaceId;

  /// The key it is sealed with (ADR 0002's envelope); never null in Todo,
  /// where everything is sealed.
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

class MyrmexSettingsInclude extends _isd.IncludeObject {
  MyrmexSettingsInclude._();

  @override
  Map<String, _isd.Include?> get includes => {};

  @override
  _isd.Table<_isc.UuidValue?> get table => MyrmexSettings.t;
}

class MyrmexSettingsIncludeList extends _isd.IncludeList {
  MyrmexSettingsIncludeList._({
    _isd.WhereExpressionBuilder<MyrmexSettingsTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(MyrmexSettings.t);
  }

  @override
  Map<String, _isd.Include?> get includes => include?.includes ?? {};

  @override
  _isd.Table<_isc.UuidValue?> get table => MyrmexSettings.t;
}

class MyrmexSettingsRepository {
  const MyrmexSettingsRepository._();

  /// Returns a list of [MyrmexSettings]s matching the given query parameters.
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
  Future<List<MyrmexSettings>> find(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<MyrmexSettingsTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<MyrmexSettingsTable>? orderBy,
    _isd.OrderByListBuilder<MyrmexSettingsTable>? orderByList,
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<MyrmexSettings>(
      where: where?.call(MyrmexSettings.t),
      orderBy: orderBy?.call(MyrmexSettings.t),
      orderByList: orderByList?.call(MyrmexSettings.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [MyrmexSettings]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `MyrmexSettings.t`.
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
  _ida.Stream<List<MyrmexSettings>> watch(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<MyrmexSettingsTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<MyrmexSettingsTable>? orderBy,
    _isd.OrderByListBuilder<MyrmexSettingsTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_isd.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<MyrmexSettings>(
      where: where?.call(MyrmexSettings.t),
      orderBy: orderBy?.call(MyrmexSettings.t),
      orderByList: orderByList?.call(MyrmexSettings.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [MyrmexSettings] matching the given query parameters.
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
  Future<MyrmexSettings?> findFirstRow(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<MyrmexSettingsTable>? where,
    int? offset,
    _isd.OrderByBuilder<MyrmexSettingsTable>? orderBy,
    _isd.OrderByListBuilder<MyrmexSettingsTable>? orderByList,
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<MyrmexSettings>(
      where: where?.call(MyrmexSettings.t),
      orderBy: orderBy?.call(MyrmexSettings.t),
      orderByList: orderByList?.call(MyrmexSettings.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [MyrmexSettings] by its [id] or null if no such row exists.
  Future<MyrmexSettings?> findById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<MyrmexSettings>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [MyrmexSettings]s in the list and returns the inserted rows.
  ///
  /// The returned [MyrmexSettings]s will have their `id` fields set.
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
  Future<List<MyrmexSettings>> insert(
    _isd.DatabaseSession session,
    List<MyrmexSettings> rows, {
    _isd.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<MyrmexSettings>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [MyrmexSettings] and returns the inserted row.
  ///
  /// The returned [MyrmexSettings] will have its `id` field set.
  Future<MyrmexSettings> insertRow(
    _isd.DatabaseSession session,
    MyrmexSettings row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.insertRow<MyrmexSettings>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [MyrmexSettings]s in the list and returns the resulting rows.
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
  /// The returned [MyrmexSettings]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<MyrmexSettings>> upsert(
    _isd.DatabaseSession session,
    List<MyrmexSettings> rows, {
    required _isd.ColumnSelections<MyrmexSettingsTable> conflictColumns,
    _isd.ColumnSelections<MyrmexSettingsTable>? updateColumns,
    _isd.WhereExpressionBuilder<MyrmexSettingsTable>? updateWhere,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<MyrmexSettings>(
      rows,
      conflictColumns: conflictColumns(MyrmexSettings.t),
      updateColumns: updateColumns?.call(MyrmexSettings.t),
      updateWhere: updateWhere?.call(MyrmexSettings.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [MyrmexSettings] and returns the resulting row.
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
  /// The returned [MyrmexSettings] will have its `id` field set.
  Future<MyrmexSettings?> upsertRow(
    _isd.DatabaseSession session,
    MyrmexSettings row, {
    required _isd.ColumnSelections<MyrmexSettingsTable> conflictColumns,
    _isd.ColumnSelections<MyrmexSettingsTable>? updateColumns,
    _isd.WhereExpressionBuilder<MyrmexSettingsTable>? updateWhere,
    _isd.Transaction? transaction,
  }) async {
    return session.db.upsertRow<MyrmexSettings>(
      row,
      conflictColumns: conflictColumns(MyrmexSettings.t),
      updateColumns: updateColumns?.call(MyrmexSettings.t),
      updateWhere: updateWhere?.call(MyrmexSettings.t),
      transaction: transaction,
    );
  }

  /// Updates all [MyrmexSettings]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<MyrmexSettings>> update(
    _isd.DatabaseSession session,
    List<MyrmexSettings> rows, {
    _isd.ColumnSelections<MyrmexSettingsTable>? columns,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<MyrmexSettings>(
      rows,
      columns: columns?.call(MyrmexSettings.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [MyrmexSettings]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<MyrmexSettings> updateRow(
    _isd.DatabaseSession session,
    MyrmexSettings row, {
    _isd.ColumnSelections<MyrmexSettingsTable>? columns,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateRow<MyrmexSettings>(
      row,
      columns: columns?.call(MyrmexSettings.t),
      transaction: transaction,
    );
  }

  /// Updates a single [MyrmexSettings] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<MyrmexSettings?> updateById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    required _isd.ColumnValueListBuilder<MyrmexSettingsUpdateTable>
    columnValues,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateById<MyrmexSettings>(
      id,
      columnValues: columnValues(MyrmexSettings.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [MyrmexSettings]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<MyrmexSettings>> updateWhere(
    _isd.DatabaseSession session, {
    required _isd.ColumnValueListBuilder<MyrmexSettingsUpdateTable>
    columnValues,
    required _isd.WhereExpressionBuilder<MyrmexSettingsTable> where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<MyrmexSettingsTable>? orderBy,
    _isd.OrderByListBuilder<MyrmexSettingsTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<MyrmexSettings>(
      columnValues: columnValues(MyrmexSettings.t.updateTable),
      where: where(MyrmexSettings.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(MyrmexSettings.t),
      orderByList: orderByList?.call(MyrmexSettings.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [MyrmexSettings]s in the list and returns the deleted rows.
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
  Future<List<MyrmexSettings>> delete(
    _isd.DatabaseSession session,
    List<MyrmexSettings> rows, {
    _isd.OrderByBuilder<MyrmexSettingsTable>? orderBy,
    _isd.OrderByListBuilder<MyrmexSettingsTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<MyrmexSettings>(
      rows,
      orderBy: orderBy?.call(MyrmexSettings.t),
      orderByList: orderByList?.call(MyrmexSettings.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [MyrmexSettings].
  Future<MyrmexSettings> deleteRow(
    _isd.DatabaseSession session,
    MyrmexSettings row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.deleteRow<MyrmexSettings>(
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
  Future<List<MyrmexSettings>> deleteWhere(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<MyrmexSettingsTable> where,
    _isd.OrderByBuilder<MyrmexSettingsTable>? orderBy,
    _isd.OrderByListBuilder<MyrmexSettingsTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<MyrmexSettings>(
      where: where(MyrmexSettings.t),
      orderBy: orderBy?.call(MyrmexSettings.t),
      orderByList: orderByList?.call(MyrmexSettings.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<MyrmexSettingsTable>? where,
    int? limit,
    _isd.Transaction? transaction,
  }) async {
    return session.db.count<MyrmexSettings>(
      where: where?.call(MyrmexSettings.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [MyrmexSettings] rows matching the [where] expression.
  Future<void> lockRows(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<MyrmexSettingsTable> where,
    required _isd.LockMode lockMode,
    required _isd.Transaction transaction,
    _isd.LockBehavior lockBehavior = _isd.LockBehavior.wait,
  }) async {
    return session.db.lockRows<MyrmexSettings>(
      where: where(MyrmexSettings.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
