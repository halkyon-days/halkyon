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

import 'package:halkyone_halkyon_server/src/generated/protocol.dart'
    as _ig104ati;
import 'package:serverpod/serverpod.dart' as _is;

import '../studyset/studyset.dart' as _ie5k1jc2;

/// A flashcard in a studyset. Its content lives in its revisions
/// (CardRevision), never in this row: content is append-only (ADR 0001,
/// rule 2). Synced; its space owns it.
abstract class Card
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  Card._({
    this.id,
    this.spaceId,
    required this.studysetId,
    this.studyset,
    required this.position,
  });

  factory Card({
    _is.UuidValue? id,
    int? spaceId,
    required _is.UuidValue studysetId,
    _ie5k1jc2.Studyset? studyset,
    required String position,
  }) = _CardImpl;

  factory Card.fromJson(Map<String, dynamic> jsonSerialization) {
    return Card(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      spaceId: jsonSerialization['spaceId'] as int?,
      studysetId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['studysetId'],
      ),
      studyset: jsonSerialization['studyset'] == null
          ? null
          : _ig104ati.Protocol().deserialize<_ie5k1jc2.Studyset>(
              jsonSerialization['studyset'],
            ),
      position: jsonSerialization['position'] as String,
    );
  }

  static final t = CardTable();

  static const db = CardRepository._();

  @override
  _is.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  _is.UuidValue studysetId;

  /// The studyset the card belongs to; the card goes with it.
  _ie5k1jc2.Studyset? studyset;

  /// Where the card stands in its studyset: a fractional index (decided
  /// 2026-09-30), set when the card is created or imported, the order new cards
  /// and cramming follow. Cards aren't reordered by hand (decided 2026-10-08).
  String position;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [Card]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  Card copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    int? spaceId,
    _is.UuidValue? studysetId,
    _ie5k1jc2.Studyset? studyset = const _UndefinedCard$studyset(),
    String? position,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Card',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'studysetId': studysetId.toJson(),
      if (studyset != null) 'studyset': studyset?.toJson(),
      'position': position,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'Card',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'studysetId': studysetId.toJson(),
      if (studyset != null) 'studyset': studyset?.toJsonForProtocol(),
      'position': position,
    };
  }

  static CardInclude include({_ie5k1jc2.StudysetInclude? studyset}) {
    return CardInclude._(studyset: studyset);
  }

  static CardIncludeList includeList({
    _is.WhereExpressionBuilder<CardTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CardTable>? orderBy,
    _is.OrderByListBuilder<CardTable>? orderByList,
    CardInclude? include,
  }) {
    return CardIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Card.t),
      orderByList: orderByList?.call(Card.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedCard$studyset extends _is.UndefinedSentinel
    implements _ie5k1jc2.Studyset {
  const _UndefinedCard$studyset();
}

class _CardImpl extends Card {
  _CardImpl({
    _is.UuidValue? id,
    int? spaceId,
    required _is.UuidValue studysetId,
    _ie5k1jc2.Studyset? studyset,
    required String position,
  }) : super._(
         id: id,
         spaceId: spaceId,
         studysetId: studysetId,
         studyset: studyset,
         position: position,
       );

  /// Returns a shallow copy of this [Card]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  Card copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    _is.UuidValue? studysetId,
    _ie5k1jc2.Studyset? studyset = const _UndefinedCard$studyset(),
    String? position,
  }) {
    return Card(
      id: id is _is.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      studysetId: studysetId ?? this.studysetId,
      studyset: studyset is _is.UndefinedSentinel
          ? this.studyset?.copyWith()
          : studyset,
      position: position ?? this.position,
    );
  }
}

class CardUpdateTable extends _is.UpdateTable<CardTable> {
  CardUpdateTable(super.table);

  _is.ColumnValue<int, int> spaceId(int? value) => _is.ColumnValue(
    table.spaceId,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> studysetId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.studysetId,
    value,
  );

