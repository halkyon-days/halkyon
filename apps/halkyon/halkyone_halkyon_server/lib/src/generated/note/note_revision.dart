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
import 'dart:typed_data' as _idt;

import 'package:halkyone_halkyon_server/src/generated/protocol.dart'
    as _ig104ati;
import 'package:serverpod/serverpod.dart' as _is;

import '../note/note.dart' as _iu6jc5sx;

/// One version of a note's content, never changed once written (ADR 0001,
/// rule 2), merged as a card's revisions are (ADR 0003): editing appends a
/// revision whose parents are the versions the edit started from, and a note's
/// current versions are the revisions no other replaces. Deleting a note blanks
/// every revision's payload first (ADR 0002, rule 2).
abstract class NoteRevision
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  NoteRevision._({
    this.id,
    this.spaceId,
    required this.noteId,
    this.note,
    required this.parents,
    required this.authorId,
    this.reportId,
    this.keyId,
    required this.payload,
    this.nonce,
  });

  factory NoteRevision({
    _is.UuidValue? id,
    int? spaceId,
    required _is.UuidValue noteId,
    _iu6jc5sx.Note? note,
    required List<_is.UuidValue> parents,
    required _is.UuidValue authorId,
    _is.UuidValue? reportId,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) = _NoteRevisionImpl;

  factory NoteRevision.fromJson(Map<String, dynamic> jsonSerialization) {
    return NoteRevision(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      spaceId: jsonSerialization['spaceId'] as int?,
      noteId: _is.UuidValueJsonExtension.fromJson(jsonSerialization['noteId']),
      note: jsonSerialization['note'] == null
          ? null
          : _ig104ati.Protocol().deserialize<_iu6jc5sx.Note>(
              jsonSerialization['note'],
            ),
      parents: _ig104ati.Protocol().deserialize<List<_is.UuidValue>>(
        jsonSerialization['parents'],
      ),
      authorId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authorId'],
      ),
      reportId: jsonSerialization['reportId'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['reportId']),
      keyId: jsonSerialization['keyId'] as String?,
      payload: _is.ByteDataJsonExtension.fromJson(jsonSerialization['payload']),
      nonce: jsonSerialization['nonce'] == null
          ? null
          : _is.ByteDataJsonExtension.fromJson(jsonSerialization['nonce']),
    );
  }

  static final t = NoteRevisionTable();

  static const db = NoteRevisionRepository._();

  @override
  _is.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  _is.UuidValue noteId;

  /// The note this is a version of; its revisions go with it.
  _iu6jc5sx.Note? note;

  /// The revisions this one replaces: none for a note's first, several when it
  /// resolves a conflict. Plain ids, since revisions can arrive in any order.
  List<_is.UuidValue> parents;

  /// Who wrote it: the AuthUser's id (a synced table can't relate to the
  /// server-only AuthUser).
  _is.UuidValue authorId;

  /// The report this revision answers, once reports exist; null otherwise.
  _is.UuidValue? reportId;

  /// The encryption key's id; always null (ADR 0002, rule 6).
  String? keyId;

  /// The content as UTF-8 JSON: {"schemaVersion", "title", "body"}.
  _idt.ByteData payload;

  /// The encryption nonce; always null, like keyId.
  _idt.ByteData? nonce;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [NoteRevision]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  NoteRevision copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    int? spaceId,
    _is.UuidValue? noteId,
    _iu6jc5sx.Note? note = const _UndefinedNoteRevision$note(),
    List<_is.UuidValue>? parents,
    _is.UuidValue? authorId,
    _is.UuidValue? reportId = const _is.$UndefinedUuidValue(),
    String? keyId,
    _idt.ByteData? payload,
    _idt.ByteData? nonce,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'NoteRevision',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'noteId': noteId.toJson(),
      if (note != null) 'note': note?.toJson(),
      'parents': parents.toJson(valueToJson: (v) => v.toJson()),
      'authorId': authorId.toJson(),
      if (reportId != null) 'reportId': reportId?.toJson(),
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'NoteRevision',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'noteId': noteId.toJson(),
      if (note != null) 'note': note?.toJsonForProtocol(),
      'parents': parents.toJson(valueToJson: (v) => v.toJson()),
      'authorId': authorId.toJson(),
      if (reportId != null) 'reportId': reportId?.toJson(),
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  static NoteRevisionInclude include({_iu6jc5sx.NoteInclude? note}) {
    return NoteRevisionInclude._(note: note);
  }

  static NoteRevisionIncludeList includeList({
    _is.WhereExpressionBuilder<NoteRevisionTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<NoteRevisionTable>? orderBy,
    _is.OrderByListBuilder<NoteRevisionTable>? orderByList,
    NoteRevisionInclude? include,
  }) {
    return NoteRevisionIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(NoteRevision.t),
      orderByList: orderByList?.call(NoteRevision.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedNoteRevision$note extends _is.UndefinedSentinel
    implements _iu6jc5sx.Note {
  const _UndefinedNoteRevision$note();
}

class _NoteRevisionImpl extends NoteRevision {
  _NoteRevisionImpl({
    _is.UuidValue? id,
    int? spaceId,
    required _is.UuidValue noteId,
    _iu6jc5sx.Note? note,
    required List<_is.UuidValue> parents,
    required _is.UuidValue authorId,
    _is.UuidValue? reportId,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) : super._(
         id: id,
         spaceId: spaceId,
         noteId: noteId,
         note: note,
         parents: parents,
         authorId: authorId,
         reportId: reportId,
         keyId: keyId,
         payload: payload,
         nonce: nonce,
       );

  /// Returns a shallow copy of this [NoteRevision]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  NoteRevision copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    _is.UuidValue? noteId,
    _iu6jc5sx.Note? note = const _UndefinedNoteRevision$note(),
    List<_is.UuidValue>? parents,
    _is.UuidValue? authorId,
    _is.UuidValue? reportId = const _is.$UndefinedUuidValue(),
    Object? keyId = _Undefined,
    _idt.ByteData? payload,
    Object? nonce = _Undefined,
  }) {
    return NoteRevision(
      id: id is _is.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      noteId: noteId ?? this.noteId,
      note: note is _is.UndefinedSentinel ? this.note?.copyWith() : note,
      parents: parents ?? this.parents.map((e0) => e0).toList(),
      authorId: authorId ?? this.authorId,
      reportId: reportId is _is.UndefinedSentinel ? this.reportId : reportId,
      keyId: keyId is String? ? keyId : this.keyId,
      payload: payload ?? this.payload.clone(),
      nonce: nonce is _idt.ByteData? ? nonce : this.nonce?.clone(),
    );
  }
}

class NoteRevisionUpdateTable extends _is.UpdateTable<NoteRevisionTable> {
  NoteRevisionUpdateTable(super.table);

  _is.ColumnValue<int, int> spaceId(int? value) => _is.ColumnValue(
    table.spaceId,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> noteId(_is.UuidValue value) =>
      _is.ColumnValue(
        table.noteId,
        value,
      );

  _is.ColumnValue<List<_is.UuidValue>, List<_is.UuidValue>> parents(
    List<_is.UuidValue> value,
  ) => _is.ColumnValue(
    table.parents,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authorId(_is.UuidValue value) =>
      _is.ColumnValue(
        table.authorId,
        value,
      );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> reportId(
    _is.UuidValue? value,
  ) => _is.ColumnValue(
    table.reportId,
    value,
  );

  _is.ColumnValue<String, String> keyId(String? value) => _is.ColumnValue(
    table.keyId,
    value,
  );

  _is.ColumnValue<_idt.ByteData, _idt.ByteData> payload(_idt.ByteData value) =>
      _is.ColumnValue(
        table.payload,
        value,
      );

  _is.ColumnValue<_idt.ByteData, _idt.ByteData> nonce(_idt.ByteData? value) =>
      _is.ColumnValue(
        table.nonce,
        value,
      );
}

class NoteRevisionTable extends _is.Table<_is.UuidValue?> {
  NoteRevisionTable({super.tableRelation}) : super(tableName: 'note_revision') {
    updateTable = NoteRevisionUpdateTable(this);
    spaceId = _is.ColumnInt(
      'spaceId',
      this,
    );
    noteId = _is.ColumnUuid(
      'noteId',
      this,
    );
    parents = _is.ColumnSerializable<List<_is.UuidValue>>(
      'parents',
      this,
    );
    authorId = _is.ColumnUuid(
      'authorId',
      this,
    );
    reportId = _is.ColumnUuid(
      'reportId',
      this,
    );
    keyId = _is.ColumnString(
      'keyId',
      this,
    );
    payload = _is.ColumnByteData(
      'payload',
      this,
    );
    nonce = _is.ColumnByteData(
      'nonce',
      this,
    );
  }

  late final NoteRevisionUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _is.ColumnInt spaceId;

  late final _is.ColumnUuid noteId;

  /// The note this is a version of; its revisions go with it.
  _iu6jc5sx.NoteTable? _note;

  /// The revisions this one replaces: none for a note's first, several when it
  /// resolves a conflict. Plain ids, since revisions can arrive in any order.
  late final _is.ColumnSerializable<List<_is.UuidValue>> parents;

  /// Who wrote it: the AuthUser's id (a synced table can't relate to the
  /// server-only AuthUser).
  late final _is.ColumnUuid authorId;

  /// The report this revision answers, once reports exist; null otherwise.
  late final _is.ColumnUuid reportId;

  /// The encryption key's id; always null (ADR 0002, rule 6).
  late final _is.ColumnString keyId;

  /// The content as UTF-8 JSON: {"schemaVersion", "title", "body"}.
  late final _is.ColumnByteData payload;

  /// The encryption nonce; always null, like keyId.
  late final _is.ColumnByteData nonce;

  _iu6jc5sx.NoteTable get note {
    if (_note != null) return _note!;
    _note = _is.createRelationTable(
      relationFieldName: 'note',
      field: NoteRevision.t.noteId,
      foreignField: _iu6jc5sx.Note.t.id,
      tableRelation: tableRelation,
      createTable: (foreignTableRelation) =>
          _iu6jc5sx.NoteTable(tableRelation: foreignTableRelation),
    );
    return _note!;
  }

  @override
  List<_is.Column> get columns => [
    id,
    spaceId,
    noteId,
    parents,
    authorId,
    reportId,
    keyId,
    payload,
    nonce,
  ];

  @override
  _is.Table? getRelationTable(String relationField) {
    if (relationField == 'note') {
      return note;
    }
    return null;
  }
}

class NoteRevisionInclude extends _is.IncludeObject {
  NoteRevisionInclude._({_iu6jc5sx.NoteInclude? note}) {
    _note = note;
  }

  _iu6jc5sx.NoteInclude? _note;

  @override
  Map<String, _is.Include?> get includes => {'note': _note};

  @override
  _is.Table<_is.UuidValue?> get table => NoteRevision.t;
}

class NoteRevisionIncludeList extends _is.IncludeList {
  NoteRevisionIncludeList._({
    _is.WhereExpressionBuilder<NoteRevisionTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(NoteRevision.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => NoteRevision.t;
}

class NoteRevisionRepository {
  const NoteRevisionRepository._();

  final attachRow = const NoteRevisionAttachRowRepository._();

  /// Returns a list of [NoteRevision]s matching the given query parameters.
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
  Future<List<NoteRevision>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<NoteRevisionTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<NoteRevisionTable>? orderBy,
    _is.OrderByListBuilder<NoteRevisionTable>? orderByList,
    _is.Transaction? transaction,
    NoteRevisionInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<NoteRevision>(
      where: where?.call(NoteRevision.t),
      orderBy: orderBy?.call(NoteRevision.t),
      orderByList: orderByList?.call(NoteRevision.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [NoteRevision]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `NoteRevision.t`.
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
  _ida.Stream<List<NoteRevision>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<NoteRevisionTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<NoteRevisionTable>? orderBy,
    _is.OrderByListBuilder<NoteRevisionTable>? orderByList,
    NoteRevisionInclude? include,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<NoteRevision>(
      where: where?.call(NoteRevision.t),
      orderBy: orderBy?.call(NoteRevision.t),
      orderByList: orderByList?.call(NoteRevision.t),
      limit: limit,
      offset: offset,
      include: include,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [NoteRevision] matching the given query parameters.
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
  Future<NoteRevision?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<NoteRevisionTable>? where,
    int? offset,
    _is.OrderByBuilder<NoteRevisionTable>? orderBy,
    _is.OrderByListBuilder<NoteRevisionTable>? orderByList,
    _is.Transaction? transaction,
    NoteRevisionInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<NoteRevision>(
      where: where?.call(NoteRevision.t),
      orderBy: orderBy?.call(NoteRevision.t),
      orderByList: orderByList?.call(NoteRevision.t),
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [NoteRevision] by its [id] or null if no such row exists.
  Future<NoteRevision?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    NoteRevisionInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<NoteRevision>(
      id,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [NoteRevision]s in the list and returns the inserted rows.
  ///
  /// The returned [NoteRevision]s will have their `id` fields set.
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
  Future<List<NoteRevision>> insert(
    _is.DatabaseSession session,
    List<NoteRevision> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<NoteRevision>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [NoteRevision] and returns the inserted row.
  ///
  /// The returned [NoteRevision] will have its `id` field set.
  Future<NoteRevision> insertRow(
    _is.DatabaseSession session,
    NoteRevision row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<NoteRevision>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [NoteRevision]s in the list and returns the resulting rows.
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
  /// The returned [NoteRevision]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<NoteRevision>> upsert(
    _is.DatabaseSession session,
    List<NoteRevision> rows, {
    required _is.ColumnSelections<NoteRevisionTable> conflictColumns,
    _is.ColumnSelections<NoteRevisionTable>? updateColumns,
    _is.WhereExpressionBuilder<NoteRevisionTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<NoteRevision>(
      rows,
      conflictColumns: conflictColumns(NoteRevision.t),
      updateColumns: updateColumns?.call(NoteRevision.t),
      updateWhere: updateWhere?.call(NoteRevision.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [NoteRevision] and returns the resulting row.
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
  /// The returned [NoteRevision] will have its `id` field set.
  Future<NoteRevision?> upsertRow(
    _is.DatabaseSession session,
    NoteRevision row, {
    required _is.ColumnSelections<NoteRevisionTable> conflictColumns,
    _is.ColumnSelections<NoteRevisionTable>? updateColumns,
    _is.WhereExpressionBuilder<NoteRevisionTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<NoteRevision>(
      row,
      conflictColumns: conflictColumns(NoteRevision.t),
      updateColumns: updateColumns?.call(NoteRevision.t),
      updateWhere: updateWhere?.call(NoteRevision.t),
      transaction: transaction,
    );
  }

  /// Updates all [NoteRevision]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<NoteRevision>> update(
    _is.DatabaseSession session,
    List<NoteRevision> rows, {
    _is.ColumnSelections<NoteRevisionTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<NoteRevision>(
      rows,
      columns: columns?.call(NoteRevision.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [NoteRevision]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<NoteRevision> updateRow(
    _is.DatabaseSession session,
    NoteRevision row, {
    _is.ColumnSelections<NoteRevisionTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<NoteRevision>(
      row,
      columns: columns?.call(NoteRevision.t),
      transaction: transaction,
    );
  }

  /// Updates a single [NoteRevision] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<NoteRevision?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<NoteRevisionUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<NoteRevision>(
      id,
      columnValues: columnValues(NoteRevision.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [NoteRevision]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<NoteRevision>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<NoteRevisionUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<NoteRevisionTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<NoteRevisionTable>? orderBy,
    _is.OrderByListBuilder<NoteRevisionTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<NoteRevision>(
      columnValues: columnValues(NoteRevision.t.updateTable),
      where: where(NoteRevision.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(NoteRevision.t),
      orderByList: orderByList?.call(NoteRevision.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [NoteRevision]s in the list and returns the deleted rows.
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
  Future<List<NoteRevision>> delete(
    _is.DatabaseSession session,
    List<NoteRevision> rows, {
    _is.OrderByBuilder<NoteRevisionTable>? orderBy,
    _is.OrderByListBuilder<NoteRevisionTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<NoteRevision>(
      rows,
      orderBy: orderBy?.call(NoteRevision.t),
      orderByList: orderByList?.call(NoteRevision.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [NoteRevision].
  Future<NoteRevision> deleteRow(
    _is.DatabaseSession session,
    NoteRevision row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<NoteRevision>(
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
  Future<List<NoteRevision>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<NoteRevisionTable> where,
    _is.OrderByBuilder<NoteRevisionTable>? orderBy,
    _is.OrderByListBuilder<NoteRevisionTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<NoteRevision>(
      where: where(NoteRevision.t),
      orderBy: orderBy?.call(NoteRevision.t),
      orderByList: orderByList?.call(NoteRevision.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<NoteRevisionTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<NoteRevision>(
      where: where?.call(NoteRevision.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [NoteRevision] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<NoteRevisionTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<NoteRevision>(
      where: where(NoteRevision.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}

class NoteRevisionAttachRowRepository {
  const NoteRevisionAttachRowRepository._();

  /// Creates a relation between the given [NoteRevision] and [Note]
  /// by setting the [NoteRevision]'s foreign key `noteId` to refer to the [Note].
  Future<void> note(
    _is.DatabaseSession session,
    NoteRevision noteRevision,
    _iu6jc5sx.Note note, {
    _is.Transaction? transaction,
  }) async {
    if (noteRevision.id == null) {
      throw ArgumentError.notNull('noteRevision.id');
    }
    if (note.id == null) {
      throw ArgumentError.notNull('note.id');
    }

    var $noteRevision = noteRevision.copyWith(noteId: note.id);
    await session.db.updateRow<NoteRevision>(
      $noteRevision,
      columns: [NoteRevision.t.noteId],
      transaction: transaction,
    );
  }
}
