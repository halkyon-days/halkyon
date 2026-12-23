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

/// The person's settings of Todo's (ADR 0033, D17): one row of theirs, under
/// an ID keyed by their account, holding Upcoming's Display (and D4's
/// settings to come) in its sealed payload (D5); the instance sees that it
/// exists, its size and when it changed. The last writer wins. Synced.
abstract class MyrmexSettings
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  MyrmexSettings._({
    this.id,
    this.spaceId,
    this.keyId,
    required this.payload,
    this.nonce,
  });

  factory MyrmexSettings({
    _is.UuidValue? id,
    int? spaceId,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) = _MyrmexSettingsImpl;

  factory MyrmexSettings.fromJson(Map<String, dynamic> jsonSerialization) {
    return MyrmexSettings(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      spaceId: jsonSerialization['spaceId'] as int?,
      keyId: jsonSerialization['keyId'] as String?,
      payload: _is.ByteDataJsonExtension.fromJson(jsonSerialization['payload']),
      nonce: jsonSerialization['nonce'] == null
          ? null
          : _is.ByteDataJsonExtension.fromJson(jsonSerialization['nonce']),
    );
  }

  static final t = MyrmexSettingsTable();

  static const db = MyrmexSettingsRepository._();

  @override
  _is.UuidValue? id;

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
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [MyrmexSettings]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  MyrmexSettings copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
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
    _is.WhereExpressionBuilder<MyrmexSettingsTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<MyrmexSettingsTable>? orderBy,
    _is.OrderByListBuilder<MyrmexSettingsTable>? orderByList,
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
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _MyrmexSettingsImpl extends MyrmexSettings {
  _MyrmexSettingsImpl({
    _is.UuidValue? id,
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
  @_is.useResult
  @override
  MyrmexSettings copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    Object? keyId = _Undefined,
    _idt.ByteData? payload,
    Object? nonce = _Undefined,
  }) {
    return MyrmexSettings(
      id: id is _is.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      keyId: keyId is String? ? keyId : this.keyId,
      payload: payload ?? this.payload.clone(),
      nonce: nonce is _idt.ByteData? ? nonce : this.nonce?.clone(),
    );
  }
}

class MyrmexSettingsUpdateTable extends _is.UpdateTable<MyrmexSettingsTable> {
  MyrmexSettingsUpdateTable(super.table);

  _is.ColumnValue<int, int> spaceId(int? value) => _is.ColumnValue(
    table.spaceId,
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

class MyrmexSettingsTable extends _is.Table<_is.UuidValue?> {
  MyrmexSettingsTable({super.tableRelation})
    : super(tableName: 'todo_settings') {
    updateTable = MyrmexSettingsUpdateTable(this);
    spaceId = _is.ColumnInt(
      'spaceId',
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

  late final MyrmexSettingsUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _is.ColumnInt spaceId;

  /// The key it is sealed with (ADR 0002's envelope); never null in Todo,
  /// where everything is sealed.
  late final _is.ColumnString keyId;

  /// The content, sealed: UTF-8 JSON with a `schemaVersion` once opened.
  late final _is.ColumnByteData payload;

  /// The sealing's nonce (ADR 0002's envelope).
  late final _is.ColumnByteData nonce;

  @override
  List<_is.Column> get columns => [
    id,
    spaceId,
    keyId,
    payload,
    nonce,
  ];
}

class MyrmexSettingsInclude extends _is.IncludeObject {
  MyrmexSettingsInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<_is.UuidValue?> get table => MyrmexSettings.t;
}

class MyrmexSettingsIncludeList extends _is.IncludeList {
  MyrmexSettingsIncludeList._({
    _is.WhereExpressionBuilder<MyrmexSettingsTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(MyrmexSettings.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => MyrmexSettings.t;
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
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<MyrmexSettingsTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<MyrmexSettingsTable>? orderBy,
    _is.OrderByListBuilder<MyrmexSettingsTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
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
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<MyrmexSettingsTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<MyrmexSettingsTable>? orderBy,
    _is.OrderByListBuilder<MyrmexSettingsTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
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
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<MyrmexSettingsTable>? where,
    int? offset,
    _is.OrderByBuilder<MyrmexSettingsTable>? orderBy,
    _is.OrderByListBuilder<MyrmexSettingsTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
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
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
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
    _is.DatabaseSession session,
    List<MyrmexSettings> rows, {
    _is.Transaction? transaction,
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
    _is.DatabaseSession session,
    MyrmexSettings row, {
    _is.Transaction? transaction,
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
    _is.DatabaseSession session,
    List<MyrmexSettings> rows, {
    required _is.ColumnSelections<MyrmexSettingsTable> conflictColumns,
    _is.ColumnSelections<MyrmexSettingsTable>? updateColumns,
    _is.WhereExpressionBuilder<MyrmexSettingsTable>? updateWhere,
    _is.Transaction? transaction,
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
    _is.DatabaseSession session,
    MyrmexSettings row, {
    required _is.ColumnSelections<MyrmexSettingsTable> conflictColumns,
    _is.ColumnSelections<MyrmexSettingsTable>? updateColumns,
    _is.WhereExpressionBuilder<MyrmexSettingsTable>? updateWhere,
    _is.Transaction? transaction,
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
    _is.DatabaseSession session,
    List<MyrmexSettings> rows, {
    _is.ColumnSelections<MyrmexSettingsTable>? columns,
    _is.Transaction? transaction,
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
    _is.DatabaseSession session,
    MyrmexSettings row, {
    _is.ColumnSelections<MyrmexSettingsTable>? columns,
    _is.Transaction? transaction,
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
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<MyrmexSettingsUpdateTable> columnValues,
    _is.Transaction? transaction,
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
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<MyrmexSettingsUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<MyrmexSettingsTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<MyrmexSettingsTable>? orderBy,
    _is.OrderByListBuilder<MyrmexSettingsTable>? orderByList,
    _is.Transaction? transaction,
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
    _is.DatabaseSession session,
    List<MyrmexSettings> rows, {
    _is.OrderByBuilder<MyrmexSettingsTable>? orderBy,
    _is.OrderByListBuilder<MyrmexSettingsTable>? orderByList,
    _is.Transaction? transaction,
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
    _is.DatabaseSession session,
    MyrmexSettings row, {
    _is.Transaction? transaction,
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
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<MyrmexSettingsTable> where,
    _is.OrderByBuilder<MyrmexSettingsTable>? orderBy,
    _is.OrderByListBuilder<MyrmexSettingsTable>? orderByList,
    _is.Transaction? transaction,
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
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<MyrmexSettingsTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<MyrmexSettings>(
      where: where?.call(MyrmexSettings.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [MyrmexSettings] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<MyrmexSettingsTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<MyrmexSettings>(
      where: where(MyrmexSettings.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
