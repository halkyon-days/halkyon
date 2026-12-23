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

/// The person's burial of a card (ADR 0084, D15, as on the core's marks): the card
/// set aside until the next local day begins on the device looking. Theirs alone,
/// in their own space, so a shared studyset's members never see it; one row a
/// burial, deleted by Unbury. Synced.
abstract class CardBurial
    implements _isd.TableRow<_isc.UuidValue?>, _isc.ProtocolSerialization {
  CardBurial._({
    this.id,
    this.spaceId,
    required this.cardId,
    required this.buriedAt,
  });

  factory CardBurial({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue cardId,
    required DateTime buriedAt,
  }) = _CardBurialImpl;

  factory CardBurial.fromJson(Map<String, dynamic> jsonSerialization) {
    return CardBurial(
      id: jsonSerialization['id'] == null
          ? null
          : _isc.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      spaceId: jsonSerialization['spaceId'] as int?,
      cardId: _isc.UuidValueJsonExtension.fromJson(jsonSerialization['cardId']),
      buriedAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['buriedAt'],
      ),
    );
  }

  static final t = CardBurialTable();

  static const db = CardBurialRepository._();

  @override
  _isc.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  /// The card buried.
  _isc.UuidValue cardId;

  /// When, in UTC. Two devices burying the same card at once make two rows: the
  /// latest counts.
  DateTime buriedAt;

  @override
  _isd.Table<_isc.UuidValue?> get table => t;

  /// Returns a shallow copy of this [CardBurial]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  CardBurial copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    int? spaceId,
    _isc.UuidValue? cardId,
    DateTime? buriedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'CardBurial',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'cardId': cardId.toJson(),
      'buriedAt': buriedAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'CardBurial',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'cardId': cardId.toJson(),
      'buriedAt': buriedAt.toJson(),
    };
  }

  static CardBurialInclude include() {
    return CardBurialInclude._();
  }

  static CardBurialIncludeList includeList({
    _isd.WhereExpressionBuilder<CardBurialTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<CardBurialTable>? orderBy,
    _isd.OrderByListBuilder<CardBurialTable>? orderByList,
    CardBurialInclude? include,
  }) {
    return CardBurialIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(CardBurial.t),
      orderByList: orderByList?.call(CardBurial.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _CardBurialImpl extends CardBurial {
  _CardBurialImpl({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue cardId,
    required DateTime buriedAt,
  }) : super._(
         id: id,
         spaceId: spaceId,
         cardId: cardId,
         buriedAt: buriedAt,
       );

  /// Returns a shallow copy of this [CardBurial]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  CardBurial copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    _isc.UuidValue? cardId,
    DateTime? buriedAt,
  }) {
    return CardBurial(
      id: id is _isc.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      cardId: cardId ?? this.cardId,
      buriedAt: buriedAt ?? this.buriedAt,
    );
  }
}

class CardBurialUpdateTable extends _isd.UpdateTable<CardBurialTable> {
  CardBurialUpdateTable(super.table);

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

  _isd.ColumnValue<DateTime, DateTime> buriedAt(DateTime value) =>
      _isd.ColumnValue(
        table.buriedAt,
        value,
      );
}

class CardBurialTable extends _isd.Table<_isc.UuidValue?> {
  CardBurialTable({super.tableRelation}) : super(tableName: 'card_burial') {
    updateTable = CardBurialUpdateTable(this);
    spaceId = _isd.ColumnInt(
      'spaceId',
      this,
    );
    cardId = _isd.ColumnUuid(
      'cardId',
      this,
    );
    buriedAt = _isd.ColumnDateTime(
      'buriedAt',
      this,
    );
  }

  late final CardBurialUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _isd.ColumnInt spaceId;

  /// The card buried.
  late final _isd.ColumnUuid cardId;

  /// When, in UTC. Two devices burying the same card at once make two rows: the
  /// latest counts.
  late final _isd.ColumnDateTime buriedAt;

  @override
  List<_isd.Column> get columns => [
    id,
    spaceId,
    cardId,
    buriedAt,
  ];
}

class CardBurialInclude extends _isd.IncludeObject {
  CardBurialInclude._();

  @override
  Map<String, _isd.Include?> get includes => {};

  @override
  _isd.Table<_isc.UuidValue?> get table => CardBurial.t;
}

class CardBurialIncludeList extends _isd.IncludeList {
  CardBurialIncludeList._({
    _isd.WhereExpressionBuilder<CardBurialTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(CardBurial.t);
  }

  @override
  Map<String, _isd.Include?> get includes => include?.includes ?? {};

  @override
  _isd.Table<_isc.UuidValue?> get table => CardBurial.t;
}

class CardBurialRepository {
  const CardBurialRepository._();

