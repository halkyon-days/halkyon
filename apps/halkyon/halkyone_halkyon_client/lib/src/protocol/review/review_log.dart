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

import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'package:serverpod_database/serverpod_database.dart' as _isd;

/// One rating of a card, never changed once written: a card's schedule isn't
/// stored but derived on each device by replaying its reviews in time order,
/// so reviews from different devices never conflict (decided 2026-09-30).
/// Synced; the review goes with its card.
abstract class ReviewLog
    implements _isd.TableRow<_isc.UuidValue?>, _isc.ProtocolSerialization {
  ReviewLog._({
    this.id,
    this.spaceId,
    required this.cardId,
    required this.rating,
    required this.reviewedAt,
    required this.durationMs,
    String? mode,
  }) : mode = mode ?? 'review';

  factory ReviewLog({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue cardId,
    required int rating,
    required DateTime reviewedAt,
    required int durationMs,
    String? mode,
  }) = _ReviewLogImpl;

  factory ReviewLog.fromJson(Map<String, dynamic> jsonSerialization) {
    return ReviewLog(
      id: jsonSerialization['id'] == null
          ? null
          : _isc.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      spaceId: jsonSerialization['spaceId'] as int?,
      cardId: _isc.UuidValueJsonExtension.fromJson(jsonSerialization['cardId']),
      rating: jsonSerialization['rating'] as int,
      reviewedAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['reviewedAt'],
      ),
      durationMs: jsonSerialization['durationMs'] as int,
      mode: jsonSerialization['mode'] as String?,
    );
  }

  static final t = ReviewLogTable();

  static const db = ReviewLogRepository._();

  @override
  _isc.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  /// The card reviewed.
  _isc.UuidValue cardId;

  /// How well it was recalled, FSRS's ratings: 1 again, 2 hard, 3 good,
  /// 4 easy.
  int rating;

  /// When, in UTC.
  DateTime reviewedAt;

  /// How long answering took, from showing the card to rating it, in
  /// milliseconds.
  int durationMs;

  /// How the card was studied (ADR 0004): 'review' (front to back), 'reverse'
  /// (back to front, with a schedule of its own, as Anki's reverse cards have),
  /// 'write' (written by hand, stroke by stroke, with a schedule of its own),
  /// or 'cram' (outside the schedule: counts for streaks and the activity
  /// heatmap, never moves a schedule). Reviews from before modes are 'review'.
  /// 'reset' is no rating but a fresh start: the card's schedules replay only
  /// what follows it, its rating means nothing.
  String mode;

  @override
  _isd.Table<_isc.UuidValue?> get table => t;

  /// Returns a shallow copy of this [ReviewLog]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  ReviewLog copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    int? spaceId,
    _isc.UuidValue? cardId,
    int? rating,
    DateTime? reviewedAt,
    int? durationMs,
    String? mode,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ReviewLog',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'cardId': cardId.toJson(),
      'rating': rating,
      'reviewedAt': reviewedAt.toJson(),
      'durationMs': durationMs,
      'mode': mode,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'ReviewLog',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'cardId': cardId.toJson(),
      'rating': rating,
      'reviewedAt': reviewedAt.toJson(),
      'durationMs': durationMs,
      'mode': mode,
    };
  }

  static ReviewLogInclude include() {
    return ReviewLogInclude._();
  }

  static ReviewLogIncludeList includeList({
    _isd.WhereExpressionBuilder<ReviewLogTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<ReviewLogTable>? orderBy,
    _isd.OrderByListBuilder<ReviewLogTable>? orderByList,
    ReviewLogInclude? include,
  }) {
    return ReviewLogIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ReviewLog.t),
      orderByList: orderByList?.call(ReviewLog.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ReviewLogImpl extends ReviewLog {
  _ReviewLogImpl({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue cardId,
    required int rating,
    required DateTime reviewedAt,
    required int durationMs,
    String? mode,
  }) : super._(
         id: id,
         spaceId: spaceId,
         cardId: cardId,
         rating: rating,
         reviewedAt: reviewedAt,
         durationMs: durationMs,
         mode: mode,
       );

  /// Returns a shallow copy of this [ReviewLog]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  ReviewLog copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    _isc.UuidValue? cardId,
    int? rating,
    DateTime? reviewedAt,
    int? durationMs,
    String? mode,
  }) {
    return ReviewLog(
      id: id is _isc.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      cardId: cardId ?? this.cardId,
      rating: rating ?? this.rating,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      durationMs: durationMs ?? this.durationMs,
      mode: mode ?? this.mode,
    );
  }
}

class ReviewLogUpdateTable extends _isd.UpdateTable<ReviewLogTable> {
  ReviewLogUpdateTable(super.table);

  _isd.ColumnValue<int, int> spaceId(int? value) => _isd.ColumnValue(
    table.spaceId,
    value,
  );

  _isd.ColumnValue<_isc.UuidValue, _isc.UuidValue> cardId(
    _isc.UuidValue value,
  ) => _isd.ColumnValue(
    table.cardId,
    value,
  );

