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

import '../studyset/studyset.dart' as _ie5k1jc2;

/// A note in a studyset: rich text the person writes and reads, never studied.
/// Its content lives in its revisions (NoteRevision), never in this row: content
/// is append-only (ADR 0001, rule 2), as a card's is. Synced; its space owns it.
abstract class Note
    implements _isd.TableRow<_isc.UuidValue?>, _isc.ProtocolSerialization {
  Note._({
    this.id,
    this.spaceId,
    required this.studysetId,
    this.studyset,
    required this.position,
  });

  factory Note({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue studysetId,
    _ie5k1jc2.Studyset? studyset,
    required String position,
  }) = _NoteImpl;

  factory Note.fromJson(Map<String, dynamic> jsonSerialization) {
    return Note(
      id: jsonSerialization['id'] == null
          ? null
          : _isc.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      spaceId: jsonSerialization['spaceId'] as int?,
      studysetId: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['studysetId'],
      ),
      studyset: jsonSerialization['studyset'] == null
          ? null
          : _it1aqsy8.Protocol().deserialize<_ie5k1jc2.Studyset>(
              jsonSerialization['studyset'],
            ),
      position: jsonSerialization['position'] as String,
    );
  }

  static final t = NoteTable();

  static const db = NoteRepository._();

  @override
  _isc.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  _isc.UuidValue studysetId;

  /// The studyset the note belongs to; the note goes with it.
  _ie5k1jc2.Studyset? studyset;

  /// Where the note stands among its studyset's notes: a fractional index, as a
  /// card's position; last writer wins.
  String position;

  @override
  _isd.Table<_isc.UuidValue?> get table => t;

  /// Returns a shallow copy of this [Note]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  Note copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    int? spaceId,
    _isc.UuidValue? studysetId,
    _ie5k1jc2.Studyset? studyset = const _UndefinedNote$studyset(),
    String? position,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Note',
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
      '__className__': 'Note',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'studysetId': studysetId.toJson(),
      if (studyset != null) 'studyset': studyset?.toJsonForProtocol(),
      'position': position,
    };
  }

  static NoteInclude include({_ie5k1jc2.StudysetInclude? studyset}) {
    return NoteInclude._(studyset: studyset);
  }

  static NoteIncludeList includeList({
    _isd.WhereExpressionBuilder<NoteTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<NoteTable>? orderBy,
    _isd.OrderByListBuilder<NoteTable>? orderByList,
    NoteInclude? include,
  }) {
    return NoteIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Note.t),
      orderByList: orderByList?.call(Note.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedNote$studyset extends _isc.UndefinedSentinel
    implements _ie5k1jc2.Studyset {
  const _UndefinedNote$studyset();
}

class _NoteImpl extends Note {
  _NoteImpl({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue studysetId,
    _ie5k1jc2.Studyset? studyset,
    required String position,
  }) : super._(
         id: id,
         spaceId: spaceId,
         studysetId: studysetId,
         studyset: studyset,
         position: position,
       );

  /// Returns a shallow copy of this [Note]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  Note copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    _isc.UuidValue? studysetId,
    _ie5k1jc2.Studyset? studyset = const _UndefinedNote$studyset(),
    String? position,
  }) {
    return Note(
      id: id is _isc.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      studysetId: studysetId ?? this.studysetId,
      studyset: studyset is _isc.UndefinedSentinel
          ? this.studyset?.copyWith()
          : studyset,
      position: position ?? this.position,
    );
  }
}

class NoteUpdateTable extends _isd.UpdateTable<NoteTable> {
  NoteUpdateTable(super.table);

  _isd.ColumnValue<int, int> spaceId(int? value) => _isd.ColumnValue(
    table.spaceId,
    value,
  );

  _isd.ColumnValue<_isc.UuidValue, _isc.UuidValue> studysetId(
    _isc.UuidValue value,
  ) => _isd.ColumnValue(
    table.studysetId,
    value,
  );

  _isd.ColumnValue<String, String> position(String value) => _isd.ColumnValue(
    table.position,
    value,
  );
}

class NoteTable extends _isd.Table<_isc.UuidValue?> {
  NoteTable({super.tableRelation}) : super(tableName: 'note') {
    updateTable = NoteUpdateTable(this);
    spaceId = _isd.ColumnInt(
      'spaceId',
      this,
    );
    studysetId = _isd.ColumnUuid(
      'studysetId',
      this,
    );
    position = _isd.ColumnString(
      'position',
      this,
    );
  }

