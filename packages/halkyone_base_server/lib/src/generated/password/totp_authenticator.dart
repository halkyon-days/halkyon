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

/// An authenticator app an account's TOTP codes come from (ADR 0017): its
/// secret, encrypted with the instance's `totpKey` (XChaCha20-Poly1305, bound
/// to this row's account and ID), and the step of the last code it gave that
/// was accepted, so no code passes twice. An account may have several; one
/// confirmed with a code is what makes it usable.
abstract class TotpAuthenticator
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  TotpAuthenticator._({
    this.id,
    required this.authUserId,
    required this.name,
    required this.secret,
    this.confirmedAt,
    this.lastStep,
    required this.createdAt,
  });

  factory TotpAuthenticator({
    _is.UuidValue? id,
    required _is.UuidValue authUserId,
    required String name,
    required _idt.ByteData secret,
    DateTime? confirmedAt,
    int? lastStep,
    required DateTime createdAt,
  }) = _TotpAuthenticatorImpl;

  factory TotpAuthenticator.fromJson(Map<String, dynamic> jsonSerialization) {
    return TotpAuthenticator(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      name: jsonSerialization['name'] as String,
      secret: _is.ByteDataJsonExtension.fromJson(jsonSerialization['secret']),
      confirmedAt: jsonSerialization['confirmedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(
              jsonSerialization['confirmedAt'],
            ),
      lastStep: jsonSerialization['lastStep'] as int?,
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
    );
  }

  static final t = TotpAuthenticatorTable();

  static const db = TotpAuthenticatorRepository._();

  @override
  _is.UuidValue? id;

  /// The account: its person's ID (deleted with them, `deletePerson`).
  _is.UuidValue authUserId;

  /// What the person calls it ("Phone").
  String name;

  /// The secret: version (1 byte), nonce (24), cipher text with its tag.
  _idt.ByteData secret;

  /// When a code from it was first accepted; null until then.
  DateTime? confirmedAt;

  /// The TOTP step of the last code from it that was accepted.
  int? lastStep;

  DateTime createdAt;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [TotpAuthenticator]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  TotpAuthenticator copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    _is.UuidValue? authUserId,
    String? name,
    _idt.ByteData? secret,
    DateTime? confirmedAt = const _is.$UndefinedDateTime(),
    int? lastStep,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.TotpAuthenticator',
      if (id != null) 'id': id?.toJson(),
      'authUserId': authUserId.toJson(),
      'name': name,
      'secret': secret.toJson(),
      if (confirmedAt != null) 'confirmedAt': confirmedAt?.toJson(),
      if (lastStep != null) 'lastStep': lastStep,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static TotpAuthenticatorInclude include() {
    return TotpAuthenticatorInclude._();
  }

  static TotpAuthenticatorIncludeList includeList({
    _is.WhereExpressionBuilder<TotpAuthenticatorTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<TotpAuthenticatorTable>? orderBy,
    _is.OrderByListBuilder<TotpAuthenticatorTable>? orderByList,
    TotpAuthenticatorInclude? include,
  }) {
    return TotpAuthenticatorIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(TotpAuthenticator.t),
      orderByList: orderByList?.call(TotpAuthenticator.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _TotpAuthenticatorImpl extends TotpAuthenticator {
  _TotpAuthenticatorImpl({
    _is.UuidValue? id,
    required _is.UuidValue authUserId,
    required String name,
    required _idt.ByteData secret,
    DateTime? confirmedAt,
    int? lastStep,
    required DateTime createdAt,
  }) : super._(
         id: id,
         authUserId: authUserId,
         name: name,
         secret: secret,
         confirmedAt: confirmedAt,
         lastStep: lastStep,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [TotpAuthenticator]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  TotpAuthenticator copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    _is.UuidValue? authUserId,
    String? name,
    _idt.ByteData? secret,
    DateTime? confirmedAt = const _is.$UndefinedDateTime(),
    Object? lastStep = _Undefined,
    DateTime? createdAt,
  }) {
    return TotpAuthenticator(
      id: id is _is.UndefinedSentinel ? this.id : id,
      authUserId: authUserId ?? this.authUserId,
      name: name ?? this.name,
      secret: secret ?? this.secret.clone(),
      confirmedAt: confirmedAt is _is.UndefinedSentinel
          ? this.confirmedAt
          : confirmedAt,
      lastStep: lastStep is int? ? lastStep : this.lastStep,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class TotpAuthenticatorUpdateTable
    extends _is.UpdateTable<TotpAuthenticatorTable> {
  TotpAuthenticatorUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<String, String> name(String value) => _is.ColumnValue(
    table.name,
    value,
  );

  _is.ColumnValue<_idt.ByteData, _idt.ByteData> secret(_idt.ByteData value) =>
      _is.ColumnValue(
        table.secret,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> confirmedAt(DateTime? value) =>
      _is.ColumnValue(
        table.confirmedAt,
        value,
      );

  _is.ColumnValue<int, int> lastStep(int? value) => _is.ColumnValue(
    table.lastStep,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class TotpAuthenticatorTable extends _is.Table<_is.UuidValue?> {
  TotpAuthenticatorTable({super.tableRelation})
    : super(tableName: 'totp_authenticator') {
    updateTable = TotpAuthenticatorUpdateTable(this);
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    name = _is.ColumnString(
      'name',
      this,
    );
    secret = _is.ColumnByteData(
      'secret',
      this,
    );
    confirmedAt = _is.ColumnDateTime(
      'confirmedAt',
      this,
    );
    lastStep = _is.ColumnInt(
      'lastStep',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
    );
  }

  late final TotpAuthenticatorUpdateTable updateTable;

  /// The account: its person's ID (deleted with them, `deletePerson`).
  late final _is.ColumnUuid authUserId;

  /// What the person calls it ("Phone").
  late final _is.ColumnString name;

  /// The secret: version (1 byte), nonce (24), cipher text with its tag.
  late final _is.ColumnByteData secret;

  /// When a code from it was first accepted; null until then.
  late final _is.ColumnDateTime confirmedAt;

  /// The TOTP step of the last code from it that was accepted.
  late final _is.ColumnInt lastStep;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    authUserId,
    name,
    secret,
    confirmedAt,
    lastStep,
    createdAt,
  ];
}

class TotpAuthenticatorInclude extends _is.IncludeObject {
  TotpAuthenticatorInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<_is.UuidValue?> get table => TotpAuthenticator.t;
}

class TotpAuthenticatorIncludeList extends _is.IncludeList {
  TotpAuthenticatorIncludeList._({
    _is.WhereExpressionBuilder<TotpAuthenticatorTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(TotpAuthenticator.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => TotpAuthenticator.t;
}

class TotpAuthenticatorRepository {
  const TotpAuthenticatorRepository._();

  /// Returns a list of [TotpAuthenticator]s matching the given query parameters.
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
  Future<List<TotpAuthenticator>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<TotpAuthenticatorTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<TotpAuthenticatorTable>? orderBy,
    _is.OrderByListBuilder<TotpAuthenticatorTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<TotpAuthenticator>(
      where: where?.call(TotpAuthenticator.t),
      orderBy: orderBy?.call(TotpAuthenticator.t),
      orderByList: orderByList?.call(TotpAuthenticator.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [TotpAuthenticator]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `TotpAuthenticator.t`.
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
  _ida.Stream<List<TotpAuthenticator>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<TotpAuthenticatorTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<TotpAuthenticatorTable>? orderBy,
    _is.OrderByListBuilder<TotpAuthenticatorTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<TotpAuthenticator>(
      where: where?.call(TotpAuthenticator.t),
      orderBy: orderBy?.call(TotpAuthenticator.t),
      orderByList: orderByList?.call(TotpAuthenticator.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [TotpAuthenticator] matching the given query parameters.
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
  Future<TotpAuthenticator?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<TotpAuthenticatorTable>? where,
    int? offset,
    _is.OrderByBuilder<TotpAuthenticatorTable>? orderBy,
    _is.OrderByListBuilder<TotpAuthenticatorTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<TotpAuthenticator>(
      where: where?.call(TotpAuthenticator.t),
      orderBy: orderBy?.call(TotpAuthenticator.t),
      orderByList: orderByList?.call(TotpAuthenticator.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [TotpAuthenticator] by its [id] or null if no such row exists.
  Future<TotpAuthenticator?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<TotpAuthenticator>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [TotpAuthenticator]s in the list and returns the inserted rows.
  ///
  /// The returned [TotpAuthenticator]s will have their `id` fields set.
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
  Future<List<TotpAuthenticator>> insert(
    _is.DatabaseSession session,
    List<TotpAuthenticator> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<TotpAuthenticator>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [TotpAuthenticator] and returns the inserted row.
  ///
  /// The returned [TotpAuthenticator] will have its `id` field set.
  Future<TotpAuthenticator> insertRow(
    _is.DatabaseSession session,
    TotpAuthenticator row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<TotpAuthenticator>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [TotpAuthenticator]s in the list and returns the resulting rows.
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
  /// The returned [TotpAuthenticator]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<TotpAuthenticator>> upsert(
    _is.DatabaseSession session,
    List<TotpAuthenticator> rows, {
    required _is.ColumnSelections<TotpAuthenticatorTable> conflictColumns,
    _is.ColumnSelections<TotpAuthenticatorTable>? updateColumns,
    _is.WhereExpressionBuilder<TotpAuthenticatorTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<TotpAuthenticator>(
      rows,
      conflictColumns: conflictColumns(TotpAuthenticator.t),
      updateColumns: updateColumns?.call(TotpAuthenticator.t),
      updateWhere: updateWhere?.call(TotpAuthenticator.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [TotpAuthenticator] and returns the resulting row.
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
  /// The returned [TotpAuthenticator] will have its `id` field set.
  Future<TotpAuthenticator?> upsertRow(
    _is.DatabaseSession session,
    TotpAuthenticator row, {
    required _is.ColumnSelections<TotpAuthenticatorTable> conflictColumns,
    _is.ColumnSelections<TotpAuthenticatorTable>? updateColumns,
    _is.WhereExpressionBuilder<TotpAuthenticatorTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<TotpAuthenticator>(
      row,
      conflictColumns: conflictColumns(TotpAuthenticator.t),
      updateColumns: updateColumns?.call(TotpAuthenticator.t),
      updateWhere: updateWhere?.call(TotpAuthenticator.t),
      transaction: transaction,
    );
  }

  /// Updates all [TotpAuthenticator]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<TotpAuthenticator>> update(
    _is.DatabaseSession session,
    List<TotpAuthenticator> rows, {
    _is.ColumnSelections<TotpAuthenticatorTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<TotpAuthenticator>(
      rows,
      columns: columns?.call(TotpAuthenticator.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [TotpAuthenticator]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<TotpAuthenticator> updateRow(
    _is.DatabaseSession session,
    TotpAuthenticator row, {
    _is.ColumnSelections<TotpAuthenticatorTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<TotpAuthenticator>(
      row,
      columns: columns?.call(TotpAuthenticator.t),
      transaction: transaction,
    );
  }

  /// Updates a single [TotpAuthenticator] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<TotpAuthenticator?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<TotpAuthenticatorUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<TotpAuthenticator>(
      id,
      columnValues: columnValues(TotpAuthenticator.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [TotpAuthenticator]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<TotpAuthenticator>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<TotpAuthenticatorUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<TotpAuthenticatorTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<TotpAuthenticatorTable>? orderBy,
    _is.OrderByListBuilder<TotpAuthenticatorTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<TotpAuthenticator>(
      columnValues: columnValues(TotpAuthenticator.t.updateTable),
      where: where(TotpAuthenticator.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(TotpAuthenticator.t),
      orderByList: orderByList?.call(TotpAuthenticator.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [TotpAuthenticator]s in the list and returns the deleted rows.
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
  Future<List<TotpAuthenticator>> delete(
    _is.DatabaseSession session,
    List<TotpAuthenticator> rows, {
    _is.OrderByBuilder<TotpAuthenticatorTable>? orderBy,
    _is.OrderByListBuilder<TotpAuthenticatorTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<TotpAuthenticator>(
      rows,
      orderBy: orderBy?.call(TotpAuthenticator.t),
      orderByList: orderByList?.call(TotpAuthenticator.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [TotpAuthenticator].
  Future<TotpAuthenticator> deleteRow(
    _is.DatabaseSession session,
    TotpAuthenticator row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<TotpAuthenticator>(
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
  Future<List<TotpAuthenticator>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<TotpAuthenticatorTable> where,
    _is.OrderByBuilder<TotpAuthenticatorTable>? orderBy,
    _is.OrderByListBuilder<TotpAuthenticatorTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<TotpAuthenticator>(
      where: where(TotpAuthenticator.t),
      orderBy: orderBy?.call(TotpAuthenticator.t),
      orderByList: orderByList?.call(TotpAuthenticator.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<TotpAuthenticatorTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<TotpAuthenticator>(
      where: where?.call(TotpAuthenticator.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [TotpAuthenticator] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<TotpAuthenticatorTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<TotpAuthenticator>(
      where: where(TotpAuthenticator.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