  _is.ColumnValue<String, String> position(String value) => _is.ColumnValue(
    table.position,
    value,
  );
}

class CardTable extends _is.Table<_is.UuidValue?> {
  CardTable({super.tableRelation}) : super(tableName: 'card') {
    updateTable = CardUpdateTable(this);
    spaceId = _is.ColumnInt(
      'spaceId',
      this,
    );
    studysetId = _is.ColumnUuid(
      'studysetId',
      this,
    );
    position = _is.ColumnString(
      'position',
      this,
    );
  }

  late final CardUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _is.ColumnInt spaceId;

  late final _is.ColumnUuid studysetId;

  /// The studyset the card belongs to; the card goes with it.
  _ie5k1jc2.StudysetTable? _studyset;

  /// Where the card stands in its studyset: a fractional index (decided
  /// 2026-09-30), set when the card is created or imported, the order new cards
  /// and cramming follow. Cards aren't reordered by hand (decided 2026-10-08).
  late final _is.ColumnString position;

  _ie5k1jc2.StudysetTable get studyset {
    if (_studyset != null) return _studyset!;
    _studyset = _is.createRelationTable(
      relationFieldName: 'studyset',
      field: Card.t.studysetId,
      foreignField: _ie5k1jc2.Studyset.t.id,
      tableRelation: tableRelation,
      createTable: (foreignTableRelation) =>
          _ie5k1jc2.StudysetTable(tableRelation: foreignTableRelation),
    );
    return _studyset!;
  }

  @override
  List<_is.Column> get columns => [
    id,
    spaceId,
    studysetId,
    position,
  ];

  @override
  _is.Table? getRelationTable(String relationField) {
    if (relationField == 'studyset') {
      return studyset;
    }
    return null;
  }
}

class CardInclude extends _is.IncludeObject {
  CardInclude._({_ie5k1jc2.StudysetInclude? studyset}) {
    _studyset = studyset;
  }

  _ie5k1jc2.StudysetInclude? _studyset;

  @override
  Map<String, _is.Include?> get includes => {'studyset': _studyset};

  @override
  _is.Table<_is.UuidValue?> get table => Card.t;
}

