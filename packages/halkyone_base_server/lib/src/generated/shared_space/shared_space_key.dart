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

/// A data key of a shared space sealed to one member (ADR 0044, D3): by a
/// device of a member who writes and holds it, to the member's X25519
/// public key, signed by the sealer (halkyone_keys' `sealDataKey`). The
/// instance keeps it as it is and never opens it. The first one sealed for
/// a member and key stays; the member's go with their membership.
abstract class SharedSpaceKey
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  SharedSpaceKey._({
    this.id,
    required this.sharedSpaceId,
    required this.keyId,
    required this.recipientId,
    required this.sealedKey,
    required this.sealedBy,
    required this.createdAt,
  });

  factory SharedSpaceKey({
    _is.UuidValue? id,
    required _is.UuidValue sharedSpaceId,
    required String keyId,
    required _is.UuidValue recipientId,
    required _idt.ByteData sealedKey,
    required _is.UuidValue sealedBy,
    required DateTime createdAt,
  }) = _SharedSpaceKeyImpl;

  factory SharedSpaceKey.fromJson(Map<String, dynamic> jsonSerialization) {
    return SharedSpaceKey(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      sharedSpaceId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['sharedSpaceId'],
      ),
      keyId: jsonSerialization['keyId'] as String,
      recipientId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['recipientId'],
      ),
      sealedKey: _is.ByteDataJsonExtension.fromJson(
        jsonSerialization['sealedKey'],
      ),
      sealedBy: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['sealedBy'],
      ),
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
    );
  }

  static final t = SharedSpaceKeyTable();

  static const db = SharedSpaceKeyRepository._();

  @override
  _is.UuidValue? id;

  _is.UuidValue sharedSpaceId;

  /// The key's ID, which the rows it seals name in their `keyId`.
  String keyId;

  /// Whom it is sealed to: the register's account ID.
  _is.UuidValue recipientId;

  /// The sealer's signature, then the sealed box.
  _idt.ByteData sealedKey;

  /// Who sealed it: the register's account ID, whose signing key checks it.
  _is.UuidValue sealedBy;

  DateTime createdAt;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [SharedSpaceKey]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  SharedSpaceKey copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    _is.UuidValue? sharedSpaceId,
    String? keyId,
    _is.UuidValue? recipientId,
    _idt.ByteData? sealedKey,
    _is.UuidValue? sealedBy,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.SharedSpaceKey',
      if (id != null) 'id': id?.toJson(),
      'sharedSpaceId': sharedSpaceId.toJson(),
      'keyId': keyId,
      'recipientId': recipientId.toJson(),
      'sealedKey': sealedKey.toJson(),
      'sealedBy': sealedBy.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static SharedSpaceKeyInclude include() {
    return SharedSpaceKeyInclude._();
  }

  static SharedSpaceKeyIncludeList includeList({
    _is.WhereExpressionBuilder<SharedSpaceKeyTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SharedSpaceKeyTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceKeyTable>? orderByList,
    SharedSpaceKeyInclude? include,
  }) {
    return SharedSpaceKeyIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(SharedSpaceKey.t),
      orderByList: orderByList?.call(SharedSpaceKey.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _SharedSpaceKeyImpl extends SharedSpaceKey {
  _SharedSpaceKeyImpl({
    _is.UuidValue? id,
    required _is.UuidValue sharedSpaceId,
    required String keyId,
    required _is.UuidValue recipientId,
    required _idt.ByteData sealedKey,
    required _is.UuidValue sealedBy,
    required DateTime createdAt,
  }) : super._(
         id: id,
         sharedSpaceId: sharedSpaceId,
         keyId: keyId,
         recipientId: recipientId,
         sealedKey: sealedKey,
         sealedBy: sealedBy,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [SharedSpaceKey]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  SharedSpaceKey copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    _is.UuidValue? sharedSpaceId,
    String? keyId,
    _is.UuidValue? recipientId,
    _idt.ByteData? sealedKey,
    _is.UuidValue? sealedBy,
    DateTime? createdAt,
  }) {
    return SharedSpaceKey(
      id: id is _is.UndefinedSentinel ? this.id : id,
      sharedSpaceId: sharedSpaceId ?? this.sharedSpaceId,
      keyId: keyId ?? this.keyId,
      recipientId: recipientId ?? this.recipientId,
      sealedKey: sealedKey ?? this.sealedKey.clone(),
      sealedBy: sealedBy ?? this.sealedBy,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class SharedSpaceKeyUpdateTable extends _is.UpdateTable<SharedSpaceKeyTable> {
  SharedSpaceKeyUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> sharedSpaceId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.sharedSpaceId,
    value,
  );

  _is.ColumnValue<String, String> keyId(String value) => _is.ColumnValue(
    table.keyId,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> recipientId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.recipientId,
    value,
  );

  _is.ColumnValue<_idt.ByteData, _idt.ByteData> sealedKey(
    _idt.ByteData value,
  ) => _is.ColumnValue(
    table.sealedKey,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> sealedBy(_is.UuidValue value) =>
      _is.ColumnValue(
        table.sealedBy,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class SharedSpaceKeyTable extends _is.Table<_is.UuidValue?> {
  SharedSpaceKeyTable({super.tableRelation})
    : super(tableName: 'shared_space_key') {
    updateTable = SharedSpaceKeyUpdateTable(this);
    sharedSpaceId = _is.ColumnUuid(
      'sharedSpaceId',
      this,
    );
    keyId = _is.ColumnString(
      'keyId',
      this,
    );
    recipientId = _is.ColumnUuid(
      'recipientId',
      this,
    );
    sealedKey = _is.ColumnByteData(
      'sealedKey',
      this,
    );
    sealedBy = _is.ColumnUuid(
      'sealedBy',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
    );
  }

  late final SharedSpaceKeyUpdateTable updateTable;

  late final _is.ColumnUuid sharedSpaceId;

  /// The key's ID, which the rows it seals name in their `keyId`.
  late final _is.ColumnString keyId;

  /// Whom it is sealed to: the register's account ID.
  late final _is.ColumnUuid recipientId;

  /// The sealer's signature, then the sealed box.
  late final _is.ColumnByteData sealedKey;

  /// Who sealed it: the register's account ID, whose signing key checks it.
  late final _is.ColumnUuid sealedBy;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    sharedSpaceId,
    keyId,
    recipientId,
    sealedKey,
    sealedBy,
    createdAt,
  ];
}

class SharedSpaceKeyInclude extends _is.IncludeObject {
  SharedSpaceKeyInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<_is.UuidValue?> get table => SharedSpaceKey.t;
}

class SharedSpaceKeyIncludeList extends _is.IncludeList {
  SharedSpaceKeyIncludeList._({
    _is.WhereExpressionBuilder<SharedSpaceKeyTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(SharedSpaceKey.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => SharedSpaceKey.t;
}

class SharedSpaceKeyRepository {
  const SharedSpaceKeyRepository._();

  /// Returns a list of [SharedSpaceKey]s matching the given query parameters.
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
  Future<List<SharedSpaceKey>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SharedSpaceKeyTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SharedSpaceKeyTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceKeyTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<SharedSpaceKey>(
      where: where?.call(SharedSpaceKey.t),
      orderBy: orderBy?.call(SharedSpaceKey.t),
      orderByList: orderByList?.call(SharedSpaceKey.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [SharedSpaceKey]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `SharedSpaceKey.t`.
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
  _ida.Stream<List<SharedSpaceKey>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SharedSpaceKeyTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SharedSpaceKeyTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceKeyTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<SharedSpaceKey>(
      where: where?.call(SharedSpaceKey.t),
      orderBy: orderBy?.call(SharedSpaceKey.t),
      orderByList: orderByList?.call(SharedSpaceKey.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [SharedSpaceKey] matching the given query parameters.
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
  Future<SharedSpaceKey?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SharedSpaceKeyTable>? where,
    int? offset,
    _is.OrderByBuilder<SharedSpaceKeyTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceKeyTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<SharedSpaceKey>(
      where: where?.call(SharedSpaceKey.t),
      orderBy: orderBy?.call(SharedSpaceKey.t),
      orderByList: orderByList?.call(SharedSpaceKey.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [SharedSpaceKey] by its [id] or null if no such row exists.
  Future<SharedSpaceKey?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<SharedSpaceKey>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [SharedSpaceKey]s in the list and returns the inserted rows.
  ///
  /// The returned [SharedSpaceKey]s will have their `id` fields set.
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
  Future<List<SharedSpaceKey>> insert(
    _is.DatabaseSession session,
    List<SharedSpaceKey> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<SharedSpaceKey>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [SharedSpaceKey] and returns the inserted row.
  ///
  /// The returned [SharedSpaceKey] will have its `id` field set.
  Future<SharedSpaceKey> insertRow(
    _is.DatabaseSession session,
    SharedSpaceKey row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<SharedSpaceKey>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [SharedSpaceKey]s in the list and returns the resulting rows.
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
  /// The returned [SharedSpaceKey]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SharedSpaceKey>> upsert(
    _is.DatabaseSession session,
    List<SharedSpaceKey> rows, {
    required _is.ColumnSelections<SharedSpaceKeyTable> conflictColumns,
    _is.ColumnSelections<SharedSpaceKeyTable>? updateColumns,
    _is.WhereExpressionBuilder<SharedSpaceKeyTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<SharedSpaceKey>(
      rows,
      conflictColumns: conflictColumns(SharedSpaceKey.t),
      updateColumns: updateColumns?.call(SharedSpaceKey.t),
      updateWhere: updateWhere?.call(SharedSpaceKey.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [SharedSpaceKey] and returns the resulting row.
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
  /// The returned [SharedSpaceKey] will have its `id` field set.
  Future<SharedSpaceKey?> upsertRow(
    _is.DatabaseSession session,
    SharedSpaceKey row, {
    required _is.ColumnSelections<SharedSpaceKeyTable> conflictColumns,
    _is.ColumnSelections<SharedSpaceKeyTable>? updateColumns,
    _is.WhereExpressionBuilder<SharedSpaceKeyTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<SharedSpaceKey>(
      row,
      conflictColumns: conflictColumns(SharedSpaceKey.t),
      updateColumns: updateColumns?.call(SharedSpaceKey.t),
      updateWhere: updateWhere?.call(SharedSpaceKey.t),
      transaction: transaction,
    );
  }

  /// Updates all [SharedSpaceKey]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SharedSpaceKey>> update(
    _is.DatabaseSession session,
    List<SharedSpaceKey> rows, {
    _is.ColumnSelections<SharedSpaceKeyTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<SharedSpaceKey>(
      rows,
      columns: columns?.call(SharedSpaceKey.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [SharedSpaceKey]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<SharedSpaceKey> updateRow(
    _is.DatabaseSession session,
    SharedSpaceKey row, {
    _is.ColumnSelections<SharedSpaceKeyTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<SharedSpaceKey>(
      row,
      columns: columns?.call(SharedSpaceKey.t),
      transaction: transaction,
    );
  }

  /// Updates a single [SharedSpaceKey] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<SharedSpaceKey?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<SharedSpaceKeyUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<SharedSpaceKey>(
      id,
      columnValues: columnValues(SharedSpaceKey.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [SharedSpaceKey]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SharedSpaceKey>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<SharedSpaceKeyUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<SharedSpaceKeyTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SharedSpaceKeyTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceKeyTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<SharedSpaceKey>(
      columnValues: columnValues(SharedSpaceKey.t.updateTable),
      where: where(SharedSpaceKey.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(SharedSpaceKey.t),
      orderByList: orderByList?.call(SharedSpaceKey.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [SharedSpaceKey]s in the list and returns the deleted rows.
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
  Future<List<SharedSpaceKey>> delete(
    _is.DatabaseSession session,
    List<SharedSpaceKey> rows, {
    _is.OrderByBuilder<SharedSpaceKeyTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceKeyTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<SharedSpaceKey>(
      rows,
      orderBy: orderBy?.call(SharedSpaceKey.t),
      orderByList: orderByList?.call(SharedSpaceKey.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [SharedSpaceKey].
  Future<SharedSpaceKey> deleteRow(
    _is.DatabaseSession session,
    SharedSpaceKey row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<SharedSpaceKey>(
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
  Future<List<SharedSpaceKey>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<SharedSpaceKeyTable> where,
    _is.OrderByBuilder<SharedSpaceKeyTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceKeyTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<SharedSpaceKey>(
      where: where(SharedSpaceKey.t),
      orderBy: orderBy?.call(SharedSpaceKey.t),
      orderByList: orderByList?.call(SharedSpaceKey.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SharedSpaceKeyTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<SharedSpaceKey>(
      where: where?.call(SharedSpaceKey.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [SharedSpaceKey] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<SharedSpaceKeyTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<SharedSpaceKey>(
      where: where(SharedSpaceKey.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
