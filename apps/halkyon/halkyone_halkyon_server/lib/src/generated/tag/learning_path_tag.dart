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

import '../tag/tag.dart' as _isqed5gg;

/// A learning path having a tag, as CardTag is for cards (ADR 0004): one row per
/// assignment, never updated, so concurrent edits merge without losing either; a
/// path with the same tag twice counts once. Paths share the person's tags with
/// cards and notes. Synced; goes with its path and its tag.
abstract class LearningPathTag
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  LearningPathTag._({
    this.id,
    this.spaceId,
    required this.pathId,
    required this.tagId,
    this.tag,
  });

  factory LearningPathTag({
    _is.UuidValue? id,
    int? spaceId,
    required _is.UuidValue pathId,
    required _is.UuidValue tagId,
    _isqed5gg.Tag? tag,
  }) = _LearningPathTagImpl;

  factory LearningPathTag.fromJson(Map<String, dynamic> jsonSerialization) {
    return LearningPathTag(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      spaceId: jsonSerialization['spaceId'] as int?,
      pathId: _is.UuidValueJsonExtension.fromJson(jsonSerialization['pathId']),
      tagId: _is.UuidValueJsonExtension.fromJson(jsonSerialization['tagId']),
      tag: jsonSerialization['tag'] == null
          ? null
          : _ig104ati.Protocol().deserialize<_isqed5gg.Tag>(
              jsonSerialization['tag'],
            ),
    );
  }

  static final t = LearningPathTagTable();

  static const db = LearningPathTagRepository._();

  @override
  _is.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  /// The path tagged.
  _is.UuidValue pathId;

  _is.UuidValue tagId;

  /// The tag it has.
  _isqed5gg.Tag? tag;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [LearningPathTag]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  LearningPathTag copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    int? spaceId,
    _is.UuidValue? pathId,
    _is.UuidValue? tagId,
    _isqed5gg.Tag? tag = const _UndefinedLearningPathTag$tag(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'LearningPathTag',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'pathId': pathId.toJson(),
      'tagId': tagId.toJson(),
      if (tag != null) 'tag': tag?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'LearningPathTag',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'pathId': pathId.toJson(),
      'tagId': tagId.toJson(),
      if (tag != null) 'tag': tag?.toJsonForProtocol(),
    };
  }

  static LearningPathTagInclude include({_isqed5gg.TagInclude? tag}) {
    return LearningPathTagInclude._(tag: tag);
  }

  static LearningPathTagIncludeList includeList({
    _is.WhereExpressionBuilder<LearningPathTagTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<LearningPathTagTable>? orderBy,
    _is.OrderByListBuilder<LearningPathTagTable>? orderByList,
    LearningPathTagInclude? include,
  }) {
    return LearningPathTagIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(LearningPathTag.t),
      orderByList: orderByList?.call(LearningPathTag.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedLearningPathTag$tag extends _is.UndefinedSentinel
    implements _isqed5gg.Tag {
  const _UndefinedLearningPathTag$tag();
}

class _LearningPathTagImpl extends LearningPathTag {
  _LearningPathTagImpl({
    _is.UuidValue? id,
    int? spaceId,
    required _is.UuidValue pathId,
    required _is.UuidValue tagId,
    _isqed5gg.Tag? tag,
  }) : super._(
         id: id,
         spaceId: spaceId,
         pathId: pathId,
         tagId: tagId,
         tag: tag,
       );

  /// Returns a shallow copy of this [LearningPathTag]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  LearningPathTag copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    _is.UuidValue? pathId,
    _is.UuidValue? tagId,
    _isqed5gg.Tag? tag = const _UndefinedLearningPathTag$tag(),
  }) {
    return LearningPathTag(
      id: id is _is.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      pathId: pathId ?? this.pathId,
      tagId: tagId ?? this.tagId,
      tag: tag is _is.UndefinedSentinel ? this.tag?.copyWith() : tag,
    );
  }
}

class LearningPathTagUpdateTable extends _is.UpdateTable<LearningPathTagTable> {
  LearningPathTagUpdateTable(super.table);

  _is.ColumnValue<int, int> spaceId(int? value) => _is.ColumnValue(
    table.spaceId,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> pathId(_is.UuidValue value) =>
      _is.ColumnValue(
        table.pathId,
        value,
      );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> tagId(_is.UuidValue value) =>
      _is.ColumnValue(
        table.tagId,
        value,
      );
}

class LearningPathTagTable extends _is.Table<_is.UuidValue?> {
  LearningPathTagTable({super.tableRelation})
    : super(tableName: 'learning_path_tag') {
    updateTable = LearningPathTagUpdateTable(this);
    spaceId = _is.ColumnInt(
      'spaceId',
      this,
    );
    pathId = _is.ColumnUuid(
      'pathId',
      this,
    );
    tagId = _is.ColumnUuid(
      'tagId',
      this,
    );
  }

