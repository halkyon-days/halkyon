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

import '../push/push_transport.dart' as _iuvw6d9a;

/// Where a signed-in device is woken to sync (Halkyon's ADR 0054, D7): the
/// address its UnifiedPush distributor gave it, and the keys a push is
/// encrypted to (RFC 8291). One per server-side session, so a device's
/// own sync names it and is not pushed to; it goes with the session, by
/// the hourly pruning, with the person, or once the distributor answers
/// that it is gone for good (HTTP 404 or 410).
abstract class PushAddress
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  PushAddress._({
    this.id,
    required this.sessionId,
    required this.authUserId,
    required this.transport,
    required this.address,
    required this.p256dh,
    required this.auth,
    required this.updatedAt,
    this.pushedAt,
  });

  factory PushAddress({
    _is.UuidValue? id,
    required _is.UuidValue sessionId,
    required _is.UuidValue authUserId,
    required _iuvw6d9a.PushTransport transport,
    required String address,
    required _idt.ByteData p256dh,
    required _idt.ByteData auth,
    required DateTime updatedAt,
    DateTime? pushedAt,
  }) = _PushAddressImpl;

  factory PushAddress.fromJson(Map<String, dynamic> jsonSerialization) {
    return PushAddress(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      sessionId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['sessionId'],
      ),
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      transport: _iuvw6d9a.PushTransport.fromJson(
        (jsonSerialization['transport'] as String),
      ),
      address: jsonSerialization['address'] as String,
      p256dh: _is.ByteDataJsonExtension.fromJson(jsonSerialization['p256dh']),
      auth: _is.ByteDataJsonExtension.fromJson(jsonSerialization['auth']),
      updatedAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['updatedAt'],
      ),
      pushedAt: jsonSerialization['pushedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['pushedAt']),
    );
  }

  static final t = PushAddressTable();

  static const db = PushAddressRepository._();

  @override
  _is.UuidValue? id;

  /// The server-side session's ID (its `authId`).
  _is.UuidValue sessionId;

  /// Its person (deleted with them, `deletePerson`).
  _is.UuidValue authUserId;

  /// How it is pushed to: `webPush` alone yet (D3).
  _iuvw6d9a.PushTransport transport;

  /// The distributor's https URL (D10).
  String address;

  /// The device's P-256 public key, uncompressed (65 bytes).
  _idt.ByteData p256dh;

  /// The device's authentication secret (16 bytes).
  _idt.ByteData auth;

  DateTime updatedAt;

  /// When it was last pushed to: one push a minute at most (D2).
  DateTime? pushedAt;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [PushAddress]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  PushAddress copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    _is.UuidValue? sessionId,
    _is.UuidValue? authUserId,
    _iuvw6d9a.PushTransport? transport,
    String? address,
    _idt.ByteData? p256dh,
    _idt.ByteData? auth,
    DateTime? updatedAt,
    DateTime? pushedAt = const _is.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.PushAddress',
      if (id != null) 'id': id?.toJson(),
      'sessionId': sessionId.toJson(),
      'authUserId': authUserId.toJson(),
      'transport': transport.toJson(),
      'address': address,
      'p256dh': p256dh.toJson(),
      'auth': auth.toJson(),
      'updatedAt': updatedAt.toJson(),
      if (pushedAt != null) 'pushedAt': pushedAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static PushAddressInclude include() {
    return PushAddressInclude._();
  }

  static PushAddressIncludeList includeList({
    _is.WhereExpressionBuilder<PushAddressTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PushAddressTable>? orderBy,
    _is.OrderByListBuilder<PushAddressTable>? orderByList,
    PushAddressInclude? include,
  }) {
    return PushAddressIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(PushAddress.t),
      orderByList: orderByList?.call(PushAddress.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _PushAddressImpl extends PushAddress {
  _PushAddressImpl({
    _is.UuidValue? id,
    required _is.UuidValue sessionId,
    required _is.UuidValue authUserId,
    required _iuvw6d9a.PushTransport transport,
    required String address,
    required _idt.ByteData p256dh,
    required _idt.ByteData auth,
    required DateTime updatedAt,
    DateTime? pushedAt,
  }) : super._(
         id: id,
         sessionId: sessionId,
         authUserId: authUserId,
         transport: transport,
         address: address,
         p256dh: p256dh,
         auth: auth,
         updatedAt: updatedAt,
         pushedAt: pushedAt,
       );

  /// Returns a shallow copy of this [PushAddress]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  PushAddress copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    _is.UuidValue? sessionId,
    _is.UuidValue? authUserId,
    _iuvw6d9a.PushTransport? transport,
    String? address,
    _idt.ByteData? p256dh,
    _idt.ByteData? auth,
    DateTime? updatedAt,
    DateTime? pushedAt = const _is.$UndefinedDateTime(),
  }) {
    return PushAddress(
      id: id is _is.UndefinedSentinel ? this.id : id,
      sessionId: sessionId ?? this.sessionId,
      authUserId: authUserId ?? this.authUserId,
      transport: transport ?? this.transport,
      address: address ?? this.address,
      p256dh: p256dh ?? this.p256dh.clone(),
      auth: auth ?? this.auth.clone(),
      updatedAt: updatedAt ?? this.updatedAt,
      pushedAt: pushedAt is _is.UndefinedSentinel ? this.pushedAt : pushedAt,
    );
  }
}

