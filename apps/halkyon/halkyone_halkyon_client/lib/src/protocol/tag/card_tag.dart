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

import 'package:halkyone_halkyon_client/src/protocol/protocol.dart'
    as _it1aqsy8;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'package:serverpod_database/serverpod_database.dart' as _isd;

import '../tag/tag.dart' as _isqed5gg;

/// A card having a tag (ADR 0004): one row per assignment, never updated. Removing
/// the tag deletes the row, and adding it on another device at the same time
/// makes a new row, so concurrent edits merge without losing either; a card
/// with the same tag twice counts once. Synced; goes with its card and its tag.
abstract class CardTag
    implements _isd.TableRow<_isc.UuidValue?>, _isc.ProtocolSerialization {
  CardTag._({
    this.id,
    this.spaceId,
    required this.cardId,
    required this.tagId,
    this.tag,
  });

  factory CardTag({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue cardId,
    required _isc.UuidValue tagId,
    _isqed5gg.Tag? tag,
  }) = _CardTagImpl;

  factory CardTag.fromJson(Map<String, dynamic> jsonSerialization) {
    return CardTag(
      id: jsonSerialization['id'] == null
          ? null
          : _isc.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      spaceId: jsonSerialization['spaceId'] as int?,
      cardId: _isc.UuidValueJsonExtension.fromJson(jsonSerialization['cardId']),
      tagId: _isc.UuidValueJsonExtension.fromJson(jsonSerialization['tagId']),
      tag: jsonSerialization['tag'] == null
          ? null
          : _it1aqsy8.Protocol().deserialize<_isqed5gg.Tag>(
              jsonSerialization['tag'],
            ),
    );
  }

  static final t = CardTagTable();

  static const db = CardTagRepository._();

  @override
  _isc.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  /// The card tagged.
  _isc.UuidValue cardId;

  _isc.UuidValue tagId;

  /// The tag it has.
  _isqed5gg.Tag? tag;

  @override
  _isd.Table<_isc.UuidValue?> get table => t;

  /// Returns a shallow copy of this [CardTag]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  CardTag copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    int? spaceId,
    _isc.UuidValue? cardId,
    _isc.UuidValue? tagId,
    _isqed5gg.Tag? tag = const _UndefinedCardTag$tag(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'CardTag',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'cardId': cardId.toJson(),
      'tagId': tagId.toJson(),
      if (tag != null) 'tag': tag?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'CardTag',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'cardId': cardId.toJson(),
      'tagId': tagId.toJson(),
      if (tag != null) 'tag': tag?.toJsonForProtocol(),
    };
  }

  static CardTagInclude include({_isqed5gg.TagInclude? tag}) {
    return CardTagInclude._(tag: tag);
  }

  static CardTagIncludeList includeList({
    _isd.WhereExpressionBuilder<CardTagTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<CardTagTable>? orderBy,
    _isd.OrderByListBuilder<CardTagTable>? orderByList,
    CardTagInclude? include,
  }) {
    return CardTagIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(CardTag.t),
      orderByList: orderByList?.call(CardTag.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedCardTag$tag extends _isc.UndefinedSentinel
    implements _isqed5gg.Tag {
  const _UndefinedCardTag$tag();
}

class _CardTagImpl extends CardTag {
  _CardTagImpl({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue cardId,
    required _isc.UuidValue tagId,
    _isqed5gg.Tag? tag,
  }) : super._(
         id: id,
         spaceId: spaceId,
         cardId: cardId,
         tagId: tagId,
         tag: tag,
       );

  /// Returns a shallow copy of this [CardTag]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  CardTag copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    _isc.UuidValue? cardId,
    _isc.UuidValue? tagId,
    _isqed5gg.Tag? tag = const _UndefinedCardTag$tag(),
  }) {
    return CardTag(
      id: id is _isc.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      cardId: cardId ?? this.cardId,
      tagId: tagId ?? this.tagId,
      tag: tag is _isc.UndefinedSentinel ? this.tag?.copyWith() : tag,
    );
  }
}

class CardTagUpdateTable extends _isd.UpdateTable<CardTagTable> {
  CardTagUpdateTable(super.table);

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

  _isd.ColumnValue<_isc.UuidValue, _isc.UuidValue> tagId(
    _isc.UuidValue value,
  ) => _isd.ColumnValue(
    table.tagId,
    value,
  );
}

class CardTagTable extends _isd.Table<_isc.UuidValue?> {
  CardTagTable({super.tableRelation}) : super(tableName: 'card_tag') {
    updateTable = CardTagUpdateTable(this);
    spaceId = _isd.ColumnInt(
      'spaceId',
      this,
    );
    cardId = _isd.ColumnUuid(
      'cardId',
      this,
    );
    tagId = _isd.ColumnUuid(
      'tagId',
      this,
    );
  }

