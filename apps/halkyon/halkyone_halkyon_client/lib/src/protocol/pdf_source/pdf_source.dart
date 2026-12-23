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

import 'package:halkyone_halkyon_client/src/protocol/protocol.dart'
    as _it1aqsy8;
import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'package:serverpod_database/serverpod_database.dart' as _isd;

import '../studyset/studyset.dart' as _ie5k1jc2;

/// A PDF in a studyset, to read and learn from: its cards and notes can be tied
/// to its pages. Synced; its space owns it.
///
/// Its content (title, the name the file came with, the file, its page count
/// once known, a reading deadline) lives in the payload, last writer wins, as a
/// learning path's: rarely edited on two devices at once. The file itself is
/// an asset (ADR 0004), named in the payload by the asset row's id.
abstract class PdfSource
    implements _isd.TableRow<_isc.UuidValue?>, _isc.ProtocolSerialization {
  PdfSource._({
    this.id,
    this.spaceId,
    required this.studysetId,
    this.studyset,
    String? position,
    this.keyId,
    required this.payload,
    this.nonce,
  }) : position = position ?? 'a0';

  factory PdfSource({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue studysetId,
    _ie5k1jc2.Studyset? studyset,
    String? position,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) = _PdfSourceImpl;

  factory PdfSource.fromJson(Map<String, dynamic> jsonSerialization) {
    return PdfSource(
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
      position: jsonSerialization['position'] as String?,
      keyId: jsonSerialization['keyId'] as String?,
      payload: _isc.ByteDataJsonExtension.fromJson(
        jsonSerialization['payload'],
      ),
      nonce: jsonSerialization['nonce'] == null
          ? null
          : _isc.ByteDataJsonExtension.fromJson(jsonSerialization['nonce']),
    );
  }

  static final t = PdfSourceTable();

  static const db = PdfSourceRepository._();

  @override
  _isc.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  _isc.UuidValue studysetId;

  /// The studyset the PDF belongs to; the PDF goes with it.
  _ie5k1jc2.Studyset? studyset;

  /// Where the PDF stands among its studyset's files, as the person put them
  /// with Reorder: a fractional index, like a note's; last writer wins (decided
  /// 2026-10-08). A column of its own, so that moving it on one device and
  /// renaming it on another don't overwrite each other. PDFs from before this
  /// column all start at 'a0'; ties sort by id, the order they were added in.
  String position;

  /// The encryption key's id; always null (ADR 0002, rule 6).
  String? keyId;

  /// The content as UTF-8 JSON: {"schemaVersion", "title", "fileName", "asset",
  /// "pageCount", "deadline"}; the app's pdf_source_payload.dart describes each
  /// schema.
  _idt.ByteData payload;

  /// The encryption nonce; always null, like keyId.
  _idt.ByteData? nonce;

  @override
  _isd.Table<_isc.UuidValue?> get table => t;

  /// Returns a shallow copy of this [PdfSource]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  PdfSource copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    int? spaceId,
    _isc.UuidValue? studysetId,
    _ie5k1jc2.Studyset? studyset = const _UndefinedPdfSource$studyset(),
    String? position,
    String? keyId,
    _idt.ByteData? payload,
    _idt.ByteData? nonce,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'PdfSource',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'studysetId': studysetId.toJson(),
      if (studyset != null) 'studyset': studyset?.toJson(),
      'position': position,
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'PdfSource',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'studysetId': studysetId.toJson(),
      if (studyset != null) 'studyset': studyset?.toJsonForProtocol(),
      'position': position,
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  static PdfSourceInclude include({_ie5k1jc2.StudysetInclude? studyset}) {
    return PdfSourceInclude._(studyset: studyset);
  }

  static PdfSourceIncludeList includeList({
    _isd.WhereExpressionBuilder<PdfSourceTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<PdfSourceTable>? orderBy,
    _isd.OrderByListBuilder<PdfSourceTable>? orderByList,
    PdfSourceInclude? include,
  }) {
    return PdfSourceIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(PdfSource.t),
      orderByList: orderByList?.call(PdfSource.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedPdfSource$studyset extends _isc.UndefinedSentinel
    implements _ie5k1jc2.Studyset {
  const _UndefinedPdfSource$studyset();
}

class _PdfSourceImpl extends PdfSource {
  _PdfSourceImpl({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue studysetId,
    _ie5k1jc2.Studyset? studyset,
    String? position,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) : super._(
         id: id,
         spaceId: spaceId,
         studysetId: studysetId,
         studyset: studyset,
         position: position,
         keyId: keyId,
         payload: payload,
         nonce: nonce,
       );

  /// Returns a shallow copy of this [PdfSource]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  PdfSource copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    _isc.UuidValue? studysetId,
    _ie5k1jc2.Studyset? studyset = const _UndefinedPdfSource$studyset(),
    String? position,
    Object? keyId = _Undefined,
    _idt.ByteData? payload,
    Object? nonce = _Undefined,
  }) {
    return PdfSource(
      id: id is _isc.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      studysetId: studysetId ?? this.studysetId,
      studyset: studyset is _isc.UndefinedSentinel
          ? this.studyset?.copyWith()
          : studyset,
      position: position ?? this.position,
      keyId: keyId is String? ? keyId : this.keyId,
      payload: payload ?? this.payload.clone(),
      nonce: nonce is _idt.ByteData? ? nonce : this.nonce?.clone(),
    );
  }
}

class PdfSourceUpdateTable extends _isd.UpdateTable<PdfSourceTable> {
  PdfSourceUpdateTable(super.table);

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

  _isd.ColumnValue<String, String> keyId(String? value) => _isd.ColumnValue(
    table.keyId,
    value,
  );

  _isd.ColumnValue<_idt.ByteData, _idt.ByteData> payload(_idt.ByteData value) =>
      _isd.ColumnValue(
        table.payload,
        value,
      );

  _isd.ColumnValue<_idt.ByteData, _idt.ByteData> nonce(_idt.ByteData? value) =>
      _isd.ColumnValue(
        table.nonce,
        value,
      );
}

class PdfSourceTable extends _isd.Table<_isc.UuidValue?> {
  PdfSourceTable({super.tableRelation}) : super(tableName: 'pdf_source') {
    updateTable = PdfSourceUpdateTable(this);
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
      hasDefault: true,
    );
    keyId = _isd.ColumnString(
      'keyId',
      this,
    );
    payload = _isd.ColumnByteData(
      'payload',
      this,
    );
    nonce = _isd.ColumnByteData(
      'nonce',
      this,
    );
  }

  late final PdfSourceUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _isd.ColumnInt spaceId;

  late final _isd.ColumnUuid studysetId;

  /// The studyset the PDF belongs to; the PDF goes with it.
  _ie5k1jc2.StudysetTable? _studyset;

  /// Where the PDF stands among its studyset's files, as the person put them
  /// with Reorder: a fractional index, like a note's; last writer wins (decided
  /// 2026-10-08). A column of its own, so that moving it on one device and
  /// renaming it on another don't overwrite each other. PDFs from before this
  /// column all start at 'a0'; ties sort by id, the order they were added in.
  late final _isd.ColumnString position;

  /// The encryption key's id; always null (ADR 0002, rule 6).
  late final _isd.ColumnString keyId;

  /// The content as UTF-8 JSON: {"schemaVersion", "title", "fileName", "asset",
  /// "pageCount", "deadline"}; the app's pdf_source_payload.dart describes each
  /// schema.
  late final _isd.ColumnByteData payload;

  /// The encryption nonce; always null, like keyId.
  late final _isd.ColumnByteData nonce;

  _ie5k1jc2.StudysetTable get studyset {
    if (_studyset != null) return _studyset!;
    _studyset = _isd.createRelationTable(
      relationFieldName: 'studyset',
      field: PdfSource.t.studysetId,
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
    keyId,
    payload,
    nonce,
  ];

  @override
  _isd.Table? getRelationTable(String relationField) {
    if (relationField == 'studyset') {
      return studyset;
    }
    return null;
  }
}

class PdfSourceInclude extends _isd.IncludeObject {
  PdfSourceInclude._({_ie5k1jc2.StudysetInclude? studyset}) {
    _studyset = studyset;
  }

  _ie5k1jc2.StudysetInclude? _studyset;

  @override
  Map<String, _isd.Include?> get includes => {'studyset': _studyset};

  @override
  _isd.Table<_isc.UuidValue?> get table => PdfSource.t;
}

class PdfSourceIncludeList extends _isd.IncludeList {
  PdfSourceIncludeList._({
    _isd.WhereExpressionBuilder<PdfSourceTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(PdfSource.t);
  }

  @override
  Map<String, _isd.Include?> get includes => include?.includes ?? {};

  @override
  _isd.Table<_isc.UuidValue?> get table => PdfSource.t;
}

class PdfSourceRepository {
  const PdfSourceRepository._();

  final attachRow = const PdfSourceAttachRowRepository._();

  /// Returns a list of [PdfSource]s matching the given query parameters.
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
  Future<List<PdfSource>> find(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<PdfSourceTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<PdfSourceTable>? orderBy,
    _isd.OrderByListBuilder<PdfSourceTable>? orderByList,
    _isd.Transaction? transaction,
    PdfSourceInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<PdfSource>(
      where: where?.call(PdfSource.t),
      orderBy: orderBy?.call(PdfSource.t),
      orderByList: orderByList?.call(PdfSource.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [PdfSource]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `PdfSource.t`.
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
  _ida.Stream<List<PdfSource>> watch(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<PdfSourceTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<PdfSourceTable>? orderBy,
    _isd.OrderByListBuilder<PdfSourceTable>? orderByList,
    PdfSourceInclude? include,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_isd.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<PdfSource>(
      where: where?.call(PdfSource.t),
      orderBy: orderBy?.call(PdfSource.t),
      orderByList: orderByList?.call(PdfSource.t),
      limit: limit,
      offset: offset,
      include: include,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [PdfSource] matching the given query parameters.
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
  Future<PdfSource?> findFirstRow(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<PdfSourceTable>? where,
    int? offset,
    _isd.OrderByBuilder<PdfSourceTable>? orderBy,
    _isd.OrderByListBuilder<PdfSourceTable>? orderByList,
    _isd.Transaction? transaction,
    PdfSourceInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<PdfSource>(
      where: where?.call(PdfSource.t),
      orderBy: orderBy?.call(PdfSource.t),
      orderByList: orderByList?.call(PdfSource.t),
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [PdfSource] by its [id] or null if no such row exists.
  Future<PdfSource?> findById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    _isd.Transaction? transaction,
    PdfSourceInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<PdfSource>(
      id,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [PdfSource]s in the list and returns the inserted rows.
  ///
  /// The returned [PdfSource]s will have their `id` fields set.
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
  Future<List<PdfSource>> insert(
    _isd.DatabaseSession session,
    List<PdfSource> rows, {
    _isd.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<PdfSource>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [PdfSource] and returns the inserted row.
  ///
  /// The returned [PdfSource] will have its `id` field set.
  Future<PdfSource> insertRow(
    _isd.DatabaseSession session,
    PdfSource row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.insertRow<PdfSource>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [PdfSource]s in the list and returns the resulting rows.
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
  /// The returned [PdfSource]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PdfSource>> upsert(
    _isd.DatabaseSession session,
    List<PdfSource> rows, {
    required _isd.ColumnSelections<PdfSourceTable> conflictColumns,
    _isd.ColumnSelections<PdfSourceTable>? updateColumns,
    _isd.WhereExpressionBuilder<PdfSourceTable>? updateWhere,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<PdfSource>(
      rows,
      conflictColumns: conflictColumns(PdfSource.t),
      updateColumns: updateColumns?.call(PdfSource.t),
      updateWhere: updateWhere?.call(PdfSource.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [PdfSource] and returns the resulting row.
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
  /// The returned [PdfSource] will have its `id` field set.
  Future<PdfSource?> upsertRow(
    _isd.DatabaseSession session,
    PdfSource row, {
    required _isd.ColumnSelections<PdfSourceTable> conflictColumns,
    _isd.ColumnSelections<PdfSourceTable>? updateColumns,
    _isd.WhereExpressionBuilder<PdfSourceTable>? updateWhere,
    _isd.Transaction? transaction,
  }) async {
    return session.db.upsertRow<PdfSource>(
      row,
      conflictColumns: conflictColumns(PdfSource.t),
      updateColumns: updateColumns?.call(PdfSource.t),
      updateWhere: updateWhere?.call(PdfSource.t),
      transaction: transaction,
    );
  }

  /// Updates all [PdfSource]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PdfSource>> update(
    _isd.DatabaseSession session,
    List<PdfSource> rows, {
    _isd.ColumnSelections<PdfSourceTable>? columns,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<PdfSource>(
      rows,
      columns: columns?.call(PdfSource.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [PdfSource]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<PdfSource> updateRow(
    _isd.DatabaseSession session,
    PdfSource row, {
    _isd.ColumnSelections<PdfSourceTable>? columns,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateRow<PdfSource>(
      row,
      columns: columns?.call(PdfSource.t),
      transaction: transaction,
    );
  }

  /// Updates a single [PdfSource] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<PdfSource?> updateById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    required _isd.ColumnValueListBuilder<PdfSourceUpdateTable> columnValues,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateById<PdfSource>(
      id,
      columnValues: columnValues(PdfSource.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [PdfSource]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PdfSource>> updateWhere(
    _isd.DatabaseSession session, {
    required _isd.ColumnValueListBuilder<PdfSourceUpdateTable> columnValues,
    required _isd.WhereExpressionBuilder<PdfSourceTable> where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<PdfSourceTable>? orderBy,
    _isd.OrderByListBuilder<PdfSourceTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<PdfSource>(
      columnValues: columnValues(PdfSource.t.updateTable),
      where: where(PdfSource.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(PdfSource.t),
      orderByList: orderByList?.call(PdfSource.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [PdfSource]s in the list and returns the deleted rows.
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
  Future<List<PdfSource>> delete(
    _isd.DatabaseSession session,
    List<PdfSource> rows, {
    _isd.OrderByBuilder<PdfSourceTable>? orderBy,
    _isd.OrderByListBuilder<PdfSourceTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<PdfSource>(
      rows,
      orderBy: orderBy?.call(PdfSource.t),
      orderByList: orderByList?.call(PdfSource.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [PdfSource].
  Future<PdfSource> deleteRow(
    _isd.DatabaseSession session,
    PdfSource row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.deleteRow<PdfSource>(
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
  Future<List<PdfSource>> deleteWhere(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<PdfSourceTable> where,
    _isd.OrderByBuilder<PdfSourceTable>? orderBy,
    _isd.OrderByListBuilder<PdfSourceTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<PdfSource>(
      where: where(PdfSource.t),
      orderBy: orderBy?.call(PdfSource.t),
      orderByList: orderByList?.call(PdfSource.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<PdfSourceTable>? where,
    int? limit,
    _isd.Transaction? transaction,
  }) async {
    return session.db.count<PdfSource>(
      where: where?.call(PdfSource.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [PdfSource] rows matching the [where] expression.
  Future<void> lockRows(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<PdfSourceTable> where,
    required _isd.LockMode lockMode,
    required _isd.Transaction transaction,
    _isd.LockBehavior lockBehavior = _isd.LockBehavior.wait,
  }) async {
    return session.db.lockRows<PdfSource>(
      where: where(PdfSource.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}

class PdfSourceAttachRowRepository {
  const PdfSourceAttachRowRepository._();

  /// Creates a relation between the given [PdfSource] and [Studyset]
  /// by setting the [PdfSource]'s foreign key `studysetId` to refer to the [Studyset].
  Future<void> studyset(
    _isd.DatabaseSession session,
    PdfSource pdfSource,
    _ie5k1jc2.Studyset studyset, {
    _isd.Transaction? transaction,
  }) async {
    if (pdfSource.id == null) {
      throw ArgumentError.notNull('pdfSource.id');
    }
    if (studyset.id == null) {
      throw ArgumentError.notNull('studyset.id');
    }

    var $pdfSource = pdfSource.copyWith(studysetId: studyset.id);
    await session.db.updateRow<PdfSource>(
      $pdfSource,
      columns: [PdfSource.t.studysetId],
      transaction: transaction,
    );
  }
}