class PushAddressUpdateTable extends _is.UpdateTable<PushAddressTable> {
  PushAddressUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> sessionId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.sessionId,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<_iuvw6d9a.PushTransport, _iuvw6d9a.PushTransport> transport(
    _iuvw6d9a.PushTransport value,
  ) => _is.ColumnValue(
    table.transport,
    value,
  );

  _is.ColumnValue<String, String> address(String value) => _is.ColumnValue(
    table.address,
    value,
  );

  _is.ColumnValue<_idt.ByteData, _idt.ByteData> p256dh(_idt.ByteData value) =>
      _is.ColumnValue(
        table.p256dh,
        value,
      );

  _is.ColumnValue<_idt.ByteData, _idt.ByteData> auth(_idt.ByteData value) =>
      _is.ColumnValue(
        table.auth,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> updatedAt(DateTime value) =>
      _is.ColumnValue(
        table.updatedAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> pushedAt(DateTime? value) =>
      _is.ColumnValue(
        table.pushedAt,
        value,
      );
}

class PushAddressTable extends _is.Table<_is.UuidValue?> {
  PushAddressTable({super.tableRelation}) : super(tableName: 'push_address') {
    updateTable = PushAddressUpdateTable(this);
    sessionId = _is.ColumnUuid(
      'sessionId',
      this,
    );
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    transport = _is.ColumnEnum(
      'transport',
      this,
      _is.EnumSerialization.byName,
    );
    address = _is.ColumnString(
      'address',
      this,
    );
    p256dh = _is.ColumnByteData(
      'p256dh',
      this,
    );
    auth = _is.ColumnByteData(
      'auth',
      this,
    );
    updatedAt = _is.ColumnDateTime(
      'updatedAt',
      this,
    );
    pushedAt = _is.ColumnDateTime(
      'pushedAt',
      this,
    );
  }

  late final PushAddressUpdateTable updateTable;

  /// The server-side session's ID (its `authId`).
  late final _is.ColumnUuid sessionId;

  /// Its person (deleted with them, `deletePerson`).
  late final _is.ColumnUuid authUserId;

  /// How it is pushed to: `webPush` alone yet (D3).
  late final _is.ColumnEnum<_iuvw6d9a.PushTransport> transport;

  /// The distributor's https URL (D10).
  late final _is.ColumnString address;

  /// The device's P-256 public key, uncompressed (65 bytes).
  late final _is.ColumnByteData p256dh;

  /// The device's authentication secret (16 bytes).
  late final _is.ColumnByteData auth;

  late final _is.ColumnDateTime updatedAt;

  /// When it was last pushed to: one push a minute at most (D2).
  late final _is.ColumnDateTime pushedAt;

  @override
  List<_is.Column> get columns => [
    id,
    sessionId,
    authUserId,
    transport,
    address,
    p256dh,
    auth,
    updatedAt,
    pushedAt,
  ];
}

class PushAddressInclude extends _is.IncludeObject {
  PushAddressInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<_is.UuidValue?> get table => PushAddress.t;
}

class PushAddressIncludeList extends _is.IncludeList {
  PushAddressIncludeList._({
    _is.WhereExpressionBuilder<PushAddressTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(PushAddress.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => PushAddress.t;
}

class PushAddressRepository {
  const PushAddressRepository._();

  /// Returns a list of [PushAddress]s matching the given query parameters.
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
  Future<List<PushAddress>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PushAddressTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PushAddressTable>? orderBy,
    _is.OrderByListBuilder<PushAddressTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<PushAddress>(
      where: where?.call(PushAddress.t),
      orderBy: orderBy?.call(PushAddress.t),
      orderByList: orderByList?.call(PushAddress.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [PushAddress]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `PushAddress.t`.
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
  _ida.Stream<List<PushAddress>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PushAddressTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PushAddressTable>? orderBy,
    _is.OrderByListBuilder<PushAddressTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<PushAddress>(
      where: where?.call(PushAddress.t),
      orderBy: orderBy?.call(PushAddress.t),
      orderByList: orderByList?.call(PushAddress.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [PushAddress] matching the given query parameters.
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
  Future<PushAddress?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PushAddressTable>? where,
    int? offset,
    _is.OrderByBuilder<PushAddressTable>? orderBy,
    _is.OrderByListBuilder<PushAddressTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<PushAddress>(
      where: where?.call(PushAddress.t),
      orderBy: orderBy?.call(PushAddress.t),
      orderByList: orderByList?.call(PushAddress.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [PushAddress] by its [id] or null if no such row exists.
  Future<PushAddress?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<PushAddress>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [PushAddress]s in the list and returns the inserted rows.
  ///
  /// The returned [PushAddress]s will have their `id` fields set.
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
  Future<List<PushAddress>> insert(
    _is.DatabaseSession session,
    List<PushAddress> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<PushAddress>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [PushAddress] and returns the inserted row.
  ///
  /// The returned [PushAddress] will have its `id` field set.
  Future<PushAddress> insertRow(
    _is.DatabaseSession session,
    PushAddress row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<PushAddress>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [PushAddress]s in the list and returns the resulting rows.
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
  /// The returned [PushAddress]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PushAddress>> upsert(
    _is.DatabaseSession session,
    List<PushAddress> rows, {
    required _is.ColumnSelections<PushAddressTable> conflictColumns,
    _is.ColumnSelections<PushAddressTable>? updateColumns,
    _is.WhereExpressionBuilder<PushAddressTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<PushAddress>(
      rows,
      conflictColumns: conflictColumns(PushAddress.t),
      updateColumns: updateColumns?.call(PushAddress.t),
      updateWhere: updateWhere?.call(PushAddress.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [PushAddress] and returns the resulting row.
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
  /// The returned [PushAddress] will have its `id` field set.
  Future<PushAddress?> upsertRow(
    _is.DatabaseSession session,
    PushAddress row, {
    required _is.ColumnSelections<PushAddressTable> conflictColumns,
    _is.ColumnSelections<PushAddressTable>? updateColumns,
    _is.WhereExpressionBuilder<PushAddressTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<PushAddress>(
      row,
      conflictColumns: conflictColumns(PushAddress.t),
      updateColumns: updateColumns?.call(PushAddress.t),
      updateWhere: updateWhere?.call(PushAddress.t),
      transaction: transaction,
    );
  }

  /// Updates all [PushAddress]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PushAddress>> update(
    _is.DatabaseSession session,
    List<PushAddress> rows, {
    _is.ColumnSelections<PushAddressTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<PushAddress>(
      rows,
      columns: columns?.call(PushAddress.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [PushAddress]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<PushAddress> updateRow(
    _is.DatabaseSession session,
    PushAddress row, {
    _is.ColumnSelections<PushAddressTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<PushAddress>(
      row,
      columns: columns?.call(PushAddress.t),
      transaction: transaction,
    );
  }

  /// Updates a single [PushAddress] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<PushAddress?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<PushAddressUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<PushAddress>(
      id,
      columnValues: columnValues(PushAddress.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [PushAddress]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PushAddress>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<PushAddressUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<PushAddressTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PushAddressTable>? orderBy,
    _is.OrderByListBuilder<PushAddressTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<PushAddress>(
      columnValues: columnValues(PushAddress.t.updateTable),
      where: where(PushAddress.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(PushAddress.t),
      orderByList: orderByList?.call(PushAddress.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [PushAddress]s in the list and returns the deleted rows.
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
  Future<List<PushAddress>> delete(
    _is.DatabaseSession session,
    List<PushAddress> rows, {
    _is.OrderByBuilder<PushAddressTable>? orderBy,
    _is.OrderByListBuilder<PushAddressTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<PushAddress>(
      rows,
      orderBy: orderBy?.call(PushAddress.t),
      orderByList: orderByList?.call(PushAddress.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [PushAddress].
  Future<PushAddress> deleteRow(
    _is.DatabaseSession session,
    PushAddress row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<PushAddress>(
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
  Future<List<PushAddress>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<PushAddressTable> where,
    _is.OrderByBuilder<PushAddressTable>? orderBy,
    _is.OrderByListBuilder<PushAddressTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<PushAddress>(
      where: where(PushAddress.t),
      orderBy: orderBy?.call(PushAddress.t),
      orderByList: orderByList?.call(PushAddress.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PushAddressTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<PushAddress>(
      where: where?.call(PushAddress.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [PushAddress] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<PushAddressTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<PushAddress>(
      where: where(PushAddress.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