  late final NoteUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _isd.ColumnInt spaceId;

  late final _isd.ColumnUuid studysetId;

  /// The studyset the note belongs to; the note goes with it.
  _ie5k1jc2.StudysetTable? _studyset;

  /// Where the note stands among its studyset's notes: a fractional index, as a
  /// card's position; last writer wins.
  late final _isd.ColumnString position;

  _ie5k1jc2.StudysetTable get studyset {
    if (_studyset != null) return _studyset!;
    _studyset = _isd.createRelationTable(
      relationFieldName: 'studyset',
      field: Note.t.studysetId,
      foreignField: _ie5k1jc2.Studyset.t.id,
      tableRelation: tableRelation,
      createTable: (foreignTableRelation) =>
          _ie5k1jc2.StudysetTable(tableRelation: foreignTableRelation),
    );
    return _studyset!;
  }

  @override
  List<_isd.Column> get columns => [
    id,
    spaceId,
    studysetId,
    position,
  ];

  @override
  _isd.Table? getRelationTable(String relationField) {
    if (relationField == 'studyset') {
      return studyset;
    }
    return null;
  }
}

class NoteInclude extends _isd.IncludeObject {
  NoteInclude._({_ie5k1jc2.StudysetInclude? studyset}) {
    _studyset = studyset;
  }

  _ie5k1jc2.StudysetInclude? _studyset;

  @override
  Map<String, _isd.Include?> get includes => {'studyset': _studyset};

  @override
  _isd.Table<_isc.UuidValue?> get table => Note.t;
}

class NoteIncludeList extends _isd.IncludeList {
  NoteIncludeList._({
    _isd.WhereExpressionBuilder<NoteTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(Note.t);
  }

  @override
  Map<String, _isd.Include?> get includes => include?.includes ?? {};

  @override
  _isd.Table<_isc.UuidValue?> get table => Note.t;
}

class NoteRepository {
  const NoteRepository._();

  final attachRow = const NoteAttachRowRepository._();

