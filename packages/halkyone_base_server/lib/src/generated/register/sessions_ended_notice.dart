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

/// That an account's sessions ended (ADR 0017: its password changed, or was
/// reset), still to be told to a member of the instance (ADR 0016), so the
/// member ends that account's sessions there too: kept by the register until
/// the member confirms, and tried again hourly.
abstract class SessionsEndedNotice
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  SessionsEndedNotice._({
    this.id,
    required this.account,
    required this.member,
    required this.endedBefore,
    this.keepSession,
    required this.attempts,
    this.lastAttemptAt,
  });

  factory SessionsEndedNotice({
    int? id,
    required _is.UuidValue account,
    required String member,
    required DateTime endedBefore,
    _is.UuidValue? keepSession,
    required int attempts,
    DateTime? lastAttemptAt,
  }) = _SessionsEndedNoticeImpl;

  factory SessionsEndedNotice.fromJson(Map<String, dynamic> jsonSerialization) {
    return SessionsEndedNotice(
      id: jsonSerialization['id'] as int?,
      account: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['account'],
      ),
      member: jsonSerialization['member'] as String,
      endedBefore: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['endedBefore'],
      ),
      keepSession: jsonSerialization['keepSession'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(
              jsonSerialization['keepSession'],
            ),
      attempts: jsonSerialization['attempts'] as int,
      lastAttemptAt: jsonSerialization['lastAttemptAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(
              jsonSerialization['lastAttemptAt'],
            ),
    );
  }

  static final t = SessionsEndedNoticeTable();

  static const db = SessionsEndedNoticeRepository._();

  @override
  int? id;

  /// The account: the person's ID in every service.
  _is.UuidValue account;

  /// The member's web server, as the register's configuration names it.
  String member;

  /// The sessions created before this moment end, in UTC; those signed in
  /// since stay.
  DateTime endedBefore;

  /// The session that stays all the same (the one that changed the
  /// password); null for none. A session's ID is unique across the
  /// instance's services, so it names one on one member at most.
  _is.UuidValue? keepSession;

  /// How often telling the member has failed so far.
  int attempts;

  /// When it was last tried, in UTC; null before the first try.
  DateTime? lastAttemptAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [SessionsEndedNotice]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  SessionsEndedNotice copyWith({
    int? id,
    _is.UuidValue? account,
    String? member,
    DateTime? endedBefore,
    _is.UuidValue? keepSession = const _is.$UndefinedUuidValue(),
    int? attempts,
    DateTime? lastAttemptAt = const _is.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.SessionsEndedNotice',
      if (id != null) 'id': id,
      'account': account.toJson(),
      'member': member,
      'endedBefore': endedBefore.toJson(),
      if (keepSession != null) 'keepSession': keepSession?.toJson(),
      'attempts': attempts,
      if (lastAttemptAt != null) 'lastAttemptAt': lastAttemptAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static SessionsEndedNoticeInclude include() {
    return SessionsEndedNoticeInclude._();
  }

  static SessionsEndedNoticeIncludeList includeList({
    _is.WhereExpressionBuilder<SessionsEndedNoticeTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SessionsEndedNoticeTable>? orderBy,
    _is.OrderByListBuilder<SessionsEndedNoticeTable>? orderByList,
    SessionsEndedNoticeInclude? include,
  }) {
    return SessionsEndedNoticeIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(SessionsEndedNotice.t),
      orderByList: orderByList?.call(SessionsEndedNotice.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _SessionsEndedNoticeImpl extends SessionsEndedNotice {
  _SessionsEndedNoticeImpl({
    int? id,
    required _is.UuidValue account,
    required String member,
    required DateTime endedBefore,
    _is.UuidValue? keepSession,
    required int attempts,
    DateTime? lastAttemptAt,
  }) : super._(
         id: id,
         account: account,
         member: member,
         endedBefore: endedBefore,
         keepSession: keepSession,
         attempts: attempts,
         lastAttemptAt: lastAttemptAt,
       );

  /// Returns a shallow copy of this [SessionsEndedNotice]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  SessionsEndedNotice copyWith({
    Object? id = _Undefined,
    _is.UuidValue? account,
    String? member,
    DateTime? endedBefore,
    _is.UuidValue? keepSession = const _is.$UndefinedUuidValue(),
    int? attempts,
    DateTime? lastAttemptAt = const _is.$UndefinedDateTime(),
  }) {
    return SessionsEndedNotice(
      id: id is int? ? id : this.id,
      account: account ?? this.account,
      member: member ?? this.member,
      endedBefore: endedBefore ?? this.endedBefore,
      keepSession: keepSession is _is.UndefinedSentinel
          ? this.keepSession
          : keepSession,
      attempts: attempts ?? this.attempts,
      lastAttemptAt: lastAttemptAt is _is.UndefinedSentinel
          ? this.lastAttemptAt
          : lastAttemptAt,
    );
  }
}

class SessionsEndedNoticeUpdateTable
    extends _is.UpdateTable<SessionsEndedNoticeTable> {
  SessionsEndedNoticeUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> account(_is.UuidValue value) =>
      _is.ColumnValue(
        table.account,
        value,
      );

  _is.ColumnValue<String, String> member(String value) => _is.ColumnValue(
    table.member,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> endedBefore(DateTime value) =>
      _is.ColumnValue(
        table.endedBefore,
        value,
      );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> keepSession(
    _is.UuidValue? value,
  ) => _is.ColumnValue(
    table.keepSession,
    value,
  );

  _is.ColumnValue<int, int> attempts(int value) => _is.ColumnValue(
    table.attempts,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> lastAttemptAt(DateTime? value) =>
      _is.ColumnValue(
        table.lastAttemptAt,
        value,
      );
}

class SessionsEndedNoticeTable extends _is.Table<int?> {
  SessionsEndedNoticeTable({super.tableRelation})
    : super(tableName: 'sessions_ended_notice') {
    updateTable = SessionsEndedNoticeUpdateTable(this);
    account = _is.ColumnUuid(
      'account',
      this,
    );
    member = _is.ColumnString(
      'member',
      this,
    );
    endedBefore = _is.ColumnDateTime(
      'endedBefore',
      this,
    );
    keepSession = _is.ColumnUuid(
      'keepSession',
      this,
    );
    attempts = _is.ColumnInt(
      'attempts',
      this,
    );
    lastAttemptAt = _is.ColumnDateTime(
      'lastAttemptAt',
      this,
    );
  }

  late final SessionsEndedNoticeUpdateTable updateTable;

  /// The account: the person's ID in every service.
  late final _is.ColumnUuid account;

  /// The member's web server, as the register's configuration names it.
  late final _is.ColumnString member;

  /// The sessions created before this moment end, in UTC; those signed in
  /// since stay.
  late final _is.ColumnDateTime endedBefore;

  /// The session that stays all the same (the one that changed the
  /// password); null for none. A session's ID is unique across the
  /// instance's services, so it names one on one member at most.
  late final _is.ColumnUuid keepSession;

  /// How often telling the member has failed so far.
  late final _is.ColumnInt attempts;

  /// When it was last tried, in UTC; null before the first try.
  late final _is.ColumnDateTime lastAttemptAt;

  @override
  List<_is.Column> get columns => [
    id,
    account,
    member,
    endedBefore,
    keepSession,
    attempts,
    lastAttemptAt,
  ];
}

class SessionsEndedNoticeInclude extends _is.IncludeObject {
  SessionsEndedNoticeInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => SessionsEndedNotice.t;
}

class SessionsEndedNoticeIncludeList extends _is.IncludeList {
  SessionsEndedNoticeIncludeList._({
    _is.WhereExpressionBuilder<SessionsEndedNoticeTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(SessionsEndedNotice.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => SessionsEndedNotice.t;
}

class SessionsEndedNoticeRepository {
  const SessionsEndedNoticeRepository._();

  /// Returns a list of [SessionsEndedNotice]s matching the given query parameters.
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
  Future<List<SessionsEndedNotice>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SessionsEndedNoticeTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SessionsEndedNoticeTable>? orderBy,
    _is.OrderByListBuilder<SessionsEndedNoticeTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<SessionsEndedNotice>(
      where: where?.call(SessionsEndedNotice.t),
      orderBy: orderBy?.call(SessionsEndedNotice.t),
      orderByList: orderByList?.call(SessionsEndedNotice.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [SessionsEndedNotice]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `SessionsEndedNotice.t`.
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
  _ida.Stream<List<SessionsEndedNotice>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SessionsEndedNoticeTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SessionsEndedNoticeTable>? orderBy,
    _is.OrderByListBuilder<SessionsEndedNoticeTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<SessionsEndedNotice>(
      where: where?.call(SessionsEndedNotice.t),
      orderBy: orderBy?.call(SessionsEndedNotice.t),
      orderByList: orderByList?.call(SessionsEndedNotice.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [SessionsEndedNotice] matching the given query parameters.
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
  Future<SessionsEndedNotice?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SessionsEndedNoticeTable>? where,
    int? offset,
    _is.OrderByBuilder<SessionsEndedNoticeTable>? orderBy,
    _is.OrderByListBuilder<SessionsEndedNoticeTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<SessionsEndedNotice>(
      where: where?.call(SessionsEndedNotice.t),
      orderBy: orderBy?.call(SessionsEndedNotice.t),
      orderByList: orderByList?.call(SessionsEndedNotice.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [SessionsEndedNotice] by its [id] or null if no such row exists.
  Future<SessionsEndedNotice?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<SessionsEndedNotice>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [SessionsEndedNotice]s in the list and returns the inserted rows.
  ///
  /// The returned [SessionsEndedNotice]s will have their `id` fields set.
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
  Future<List<SessionsEndedNotice>> insert(
    _is.DatabaseSession session,
    List<SessionsEndedNotice> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<SessionsEndedNotice>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [SessionsEndedNotice] and returns the inserted row.
  ///
  /// The returned [SessionsEndedNotice] will have its `id` field set.
  Future<SessionsEndedNotice> insertRow(
    _is.DatabaseSession session,
    SessionsEndedNotice row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<SessionsEndedNotice>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [SessionsEndedNotice]s in the list and returns the resulting rows.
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
  /// The returned [SessionsEndedNotice]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SessionsEndedNotice>> upsert(
    _is.DatabaseSession session,
    List<SessionsEndedNotice> rows, {
    required _is.ColumnSelections<SessionsEndedNoticeTable> conflictColumns,
    _is.ColumnSelections<SessionsEndedNoticeTable>? updateColumns,
    _is.WhereExpressionBuilder<SessionsEndedNoticeTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<SessionsEndedNotice>(
      rows,
      conflictColumns: conflictColumns(SessionsEndedNotice.t),
      updateColumns: updateColumns?.call(SessionsEndedNotice.t),
      updateWhere: updateWhere?.call(SessionsEndedNotice.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [SessionsEndedNotice] and returns the resulting row.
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
  /// The returned [SessionsEndedNotice] will have its `id` field set.
  Future<SessionsEndedNotice?> upsertRow(
    _is.DatabaseSession session,
    SessionsEndedNotice row, {
    required _is.ColumnSelections<SessionsEndedNoticeTable> conflictColumns,
    _is.ColumnSelections<SessionsEndedNoticeTable>? updateColumns,
    _is.WhereExpressionBuilder<SessionsEndedNoticeTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<SessionsEndedNotice>(
      row,
      conflictColumns: conflictColumns(SessionsEndedNotice.t),
      updateColumns: updateColumns?.call(SessionsEndedNotice.t),
      updateWhere: updateWhere?.call(SessionsEndedNotice.t),
      transaction: transaction,
    );
  }

  /// Updates all [SessionsEndedNotice]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SessionsEndedNotice>> update(
    _is.DatabaseSession session,
    List<SessionsEndedNotice> rows, {
    _is.ColumnSelections<SessionsEndedNoticeTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<SessionsEndedNotice>(
      rows,
      columns: columns?.call(SessionsEndedNotice.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [SessionsEndedNotice]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<SessionsEndedNotice> updateRow(
    _is.DatabaseSession session,
    SessionsEndedNotice row, {
    _is.ColumnSelections<SessionsEndedNoticeTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<SessionsEndedNotice>(
      row,
      columns: columns?.call(SessionsEndedNotice.t),
      transaction: transaction,
    );
  }

  /// Updates a single [SessionsEndedNotice] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<SessionsEndedNotice?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<SessionsEndedNoticeUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<SessionsEndedNotice>(
      id,
      columnValues: columnValues(SessionsEndedNotice.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [SessionsEndedNotice]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SessionsEndedNotice>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<SessionsEndedNoticeUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<SessionsEndedNoticeTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SessionsEndedNoticeTable>? orderBy,
    _is.OrderByListBuilder<SessionsEndedNoticeTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<SessionsEndedNotice>(
      columnValues: columnValues(SessionsEndedNotice.t.updateTable),
      where: where(SessionsEndedNotice.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(SessionsEndedNotice.t),
      orderByList: orderByList?.call(SessionsEndedNotice.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [SessionsEndedNotice]s in the list and returns the deleted rows.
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
  Future<List<SessionsEndedNotice>> delete(
    _is.DatabaseSession session,
    List<SessionsEndedNotice> rows, {
    _is.OrderByBuilder<SessionsEndedNoticeTable>? orderBy,
    _is.OrderByListBuilder<SessionsEndedNoticeTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<SessionsEndedNotice>(
      rows,
      orderBy: orderBy?.call(SessionsEndedNotice.t),
      orderByList: orderByList?.call(SessionsEndedNotice.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [SessionsEndedNotice].
  Future<SessionsEndedNotice> deleteRow(
    _is.DatabaseSession session,
    SessionsEndedNotice row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<SessionsEndedNotice>(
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
  Future<List<SessionsEndedNotice>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<SessionsEndedNoticeTable> where,
    _is.OrderByBuilder<SessionsEndedNoticeTable>? orderBy,
    _is.OrderByListBuilder<SessionsEndedNoticeTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<SessionsEndedNotice>(
      where: where(SessionsEndedNotice.t),
      orderBy: orderBy?.call(SessionsEndedNotice.t),
      orderByList: orderByList?.call(SessionsEndedNotice.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SessionsEndedNoticeTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<SessionsEndedNotice>(
      where: where?.call(SessionsEndedNotice.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [SessionsEndedNotice] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<SessionsEndedNoticeTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<SessionsEndedNotice>(
      where: where(SessionsEndedNotice.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
