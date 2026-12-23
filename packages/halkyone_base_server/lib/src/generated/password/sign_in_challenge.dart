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

import '../password/sign_in_challenge_purpose.dart' as _i7xlz4xk;

/// A step a device began and must finish within two minutes, once (ADR
/// 0017): signing in with SRP (the register's secret b and its B), or
/// proving the recovery phrase (a nonce to sign). For an address no account
/// has, a row all the same, so the answers look alike; it then names no
/// account.
abstract class SignInChallenge
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  SignInChallenge._({
    this.id,
    this.authUserId,
    required this.purpose,
    required this.addressHash,
    required this.secret,
    this.serverValue,
    required this.createdAt,
  });

  factory SignInChallenge({
    _is.UuidValue? id,
    _is.UuidValue? authUserId,
    required _i7xlz4xk.SignInChallengePurpose purpose,
    required String addressHash,
    required String secret,
    String? serverValue,
    required DateTime createdAt,
  }) = _SignInChallengeImpl;

  factory SignInChallenge.fromJson(Map<String, dynamic> jsonSerialization) {
    return SignInChallenge(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      authUserId: jsonSerialization['authUserId'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(
              jsonSerialization['authUserId'],
            ),
      purpose: _i7xlz4xk.SignInChallengePurpose.fromJson(
        (jsonSerialization['purpose'] as String),
      ),
      addressHash: jsonSerialization['addressHash'] as String,
      secret: jsonSerialization['secret'] as String,
      serverValue: jsonSerialization['serverValue'] as String?,
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
    );
  }

  static final t = SignInChallengeTable();

  static const db = SignInChallengeRepository._();

  @override
  _is.UuidValue? id;

  /// The account, or null for an address nobody has.
  _is.UuidValue? authUserId;

  /// What it is for.
  _i7xlz4xk.SignInChallengePurpose purpose;

  /// The keyed hash of the address it was begun for.
  String addressHash;

  /// SRP's b, or the nonce to sign, in hex; never sent for SRP.
  String secret;

  /// SRP's B, in hex; null for a nonce.
  String? serverValue;

  DateTime createdAt;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [SignInChallenge]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  SignInChallenge copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    _is.UuidValue? authUserId = const _is.$UndefinedUuidValue(),
    _i7xlz4xk.SignInChallengePurpose? purpose,
    String? addressHash,
    String? secret,
    String? serverValue,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.SignInChallenge',
      if (id != null) 'id': id?.toJson(),
      if (authUserId != null) 'authUserId': authUserId?.toJson(),
      'purpose': purpose.toJson(),
      'addressHash': addressHash,
      'secret': secret,
      if (serverValue != null) 'serverValue': serverValue,
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static SignInChallengeInclude include() {
    return SignInChallengeInclude._();
  }

  static SignInChallengeIncludeList includeList({
    _is.WhereExpressionBuilder<SignInChallengeTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SignInChallengeTable>? orderBy,
    _is.OrderByListBuilder<SignInChallengeTable>? orderByList,
    SignInChallengeInclude? include,
  }) {
    return SignInChallengeIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(SignInChallenge.t),
      orderByList: orderByList?.call(SignInChallenge.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _SignInChallengeImpl extends SignInChallenge {
  _SignInChallengeImpl({
    _is.UuidValue? id,
    _is.UuidValue? authUserId,
    required _i7xlz4xk.SignInChallengePurpose purpose,
    required String addressHash,
    required String secret,
    String? serverValue,
    required DateTime createdAt,
  }) : super._(
         id: id,
         authUserId: authUserId,
         purpose: purpose,
         addressHash: addressHash,
         secret: secret,
         serverValue: serverValue,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [SignInChallenge]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  SignInChallenge copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    _is.UuidValue? authUserId = const _is.$UndefinedUuidValue(),
    _i7xlz4xk.SignInChallengePurpose? purpose,
    String? addressHash,
    String? secret,
    Object? serverValue = _Undefined,
    DateTime? createdAt,
  }) {
    return SignInChallenge(
      id: id is _is.UndefinedSentinel ? this.id : id,
      authUserId: authUserId is _is.UndefinedSentinel
          ? this.authUserId
          : authUserId,
      purpose: purpose ?? this.purpose,
      addressHash: addressHash ?? this.addressHash,
      secret: secret ?? this.secret,
      serverValue: serverValue is String? ? serverValue : this.serverValue,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class SignInChallengeUpdateTable extends _is.UpdateTable<SignInChallengeTable> {
  SignInChallengeUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue? value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<
    _i7xlz4xk.SignInChallengePurpose,
    _i7xlz4xk.SignInChallengePurpose
  >
  purpose(_i7xlz4xk.SignInChallengePurpose value) => _is.ColumnValue(
    table.purpose,
    value,
  );

  _is.ColumnValue<String, String> addressHash(String value) => _is.ColumnValue(
    table.addressHash,
    value,
  );

  _is.ColumnValue<String, String> secret(String value) => _is.ColumnValue(
    table.secret,
    value,
  );

  _is.ColumnValue<String, String> serverValue(String? value) => _is.ColumnValue(
    table.serverValue,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class SignInChallengeTable extends _is.Table<_is.UuidValue?> {
  SignInChallengeTable({super.tableRelation})
    : super(tableName: 'sign_in_challenge') {
    updateTable = SignInChallengeUpdateTable(this);
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    purpose = _is.ColumnEnum(
      'purpose',
      this,
      _is.EnumSerialization.byName,
    );
    addressHash = _is.ColumnString(
      'addressHash',
      this,
    );
    secret = _is.ColumnString(
      'secret',
      this,
    );
    serverValue = _is.ColumnString(
      'serverValue',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
    );
  }

  late final SignInChallengeUpdateTable updateTable;

  /// The account, or null for an address nobody has.
  late final _is.ColumnUuid authUserId;

  /// What it is for.
  late final _is.ColumnEnum<_i7xlz4xk.SignInChallengePurpose> purpose;

  /// The keyed hash of the address it was begun for.
  late final _is.ColumnString addressHash;

  /// SRP's b, or the nonce to sign, in hex; never sent for SRP.
  late final _is.ColumnString secret;

  /// SRP's B, in hex; null for a nonce.
  late final _is.ColumnString serverValue;

  late final _is.ColumnDateTime createdAt;

  @override
  List<_is.Column> get columns => [
    id,
    authUserId,
    purpose,
    addressHash,
    secret,
    serverValue,
    createdAt,
  ];
}

class SignInChallengeInclude extends _is.IncludeObject {
  SignInChallengeInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<_is.UuidValue?> get table => SignInChallenge.t;
}

class SignInChallengeIncludeList extends _is.IncludeList {
  SignInChallengeIncludeList._({
    _is.WhereExpressionBuilder<SignInChallengeTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(SignInChallenge.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => SignInChallenge.t;
}

class SignInChallengeRepository {
  const SignInChallengeRepository._();

  /// Returns a list of [SignInChallenge]s matching the given query parameters.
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
  Future<List<SignInChallenge>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SignInChallengeTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SignInChallengeTable>? orderBy,
    _is.OrderByListBuilder<SignInChallengeTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<SignInChallenge>(
      where: where?.call(SignInChallenge.t),
      orderBy: orderBy?.call(SignInChallenge.t),
      orderByList: orderByList?.call(SignInChallenge.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [SignInChallenge]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `SignInChallenge.t`.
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
  _ida.Stream<List<SignInChallenge>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SignInChallengeTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SignInChallengeTable>? orderBy,
    _is.OrderByListBuilder<SignInChallengeTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<SignInChallenge>(
      where: where?.call(SignInChallenge.t),
      orderBy: orderBy?.call(SignInChallenge.t),
      orderByList: orderByList?.call(SignInChallenge.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [SignInChallenge] matching the given query parameters.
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
  Future<SignInChallenge?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SignInChallengeTable>? where,
    int? offset,
    _is.OrderByBuilder<SignInChallengeTable>? orderBy,
    _is.OrderByListBuilder<SignInChallengeTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<SignInChallenge>(
      where: where?.call(SignInChallenge.t),
      orderBy: orderBy?.call(SignInChallenge.t),
      orderByList: orderByList?.call(SignInChallenge.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [SignInChallenge] by its [id] or null if no such row exists.
  Future<SignInChallenge?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<SignInChallenge>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [SignInChallenge]s in the list and returns the inserted rows.
  ///
  /// The returned [SignInChallenge]s will have their `id` fields set.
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
  Future<List<SignInChallenge>> insert(
    _is.DatabaseSession session,
    List<SignInChallenge> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<SignInChallenge>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [SignInChallenge] and returns the inserted row.
  ///
  /// The returned [SignInChallenge] will have its `id` field set.
  Future<SignInChallenge> insertRow(
    _is.DatabaseSession session,
    SignInChallenge row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<SignInChallenge>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [SignInChallenge]s in the list and returns the resulting rows.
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
  /// The returned [SignInChallenge]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SignInChallenge>> upsert(
    _is.DatabaseSession session,
    List<SignInChallenge> rows, {
    required _is.ColumnSelections<SignInChallengeTable> conflictColumns,
    _is.ColumnSelections<SignInChallengeTable>? updateColumns,
    _is.WhereExpressionBuilder<SignInChallengeTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<SignInChallenge>(
      rows,
      conflictColumns: conflictColumns(SignInChallenge.t),
      updateColumns: updateColumns?.call(SignInChallenge.t),
      updateWhere: updateWhere?.call(SignInChallenge.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [SignInChallenge] and returns the resulting row.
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
  /// The returned [SignInChallenge] will have its `id` field set.
  Future<SignInChallenge?> upsertRow(
    _is.DatabaseSession session,
    SignInChallenge row, {
    required _is.ColumnSelections<SignInChallengeTable> conflictColumns,
    _is.ColumnSelections<SignInChallengeTable>? updateColumns,
    _is.WhereExpressionBuilder<SignInChallengeTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<SignInChallenge>(
      row,
      conflictColumns: conflictColumns(SignInChallenge.t),
      updateColumns: updateColumns?.call(SignInChallenge.t),
      updateWhere: updateWhere?.call(SignInChallenge.t),
      transaction: transaction,
    );
  }

  /// Updates all [SignInChallenge]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SignInChallenge>> update(
    _is.DatabaseSession session,
    List<SignInChallenge> rows, {
    _is.ColumnSelections<SignInChallengeTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<SignInChallenge>(
      rows,
      columns: columns?.call(SignInChallenge.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [SignInChallenge]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<SignInChallenge> updateRow(
    _is.DatabaseSession session,
    SignInChallenge row, {
    _is.ColumnSelections<SignInChallengeTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<SignInChallenge>(
      row,
      columns: columns?.call(SignInChallenge.t),
      transaction: transaction,
    );
  }

  /// Updates a single [SignInChallenge] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<SignInChallenge?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<SignInChallengeUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<SignInChallenge>(
      id,
      columnValues: columnValues(SignInChallenge.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [SignInChallenge]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SignInChallenge>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<SignInChallengeUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<SignInChallengeTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SignInChallengeTable>? orderBy,
    _is.OrderByListBuilder<SignInChallengeTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<SignInChallenge>(
      columnValues: columnValues(SignInChallenge.t.updateTable),
      where: where(SignInChallenge.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(SignInChallenge.t),
      orderByList: orderByList?.call(SignInChallenge.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [SignInChallenge]s in the list and returns the deleted rows.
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
  Future<List<SignInChallenge>> delete(
    _is.DatabaseSession session,
    List<SignInChallenge> rows, {
    _is.OrderByBuilder<SignInChallengeTable>? orderBy,
    _is.OrderByListBuilder<SignInChallengeTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<SignInChallenge>(
      rows,
      orderBy: orderBy?.call(SignInChallenge.t),
      orderByList: orderByList?.call(SignInChallenge.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [SignInChallenge].
  Future<SignInChallenge> deleteRow(
    _is.DatabaseSession session,
    SignInChallenge row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<SignInChallenge>(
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
  Future<List<SignInChallenge>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<SignInChallengeTable> where,
    _is.OrderByBuilder<SignInChallengeTable>? orderBy,
    _is.OrderByListBuilder<SignInChallengeTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<SignInChallenge>(
      where: where(SignInChallenge.t),
      orderBy: orderBy?.call(SignInChallenge.t),
      orderByList: orderByList?.call(SignInChallenge.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SignInChallengeTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<SignInChallenge>(
      where: where?.call(SignInChallenge.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [SignInChallenge] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<SignInChallengeTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<SignInChallenge>(
      where: where(SignInChallenge.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
