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

import 'package:serverpod/serverpod.dart' as _is;

/// A person's email address as a way to sign in (Halkyon's ADR
/// 0010): only a keyed hash of it, never the address. The instance mails a
/// code only to an address someone has just typed, and can't write to
/// anyone otherwise.
abstract class EmailIdentity
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  EmailIdentity._({
    this.id,
    required this.authUserId,
    required this.addressHash,
    required this.createdAt,
  });

  factory EmailIdentity({
    int? id,
    required _is.UuidValue authUserId,
    required String addressHash,
    required DateTime createdAt,
  }) = _EmailIdentityImpl;

  factory EmailIdentity.fromJson(Map<String, dynamic> jsonSerialization) {
    return EmailIdentity(
      id: jsonSerialization['id'] as int?,
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      addressHash: jsonSerialization['addressHash'] as String,
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
    );
  }

  static final t = EmailIdentityTable();

  static const db = EmailIdentityRepository._();

  @override
  int? id;

  /// The person: the AuthUser's id.
  _is.UuidValue authUserId;

  /// HMAC-SHA256 of the address, lower-cased, keyed with the instance's
  /// emailSignInPepper, in hex (`addressHash` in email.dart).
  String addressHash;

  DateTime createdAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [EmailIdentity]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  EmailIdentity copyWith({
    int? id,
    _is.UuidValue? authUserId,
    String? addressHash,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.EmailIdentity',
      if (id != null) 'id': id,
      'authUserId': authUserId.toJson(),
      'addressHash': addressHash,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static EmailIdentityInclude include() {
    return EmailIdentityInclude._();
  }

  static EmailIdentityIncludeList includeList({
    _is.WhereExpressionBuilder<EmailIdentityTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<EmailIdentityTable>? orderBy,
    _is.OrderByListBuilder<EmailIdentityTable>? orderByList,
    EmailIdentityInclude? include,
  }) {
    return EmailIdentityIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(EmailIdentity.t),
      orderByList: orderByList?.call(EmailIdentity.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _EmailIdentityImpl extends EmailIdentity {
  _EmailIdentityImpl({
    int? id,
    required _is.UuidValue authUserId,
    required String addressHash,
    required DateTime createdAt,
  }) : super._(
         id: id,
         authUserId: authUserId,
         addressHash: addressHash,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [EmailIdentity]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  EmailIdentity copyWith({
    Object? id = _Undefined,
    _is.UuidValue? authUserId,
    String? addressHash,
    DateTime? createdAt,
  }) {
    return EmailIdentity(
      id: id is int? ? id : this.id,
      authUserId: authUserId ?? this.authUserId,
      addressHash: addressHash ?? this.addressHash,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class EmailIdentityUpdateTable extends _is.UpdateTable<EmailIdentityTable> {
  EmailIdentityUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<String, String> addressHash(String value) => _is.ColumnValue(
    table.addressHash,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class EmailIdentityTable extends _is.Table<int?> {
  EmailIdentityTable({super.tableRelation})
    : super(tableName: 'email_identity') {
    updateTable = EmailIdentityUpdateTable(this);
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    addressHash = _is.ColumnString(
      'addressHash',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
    );
  }

  late final EmailIdentityUpdateTable updateTable;

  /// The person: the AuthUser's id.
  late final _is.ColumnUuid authUserId;

  /// HMAC-SHA256 of the address, lower-cased, keyed with the instance's
  /// emailSignInPepper, in hex (`addressHash` in email.dart).
  late final _is.ColumnString addressHash;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    authUserId,
    addressHash,
    createdAt,
  ];
}

class EmailIdentityInclude extends _is.IncludeObject {
  EmailIdentityInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => EmailIdentity.t;
}

class EmailIdentityIncludeList extends _is.IncludeList {
  EmailIdentityIncludeList._({
    _is.WhereExpressionBuilder<EmailIdentityTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(EmailIdentity.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => EmailIdentity.t;
}

class EmailIdentityRepository {
  const EmailIdentityRepository._();

  /// Returns a list of [EmailIdentity]s matching the given query parameters.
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
  Future<List<EmailIdentity>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<EmailIdentityTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<EmailIdentityTable>? orderBy,
    _is.OrderByListBuilder<EmailIdentityTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<EmailIdentity>(
      where: where?.call(EmailIdentity.t),
      orderBy: orderBy?.call(EmailIdentity.t),
      orderByList: orderByList?.call(EmailIdentity.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [EmailIdentity]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `EmailIdentity.t`.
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
  _ida.Stream<List<EmailIdentity>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<EmailIdentityTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<EmailIdentityTable>? orderBy,
    _is.OrderByListBuilder<EmailIdentityTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<EmailIdentity>(
      where: where?.call(EmailIdentity.t),
      orderBy: orderBy?.call(EmailIdentity.t),
      orderByList: orderByList?.call(EmailIdentity.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [EmailIdentity] matching the given query parameters.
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
  Future<EmailIdentity?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<EmailIdentityTable>? where,
    int? offset,
    _is.OrderByBuilder<EmailIdentityTable>? orderBy,
    _is.OrderByListBuilder<EmailIdentityTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<EmailIdentity>(
      where: where?.call(EmailIdentity.t),
      orderBy: orderBy?.call(EmailIdentity.t),
      orderByList: orderByList?.call(EmailIdentity.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [EmailIdentity] by its [id] or null if no such row exists.
  Future<EmailIdentity?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<EmailIdentity>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [EmailIdentity]s in the list and returns the inserted rows.
  ///
  /// The returned [EmailIdentity]s will have their `id` fields set.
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
  Future<List<EmailIdentity>> insert(
    _is.DatabaseSession session,
    List<EmailIdentity> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<EmailIdentity>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [EmailIdentity] and returns the inserted row.
  ///
  /// The returned [EmailIdentity] will have its `id` field set.
  Future<EmailIdentity> insertRow(
    _is.DatabaseSession session,
    EmailIdentity row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<EmailIdentity>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [EmailIdentity]s in the list and returns the resulting rows.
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
  /// The returned [EmailIdentity]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<EmailIdentity>> upsert(
    _is.DatabaseSession session,
    List<EmailIdentity> rows, {
    required _is.ColumnSelections<EmailIdentityTable> conflictColumns,
    _is.ColumnSelections<EmailIdentityTable>? updateColumns,
    _is.WhereExpressionBuilder<EmailIdentityTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<EmailIdentity>(
      rows,
      conflictColumns: conflictColumns(EmailIdentity.t),
      updateColumns: updateColumns?.call(EmailIdentity.t),
      updateWhere: updateWhere?.call(EmailIdentity.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [EmailIdentity] and returns the resulting row.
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
  /// The returned [EmailIdentity] will have its `id` field set.
  Future<EmailIdentity?> upsertRow(
    _is.DatabaseSession session,
    EmailIdentity row, {
    required _is.ColumnSelections<EmailIdentityTable> conflictColumns,
    _is.ColumnSelections<EmailIdentityTable>? updateColumns,
    _is.WhereExpressionBuilder<EmailIdentityTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<EmailIdentity>(
      row,
      conflictColumns: conflictColumns(EmailIdentity.t),
      updateColumns: updateColumns?.call(EmailIdentity.t),
      updateWhere: updateWhere?.call(EmailIdentity.t),
      transaction: transaction,
    );
  }

  /// Updates all [EmailIdentity]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<EmailIdentity>> update(
    _is.DatabaseSession session,
    List<EmailIdentity> rows, {
    _is.ColumnSelections<EmailIdentityTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<EmailIdentity>(
      rows,
      columns: columns?.call(EmailIdentity.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [EmailIdentity]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<EmailIdentity> updateRow(
    _is.DatabaseSession session,
    EmailIdentity row, {
    _is.ColumnSelections<EmailIdentityTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<EmailIdentity>(
      row,
      columns: columns?.call(EmailIdentity.t),
      transaction: transaction,
    );
  }

  /// Updates a single [EmailIdentity] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<EmailIdentity?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<EmailIdentityUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<EmailIdentity>(
      id,
      columnValues: columnValues(EmailIdentity.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [EmailIdentity]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<EmailIdentity>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<EmailIdentityUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<EmailIdentityTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<EmailIdentityTable>? orderBy,
    _is.OrderByListBuilder<EmailIdentityTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<EmailIdentity>(
      columnValues: columnValues(EmailIdentity.t.updateTable),
      where: where(EmailIdentity.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(EmailIdentity.t),
      orderByList: orderByList?.call(EmailIdentity.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [EmailIdentity]s in the list and returns the deleted rows.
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
  Future<List<EmailIdentity>> delete(
    _is.DatabaseSession session,
    List<EmailIdentity> rows, {
    _is.OrderByBuilder<EmailIdentityTable>? orderBy,
    _is.OrderByListBuilder<EmailIdentityTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<EmailIdentity>(
      rows,
      orderBy: orderBy?.call(EmailIdentity.t),
      orderByList: orderByList?.call(EmailIdentity.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [EmailIdentity].
  Future<EmailIdentity> deleteRow(
    _is.DatabaseSession session,
    EmailIdentity row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<EmailIdentity>(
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
  Future<List<EmailIdentity>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<EmailIdentityTable> where,
    _is.OrderByBuilder<EmailIdentityTable>? orderBy,
    _is.OrderByListBuilder<EmailIdentityTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<EmailIdentity>(
      where: where(EmailIdentity.t),
      orderBy: orderBy?.call(EmailIdentity.t),
      orderByList: orderByList?.call(EmailIdentity.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<EmailIdentityTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<EmailIdentity>(
      where: where?.call(EmailIdentity.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [EmailIdentity] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<EmailIdentityTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<EmailIdentity>(
      where: where(EmailIdentity.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
