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

import 'package:halkyone_halkyon_server/src/generated/protocol.dart'
    as _ig104ati;
import 'package:serverpod/serverpod.dart' as _is;

import '../dictionary/dictionary_credit.dart' as _it7o1p0g;

/// A dictionary the instance holds: one source in one meaning language, as
/// loaded from its file. The app lists the credits where it names its data
/// sources; the file's hash tells the loader whether it changed since.
abstract class DictionarySource
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  DictionarySource._({
    this.id,
    required this.source,
    required this.sourceVersion,
    String? kind,
    required this.language,
    required this.glossLanguage,
    required this.license,
    required this.credits,
    required this.entryCount,
    required this.fileName,
    required this.fileHash,
    required this.loadedAt,
  }) : kind = kind ?? 'words';

  factory DictionarySource({
    int? id,
    required String source,
    required String sourceVersion,
    String? kind,
    required String language,
    required String glossLanguage,
    required String license,
    required List<_it7o1p0g.DictionaryCredit> credits,
    required int entryCount,
    required String fileName,
    required String fileHash,
    required DateTime loadedAt,
  }) = _DictionarySourceImpl;

  factory DictionarySource.fromJson(Map<String, dynamic> jsonSerialization) {
    return DictionarySource(
      id: jsonSerialization['id'] as int?,
      source: jsonSerialization['source'] as String,
      sourceVersion: jsonSerialization['sourceVersion'] as String,
      kind: jsonSerialization['kind'] as String?,
      language: jsonSerialization['language'] as String,
      glossLanguage: jsonSerialization['glossLanguage'] as String,
      license: jsonSerialization['license'] as String,
      credits: _ig104ati.Protocol()
          .deserialize<List<_it7o1p0g.DictionaryCredit>>(
            jsonSerialization['credits'],
          ),
      entryCount: jsonSerialization['entryCount'] as int,
      fileName: jsonSerialization['fileName'] as String,
      fileHash: jsonSerialization['fileHash'] as String,
      loadedAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['loadedAt'],
      ),
    );
  }

  static final t = DictionarySourceTable();

  static const db = DictionarySourceRepository._();

  @override
  int? id;

  /// The source (`jmdict`).
  String source;

  /// Its version (`3.6.2 (2026-10-05)`).
  String sourceVersion;

  /// What it holds: `words` (JMdict) or `characters` (KANJIDIC2). A string
  /// rather than an enum, so an app older than a new kind can leave out
  /// what it doesn't know.
  String kind;

  /// The words' language (`ja`).
  String language;

  /// The meanings' language (`en`).
  String glossLanguage;

  /// The data's licence, an SPDX identifier.
  String license;

  /// Everything it is drawn from.
  List<_it7o1p0g.DictionaryCredit> credits;

  /// How many entries it has.
  int entryCount;

  /// The file it was loaded from, and the file's SHA-256.
  String fileName;

  String fileHash;

  /// When it was loaded, in UTC.
  DateTime loadedAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [DictionarySource]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  DictionarySource copyWith({
    int? id,
    String? source,
    String? sourceVersion,
    String? kind,
    String? language,
    String? glossLanguage,
    String? license,
    List<_it7o1p0g.DictionaryCredit>? credits,
    int? entryCount,
    String? fileName,
    String? fileHash,
    DateTime? loadedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'DictionarySource',
      if (id != null) 'id': id,
      'source': source,
      'sourceVersion': sourceVersion,
      'kind': kind,
      'language': language,
      'glossLanguage': glossLanguage,
      'license': license,
      'credits': credits.toJson(valueToJson: (v) => v.toJson()),
      'entryCount': entryCount,
      'fileName': fileName,
      'fileHash': fileHash,
      'loadedAt': loadedAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'DictionarySource',
      if (id != null) 'id': id,
      'source': source,
      'sourceVersion': sourceVersion,
      'kind': kind,
      'language': language,
      'glossLanguage': glossLanguage,
      'license': license,
      'credits': credits.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'entryCount': entryCount,
      'fileName': fileName,
      'fileHash': fileHash,
      'loadedAt': loadedAt.toJson(),
    };
  }

  static DictionarySourceInclude include() {
    return DictionarySourceInclude._();
  }

  static DictionarySourceIncludeList includeList({
    _is.WhereExpressionBuilder<DictionarySourceTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DictionarySourceTable>? orderBy,
    _is.OrderByListBuilder<DictionarySourceTable>? orderByList,
    DictionarySourceInclude? include,
  }) {
    return DictionarySourceIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(DictionarySource.t),
      orderByList: orderByList?.call(DictionarySource.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _DictionarySourceImpl extends DictionarySource {
  _DictionarySourceImpl({
    int? id,
    required String source,
    required String sourceVersion,
    String? kind,
    required String language,
    required String glossLanguage,
    required String license,
    required List<_it7o1p0g.DictionaryCredit> credits,
    required int entryCount,
    required String fileName,
    required String fileHash,
    required DateTime loadedAt,
  }) : super._(
         id: id,
         source: source,
         sourceVersion: sourceVersion,
         kind: kind,
         language: language,
         glossLanguage: glossLanguage,
         license: license,
         credits: credits,
         entryCount: entryCount,
         fileName: fileName,
         fileHash: fileHash,
         loadedAt: loadedAt,
       );

  /// Returns a shallow copy of this [DictionarySource]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  DictionarySource copyWith({
    Object? id = _Undefined,
    String? source,
    String? sourceVersion,
    String? kind,
    String? language,
    String? glossLanguage,
    String? license,
    List<_it7o1p0g.DictionaryCredit>? credits,
    int? entryCount,
    String? fileName,
    String? fileHash,
    DateTime? loadedAt,
  }) {
    return DictionarySource(
      id: id is int? ? id : this.id,
      source: source ?? this.source,
      sourceVersion: sourceVersion ?? this.sourceVersion,
      kind: kind ?? this.kind,
      language: language ?? this.language,
      glossLanguage: glossLanguage ?? this.glossLanguage,
      license: license ?? this.license,
      credits: credits ?? this.credits.map((e0) => e0.copyWith()).toList(),
      entryCount: entryCount ?? this.entryCount,
      fileName: fileName ?? this.fileName,
      fileHash: fileHash ?? this.fileHash,
      loadedAt: loadedAt ?? this.loadedAt,
    );
  }
}

