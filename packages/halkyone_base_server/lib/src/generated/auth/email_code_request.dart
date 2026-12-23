/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters
// ignore_for_file: invalid_use_of_internal_member
// ignore_for_file: dead_code, unnecessary_null_comparison

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'dart:async' as _ida;

import 'package:halkyone_base_server/src/generated/protocol.dart' as _i4jw3l1y;
import 'package:serverpod/serverpod.dart' as _is;
import 'package:serverpod_auth_idp_server/serverpod_auth_idp_server.dart'
    as _iais;

import '../auth/email_code_purpose.dart' as _i02c05gv;

/// A code mailed to an address, waiting to be typed (Halkyon's ADR
/// 0010): the address's hash and the code's challenge (Serverpod's
/// SecretChallenge, which keeps the code as an Argon2id hash). Once the code
/// is typed and the address turns out to be another person's, the challenge
/// of the token that switches to them; otherwise the request goes once used.
/// Requests last 15 minutes, and those past their time go hourly.
abstract class EmailCodeRequest
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  EmailCodeRequest._({
    this.id,
    required this.addressHash,
    required this.challengeId,
    this.challenge,
    this.switchChallengeId,
    this.switchChallenge,
    this.purpose,
    required this.createdAt,
  });

  factory EmailCodeRequest({
    _is.UuidValue? id,
    required String addressHash,
    required _is.UuidValue challengeId,
    _iais.SecretChallenge? challenge,
    _is.UuidValue? switchChallengeId,
    _iais.SecretChallenge? switchChallenge,
    _i02c05gv.EmailCodePurpose? purpose,
    required DateTime createdAt,
  }) = _EmailCodeRequestImpl;

  factory EmailCodeRequest.fromJson(Map<String, dynamic> jsonSerialization) {
    return EmailCodeRequest(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      addressHash: jsonSerialization['addressHash'] as String,
      challengeId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['challengeId'],
      ),
      challenge: jsonSerialization['challenge'] == null
          ? null
          : _i4jw3l1y.Protocol().deserialize<_iais.SecretChallenge>(
              jsonSerialization['challenge'],
            ),
      switchChallengeId: jsonSerialization['switchChallengeId'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(
              jsonSerialization['switchChallengeId'],
            ),
      switchChallenge: jsonSerialization['switchChallenge'] == null
          ? null
          : _i4jw3l1y.Protocol().deserialize<_iais.SecretChallenge>(
              jsonSerialization['switchChallenge'],
            ),
      purpose: jsonSerialization['purpose'] == null
          ? null
          : _i02c05gv.EmailCodePurpose.fromJson(
              (jsonSerialization['purpose'] as String),
            ),
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
    );
  }

  static final t = EmailCodeRequestTable();

  static const db = EmailCodeRequestRepository._();

  @override
  _is.UuidValue? id;

  String addressHash;

  _is.UuidValue challengeId;

  _iais.SecretChallenge? challenge;

  _is.UuidValue? switchChallengeId;

  _iais.SecretChallenge? switchChallenge;

  /// What the code is for, checked wherever it is used; null for requests
  /// from before codes had a purpose, which nothing takes.
  _i02c05gv.EmailCodePurpose? purpose;

  DateTime createdAt;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [EmailCodeRequest]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  EmailCodeRequest copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    String? addressHash,
    _is.UuidValue? challengeId,
    _iais.SecretChallenge? challenge =
        const _UndefinedEmailCodeRequest$challenge(),
    _is.UuidValue? switchChallengeId = const _is.$UndefinedUuidValue(),
    _iais.SecretChallenge? switchChallenge =
        const _UndefinedEmailCodeRequest$challenge(),
    _i02c05gv.EmailCodePurpose? purpose,
    DateTime? createdAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.EmailCodeRequest',
      if (id != null) 'id': id?.toJson(),
      'addressHash': addressHash,
      'challengeId': challengeId.toJson(),
      if (challenge != null) 'challenge': challenge?.toJson(),
      if (switchChallengeId != null)
        'switchChallengeId': switchChallengeId?.toJson(),
      if (switchChallenge != null) 'switchChallenge': switchChallenge?.toJson(),
      if (purpose != null) 'purpose': purpose?.toJson(),
      'createdAt': createdAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static EmailCodeRequestInclude include({
    _iais.SecretChallengeInclude? challenge,
    _iais.SecretChallengeInclude? switchChallenge,
  }) {
    return EmailCodeRequestInclude._(
      challenge: challenge,
      switchChallenge: switchChallenge,
    );
  }

  static EmailCodeRequestIncludeList includeList({
    _is.WhereExpressionBuilder<EmailCodeRequestTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<EmailCodeRequestTable>? orderBy,
    _is.OrderByListBuilder<EmailCodeRequestTable>? orderByList,
    EmailCodeRequestInclude? include,
  }) {
    return EmailCodeRequestIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(EmailCodeRequest.t),
      orderByList: orderByList?.call(EmailCodeRequest.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedEmailCodeRequest$challenge extends _is.UndefinedSentinel
    implements _iais.SecretChallenge {
  const _UndefinedEmailCodeRequest$challenge();
}

class _EmailCodeRequestImpl extends EmailCodeRequest {
  _EmailCodeRequestImpl({
    _is.UuidValue? id,
    required String addressHash,
    required _is.UuidValue challengeId,
    _iais.SecretChallenge? challenge,
    _is.UuidValue? switchChallengeId,
    _iais.SecretChallenge? switchChallenge,
    _i02c05gv.EmailCodePurpose? purpose,
    required DateTime createdAt,
  }) : super._(
         id: id,
         addressHash: addressHash,
         challengeId: challengeId,
         challenge: challenge,
         switchChallengeId: switchChallengeId,
         switchChallenge: switchChallenge,
         purpose: purpose,
         createdAt: createdAt,
       );

  /// Returns a shallow copy of this [EmailCodeRequest]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  EmailCodeRequest copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    String? addressHash,
    _is.UuidValue? challengeId,
    _iais.SecretChallenge? challenge =
        const _UndefinedEmailCodeRequest$challenge(),
    _is.UuidValue? switchChallengeId = const _is.$UndefinedUuidValue(),
    _iais.SecretChallenge? switchChallenge =
        const _UndefinedEmailCodeRequest$challenge(),
    Object? purpose = _Undefined,
    DateTime? createdAt,
  }) {
    return EmailCodeRequest(
      id: id is _is.UndefinedSentinel ? this.id : id,
      addressHash: addressHash ?? this.addressHash,
      challengeId: challengeId ?? this.challengeId,
      challenge: challenge is _is.UndefinedSentinel
          ? this.challenge?.copyWith()
          : challenge,
      switchChallengeId: switchChallengeId is _is.UndefinedSentinel
          ? this.switchChallengeId
          : switchChallengeId,
      switchChallenge: switchChallenge is _is.UndefinedSentinel
          ? this.switchChallenge?.copyWith()
          : switchChallenge,
      purpose: purpose is _i02c05gv.EmailCodePurpose? ? purpose : this.purpose,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

class EmailCodeRequestUpdateTable
    extends _is.UpdateTable<EmailCodeRequestTable> {
  EmailCodeRequestUpdateTable(super.table);

  _is.ColumnValue<String, String> addressHash(String value) => _is.ColumnValue(
    table.addressHash,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> challengeId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.challengeId,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> switchChallengeId(
    _is.UuidValue? value,
  ) => _is.ColumnValue(
    table.switchChallengeId,
    value,
  );

  _is.ColumnValue<_i02c05gv.EmailCodePurpose, _i02c05gv.EmailCodePurpose>
  purpose(_i02c05gv.EmailCodePurpose? value) => _is.ColumnValue(
    table.purpose,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );
}

class EmailCodeRequestTable extends _is.Table<_is.UuidValue?> {
  EmailCodeRequestTable({super.tableRelation})
    : super(tableName: 'email_code_request') {
    updateTable = EmailCodeRequestUpdateTable(this);
    addressHash = _is.ColumnString(
      'addressHash',
      this,
    );
    challengeId = _is.ColumnUuid(
      'challengeId',
      this,
    );
    switchChallengeId = _is.ColumnUuid(
      'switchChallengeId',
      this,
    );
    purpose = _is.ColumnEnum(
      'purpose',
      this,
      _is.EnumSerialization.byName,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
    );
  }

  late final EmailCodeRequestUpdateTable updateTable;

  late final _is.ColumnString addressHash;

  late final _is.ColumnUuid challengeId;

  _iais.SecretChallengeTable? _challenge;

  late final _is.ColumnUuid switchChallengeId;

  _iais.SecretChallengeTable? _switchChallenge;

  /// What the code is for, checked wherever it is used; null for requests
  /// from before codes had a purpose, which nothing takes.
  late final _is.ColumnEnum<_i02c05gv.EmailCodePurpose> purpose;

  late final _is.ColumnDateTime createdAt;

  _iais.SecretChallengeTable get challenge {
    if (_challenge != null) return _challenge!;
    _challenge = _is.createRelationTable(
      relationFieldName: 'challenge',
      field: EmailCodeRequest.t.challengeId,
      foreignField: _iais.SecretChallenge.t.id,
      tableRelation: tableRelation,
      createTable: (foreignTableRelation) =>
          _iais.SecretChallengeTable(tableRelation: foreignTableRelation),
    );
    return _challenge!;
  }

  _iais.SecretChallengeTable get switchChallenge {
    if (_switchChallenge != null) return _switchChallenge!;
    _switchChallenge = _is.createRelationTable(
      relationFieldName: 'switchChallenge',
      field: EmailCodeRequest.t.switchChallengeId,
      foreignField: _iais.SecretChallenge.t.id,
      tableRelation: tableRelation,
      createTable: (foreignTableRelation) =>
          _iais.SecretChallengeTable(tableRelation: foreignTableRelation),
    );
    return _switchChallenge!;
  }

  @override
  List<_is.Column> get columns => [
    id,
    addressHash,
    challengeId,
    switchChallengeId,
    purpose,
    createdAt,
  ];

  @override
  _is.Table? getRelationTable(String relationField) {
    if (relationField == 'challenge') {
      return challenge;
    }
    if (relationField == 'switchChallenge') {
      return switchChallenge;
    }
    return null;
  }
}

class EmailCodeRequestInclude extends _is.IncludeObject {
  EmailCodeRequestInclude._({
    _iais.SecretChallengeInclude? challenge,
    _iais.SecretChallengeInclude? switchChallenge,
  }) {
    _challenge = challenge;
    _switchChallenge = switchChallenge;
  }

  _iais.SecretChallengeInclude? _challenge;

  _iais.SecretChallengeInclude? _switchChallenge;

  @override
  Map<String, _is.Include?> get includes => {
    'challenge': _challenge,
    'switchChallenge': _switchChallenge,
  };

  @override
  _is.Table<_is.UuidValue?> get table => EmailCodeRequest.t;
}

class EmailCodeRequestIncludeList extends _is.IncludeList {
  EmailCodeRequestIncludeList._({
    _is.WhereExpressionBuilder<EmailCodeRequestTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(EmailCodeRequest.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => EmailCodeRequest.t;
}

class EmailCodeRequestRepository {
  const EmailCodeRequestRepository._();

  final attachRow = const EmailCodeRequestAttachRowRepository._();

  final detachRow = const EmailCodeRequestDetachRowRepository._();

  /// Returns a list of [EmailCodeRequest]s matching the given query parameters.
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
  Future<List<EmailCodeRequest>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<EmailCodeRequestTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<EmailCodeRequestTable>? orderBy,
    _is.OrderByListBuilder<EmailCodeRequestTable>? orderByList,
    _is.Transaction? transaction,
    EmailCodeRequestInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<EmailCodeRequest>(
      where: where?.call(EmailCodeRequest.t),
      orderBy: orderBy?.call(EmailCodeRequest.t),
      orderByList: orderByList?.call(EmailCodeRequest.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [EmailCodeRequest]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `EmailCodeRequest.t`.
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
  _ida.Stream<List<EmailCodeRequest>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<EmailCodeRequestTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<EmailCodeRequestTable>? orderBy,
    _is.OrderByListBuilder<EmailCodeRequestTable>? orderByList,
    EmailCodeRequestInclude? include,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<EmailCodeRequest>(
      where: where?.call(EmailCodeRequest.t),
      orderBy: orderBy?.call(EmailCodeRequest.t),
      orderByList: orderByList?.call(EmailCodeRequest.t),
      limit: limit,
      offset: offset,
      include: include,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [EmailCodeRequest] matching the given query parameters.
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
  Future<EmailCodeRequest?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<EmailCodeRequestTable>? where,
    int? offset,
    _is.OrderByBuilder<EmailCodeRequestTable>? orderBy,
    _is.OrderByListBuilder<EmailCodeRequestTable>? orderByList,
    _is.Transaction? transaction,
    EmailCodeRequestInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<EmailCodeRequest>(
      where: where?.call(EmailCodeRequest.t),
      orderBy: orderBy?.call(EmailCodeRequest.t),
      orderByList: orderByList?.call(EmailCodeRequest.t),
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [EmailCodeRequest] by its [id] or null if no such row exists.
  Future<EmailCodeRequest?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    EmailCodeRequestInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<EmailCodeRequest>(
      id,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [EmailCodeRequest]s in the list and returns the inserted rows.
  ///
  /// The returned [EmailCodeRequest]s will have their `id` fields set.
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
  Future<List<EmailCodeRequest>> insert(
    _is.DatabaseSession session,
    List<EmailCodeRequest> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<EmailCodeRequest>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [EmailCodeRequest] and returns the inserted row.
  ///
  /// The returned [EmailCodeRequest] will have its `id` field set.
  Future<EmailCodeRequest> insertRow(
    _is.DatabaseSession session,
    EmailCodeRequest row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<EmailCodeRequest>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [EmailCodeRequest]s in the list and returns the resulting rows.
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
  /// The returned [EmailCodeRequest]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<EmailCodeRequest>> upsert(
    _is.DatabaseSession session,
    List<EmailCodeRequest> rows, {
    required _is.ColumnSelections<EmailCodeRequestTable> conflictColumns,
    _is.ColumnSelections<EmailCodeRequestTable>? updateColumns,
    _is.WhereExpressionBuilder<EmailCodeRequestTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<EmailCodeRequest>(
      rows,
      conflictColumns: conflictColumns(EmailCodeRequest.t),
      updateColumns: updateColumns?.call(EmailCodeRequest.t),
      updateWhere: updateWhere?.call(EmailCodeRequest.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [EmailCodeRequest] and returns the resulting row.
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
  /// The returned [EmailCodeRequest] will have its `id` field set.
  Future<EmailCodeRequest?> upsertRow(
    _is.DatabaseSession session,
    EmailCodeRequest row, {
    required _is.ColumnSelections<EmailCodeRequestTable> conflictColumns,
    _is.ColumnSelections<EmailCodeRequestTable>? updateColumns,
    _is.WhereExpressionBuilder<EmailCodeRequestTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<EmailCodeRequest>(
      row,
      conflictColumns: conflictColumns(EmailCodeRequest.t),
      updateColumns: updateColumns?.call(EmailCodeRequest.t),
      updateWhere: updateWhere?.call(EmailCodeRequest.t),
      transaction: transaction,
    );
  }

  /// Updates all [EmailCodeRequest]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<EmailCodeRequest>> update(
    _is.DatabaseSession session,
    List<EmailCodeRequest> rows, {
    _is.ColumnSelections<EmailCodeRequestTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<EmailCodeRequest>(
      rows,
      columns: columns?.call(EmailCodeRequest.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [EmailCodeRequest]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<EmailCodeRequest> updateRow(
    _is.DatabaseSession session,
    EmailCodeRequest row, {
    _is.ColumnSelections<EmailCodeRequestTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<EmailCodeRequest>(
      row,
      columns: columns?.call(EmailCodeRequest.t),
      transaction: transaction,
    );
  }

  /// Updates a single [EmailCodeRequest] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<EmailCodeRequest?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<EmailCodeRequestUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<EmailCodeRequest>(
      id,
      columnValues: columnValues(EmailCodeRequest.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [EmailCodeRequest]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<EmailCodeRequest>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<EmailCodeRequestUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<EmailCodeRequestTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<EmailCodeRequestTable>? orderBy,
    _is.OrderByListBuilder<EmailCodeRequestTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<EmailCodeRequest>(
      columnValues: columnValues(EmailCodeRequest.t.updateTable),
      where: where(EmailCodeRequest.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(EmailCodeRequest.t),
      orderByList: orderByList?.call(EmailCodeRequest.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [EmailCodeRequest]s in the list and returns the deleted rows.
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
  Future<List<EmailCodeRequest>> delete(
    _is.DatabaseSession session,
    List<EmailCodeRequest> rows, {
    _is.OrderByBuilder<EmailCodeRequestTable>? orderBy,
    _is.OrderByListBuilder<EmailCodeRequestTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<EmailCodeRequest>(
      rows,
      orderBy: orderBy?.call(EmailCodeRequest.t),
      orderByList: orderByList?.call(EmailCodeRequest.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [EmailCodeRequest].
  Future<EmailCodeRequest> deleteRow(
    _is.DatabaseSession session,
    EmailCodeRequest row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<EmailCodeRequest>(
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
  Future<List<EmailCodeRequest>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<EmailCodeRequestTable> where,
    _is.OrderByBuilder<EmailCodeRequestTable>? orderBy,
    _is.OrderByListBuilder<EmailCodeRequestTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<EmailCodeRequest>(
      where: where(EmailCodeRequest.t),
      orderBy: orderBy?.call(EmailCodeRequest.t),
      orderByList: orderByList?.call(EmailCodeRequest.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<EmailCodeRequestTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<EmailCodeRequest>(
      where: where?.call(EmailCodeRequest.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [EmailCodeRequest] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<EmailCodeRequestTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<EmailCodeRequest>(
      where: where(EmailCodeRequest.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}

class EmailCodeRequestAttachRowRepository {
  const EmailCodeRequestAttachRowRepository._();

  /// Creates a relation between the given [EmailCodeRequest] and [SecretChallenge]
  /// by setting the [EmailCodeRequest]'s foreign key `challengeId` to refer to the [SecretChallenge].
  Future<void> challenge(
    _is.DatabaseSession session,
    EmailCodeRequest emailCodeRequest,
    _iais.SecretChallenge challenge, {
    _is.Transaction? transaction,
  }) async {
    if (emailCodeRequest.id == null) {
      throw ArgumentError.notNull('emailCodeRequest.id');
    }
    if (challenge.id == null) {
      throw ArgumentError.notNull('challenge.id');
    }

    var $emailCodeRequest = emailCodeRequest.copyWith(
      challengeId: challenge.id,
    );
    await session.db.updateRow<EmailCodeRequest>(
      $emailCodeRequest,
      columns: [EmailCodeRequest.t.challengeId],
      transaction: transaction,
    );
  }

  /// Creates a relation between the given [EmailCodeRequest] and [SecretChallenge]
  /// by setting the [EmailCodeRequest]'s foreign key `switchChallengeId` to refer to the [SecretChallenge].
  Future<void> switchChallenge(
    _is.DatabaseSession session,
    EmailCodeRequest emailCodeRequest,
    _iais.SecretChallenge switchChallenge, {
    _is.Transaction? transaction,
  }) async {
    if (emailCodeRequest.id == null) {
      throw ArgumentError.notNull('emailCodeRequest.id');
    }
    if (switchChallenge.id == null) {
      throw ArgumentError.notNull('switchChallenge.id');
    }

    var $emailCodeRequest = emailCodeRequest.copyWith(
      switchChallengeId: switchChallenge.id,
    );
    await session.db.updateRow<EmailCodeRequest>(
      $emailCodeRequest,
      columns: [EmailCodeRequest.t.switchChallengeId],
      transaction: transaction,
    );
  }
}

class EmailCodeRequestDetachRowRepository {
  const EmailCodeRequestDetachRowRepository._();

  /// Detaches the relation between this [EmailCodeRequest] and the [SecretChallenge] set in `switchChallenge`
  /// by setting the [EmailCodeRequest]'s foreign key `switchChallengeId` to `null`.
  ///
  /// This removes the association between the two models without deleting
  /// the related record.
  Future<void> switchChallenge(
    _is.DatabaseSession session,
    EmailCodeRequest emailCodeRequest, {
    _is.Transaction? transaction,
  }) async {
    if (emailCodeRequest.id == null) {
      throw ArgumentError.notNull('emailCodeRequest.id');
    }

    var $emailCodeRequest = emailCodeRequest.copyWith(switchChallengeId: null);
    await session.db.updateRow<EmailCodeRequest>(
      $emailCodeRequest,
      columns: [EmailCodeRequest.t.switchChallengeId],
      transaction: transaction,
    );
  }
}
