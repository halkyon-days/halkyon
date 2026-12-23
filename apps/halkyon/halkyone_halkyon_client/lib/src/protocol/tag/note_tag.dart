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

/// A note having a tag, as CardTag is for cards (ADR 0004): one row per
/// assignment, never updated, so concurrent edits merge without losing either;
/// a note with the same tag twice counts once. Notes and cards share the
/// person's tags. Synced; goes with its note and its tag.
abstract class NoteTag
    implements _isd.TableRow<_isc.UuidValue?>, _isc.ProtocolSerialization {
  NoteTag._({
    this.id,
    this.spaceId,
    required this.noteId,
    required this.tagId,
    this.tag,
  });

  factory NoteTag({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue noteId,
    required _isc.UuidValue tagId,
    _isqed5gg.Tag? tag,
  }) = _NoteTagImpl;

  factory NoteTag.fromJson(Map<String, dynamic> jsonSerialization) {
    return NoteTag(
      id: jsonSerialization['id'] == null
          ? null
          : _isc.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      spaceId: jsonSerialization['spaceId'] as int?,
      noteId: _isc.UuidValueJsonExtension.fromJson(jsonSerialization['noteId']),
      tagId: _isc.UuidValueJsonExtension.fromJson(jsonSerialization['tagId']),
      tag: jsonSerialization['tag'] == null
          ? null
          : _it1aqsy8.Protocol().deserialize<_isqed5gg.Tag>(
              jsonSerialization['tag'],
            ),
    );
  }

  static final t = NoteTagTable();

  static const db = NoteTagRepository._();

  @override
  _isc.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  /// The note tagged.
  _isc.UuidValue noteId;

  _isc.UuidValue tagId;

  /// The tag it has.
  _isqed5gg.Tag? tag;

  @override
  _isd.Table<_isc.UuidValue?> get table => t;

  /// Returns a shallow copy of this [NoteTag]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  NoteTag copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    int? spaceId,
    _isc.UuidValue? noteId,
    _isc.UuidValue? tagId,
    _isqed5gg.Tag? tag = const _UndefinedNoteTag$tag(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'NoteTag',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'noteId': noteId.toJson(),
      'tagId': tagId.toJson(),
      if (tag != null) 'tag': tag?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'NoteTag',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'noteId': noteId.toJson(),
      'tagId': tagId.toJson(),
      if (tag != null) 'tag': tag?.toJsonForProtocol(),
    };
  }

  static NoteTagInclude include({_isqed5gg.TagInclude? tag}) {
    return NoteTagInclude._(tag: tag);
  }

  static NoteTagIncludeList includeList({
    _isd.WhereExpressionBuilder<NoteTagTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<NoteTagTable>? orderBy,
    _isd.OrderByListBuilder<NoteTagTable>? orderByList,
    NoteTagInclude? include,
  }) {
    return NoteTagIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(NoteTag.t),
      orderByList: orderByList?.call(NoteTag.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedNoteTag$tag extends _isc.UndefinedSentinel
    implements _isqed5gg.Tag {
  const _UndefinedNoteTag$tag();
}

class _NoteTagImpl extends NoteTag {
  _NoteTagImpl({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue noteId,
    required _isc.UuidValue tagId,
    _isqed5gg.Tag? tag,
  }) : super._(
         id: id,
         spaceId: spaceId,
         noteId: noteId,
         tagId: tagId,
         tag: tag,
       );

  /// Returns a shallow copy of this [NoteTag]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  NoteTag copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    _isc.UuidValue? noteId,
    _isc.UuidValue? tagId,
    _isqed5gg.Tag? tag = const _UndefinedNoteTag$tag(),
  }) {
    return NoteTag(
      id: id is _isc.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      noteId: noteId ?? this.noteId,
      tagId: tagId ?? this.tagId,
      tag: tag is _isc.UndefinedSentinel ? this.tag?.copyWith() : tag,
    );
  }
}

class NoteTagUpdateTable extends _isd.UpdateTable<NoteTagTable> {
  NoteTagUpdateTable(super.table);

  _isd.ColumnValue<int, int> spaceId(int? value) => _isd.ColumnValue(
    table.spaceId,
    value,
  );

  _isd.ColumnValue<_isc.UuidValue, _isc.UuidValue> noteId(
    _isc.UuidValue value,
  ) => _isd.ColumnValue(
    table.noteId,
    value,
  );

  _isd.ColumnValue<_isc.UuidValue, _isc.UuidValue> tagId(
    _isc.UuidValue value,
  ) => _isd.ColumnValue(
    table.tagId,
    value,
  );
}