  late final CardTagUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _isd.ColumnInt spaceId;

  /// The card tagged.
  late final _isd.ColumnUuid cardId;

  late final _isd.ColumnUuid tagId;

  /// The tag it has.
  _isqed5gg.TagTable? _tag;

  _isqed5gg.TagTable get tag {
    if (_tag != null) return _tag!;
    _tag = _isd.createRelationTable(
      relationFieldName: 'tag',
      field: CardTag.t.tagId,
      foreignField: _isqed5gg.Tag.t.id,
      tableRelation: tableRelation,
      createTable: (foreignTableRelation) =>
          _isqed5gg.TagTable(tableRelation: foreignTableRelation),
    );
    return _tag!;
  }

  @override
  List<_isd.Column> get columns => [
    id,
    spaceId,
    cardId,
    tagId,
  ];

  @override
  _isd.Table? getRelationTable(String relationField) {
    if (relationField == 'tag') {
      return tag;
    }
    return null;
  }
}

class CardTagInclude extends _isd.IncludeObject {
  CardTagInclude._({_isqed5gg.TagInclude? tag}) {
    _tag = tag;
  }

  _isqed5gg.TagInclude? _tag;

  @override
  Map<String, _isd.Include?> get includes => {'tag': _tag};

  @override
  _isd.Table<_isc.UuidValue?> get table => CardTag.t;
}

class CardTagIncludeList extends _isd.IncludeList {
  CardTagIncludeList._({
    _isd.WhereExpressionBuilder<CardTagTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(CardTag.t);
  }

  @override
  Map<String, _isd.Include?> get includes => include?.includes ?? {};

  @override
  _isd.Table<_isc.UuidValue?> get table => CardTag.t;
}

class CardTagRepository {
  const CardTagRepository._();

  final attachRow = const CardTagAttachRowRepository._();