class CardIncludeList extends _is.IncludeList {
  CardIncludeList._({
    _is.WhereExpressionBuilder<CardTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(Card.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => Card.t;
}

class CardRepository {
  const CardRepository._();

  final attachRow = const CardAttachRowRepository._();

  /// Returns a list of [Card]s matching the given query parameters.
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
  Future<List<Card>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CardTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CardTable>? orderBy,
    _is.OrderByListBuilder<CardTable>? orderByList,
    _is.Transaction? transaction,
    CardInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<Card>(
      where: where?.call(Card.t),
      orderBy: orderBy?.call(Card.t),
      orderByList: orderByList?.call(Card.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [Card]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `Card.t`.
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
  _ida.Stream<List<Card>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CardTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CardTable>? orderBy,
    _is.OrderByListBuilder<CardTable>? orderByList,
    CardInclude? include,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<Card>(
      where: where?.call(Card.t),
      orderBy: orderBy?.call(Card.t),
      orderByList: orderByList?.call(Card.t),
      limit: limit,
      offset: offset,
      include: include,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [Card] matching the given query parameters.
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
  Future<Card?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CardTable>? where,
    int? offset,
    _is.OrderByBuilder<CardTable>? orderBy,
    _is.OrderByListBuilder<CardTable>? orderByList,
    _is.Transaction? transaction,
    CardInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<Card>(
      where: where?.call(Card.t),
      orderBy: orderBy?.call(Card.t),
      orderByList: orderByList?.call(Card.t),
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [Card] by its [id] or null if no such row exists.
  Future<Card?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    CardInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<Card>(
      id,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [Card]s in the list and returns the inserted rows.
  ///
  /// The returned [Card]s will have their `id` fields set.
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
  Future<List<Card>> insert(
    _is.DatabaseSession session,
    List<Card> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<Card>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [Card] and returns the inserted row.
  ///
  /// The returned [Card] will have its `id` field set.
  Future<Card> insertRow(
    _is.DatabaseSession session,
    Card row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<Card>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [Card]s in the list and returns the resulting rows.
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
  /// The returned [Card]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Card>> upsert(
    _is.DatabaseSession session,
    List<Card> rows, {
    required _is.ColumnSelections<CardTable> conflictColumns,
    _is.ColumnSelections<CardTable>? updateColumns,
    _is.WhereExpressionBuilder<CardTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<Card>(
      rows,
      conflictColumns: conflictColumns(Card.t),
      updateColumns: updateColumns?.call(Card.t),
      updateWhere: updateWhere?.call(Card.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [Card] and returns the resulting row.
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
  /// The returned [Card] will have its `id` field set.
  Future<Card?> upsertRow(
    _is.DatabaseSession session,
    Card row, {
    required _is.ColumnSelections<CardTable> conflictColumns,
    _is.ColumnSelections<CardTable>? updateColumns,
    _is.WhereExpressionBuilder<CardTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<Card>(
      row,
      conflictColumns: conflictColumns(Card.t),
      updateColumns: updateColumns?.call(Card.t),
      updateWhere: updateWhere?.call(Card.t),
      transaction: transaction,
    );
  }

  /// Updates all [Card]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Card>> update(
    _is.DatabaseSession session,
    List<Card> rows, {
    _is.ColumnSelections<CardTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<Card>(
      rows,
      columns: columns?.call(Card.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [Card]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<Card> updateRow(
    _is.DatabaseSession session,
    Card row, {
    _is.ColumnSelections<CardTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<Card>(
      row,
      columns: columns?.call(Card.t),
      transaction: transaction,
    );
  }

  /// Updates a single [Card] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<Card?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<CardUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<Card>(
      id,
      columnValues: columnValues(Card.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [Card]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Card>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<CardUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<CardTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CardTable>? orderBy,
    _is.OrderByListBuilder<CardTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<Card>(
      columnValues: columnValues(Card.t.updateTable),
      where: where(Card.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Card.t),
      orderByList: orderByList?.call(Card.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [Card]s in the list and returns the deleted rows.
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
  Future<List<Card>> delete(
    _is.DatabaseSession session,
    List<Card> rows, {
    _is.OrderByBuilder<CardTable>? orderBy,
    _is.OrderByListBuilder<CardTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<Card>(
      rows,
      orderBy: orderBy?.call(Card.t),
      orderByList: orderByList?.call(Card.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [Card].
  Future<Card> deleteRow(
    _is.DatabaseSession session,
    Card row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<Card>(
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
  Future<List<Card>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<CardTable> where,
    _is.OrderByBuilder<CardTable>? orderBy,
    _is.OrderByListBuilder<CardTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<Card>(
      where: where(Card.t),
      orderBy: orderBy?.call(Card.t),
      orderByList: orderByList?.call(Card.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CardTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<Card>(
      where: where?.call(Card.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [Card] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<CardTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<Card>(
      where: where(Card.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}

class CardAttachRowRepository {
  const CardAttachRowRepository._();

  /// Creates a relation between the given [Card] and [Studyset]
  /// by setting the [Card]'s foreign key `studysetId` to refer to the [Studyset].
  Future<void> studyset(
    _is.DatabaseSession session,
    Card card,
    _ie5k1jc2.Studyset studyset, {
    _is.Transaction? transaction,
  }) async {
    if (card.id == null) {
      throw ArgumentError.notNull('card.id');
    }
    if (studyset.id == null) {
      throw ArgumentError.notNull('studyset.id');
    }

    var $card = card.copyWith(studysetId: studyset.id);
    await session.db.updateRow<Card>(
      $card,
      columns: [Card.t.studysetId],
      transaction: transaction,
    );
  }
}