class DictionarySourceUpdateTable
    extends _is.UpdateTable<DictionarySourceTable> {
  DictionarySourceUpdateTable(super.table);

  _is.ColumnValue<String, String> source(String value) => _is.ColumnValue(
    table.source,
    value,
  );

  _is.ColumnValue<String, String> sourceVersion(String value) =>
      _is.ColumnValue(
        table.sourceVersion,
        value,
      );

  _is.ColumnValue<String, String> kind(String value) => _is.ColumnValue(
    table.kind,
    value,
  );

  _is.ColumnValue<String, String> language(String value) => _is.ColumnValue(
    table.language,
    value,
  );

  _is.ColumnValue<String, String> glossLanguage(String value) =>
      _is.ColumnValue(
        table.glossLanguage,
        value,
      );

  _is.ColumnValue<String, String> license(String value) => _is.ColumnValue(
    table.license,
    value,
  );

  _is.ColumnValue<
    List<_it7o1p0g.DictionaryCredit>,
    List<_it7o1p0g.DictionaryCredit>
  >
  credits(List<_it7o1p0g.DictionaryCredit> value) => _is.ColumnValue(
    table.credits,
    value,
  );

  _is.ColumnValue<int, int> entryCount(int value) => _is.ColumnValue(
    table.entryCount,
    value,
  );

  _is.ColumnValue<String, String> fileName(String value) => _is.ColumnValue(
    table.fileName,
    value,
  );

  _is.ColumnValue<String, String> fileHash(String value) => _is.ColumnValue(
    table.fileHash,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> loadedAt(DateTime value) =>
      _is.ColumnValue(
        table.loadedAt,
        value,
      );
}

class DictionarySourceTable extends _is.Table<int?> {
  DictionarySourceTable({super.tableRelation})
    : super(tableName: 'dictionary_source') {
    updateTable = DictionarySourceUpdateTable(this);
    source = _is.ColumnString(
      'source',
      this,
    );
    sourceVersion = _is.ColumnString(
      'sourceVersion',
      this,
    );
    kind = _is.ColumnString(
      'kind',
      this,
      hasDefault: true,
    );
    language = _is.ColumnString(
      'language',
      this,
    );
    glossLanguage = _is.ColumnString(
      'glossLanguage',
      this,
    );
    license = _is.ColumnString(
      'license',
      this,
    );
    credits = _is.ColumnSerializable<List<_it7o1p0g.DictionaryCredit>>(
      'credits',
      this,
    );
    entryCount = _is.ColumnInt(
      'entryCount',
      this,
    );
    fileName = _is.ColumnString(
      'fileName',
      this,
    );
    fileHash = _is.ColumnString(
      'fileHash',
      this,
    );
    loadedAt = _is.ColumnDateTime(
      'loadedAt',
      this,
    );
  }

  late final DictionarySourceUpdateTable updateTable;

  /// The source (`jmdict`).
  late final _is.ColumnString source;

  /// Its version (`3.6.2 (2026-10-05)`).
  late final _is.ColumnString sourceVersion;

  /// What it holds: `words` (JMdict) or `characters` (KANJIDIC2). A string
  /// rather than an enum, so an app older than a new kind can leave out
  /// what it doesn't know.
  late final _is.ColumnString kind;

  /// The words' language (`ja`).
  late final _is.ColumnString language;

  /// The meanings' language (`en`).
  late final _is.ColumnString glossLanguage;

  /// The data's licence, an SPDX identifier.
  late final _is.ColumnString license;

  /// Everything it is drawn from.
  late final _is.ColumnSerializable<List<_it7o1p0g.DictionaryCredit>> credits;

  /// How many entries it has.
  late final _is.ColumnInt entryCount;

  /// The file it was loaded from, and the file's SHA-256.
  late final _is.ColumnString fileName;

  late final _is.ColumnString fileHash;

  /// When it was loaded, in UTC.
  late final _is.ColumnDateTime loadedAt;

  @override
  List<_is.Column> get columns => [
    id,
    source,
    sourceVersion,
    kind,
    language,
    glossLanguage,
    license,
    credits,
    entryCount,
    fileName,
    fileHash,
    loadedAt,
  ];
}

class DictionarySourceInclude extends _is.IncludeObject {
  DictionarySourceInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => DictionarySource.t;
}

class DictionarySourceIncludeList extends _is.IncludeList {
  DictionarySourceIncludeList._({
    _is.WhereExpressionBuilder<DictionarySourceTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(DictionarySource.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => DictionarySource.t;
}

class DictionarySourceRepository {
  const DictionarySourceRepository._();

  /// Returns a list of [DictionarySource]s matching the given query parameters.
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
  Future<List<DictionarySource>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DictionarySourceTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DictionarySourceTable>? orderBy,
    _is.OrderByListBuilder<DictionarySourceTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<DictionarySource>(
      where: where?.call(DictionarySource.t),
      orderBy: orderBy?.call(DictionarySource.t),
      orderByList: orderByList?.call(DictionarySource.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [DictionarySource]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `DictionarySource.t`.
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
  _ida.Stream<List<DictionarySource>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DictionarySourceTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DictionarySourceTable>? orderBy,
    _is.OrderByListBuilder<DictionarySourceTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<DictionarySource>(
      where: where?.call(DictionarySource.t),
      orderBy: orderBy?.call(DictionarySource.t),
      orderByList: orderByList?.call(DictionarySource.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [DictionarySource] matching the given query parameters.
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
  Future<DictionarySource?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DictionarySourceTable>? where,
    int? offset,
    _is.OrderByBuilder<DictionarySourceTable>? orderBy,
    _is.OrderByListBuilder<DictionarySourceTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<DictionarySource>(
      where: where?.call(DictionarySource.t),
      orderBy: orderBy?.call(DictionarySource.t),
      orderByList: orderByList?.call(DictionarySource.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [DictionarySource] by its [id] or null if no such row exists.
  Future<DictionarySource?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<DictionarySource>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [DictionarySource]s in the list and returns the inserted rows.
  ///
  /// The returned [DictionarySource]s will have their `id` fields set.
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
  Future<List<DictionarySource>> insert(
    _is.DatabaseSession session,
    List<DictionarySource> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<DictionarySource>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [DictionarySource] and returns the inserted row.
  ///
  /// The returned [DictionarySource] will have its `id` field set.
  Future<DictionarySource> insertRow(
    _is.DatabaseSession session,
    DictionarySource row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<DictionarySource>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [DictionarySource]s in the list and returns the resulting rows.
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
  /// The returned [DictionarySource]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<DictionarySource>> upsert(
    _is.DatabaseSession session,
    List<DictionarySource> rows, {
    required _is.ColumnSelections<DictionarySourceTable> conflictColumns,
    _is.ColumnSelections<DictionarySourceTable>? updateColumns,
    _is.WhereExpressionBuilder<DictionarySourceTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<DictionarySource>(
      rows,
      conflictColumns: conflictColumns(DictionarySource.t),
      updateColumns: updateColumns?.call(DictionarySource.t),
      updateWhere: updateWhere?.call(DictionarySource.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [DictionarySource] and returns the resulting row.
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
  /// The returned [DictionarySource] will have its `id` field set.
  Future<DictionarySource?> upsertRow(
    _is.DatabaseSession session,
    DictionarySource row, {
    required _is.ColumnSelections<DictionarySourceTable> conflictColumns,
    _is.ColumnSelections<DictionarySourceTable>? updateColumns,
    _is.WhereExpressionBuilder<DictionarySourceTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<DictionarySource>(
      row,
      conflictColumns: conflictColumns(DictionarySource.t),
      updateColumns: updateColumns?.call(DictionarySource.t),
      updateWhere: updateWhere?.call(DictionarySource.t),
      transaction: transaction,
    );
  }

  /// Updates all [DictionarySource]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<DictionarySource>> update(
    _is.DatabaseSession session,
    List<DictionarySource> rows, {
    _is.ColumnSelections<DictionarySourceTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<DictionarySource>(
      rows,
      columns: columns?.call(DictionarySource.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [DictionarySource]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<DictionarySource> updateRow(
    _is.DatabaseSession session,
    DictionarySource row, {
    _is.ColumnSelections<DictionarySourceTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<DictionarySource>(
      row,
      columns: columns?.call(DictionarySource.t),
      transaction: transaction,
    );
  }

  /// Updates a single [DictionarySource] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<DictionarySource?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<DictionarySourceUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<DictionarySource>(
      id,
      columnValues: columnValues(DictionarySource.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [DictionarySource]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<DictionarySource>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<DictionarySourceUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<DictionarySourceTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DictionarySourceTable>? orderBy,
    _is.OrderByListBuilder<DictionarySourceTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<DictionarySource>(
      columnValues: columnValues(DictionarySource.t.updateTable),
      where: where(DictionarySource.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(DictionarySource.t),
      orderByList: orderByList?.call(DictionarySource.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [DictionarySource]s in the list and returns the deleted rows.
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
  Future<List<DictionarySource>> delete(
    _is.DatabaseSession session,
    List<DictionarySource> rows, {
    _is.OrderByBuilder<DictionarySourceTable>? orderBy,
    _is.OrderByListBuilder<DictionarySourceTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<DictionarySource>(
      rows,
      orderBy: orderBy?.call(DictionarySource.t),
      orderByList: orderByList?.call(DictionarySource.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [DictionarySource].
  Future<DictionarySource> deleteRow(
    _is.DatabaseSession session,
    DictionarySource row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<DictionarySource>(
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
  Future<List<DictionarySource>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<DictionarySourceTable> where,
    _is.OrderByBuilder<DictionarySourceTable>? orderBy,
    _is.OrderByListBuilder<DictionarySourceTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<DictionarySource>(
      where: where(DictionarySource.t),
      orderBy: orderBy?.call(DictionarySource.t),
      orderByList: orderByList?.call(DictionarySource.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DictionarySourceTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<DictionarySource>(
      where: where?.call(DictionarySource.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [DictionarySource] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<DictionarySourceTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<DictionarySource>(
      where: where(DictionarySource.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