  _isd.ColumnValue<int, int> rating(int value) => _isd.ColumnValue(
    table.rating,
    value,
  );

  _isd.ColumnValue<DateTime, DateTime> reviewedAt(DateTime value) =>
      _isd.ColumnValue(
        table.reviewedAt,
        value,
      );

  _isd.ColumnValue<int, int> durationMs(int value) => _isd.ColumnValue(
    table.durationMs,
    value,
  );

  _isd.ColumnValue<String, String> mode(String value) => _isd.ColumnValue(
    table.mode,
    value,
  );
}

class ReviewLogTable extends _isd.Table<_isc.UuidValue?> {
  ReviewLogTable({super.tableRelation}) : super(tableName: 'review_log') {
    updateTable = ReviewLogUpdateTable(this);
    spaceId = _isd.ColumnInt(
      'spaceId',
      this,
    );
    cardId = _isd.ColumnUuid(
      'cardId',
      this,
    );
    rating = _isd.ColumnInt(
      'rating',
      this,
    );
    reviewedAt = _isd.ColumnDateTime(
      'reviewedAt',
      this,
    );
    durationMs = _isd.ColumnInt(
      'durationMs',
      this,
    );
    mode = _isd.ColumnString(
      'mode',
      this,
      hasDefault: true,
    );
  }

  late final ReviewLogUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _isd.ColumnInt spaceId;

  /// The card reviewed.
  late final _isd.ColumnUuid cardId;

  /// How well it was recalled, FSRS's ratings: 1 again, 2 hard, 3 good,
  /// 4 easy.
  late final _isd.ColumnInt rating;

  /// When, in UTC.
  late final _isd.ColumnDateTime reviewedAt;

  /// How long answering took, from showing the card to rating it, in
  /// milliseconds.
  late final _isd.ColumnInt durationMs;

  /// How the card was studied (ADR 0004): 'review' (front to back), 'reverse'
  /// (back to front, with a schedule of its own, as Anki's reverse cards have),
  /// 'write' (written by hand, stroke by stroke, with a schedule of its own),
  /// or 'cram' (outside the schedule: counts for streaks and the activity
  /// heatmap, never moves a schedule). Reviews from before modes are 'review'.
  /// 'reset' is no rating but a fresh start: the card's schedules replay only
  /// what follows it, its rating means nothing.
  late final _isd.ColumnString mode;

  @override
  List<_isd.Column> get columns => [
    id,
    spaceId,
    cardId,
    rating,
    reviewedAt,
    durationMs,
    mode,
  ];
}

class ReviewLogInclude extends _isd.IncludeObject {
  ReviewLogInclude._();

  @override
  Map<String, _isd.Include?> get includes => {};

  @override
  _isd.Table<_isc.UuidValue?> get table => ReviewLog.t;
}

class ReviewLogIncludeList extends _isd.IncludeList {
  ReviewLogIncludeList._({
    _isd.WhereExpressionBuilder<ReviewLogTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(ReviewLog.t);
  }

  @override
  Map<String, _isd.Include?> get includes => include?.includes ?? {};

  @override
  _isd.Table<_isc.UuidValue?> get table => ReviewLog.t;
}

class ReviewLogRepository {
  const ReviewLogRepository._();