  late final LearningPathTagUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _is.ColumnInt spaceId;

  /// The path tagged.
  late final _is.ColumnUuid pathId;

  late final _is.ColumnUuid tagId;

  /// The tag it has.
  _isqed5gg.TagTable? _tag;

  _isqed5gg.TagTable get tag {
    if (_tag != null) return _tag!;
    _tag = _is.createRelationTable(
      relationFieldName: 'tag',
      field: LearningPathTag.t.tagId,
      foreignField: _isqed5gg.Tag.t.id,
      tableRelation: tableRelation,
      createTable: (foreignTableRelation) =>
          _isqed5gg.TagTable(tableRelation: foreignTableRelation),
    );
    return _tag!;
  }

  @override
  List<_is.Column> get columns => [
    id,
    spaceId,
    pathId,
    tagId,
  ];

  @override
  _is.Table? getRelationTable(String relationField) {
    if (relationField == 'tag') {
      return tag;
    }
    return null;
  }
}

class LearningPathTagInclude extends _is.IncludeObject {
  LearningPathTagInclude._({_isqed5gg.TagInclude? tag}) {
    _tag = tag;
  }

  _isqed5gg.TagInclude? _tag;

  @override
  Map<String, _is.Include?> get includes => {'tag': _tag};

  @override
  _is.Table<_is.UuidValue?> get table => LearningPathTag.t;
}

class LearningPathTagIncludeList extends _is.IncludeList {
  LearningPathTagIncludeList._({
    _is.WhereExpressionBuilder<LearningPathTagTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(LearningPathTag.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => LearningPathTag.t;
}

class LearningPathTagRepository {
  const LearningPathTagRepository._();

  final attachRow = const LearningPathTagAttachRowRepository._();

  /// Returns a list of [LearningPathTag]s matching the given query parameters.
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
  Future<List<LearningPathTag>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<LearningPathTagTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<LearningPathTagTable>? orderBy,
    _is.OrderByListBuilder<LearningPathTagTable>? orderByList,
    _is.Transaction? transaction,
    LearningPathTagInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<LearningPathTag>(
      where: where?.call(LearningPathTag.t),
      orderBy: orderBy?.call(LearningPathTag.t),
      orderByList: orderByList?.call(LearningPathTag.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [LearningPathTag]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `LearningPathTag.t`.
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
  _ida.Stream<List<LearningPathTag>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<LearningPathTagTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<LearningPathTagTable>? orderBy,
    _is.OrderByListBuilder<LearningPathTagTable>? orderByList,
    LearningPathTagInclude? include,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<LearningPathTag>(
      where: where?.call(LearningPathTag.t),
      orderBy: orderBy?.call(LearningPathTag.t),
      orderByList: orderByList?.call(LearningPathTag.t),
      limit: limit,
      offset: offset,
      include: include,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [LearningPathTag] matching the given query parameters.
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
  Future<LearningPathTag?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<LearningPathTagTable>? where,
    int? offset,
    _is.OrderByBuilder<LearningPathTagTable>? orderBy,
    _is.OrderByListBuilder<LearningPathTagTable>? orderByList,
    _is.Transaction? transaction,
    LearningPathTagInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<LearningPathTag>(
      where: where?.call(LearningPathTag.t),
      orderBy: orderBy?.call(LearningPathTag.t),
      orderByList: orderByList?.call(LearningPathTag.t),
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [LearningPathTag] by its [id] or null if no such row exists.
  Future<LearningPathTag?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    LearningPathTagInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<LearningPathTag>(
      id,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [LearningPathTag]s in the list and returns the inserted rows.
  ///
  /// The returned [LearningPathTag]s will have their `id` fields set.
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
  Future<List<LearningPathTag>> insert(
    _is.DatabaseSession session,
    List<LearningPathTag> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<LearningPathTag>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [LearningPathTag] and returns the inserted row.
  ///
  /// The returned [LearningPathTag] will have its `id` field set.
  Future<LearningPathTag> insertRow(
    _is.DatabaseSession session,
    LearningPathTag row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<LearningPathTag>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [LearningPathTag]s in the list and returns the resulting rows.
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
  /// The returned [LearningPathTag]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<LearningPathTag>> upsert(
    _is.DatabaseSession session,
    List<LearningPathTag> rows, {
    required _is.ColumnSelections<LearningPathTagTable> conflictColumns,
    _is.ColumnSelections<LearningPathTagTable>? updateColumns,
    _is.WhereExpressionBuilder<LearningPathTagTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<LearningPathTag>(
      rows,
      conflictColumns: conflictColumns(LearningPathTag.t),
      updateColumns: updateColumns?.call(LearningPathTag.t),
      updateWhere: updateWhere?.call(LearningPathTag.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [LearningPathTag] and returns the resulting row.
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
  /// The returned [LearningPathTag] will have its `id` field set.
  Future<LearningPathTag?> upsertRow(
    _is.DatabaseSession session,
    LearningPathTag row, {
    required _is.ColumnSelections<LearningPathTagTable> conflictColumns,
    _is.ColumnSelections<LearningPathTagTable>? updateColumns,
    _is.WhereExpressionBuilder<LearningPathTagTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<LearningPathTag>(
      row,
      conflictColumns: conflictColumns(LearningPathTag.t),
      updateColumns: updateColumns?.call(LearningPathTag.t),
      updateWhere: updateWhere?.call(LearningPathTag.t),
      transaction: transaction,
    );
  }

  /// Updates all [LearningPathTag]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<LearningPathTag>> update(
    _is.DatabaseSession session,
    List<LearningPathTag> rows, {
    _is.ColumnSelections<LearningPathTagTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<LearningPathTag>(
      rows,
      columns: columns?.call(LearningPathTag.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [LearningPathTag]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<LearningPathTag> updateRow(
    _is.DatabaseSession session,
    LearningPathTag row, {
    _is.ColumnSelections<LearningPathTagTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<LearningPathTag>(
      row,
      columns: columns?.call(LearningPathTag.t),
      transaction: transaction,
    );
  }

  /// Updates a single [LearningPathTag] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<LearningPathTag?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<LearningPathTagUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<LearningPathTag>(
      id,
      columnValues: columnValues(LearningPathTag.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [LearningPathTag]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<LearningPathTag>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<LearningPathTagUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<LearningPathTagTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<LearningPathTagTable>? orderBy,
    _is.OrderByListBuilder<LearningPathTagTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<LearningPathTag>(
      columnValues: columnValues(LearningPathTag.t.updateTable),
      where: where(LearningPathTag.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(LearningPathTag.t),
      orderByList: orderByList?.call(LearningPathTag.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [LearningPathTag]s in the list and returns the deleted rows.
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
  Future<List<LearningPathTag>> delete(
    _is.DatabaseSession session,
    List<LearningPathTag> rows, {
    _is.OrderByBuilder<LearningPathTagTable>? orderBy,
    _is.OrderByListBuilder<LearningPathTagTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<LearningPathTag>(
      rows,
      orderBy: orderBy?.call(LearningPathTag.t),
      orderByList: orderByList?.call(LearningPathTag.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [LearningPathTag].
  Future<LearningPathTag> deleteRow(
    _is.DatabaseSession session,
    LearningPathTag row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<LearningPathTag>(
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
  Future<List<LearningPathTag>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<LearningPathTagTable> where,
    _is.OrderByBuilder<LearningPathTagTable>? orderBy,
    _is.OrderByListBuilder<LearningPathTagTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<LearningPathTag>(
      where: where(LearningPathTag.t),
      orderBy: orderBy?.call(LearningPathTag.t),
      orderByList: orderByList?.call(LearningPathTag.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<LearningPathTagTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<LearningPathTag>(
      where: where?.call(LearningPathTag.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [LearningPathTag] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<LearningPathTagTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<LearningPathTag>(
      where: where(LearningPathTag.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}

class LearningPathTagAttachRowRepository {
  const LearningPathTagAttachRowRepository._();

  /// Creates a relation between the given [LearningPathTag] and [Tag]
  /// by setting the [LearningPathTag]'s foreign key `tagId` to refer to the [Tag].
  Future<void> tag(
    _is.DatabaseSession session,
    LearningPathTag learningPathTag,
    _isqed5gg.Tag tag, {
    _is.Transaction? transaction,
  }) async {
    if (learningPathTag.id == null) {
      throw ArgumentError.notNull('learningPathTag.id');
    }
    if (tag.id == null) {
      throw ArgumentError.notNull('tag.id');
    }

    var $learningPathTag = learningPathTag.copyWith(tagId: tag.id);
    await session.db.updateRow<LearningPathTag>(
      $learningPathTag,
      columns: [LearningPathTag.t.tagId],
      transaction: transaction,
    );
  }
}