  /// Returns a list of [CardTag]s matching the given query parameters.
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
  Future<List<CardTag>> find(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<CardTagTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<CardTagTable>? orderBy,
    _isd.OrderByListBuilder<CardTagTable>? orderByList,
    _isd.Transaction? transaction,
    CardTagInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<CardTag>(
      where: where?.call(CardTag.t),
      orderBy: orderBy?.call(CardTag.t),
      orderByList: orderByList?.call(CardTag.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [CardTag]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `CardTag.t`.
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
  _ida.Stream<List<CardTag>> watch(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<CardTagTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<CardTagTable>? orderBy,
    _isd.OrderByListBuilder<CardTagTable>? orderByList,
    CardTagInclude? include,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_isd.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<CardTag>(
      where: where?.call(CardTag.t),
      orderBy: orderBy?.call(CardTag.t),
      orderByList: orderByList?.call(CardTag.t),
      limit: limit,
      offset: offset,
      include: include,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [CardTag] matching the given query parameters.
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
  Future<CardTag?> findFirstRow(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<CardTagTable>? where,
    int? offset,
    _isd.OrderByBuilder<CardTagTable>? orderBy,
    _isd.OrderByListBuilder<CardTagTable>? orderByList,
    _isd.Transaction? transaction,
    CardTagInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<CardTag>(
      where: where?.call(CardTag.t),
      orderBy: orderBy?.call(CardTag.t),
      orderByList: orderByList?.call(CardTag.t),
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [CardTag] by its [id] or null if no such row exists.
  Future<CardTag?> findById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    _isd.Transaction? transaction,
    CardTagInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<CardTag>(
      id,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [CardTag]s in the list and returns the inserted rows.
  ///
  /// The returned [CardTag]s will have their `id` fields set.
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
  Future<List<CardTag>> insert(
    _isd.DatabaseSession session,
    List<CardTag> rows, {
    _isd.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<CardTag>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [CardTag] and returns the inserted row.
  ///
  /// The returned [CardTag] will have its `id` field set.
  Future<CardTag> insertRow(
    _isd.DatabaseSession session,
    CardTag row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.insertRow<CardTag>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [CardTag]s in the list and returns the resulting rows.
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
  /// The returned [CardTag]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CardTag>> upsert(
    _isd.DatabaseSession session,
    List<CardTag> rows, {
    required _isd.ColumnSelections<CardTagTable> conflictColumns,
    _isd.ColumnSelections<CardTagTable>? updateColumns,
    _isd.WhereExpressionBuilder<CardTagTable>? updateWhere,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<CardTag>(
      rows,
      conflictColumns: conflictColumns(CardTag.t),
      updateColumns: updateColumns?.call(CardTag.t),
      updateWhere: updateWhere?.call(CardTag.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [CardTag] and returns the resulting row.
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
  /// The returned [CardTag] will have its `id` field set.
  Future<CardTag?> upsertRow(
    _isd.DatabaseSession session,
    CardTag row, {
    required _isd.ColumnSelections<CardTagTable> conflictColumns,
    _isd.ColumnSelections<CardTagTable>? updateColumns,
    _isd.WhereExpressionBuilder<CardTagTable>? updateWhere,
    _isd.Transaction? transaction,
  }) async {
    return session.db.upsertRow<CardTag>(
      row,
      conflictColumns: conflictColumns(CardTag.t),
      updateColumns: updateColumns?.call(CardTag.t),
      updateWhere: updateWhere?.call(CardTag.t),
      transaction: transaction,
    );
  }

  /// Updates all [CardTag]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CardTag>> update(
    _isd.DatabaseSession session,
    List<CardTag> rows, {
    _isd.ColumnSelections<CardTagTable>? columns,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<CardTag>(
      rows,
      columns: columns?.call(CardTag.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [CardTag]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<CardTag> updateRow(
    _isd.DatabaseSession session,
    CardTag row, {
    _isd.ColumnSelections<CardTagTable>? columns,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateRow<CardTag>(
      row,
      columns: columns?.call(CardTag.t),
      transaction: transaction,
    );
  }

  /// Updates a single [CardTag] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<CardTag?> updateById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    required _isd.ColumnValueListBuilder<CardTagUpdateTable> columnValues,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateById<CardTag>(
      id,
      columnValues: columnValues(CardTag.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [CardTag]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CardTag>> updateWhere(
    _isd.DatabaseSession session, {
    required _isd.ColumnValueListBuilder<CardTagUpdateTable> columnValues,
    required _isd.WhereExpressionBuilder<CardTagTable> where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<CardTagTable>? orderBy,
    _isd.OrderByListBuilder<CardTagTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<CardTag>(
      columnValues: columnValues(CardTag.t.updateTable),
      where: where(CardTag.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(CardTag.t),
      orderByList: orderByList?.call(CardTag.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [CardTag]s in the list and returns the deleted rows.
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
  Future<List<CardTag>> delete(
    _isd.DatabaseSession session,
    List<CardTag> rows, {
    _isd.OrderByBuilder<CardTagTable>? orderBy,
    _isd.OrderByListBuilder<CardTagTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<CardTag>(
      rows,
      orderBy: orderBy?.call(CardTag.t),
      orderByList: orderByList?.call(CardTag.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [CardTag].
  Future<CardTag> deleteRow(
    _isd.DatabaseSession session,
    CardTag row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.deleteRow<CardTag>(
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
  Future<List<CardTag>> deleteWhere(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<CardTagTable> where,
    _isd.OrderByBuilder<CardTagTable>? orderBy,
    _isd.OrderByListBuilder<CardTagTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<CardTag>(
      where: where(CardTag.t),
      orderBy: orderBy?.call(CardTag.t),
      orderByList: orderByList?.call(CardTag.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<CardTagTable>? where,
    int? limit,
    _isd.Transaction? transaction,
  }) async {
    return session.db.count<CardTag>(
      where: where?.call(CardTag.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [CardTag] rows matching the [where] expression.
  Future<void> lockRows(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<CardTagTable> where,
    required _isd.LockMode lockMode,
    required _isd.Transaction transaction,
    _isd.LockBehavior lockBehavior = _isd.LockBehavior.wait,
  }) async {
    return session.db.lockRows<CardTag>(
      where: where(CardTag.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}

class CardTagAttachRowRepository {
  const CardTagAttachRowRepository._();

  /// Creates a relation between the given [CardTag] and [Tag]
  /// by setting the [CardTag]'s foreign key `tagId` to refer to the [Tag].
  Future<void> tag(
    _isd.DatabaseSession session,
    CardTag cardTag,
    _isqed5gg.Tag tag, {
    _isd.Transaction? transaction,
  }) async {
    if (cardTag.id == null) {
      throw ArgumentError.notNull('cardTag.id');
    }
    if (tag.id == null) {
      throw ArgumentError.notNull('tag.id');
    }

    var $cardTag = cardTag.copyWith(tagId: tag.id);
    await session.db.updateRow<CardTag>(
      $cardTag,
      columns: [CardTag.t.tagId],
      transaction: transaction,
    );
  }
}