class NoteTagTable extends _isd.Table<_isc.UuidValue?> {
  NoteTagTable({super.tableRelation}) : super(tableName: 'note_tag') {
    updateTable = NoteTagUpdateTable(this);
    spaceId = _isd.ColumnInt(
      'spaceId',
      this,
    );
    noteId = _isd.ColumnUuid(
      'noteId',
      this,
    );
    tagId = _isd.ColumnUuid(
      'tagId',
      this,
    );
  }

  late final NoteTagUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _isd.ColumnInt spaceId;

  /// The note tagged.
  late final _isd.ColumnUuid noteId;

  late final _isd.ColumnUuid tagId;

  /// The tag it has.
  _isqed5gg.TagTable? _tag;

  _isqed5gg.TagTable get tag {
    if (_tag != null) return _tag!;
    _tag = _isd.createRelationTable(
      relationFieldName: 'tag',
      field: NoteTag.t.tagId,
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
    noteId,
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

class NoteTagInclude extends _isd.IncludeObject {
  NoteTagInclude._({_isqed5gg.TagInclude? tag}) {
    _tag = tag;
  }

  _isqed5gg.TagInclude? _tag;

  @override
  Map<String, _isd.Include?> get includes => {'tag': _tag};

  @override
  _isd.Table<_isc.UuidValue?> get table => NoteTag.t;
}

class NoteTagIncludeList extends _isd.IncludeList {
  NoteTagIncludeList._({
    _isd.WhereExpressionBuilder<NoteTagTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(NoteTag.t);
  }

  @override
  Map<String, _isd.Include?> get includes => include?.includes ?? {};

  @override
  _isd.Table<_isc.UuidValue?> get table => NoteTag.t;
}

class NoteTagRepository {
  const NoteTagRepository._();

  final attachRow = const NoteTagAttachRowRepository._();

  /// Returns a list of [NoteTag]s matching the given query parameters.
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
  Future<List<NoteTag>> find(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<NoteTagTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<NoteTagTable>? orderBy,
    _isd.OrderByListBuilder<NoteTagTable>? orderByList,
    _isd.Transaction? transaction,
    NoteTagInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<NoteTag>(
      where: where?.call(NoteTag.t),
      orderBy: orderBy?.call(NoteTag.t),
      orderByList: orderByList?.call(NoteTag.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [NoteTag]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `NoteTag.t`.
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
  _ida.Stream<List<NoteTag>> watch(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<NoteTagTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<NoteTagTable>? orderBy,
    _isd.OrderByListBuilder<NoteTagTable>? orderByList,
    NoteTagInclude? include,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_isd.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<NoteTag>(
      where: where?.call(NoteTag.t),
      orderBy: orderBy?.call(NoteTag.t),
      orderByList: orderByList?.call(NoteTag.t),
      limit: limit,
      offset: offset,
      include: include,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [NoteTag] matching the given query parameters.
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
  Future<NoteTag?> findFirstRow(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<NoteTagTable>? where,
    int? offset,
    _isd.OrderByBuilder<NoteTagTable>? orderBy,
    _isd.OrderByListBuilder<NoteTagTable>? orderByList,
    _isd.Transaction? transaction,
    NoteTagInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<NoteTag>(
      where: where?.call(NoteTag.t),
      orderBy: orderBy?.call(NoteTag.t),
      orderByList: orderByList?.call(NoteTag.t),
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [NoteTag] by its [id] or null if no such row exists.
  Future<NoteTag?> findById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    _isd.Transaction? transaction,
    NoteTagInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<NoteTag>(
      id,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [NoteTag]s in the list and returns the inserted rows.
  ///
  /// The returned [NoteTag]s will have their `id` fields set.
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
  Future<List<NoteTag>> insert(
    _isd.DatabaseSession session,
    List<NoteTag> rows, {
    _isd.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<NoteTag>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [NoteTag] and returns the inserted row.
  ///
  /// The returned [NoteTag] will have its `id` field set.
  Future<NoteTag> insertRow(
    _isd.DatabaseSession session,
    NoteTag row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.insertRow<NoteTag>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [NoteTag]s in the list and returns the resulting rows.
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
  /// The returned [NoteTag]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<NoteTag>> upsert(
    _isd.DatabaseSession session,
    List<NoteTag> rows, {
    required _isd.ColumnSelections<NoteTagTable> conflictColumns,
    _isd.ColumnSelections<NoteTagTable>? updateColumns,
    _isd.WhereExpressionBuilder<NoteTagTable>? updateWhere,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<NoteTag>(
      rows,
      conflictColumns: conflictColumns(NoteTag.t),
      updateColumns: updateColumns?.call(NoteTag.t),
      updateWhere: updateWhere?.call(NoteTag.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [NoteTag] and returns the resulting row.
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
  /// The returned [NoteTag] will have its `id` field set.
  Future<NoteTag?> upsertRow(
    _isd.DatabaseSession session,
    NoteTag row, {
    required _isd.ColumnSelections<NoteTagTable> conflictColumns,
    _isd.ColumnSelections<NoteTagTable>? updateColumns,
    _isd.WhereExpressionBuilder<NoteTagTable>? updateWhere,
    _isd.Transaction? transaction,
  }) async {
    return session.db.upsertRow<NoteTag>(
      row,
      conflictColumns: conflictColumns(NoteTag.t),
      updateColumns: updateColumns?.call(NoteTag.t),
      updateWhere: updateWhere?.call(NoteTag.t),
      transaction: transaction,
    );
  }

  /// Updates all [NoteTag]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<NoteTag>> update(
    _isd.DatabaseSession session,
    List<NoteTag> rows, {
    _isd.ColumnSelections<NoteTagTable>? columns,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<NoteTag>(
      rows,
      columns: columns?.call(NoteTag.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [NoteTag]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<NoteTag> updateRow(
    _isd.DatabaseSession session,
    NoteTag row, {
    _isd.ColumnSelections<NoteTagTable>? columns,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateRow<NoteTag>(
      row,
      columns: columns?.call(NoteTag.t),
      transaction: transaction,
    );
  }

  /// Updates a single [NoteTag] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<NoteTag?> updateById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    required _isd.ColumnValueListBuilder<NoteTagUpdateTable> columnValues,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateById<NoteTag>(
      id,
      columnValues: columnValues(NoteTag.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [NoteTag]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<NoteTag>> updateWhere(
    _isd.DatabaseSession session, {
    required _isd.ColumnValueListBuilder<NoteTagUpdateTable> columnValues,
    required _isd.WhereExpressionBuilder<NoteTagTable> where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<NoteTagTable>? orderBy,
    _isd.OrderByListBuilder<NoteTagTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<NoteTag>(
      columnValues: columnValues(NoteTag.t.updateTable),
      where: where(NoteTag.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(NoteTag.t),
      orderByList: orderByList?.call(NoteTag.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [NoteTag]s in the list and returns the deleted rows.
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
  Future<List<NoteTag>> delete(
    _isd.DatabaseSession session,
    List<NoteTag> rows, {
    _isd.OrderByBuilder<NoteTagTable>? orderBy,
    _isd.OrderByListBuilder<NoteTagTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<NoteTag>(
      rows,
      orderBy: orderBy?.call(NoteTag.t),
      orderByList: orderByList?.call(NoteTag.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [NoteTag].
  Future<NoteTag> deleteRow(
    _isd.DatabaseSession session,
    NoteTag row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.deleteRow<NoteTag>(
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
  Future<List<NoteTag>> deleteWhere(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<NoteTagTable> where,
    _isd.OrderByBuilder<NoteTagTable>? orderBy,
    _isd.OrderByListBuilder<NoteTagTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<NoteTag>(
      where: where(NoteTag.t),
      orderBy: orderBy?.call(NoteTag.t),
      orderByList: orderByList?.call(NoteTag.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<NoteTagTable>? where,
    int? limit,
    _isd.Transaction? transaction,
  }) async {
    return session.db.count<NoteTag>(
      where: where?.call(NoteTag.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [NoteTag] rows matching the [where] expression.
  Future<void> lockRows(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<NoteTagTable> where,
    required _isd.LockMode lockMode,
    required _isd.Transaction transaction,
    _isd.LockBehavior lockBehavior = _isd.LockBehavior.wait,
  }) async {
    return session.db.lockRows<NoteTag>(
      where: where(NoteTag.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}

class NoteTagAttachRowRepository {
  const NoteTagAttachRowRepository._();

  /// Creates a relation between the given [NoteTag] and [Tag]
  /// by setting the [NoteTag]'s foreign key `tagId` to refer to the [Tag].
  Future<void> tag(
    _isd.DatabaseSession session,
    NoteTag noteTag,
    _isqed5gg.Tag tag, {
    _isd.Transaction? transaction,
  }) async {
    if (noteTag.id == null) {
      throw ArgumentError.notNull('noteTag.id');
    }
    if (tag.id == null) {
      throw ArgumentError.notNull('tag.id');
    }

    var $noteTag = noteTag.copyWith(tagId: tag.id);
    await session.db.updateRow<NoteTag>(
      $noteTag,
      columns: [NoteTag.t.tagId],
      transaction: transaction,
    );
  }
}
