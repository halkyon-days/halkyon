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

/// A step a device began with a passkey and must finish within five minutes,
/// once (ADR 0077): signing in, naming no account, or making a passkey for
/// the signed-in account.
abstract class PasskeyCeremony
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  PasskeyCeremony._({
    this.id,
    this.authUserId,
    required this.relyingParty,
    required this.challenge,
    required this.createdAt,
  });

  factory PasskeyCeremony({
    _is.UuidValue? id,
    _is.UuidValue? authUserId,
    required String relyingParty,
    required _idt.ByteData challenge,
    required DateTime createdAt,
  }) = _PasskeyCeremonyImpl;

  factory PasskeyCeremony.fromJson(Map<String, dynamic> jsonSerialization) {
    return PasskeyCeremony(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      authUserId: jsonSerialization['authUserId'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(
              jsonSerialization['authUserId'],
            ),
      relyingParty: jsonSerialization['relyingParty'] as String,
      challenge: _is.ByteDataJsonExtension.fromJson(
        jsonSerialization['challenge'],
      ),
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
    );
  }

  static final t = PasskeyCeremonyTable();

  static const db = PasskeyCeremonyRepository._();

  @override
  _is.UuidValue? id;

  /// The account a passkey is made for; null for a sign-in.
  _is.UuidValue? authUserId;

  /// The host it was begun on, the only one it is finished on.
  String relyingParty;

  /// What the passkey signs: 32 random bytes.
  _idt.ByteData challenge;

  DateTime createdAt;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [PasskeyCeremony]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  PasskeyCeremony copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    _is.UuidValue? authUserId = const _is.$UndefinedUuidValue(),
    String? relyingParty,
    _idt.ByteData? challenge,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.PasskeyCeremony',
      if (id != null) 'id': id?.toJson(),
      if (authUserId != null) 'authUserId': authUserId?.toJson(),
      'relyingParty': relyingParty,
      'challenge': challenge.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static PasskeyCeremonyInclude include() {
    return PasskeyCeremonyInclude._();
  }

  static PasskeyCeremonyIncludeList includeList({
    _is.WhereExpressionBuilder<PasskeyCeremonyTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PasskeyCeremonyTable>? orderBy,
    _is.OrderByListBuilder<PasskeyCeremonyTable>? orderByList,
    PasskeyCeremonyInclude? include,
  }) {
    return PasskeyCeremonyIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(PasskeyCeremony.t),
      orderByList: orderByList?.call(PasskeyCeremony.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _PasskeyCeremonyImpl extends PasskeyCeremony {
  _PasskeyCeremonyImpl({
    _is.UuidValue? id,
    _is.UuidValue? authUserId,
    required String relyingParty,
    required _idt.ByteData challenge,
    required DateTime createdAt,
  }) : super._(
         id: id,
         authUserId: authUserId,
         relyingParty: relyingParty,
         challenge: challenge,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [PasskeyCeremony]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  PasskeyCeremony copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    _is.UuidValue? authUserId = const _is.$UndefinedUuidValue(),
    String? relyingParty,
    _idt.ByteData? challenge,
    DateTime? createdAt,
  }) {
    return PasskeyCeremony(
      id: id is _is.UndefinedSentinel ? this.id : id,
      authUserId: authUserId is _is.UndefinedSentinel
          ? this.authUserId
          : authUserId,
      relyingParty: relyingParty ?? this.relyingParty,
      challenge: challenge ?? this.challenge.clone(),
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class PasskeyCeremonyUpdateTable extends _is.UpdateTable<PasskeyCeremonyTable> {
  PasskeyCeremonyUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue? value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<String, String> relyingParty(String value) => _is.ColumnValue(
    table.relyingParty,
    value,
  );

  _is.ColumnValue<_idt.ByteData, _idt.ByteData> challenge(
    _idt.ByteData value,
  ) => _is.ColumnValue(
    table.challenge,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class PasskeyCeremonyTable extends _is.Table<_is.UuidValue?> {
  PasskeyCeremonyTable({super.tableRelation})
    : super(tableName: 'passkey_ceremony') {
    updateTable = PasskeyCeremonyUpdateTable(this);
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    relyingParty = _is.ColumnString(
      'relyingParty',
      this,
    );
    challenge = _is.ColumnByteData(
      'challenge',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
    );
  }

  late final PasskeyCeremonyUpdateTable updateTable;

  /// The account a passkey is made for; null for a sign-in.
  late final _is.ColumnUuid authUserId;

  /// The host it was begun on, the only one it is finished on.
  late final _is.ColumnString relyingParty;

  /// What the passkey signs: 32 random bytes.
  late final _is.ColumnByteData challenge;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    authUserId,
    relyingParty,
    challenge,
    createdAt,
  ];
}

class PasskeyCeremonyInclude extends _is.IncludeObject {
  PasskeyCeremonyInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<_is.UuidValue?> get table => PasskeyCeremony.t;
}

class PasskeyCeremonyIncludeList extends _is.IncludeList {
  PasskeyCeremonyIncludeList._({
    _is.WhereExpressionBuilder<PasskeyCeremonyTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(PasskeyCeremony.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => PasskeyCeremony.t;
}

class PasskeyCeremonyRepository {
  const PasskeyCeremonyRepository._();

  /// Returns a list of [PasskeyCeremony]s matching the given query parameters.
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
  Future<List<PasskeyCeremony>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PasskeyCeremonyTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PasskeyCeremonyTable>? orderBy,
    _is.OrderByListBuilder<PasskeyCeremonyTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<PasskeyCeremony>(
      where: where?.call(PasskeyCeremony.t),
      orderBy: orderBy?.call(PasskeyCeremony.t),
      orderByList: orderByList?.call(PasskeyCeremony.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [PasskeyCeremony]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `PasskeyCeremony.t`.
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
  _ida.Stream<List<PasskeyCeremony>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PasskeyCeremonyTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PasskeyCeremonyTable>? orderBy,
    _is.OrderByListBuilder<PasskeyCeremonyTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<PasskeyCeremony>(
      where: where?.call(PasskeyCeremony.t),
      orderBy: orderBy?.call(PasskeyCeremony.t),
      orderByList: orderByList?.call(PasskeyCeremony.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [PasskeyCeremony] matching the given query parameters.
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
  Future<PasskeyCeremony?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PasskeyCeremonyTable>? where,
    int? offset,
    _is.OrderByBuilder<PasskeyCeremonyTable>? orderBy,
    _is.OrderByListBuilder<PasskeyCeremonyTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<PasskeyCeremony>(
      where: where?.call(PasskeyCeremony.t),
      orderBy: orderBy?.call(PasskeyCeremony.t),
      orderByList: orderByList?.call(PasskeyCeremony.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [PasskeyCeremony] by its [id] or null if no such row exists.
  Future<PasskeyCeremony?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<PasskeyCeremony>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [PasskeyCeremony]s in the list and returns the inserted rows.
  ///
  /// The returned [PasskeyCeremony]s will have their `id` fields set.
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
  Future<List<PasskeyCeremony>> insert(
    _is.DatabaseSession session,
    List<PasskeyCeremony> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<PasskeyCeremony>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [PasskeyCeremony] and returns the inserted row.
  ///
  /// The returned [PasskeyCeremony] will have its `id` field set.
  Future<PasskeyCeremony> insertRow(
    _is.DatabaseSession session,
    PasskeyCeremony row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<PasskeyCeremony>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [PasskeyCeremony]s in the list and returns the resulting rows.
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
  /// The returned [PasskeyCeremony]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PasskeyCeremony>> upsert(
    _is.DatabaseSession session,
    List<PasskeyCeremony> rows, {
    required _is.ColumnSelections<PasskeyCeremonyTable> conflictColumns,
    _is.ColumnSelections<PasskeyCeremonyTable>? updateColumns,
    _is.WhereExpressionBuilder<PasskeyCeremonyTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<PasskeyCeremony>(
      rows,
      conflictColumns: conflictColumns(PasskeyCeremony.t),
      updateColumns: updateColumns?.call(PasskeyCeremony.t),
      updateWhere: updateWhere?.call(PasskeyCeremony.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [PasskeyCeremony] and returns the resulting row.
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
  /// The returned [PasskeyCeremony] will have its `id` field set.
  Future<PasskeyCeremony?> upsertRow(
    _is.DatabaseSession session,
    PasskeyCeremony row, {
    required _is.ColumnSelections<PasskeyCeremonyTable> conflictColumns,
    _is.ColumnSelections<PasskeyCeremonyTable>? updateColumns,
    _is.WhereExpressionBuilder<PasskeyCeremonyTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<PasskeyCeremony>(
      row,
      conflictColumns: conflictColumns(PasskeyCeremony.t),
      updateColumns: updateColumns?.call(PasskeyCeremony.t),
      updateWhere: updateWhere?.call(PasskeyCeremony.t),
      transaction: transaction,
    );
  }

  /// Updates all [PasskeyCeremony]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PasskeyCeremony>> update(
    _is.DatabaseSession session,
    List<PasskeyCeremony> rows, {
    _is.ColumnSelections<PasskeyCeremonyTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<PasskeyCeremony>(
      rows,
      columns: columns?.call(PasskeyCeremony.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [PasskeyCeremony]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<PasskeyCeremony> updateRow(
    _is.DatabaseSession session,
    PasskeyCeremony row, {
    _is.ColumnSelections<PasskeyCeremonyTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<PasskeyCeremony>(
      row,
      columns: columns?.call(PasskeyCeremony.t),
      transaction: transaction,
    );
  }

  /// Updates a single [PasskeyCeremony] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<PasskeyCeremony?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<PasskeyCeremonyUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<PasskeyCeremony>(
      id,
      columnValues: columnValues(PasskeyCeremony.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [PasskeyCeremony]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PasskeyCeremony>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<PasskeyCeremonyUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<PasskeyCeremonyTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PasskeyCeremonyTable>? orderBy,
    _is.OrderByListBuilder<PasskeyCeremonyTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<PasskeyCeremony>(
      columnValues: columnValues(PasskeyCeremony.t.updateTable),
      where: where(PasskeyCeremony.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(PasskeyCeremony.t),
      orderByList: orderByList?.call(PasskeyCeremony.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [PasskeyCeremony]s in the list and returns the deleted rows.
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
  Future<List<PasskeyCeremony>> delete(
    _is.DatabaseSession session,
    List<PasskeyCeremony> rows, {
    _is.OrderByBuilder<PasskeyCeremonyTable>? orderBy,
    _is.OrderByListBuilder<PasskeyCeremonyTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<PasskeyCeremony>(
      rows,
      orderBy: orderBy?.call(PasskeyCeremony.t),
      orderByList: orderByList?.call(PasskeyCeremony.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [PasskeyCeremony].
  Future<PasskeyCeremony> deleteRow(
    _is.DatabaseSession session,
    PasskeyCeremony row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<PasskeyCeremony>(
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
  Future<List<PasskeyCeremony>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<PasskeyCeremonyTable> where,
    _is.OrderByBuilder<PasskeyCeremonyTable>? orderBy,
    _is.OrderByListBuilder<PasskeyCeremonyTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<PasskeyCeremony>(
      where: where(PasskeyCeremony.t),
      orderBy: orderBy?.call(PasskeyCeremony.t),
      orderByList: orderByList?.call(PasskeyCeremony.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PasskeyCeremonyTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<PasskeyCeremony>(
      where: where?.call(PasskeyCeremony.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [PasskeyCeremony] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<PasskeyCeremonyTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<PasskeyCeremony>(
      where: where(PasskeyCeremony.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