  /// Returns a list of [CardBurial]s matching the given query parameters.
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
  Future<List<CardBurial>> find(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<CardBurialTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<CardBurialTable>? orderBy,
    _isd.OrderByListBuilder<CardBurialTable>? orderByList,
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<CardBurial>(
      where: where?.call(CardBurial.t),
      orderBy: orderBy?.call(CardBurial.t),
      orderByList: orderByList?.call(CardBurial.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [CardBurial]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `CardBurial.t`.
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
  _ida.Stream<List<CardBurial>> watch(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<CardBurialTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<CardBurialTable>? orderBy,
    _isd.OrderByListBuilder<CardBurialTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_isd.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<CardBurial>(
      where: where?.call(CardBurial.t),
      orderBy: orderBy?.call(CardBurial.t),
      orderByList: orderByList?.call(CardBurial.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [CardBurial] matching the given query parameters.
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
  Future<CardBurial?> findFirstRow(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<CardBurialTable>? where,
    int? offset,
    _isd.OrderByBuilder<CardBurialTable>? orderBy,
    _isd.OrderByListBuilder<CardBurialTable>? orderByList,
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<CardBurial>(
      where: where?.call(CardBurial.t),
      orderBy: orderBy?.call(CardBurial.t),
      orderByList: orderByList?.call(CardBurial.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [CardBurial] by its [id] or null if no such row exists.
  Future<CardBurial?> findById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<CardBurial>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [CardBurial]s in the list and returns the inserted rows.
  ///
  /// The returned [CardBurial]s will have their `id` fields set.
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
  Future<List<CardBurial>> insert(
    _isd.DatabaseSession session,
    List<CardBurial> rows, {
    _isd.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<CardBurial>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [CardBurial] and returns the inserted row.
  ///
  /// The returned [CardBurial] will have its `id` field set.
  Future<CardBurial> insertRow(
    _isd.DatabaseSession session,
    CardBurial row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.insertRow<CardBurial>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [CardBurial]s in the list and returns the resulting rows.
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
  /// The returned [CardBurial]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CardBurial>> upsert(
    _isd.DatabaseSession session,
    List<CardBurial> rows, {
    required _isd.ColumnSelections<CardBurialTable> conflictColumns,
    _isd.ColumnSelections<CardBurialTable>? updateColumns,
    _isd.WhereExpressionBuilder<CardBurialTable>? updateWhere,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<CardBurial>(
      rows,
      conflictColumns: conflictColumns(CardBurial.t),
      updateColumns: updateColumns?.call(CardBurial.t),
      updateWhere: updateWhere?.call(CardBurial.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [CardBurial] and returns the resulting row.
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
  /// The returned [CardBurial] will have its `id` field set.
  Future<CardBurial?> upsertRow(
    _isd.DatabaseSession session,
    CardBurial row, {
    required _isd.ColumnSelections<CardBurialTable> conflictColumns,
    _isd.ColumnSelections<CardBurialTable>? updateColumns,
    _isd.WhereExpressionBuilder<CardBurialTable>? updateWhere,
    _isd.Transaction? transaction,
  }) async {
    return session.db.upsertRow<CardBurial>(
      row,
      conflictColumns: conflictColumns(CardBurial.t),
      updateColumns: updateColumns?.call(CardBurial.t),
      updateWhere: updateWhere?.call(CardBurial.t),
      transaction: transaction,
    );
  }

  /// Updates all [CardBurial]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CardBurial>> update(
    _isd.DatabaseSession session,
    List<CardBurial> rows, {
    _isd.ColumnSelections<CardBurialTable>? columns,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<CardBurial>(
      rows,
      columns: columns?.call(CardBurial.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [CardBurial]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<CardBurial> updateRow(
    _isd.DatabaseSession session,
    CardBurial row, {
    _isd.ColumnSelections<CardBurialTable>? columns,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateRow<CardBurial>(
      row,
      columns: columns?.call(CardBurial.t),
      transaction: transaction,
    );
  }

  /// Updates a single [CardBurial] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<CardBurial?> updateById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    required _isd.ColumnValueListBuilder<CardBurialUpdateTable> columnValues,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateById<CardBurial>(
      id,
      columnValues: columnValues(CardBurial.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [CardBurial]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CardBurial>> updateWhere(
    _isd.DatabaseSession session, {
    required _isd.ColumnValueListBuilder<CardBurialUpdateTable> columnValues,
    required _isd.WhereExpressionBuilder<CardBurialTable> where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<CardBurialTable>? orderBy,
    _isd.OrderByListBuilder<CardBurialTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<CardBurial>(
      columnValues: columnValues(CardBurial.t.updateTable),
      where: where(CardBurial.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(CardBurial.t),
      orderByList: orderByList?.call(CardBurial.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [CardBurial]s in the list and returns the deleted rows.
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
  Future<List<CardBurial>> delete(
    _isd.DatabaseSession session,
    List<CardBurial> rows, {
    _isd.OrderByBuilder<CardBurialTable>? orderBy,
    _isd.OrderByListBuilder<CardBurialTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<CardBurial>(
      rows,
      orderBy: orderBy?.call(CardBurial.t),
      orderByList: orderByList?.call(CardBurial.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [CardBurial].
  Future<CardBurial> deleteRow(
    _isd.DatabaseSession session,
    CardBurial row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.deleteRow<CardBurial>(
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
  Future<List<CardBurial>> deleteWhere(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<CardBurialTable> where,
    _isd.OrderByBuilder<CardBurialTable>? orderBy,
    _isd.OrderByListBuilder<CardBurialTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<CardBurial>(
      where: where(CardBurial.t),
      orderBy: orderBy?.call(CardBurial.t),
      orderByList: orderByList?.call(CardBurial.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<CardBurialTable>? where,
    int? limit,
    _isd.Transaction? transaction,
  }) async {
    return session.db.count<CardBurial>(
      where: where?.call(CardBurial.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [CardBurial] rows matching the [where] expression.
  Future<void> lockRows(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<CardBurialTable> where,
    required _isd.LockMode lockMode,
    required _isd.Transaction transaction,
    _isd.LockBehavior lockBehavior = _isd.LockBehavior.wait,
  }) async {
    return session.db.lockRows<CardBurial>(
      where: where(CardBurial.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