  /// Returns a list of [Note]s matching the given query parameters.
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
  Future<List<Note>> find(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<NoteTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<NoteTable>? orderBy,
    _isd.OrderByListBuilder<NoteTable>? orderByList,
    _isd.Transaction? transaction,
    NoteInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<Note>(
      where: where?.call(Note.t),
      orderBy: orderBy?.call(Note.t),
      orderByList: orderByList?.call(Note.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [Note]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `Note.t`.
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
  _ida.Stream<List<Note>> watch(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<NoteTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<NoteTable>? orderBy,
    _isd.OrderByListBuilder<NoteTable>? orderByList,
    NoteInclude? include,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_isd.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<Note>(
      where: where?.call(Note.t),
      orderBy: orderBy?.call(Note.t),
      orderByList: orderByList?.call(Note.t),
      limit: limit,
      offset: offset,
      include: include,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [Note] matching the given query parameters.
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
  Future<Note?> findFirstRow(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<NoteTable>? where,
    int? offset,
    _isd.OrderByBuilder<NoteTable>? orderBy,
    _isd.OrderByListBuilder<NoteTable>? orderByList,
    _isd.Transaction? transaction,
    NoteInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<Note>(
      where: where?.call(Note.t),
      orderBy: orderBy?.call(Note.t),
      orderByList: orderByList?.call(Note.t),
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [Note] by its [id] or null if no such row exists.
  Future<Note?> findById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    _isd.Transaction? transaction,
    NoteInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<Note>(
      id,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [Note]s in the list and returns the inserted rows.
  ///
  /// The returned [Note]s will have their `id` fields set.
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
  Future<List<Note>> insert(
    _isd.DatabaseSession session,
    List<Note> rows, {
    _isd.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<Note>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [Note] and returns the inserted row.
  ///
  /// The returned [Note] will have its `id` field set.
  Future<Note> insertRow(
    _isd.DatabaseSession session,
    Note row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.insertRow<Note>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [Note]s in the list and returns the resulting rows.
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
  /// The returned [Note]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Note>> upsert(
    _isd.DatabaseSession session,
    List<Note> rows, {
    required _isd.ColumnSelections<NoteTable> conflictColumns,
    _isd.ColumnSelections<NoteTable>? updateColumns,
    _isd.WhereExpressionBuilder<NoteTable>? updateWhere,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<Note>(
      rows,
      conflictColumns: conflictColumns(Note.t),
      updateColumns: updateColumns?.call(Note.t),
      updateWhere: updateWhere?.call(Note.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [Note] and returns the resulting row.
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
  /// The returned [Note] will have its `id` field set.
  Future<Note?> upsertRow(
    _isd.DatabaseSession session,
    Note row, {
    required _isd.ColumnSelections<NoteTable> conflictColumns,
    _isd.ColumnSelections<NoteTable>? updateColumns,
    _isd.WhereExpressionBuilder<NoteTable>? updateWhere,
    _isd.Transaction? transaction,
  }) async {
    return session.db.upsertRow<Note>(
      row,
      conflictColumns: conflictColumns(Note.t),
      updateColumns: updateColumns?.call(Note.t),
      updateWhere: updateWhere?.call(Note.t),
      transaction: transaction,
    );
  }

  /// Updates all [Note]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Note>> update(
    _isd.DatabaseSession session,
    List<Note> rows, {
    _isd.ColumnSelections<NoteTable>? columns,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<Note>(
      rows,
      columns: columns?.call(Note.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [Note]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<Note> updateRow(
    _isd.DatabaseSession session,
    Note row, {
    _isd.ColumnSelections<NoteTable>? columns,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateRow<Note>(
      row,
      columns: columns?.call(Note.t),
      transaction: transaction,
    );
  }

  /// Updates a single [Note] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<Note?> updateById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    required _isd.ColumnValueListBuilder<NoteUpdateTable> columnValues,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateById<Note>(
      id,
      columnValues: columnValues(Note.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [Note]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Note>> updateWhere(
    _isd.DatabaseSession session, {
    required _isd.ColumnValueListBuilder<NoteUpdateTable> columnValues,
    required _isd.WhereExpressionBuilder<NoteTable> where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<NoteTable>? orderBy,
    _isd.OrderByListBuilder<NoteTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<Note>(
      columnValues: columnValues(Note.t.updateTable),
      where: where(Note.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Note.t),
      orderByList: orderByList?.call(Note.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [Note]s in the list and returns the deleted rows.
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
  Future<List<Note>> delete(
    _isd.DatabaseSession session,
    List<Note> rows, {
    _isd.OrderByBuilder<NoteTable>? orderBy,
    _isd.OrderByListBuilder<NoteTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<Note>(
      rows,
      orderBy: orderBy?.call(Note.t),
      orderByList: orderByList?.call(Note.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [Note].
  Future<Note> deleteRow(
    _isd.DatabaseSession session,
    Note row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.deleteRow<Note>(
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
  Future<List<Note>> deleteWhere(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<NoteTable> where,
    _isd.OrderByBuilder<NoteTable>? orderBy,
    _isd.OrderByListBuilder<NoteTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<Note>(
      where: where(Note.t),
      orderBy: orderBy?.call(Note.t),
      orderByList: orderByList?.call(Note.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<NoteTable>? where,
    int? limit,
    _isd.Transaction? transaction,
  }) async {
    return session.db.count<Note>(
      where: where?.call(Note.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [Note] rows matching the [where] expression.
  Future<void> lockRows(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<NoteTable> where,
    required _isd.LockMode lockMode,
    required _isd.Transaction transaction,
    _isd.LockBehavior lockBehavior = _isd.LockBehavior.wait,
  }) async {
    return session.db.lockRows<Note>(
      where: where(Note.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}

class NoteAttachRowRepository {
  const NoteAttachRowRepository._();

  /// Creates a relation between the given [Note] and [Studyset]
  /// by setting the [Note]'s foreign key `studysetId` to refer to the [Studyset].
  Future<void> studyset(
    _isd.DatabaseSession session,
    Note note,
    _ie5k1jc2.Studyset studyset, {
    _isd.Transaction? transaction,
  }) async {
    if (note.id == null) {
      throw ArgumentError.notNull('note.id');
    }
    if (studyset.id == null) {
      throw ArgumentError.notNull('studyset.id');
    }

    var $note = note.copyWith(studysetId: studyset.id);
    await session.db.updateRow<Note>(
      $note,
      columns: [Note.t.studysetId],
      transaction: transaction,
    );
  }
}