  /// Returns a list of [ReviewLog]s matching the given query parameters.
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
  Future<List<ReviewLog>> find(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<ReviewLogTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<ReviewLogTable>? orderBy,
    _isd.OrderByListBuilder<ReviewLogTable>? orderByList,
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<ReviewLog>(
      where: where?.call(ReviewLog.t),
      orderBy: orderBy?.call(ReviewLog.t),
      orderByList: orderByList?.call(ReviewLog.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [ReviewLog]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `ReviewLog.t`.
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
  _ida.Stream<List<ReviewLog>> watch(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<ReviewLogTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<ReviewLogTable>? orderBy,
    _isd.OrderByListBuilder<ReviewLogTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_isd.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<ReviewLog>(
      where: where?.call(ReviewLog.t),
      orderBy: orderBy?.call(ReviewLog.t),
      orderByList: orderByList?.call(ReviewLog.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [ReviewLog] matching the given query parameters.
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
  Future<ReviewLog?> findFirstRow(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<ReviewLogTable>? where,
    int? offset,
    _isd.OrderByBuilder<ReviewLogTable>? orderBy,
    _isd.OrderByListBuilder<ReviewLogTable>? orderByList,
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<ReviewLog>(
      where: where?.call(ReviewLog.t),
      orderBy: orderBy?.call(ReviewLog.t),
      orderByList: orderByList?.call(ReviewLog.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [ReviewLog] by its [id] or null if no such row exists.
  Future<ReviewLog?> findById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<ReviewLog>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [ReviewLog]s in the list and returns the inserted rows.
  ///
  /// The returned [ReviewLog]s will have their `id` fields set.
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
  Future<List<ReviewLog>> insert(
    _isd.DatabaseSession session,
    List<ReviewLog> rows, {
    _isd.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<ReviewLog>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [ReviewLog] and returns the inserted row.
  ///
  /// The returned [ReviewLog] will have its `id` field set.
  Future<ReviewLog> insertRow(
    _isd.DatabaseSession session,
    ReviewLog row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.insertRow<ReviewLog>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [ReviewLog]s in the list and returns the resulting rows.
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
  /// The returned [ReviewLog]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ReviewLog>> upsert(
    _isd.DatabaseSession session,
    List<ReviewLog> rows, {
    required _isd.ColumnSelections<ReviewLogTable> conflictColumns,
    _isd.ColumnSelections<ReviewLogTable>? updateColumns,
    _isd.WhereExpressionBuilder<ReviewLogTable>? updateWhere,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<ReviewLog>(
      rows,
      conflictColumns: conflictColumns(ReviewLog.t),
      updateColumns: updateColumns?.call(ReviewLog.t),
      updateWhere: updateWhere?.call(ReviewLog.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [ReviewLog] and returns the resulting row.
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
  /// The returned [ReviewLog] will have its `id` field set.
  Future<ReviewLog?> upsertRow(
    _isd.DatabaseSession session,
    ReviewLog row, {
    required _isd.ColumnSelections<ReviewLogTable> conflictColumns,
    _isd.ColumnSelections<ReviewLogTable>? updateColumns,
    _isd.WhereExpressionBuilder<ReviewLogTable>? updateWhere,
    _isd.Transaction? transaction,
  }) async {
    return session.db.upsertRow<ReviewLog>(
      row,
      conflictColumns: conflictColumns(ReviewLog.t),
      updateColumns: updateColumns?.call(ReviewLog.t),
      updateWhere: updateWhere?.call(ReviewLog.t),
      transaction: transaction,
    );
  }

  /// Updates all [ReviewLog]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ReviewLog>> update(
    _isd.DatabaseSession session,
    List<ReviewLog> rows, {
    _isd.ColumnSelections<ReviewLogTable>? columns,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<ReviewLog>(
      rows,
      columns: columns?.call(ReviewLog.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [ReviewLog]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<ReviewLog> updateRow(
    _isd.DatabaseSession session,
    ReviewLog row, {
    _isd.ColumnSelections<ReviewLogTable>? columns,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateRow<ReviewLog>(
      row,
      columns: columns?.call(ReviewLog.t),
      transaction: transaction,
    );
  }

  /// Updates a single [ReviewLog] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<ReviewLog?> updateById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    required _isd.ColumnValueListBuilder<ReviewLogUpdateTable> columnValues,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateById<ReviewLog>(
      id,
      columnValues: columnValues(ReviewLog.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [ReviewLog]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ReviewLog>> updateWhere(
    _isd.DatabaseSession session, {
    required _isd.ColumnValueListBuilder<ReviewLogUpdateTable> columnValues,
    required _isd.WhereExpressionBuilder<ReviewLogTable> where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<ReviewLogTable>? orderBy,
    _isd.OrderByListBuilder<ReviewLogTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<ReviewLog>(
      columnValues: columnValues(ReviewLog.t.updateTable),
      where: where(ReviewLog.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ReviewLog.t),
      orderByList: orderByList?.call(ReviewLog.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [ReviewLog]s in the list and returns the deleted rows.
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
  Future<List<ReviewLog>> delete(
    _isd.DatabaseSession session,
    List<ReviewLog> rows, {
    _isd.OrderByBuilder<ReviewLogTable>? orderBy,
    _isd.OrderByListBuilder<ReviewLogTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<ReviewLog>(
      rows,
      orderBy: orderBy?.call(ReviewLog.t),
      orderByList: orderByList?.call(ReviewLog.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [ReviewLog].
  Future<ReviewLog> deleteRow(
    _isd.DatabaseSession session,
    ReviewLog row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.deleteRow<ReviewLog>(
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
  Future<List<ReviewLog>> deleteWhere(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<ReviewLogTable> where,
    _isd.OrderByBuilder<ReviewLogTable>? orderBy,
    _isd.OrderByListBuilder<ReviewLogTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<ReviewLog>(
      where: where(ReviewLog.t),
      orderBy: orderBy?.call(ReviewLog.t),
      orderByList: orderByList?.call(ReviewLog.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<ReviewLogTable>? where,
    int? limit,
    _isd.Transaction? transaction,
  }) async {
    return session.db.count<ReviewLog>(
      where: where?.call(ReviewLog.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [ReviewLog] rows matching the [where] expression.
  Future<void> lockRows(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<ReviewLogTable> where,
    required _isd.LockMode lockMode,
    required _isd.Transaction transaction,
    _isd.LockBehavior lockBehavior = _isd.LockBehavior.wait,
  }) async {
    return session.db.lockRows<ReviewLog>(
      where: where(ReviewLog.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
