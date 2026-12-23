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

import 'package:serverpod/serverpod.dart' as _is;

/// A key a search for words matches (`DictionaryEndpoint.search`), one row
/// each: every key and loose key of every entry, with its first one, two and
/// three characters in columns of their own, so that finding the keys a
/// query starts is an equality an index answers whatever the database's
/// collation (decided 2026-10-17: LIKE '%|eat%' over the entries' barred
/// keys read every entry, 43–57 ms a search in JMdict; this takes 1–6 ms).
/// Written by the loader beside the entries.
abstract class DictionarySearchKey
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  DictionarySearchKey._({
    this.id,
    required this.source,
    required this.glossLanguage,
    required this.key,
    required this.loose,
    required this.start1,
    required this.start2,
    required this.start3,
    required this.sourceId,
    required this.rank,
  });

  factory DictionarySearchKey({
    int? id,
    required String source,
    required String glossLanguage,
    required String key,
    required bool loose,
    required String start1,
    required String start2,
    required String start3,
    required String sourceId,
    required int rank,
  }) = _DictionarySearchKeyImpl;

  factory DictionarySearchKey.fromJson(Map<String, dynamic> jsonSerialization) {
    return DictionarySearchKey(
      id: jsonSerialization['id'] as int?,
      source: jsonSerialization['source'] as String,
      glossLanguage: jsonSerialization['glossLanguage'] as String,
      key: jsonSerialization['key'] as String,
      loose: _is.BoolJsonExtension.fromJson(jsonSerialization['loose']),
      start1: jsonSerialization['start1'] as String,
      start2: jsonSerialization['start2'] as String,
      start3: jsonSerialization['start3'] as String,
      sourceId: jsonSerialization['sourceId'] as String,
      rank: jsonSerialization['rank'] as int,
    );
  }

  static final t = DictionarySearchKeyTable();

  static const db = DictionarySearchKeyRepository._();

  @override
  int? id;

  /// The entry's source and meaning language, as on the entry.
  String source;

  String glossLanguage;

  /// The key as the entry's `searchKeys` or `looseKeys` hold it.
  String key;

  /// Whether it is a loose key: a spelling people type that isn't quite
  /// right, found after the right ones.
  bool loose;

  /// The key's first character, its first two and its first three (a key
  /// shorter than that whole); characters as Unicode counts them.
  String start1;

  String start2;

  String start3;

  /// The entry's id in its source, which with the source finds it.
  String sourceId;

  /// The entry's rank, so the best entries come first.
  int rank;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [DictionarySearchKey]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  DictionarySearchKey copyWith({
    int? id,
    String? source,
    String? glossLanguage,
    String? key,
    bool? loose,
    String? start1,
    String? start2,
    String? start3,
    String? sourceId,
    int? rank,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'DictionarySearchKey',
      if (id != null) 'id': id,
      'source': source,
      'glossLanguage': glossLanguage,
      'key': key,
      'loose': loose,
      'start1': start1,
      'start2': start2,
      'start3': start3,
      'sourceId': sourceId,
      'rank': rank,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'DictionarySearchKey',
      if (id != null) 'id': id,
      'source': source,
      'glossLanguage': glossLanguage,
      'key': key,
      'loose': loose,
      'start1': start1,
      'start2': start2,
      'start3': start3,
      'sourceId': sourceId,
      'rank': rank,
    };
  }

  static DictionarySearchKeyInclude include() {
    return DictionarySearchKeyInclude._();
  }

  static DictionarySearchKeyIncludeList includeList({
    _is.WhereExpressionBuilder<DictionarySearchKeyTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DictionarySearchKeyTable>? orderBy,
    _is.OrderByListBuilder<DictionarySearchKeyTable>? orderByList,
    DictionarySearchKeyInclude? include,
  }) {
    return DictionarySearchKeyIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(DictionarySearchKey.t),
      orderByList: orderByList?.call(DictionarySearchKey.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _DictionarySearchKeyImpl extends DictionarySearchKey {
  _DictionarySearchKeyImpl({
    int? id,
    required String source,
    required String glossLanguage,
    required String key,
    required bool loose,
    required String start1,
    required String start2,
    required String start3,
    required String sourceId,
    required int rank,
  }) : super._(
         id: id,
         source: source,
         glossLanguage: glossLanguage,
         key: key,
         loose: loose,
         start1: start1,
         start2: start2,
         start3: start3,
         sourceId: sourceId,
         rank: rank,
       );

  /// Returns a shallow copy of this [DictionarySearchKey]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  DictionarySearchKey copyWith({
    Object? id = _Undefined,
    String? source,
    String? glossLanguage,
    String? key,
    bool? loose,
    String? start1,
    String? start2,
    String? start3,
    String? sourceId,
    int? rank,
  }) {
    return DictionarySearchKey(
      id: id is int? ? id : this.id,
      source: source ?? this.source,
      glossLanguage: glossLanguage ?? this.glossLanguage,
      key: key ?? this.key,
      loose: loose ?? this.loose,
      start1: start1 ?? this.start1,
      start2: start2 ?? this.start2,
      start3: start3 ?? this.start3,
      sourceId: sourceId ?? this.sourceId,
      rank: rank ?? this.rank,
    );
  }
}

class DictionarySearchKeyUpdateTable
    extends _is.UpdateTable<DictionarySearchKeyTable> {
  DictionarySearchKeyUpdateTable(super.table);

  _is.ColumnValue<String, String> source(String value) => _is.ColumnValue(
    table.source,
    value,
  );

  _is.ColumnValue<String, String> glossLanguage(String value) =>
      _is.ColumnValue(
        table.glossLanguage,
        value,
      );

  _is.ColumnValue<String, String> key(String value) => _is.ColumnValue(
    table.key,
    value,
  );

  _is.ColumnValue<bool, bool> loose(bool value) => _is.ColumnValue(
    table.loose,
    value,
  );

  _is.ColumnValue<String, String> start1(String value) => _is.ColumnValue(
    table.start1,
    value,
  );

  _is.ColumnValue<String, String> start2(String value) => _is.ColumnValue(
    table.start2,
    value,
  );

  _is.ColumnValue<String, String> start3(String value) => _is.ColumnValue(
    table.start3,
    value,
  );

  _is.ColumnValue<String, String> sourceId(String value) => _is.ColumnValue(
    table.sourceId,
    value,
  );

  _is.ColumnValue<int, int> rank(int value) => _is.ColumnValue(
    table.rank,
    value,
  );
}

class DictionarySearchKeyTable extends _is.Table<int?> {
  DictionarySearchKeyTable({super.tableRelation})
    : super(tableName: 'dictionary_search_key') {
    updateTable = DictionarySearchKeyUpdateTable(this);
    source = _is.ColumnString(
      'source',
      this,
    );
    glossLanguage = _is.ColumnString(
      'glossLanguage',
      this,
    );
    key = _is.ColumnString(
      'key',
      this,
    );
    loose = _is.ColumnBool(
      'loose',
      this,
    );
    start1 = _is.ColumnString(
      'start1',
      this,
    );
    start2 = _is.ColumnString(
      'start2',
      this,
    );
    start3 = _is.ColumnString(
      'start3',
      this,
    );
    sourceId = _is.ColumnString(
      'sourceId',
      this,
    );
    rank = _is.ColumnInt(
      'rank',
      this,
    );
  }

  late final DictionarySearchKeyUpdateTable updateTable;

  /// The entry's source and meaning language, as on the entry.
  late final _is.ColumnString source;

  late final _is.ColumnString glossLanguage;

  /// The key as the entry's `searchKeys` or `looseKeys` hold it.
  late final _is.ColumnString key;

  /// Whether it is a loose key: a spelling people type that isn't quite
  /// right, found after the right ones.
  late final _is.ColumnBool loose;

  /// The key's first character, its first two and its first three (a key
  /// shorter than that whole); characters as Unicode counts them.
  late final _is.ColumnString start1;

  late final _is.ColumnString start2;

  late final _is.ColumnString start3;

  /// The entry's id in its source, which with the source finds it.
  late final _is.ColumnString sourceId;

  /// The entry's rank, so the best entries come first.
  late final _is.ColumnInt rank;

  @override
  List<_is.Column> get columns => [
    id,
    source,
    glossLanguage,
    key,
    loose,
    start1,
    start2,
    start3,
    sourceId,
    rank,
  ];
}

class DictionarySearchKeyInclude extends _is.IncludeObject {
  DictionarySearchKeyInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => DictionarySearchKey.t;
}

class DictionarySearchKeyIncludeList extends _is.IncludeList {
  DictionarySearchKeyIncludeList._({
    _is.WhereExpressionBuilder<DictionarySearchKeyTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(DictionarySearchKey.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => DictionarySearchKey.t;
}

class DictionarySearchKeyRepository {
  const DictionarySearchKeyRepository._();

  /// Returns a list of [DictionarySearchKey]s matching the given query parameters.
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
  Future<List<DictionarySearchKey>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DictionarySearchKeyTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DictionarySearchKeyTable>? orderBy,
    _is.OrderByListBuilder<DictionarySearchKeyTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<DictionarySearchKey>(
      where: where?.call(DictionarySearchKey.t),
      orderBy: orderBy?.call(DictionarySearchKey.t),
      orderByList: orderByList?.call(DictionarySearchKey.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [DictionarySearchKey]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `DictionarySearchKey.t`.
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
  _ida.Stream<List<DictionarySearchKey>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DictionarySearchKeyTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DictionarySearchKeyTable>? orderBy,
    _is.OrderByListBuilder<DictionarySearchKeyTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<DictionarySearchKey>(
      where: where?.call(DictionarySearchKey.t),
      orderBy: orderBy?.call(DictionarySearchKey.t),
      orderByList: orderByList?.call(DictionarySearchKey.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [DictionarySearchKey] matching the given query parameters.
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
  Future<DictionarySearchKey?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DictionarySearchKeyTable>? where,
    int? offset,
    _is.OrderByBuilder<DictionarySearchKeyTable>? orderBy,
    _is.OrderByListBuilder<DictionarySearchKeyTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<DictionarySearchKey>(
      where: where?.call(DictionarySearchKey.t),
      orderBy: orderBy?.call(DictionarySearchKey.t),
      orderByList: orderByList?.call(DictionarySearchKey.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [DictionarySearchKey] by its [id] or null if no such row exists.
  Future<DictionarySearchKey?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<DictionarySearchKey>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [DictionarySearchKey]s in the list and returns the inserted rows.
  ///
  /// The returned [DictionarySearchKey]s will have their `id` fields set.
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
  Future<List<DictionarySearchKey>> insert(
    _is.DatabaseSession session,
    List<DictionarySearchKey> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<DictionarySearchKey>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [DictionarySearchKey] and returns the inserted row.
  ///
  /// The returned [DictionarySearchKey] will have its `id` field set.
  Future<DictionarySearchKey> insertRow(
    _is.DatabaseSession session,
    DictionarySearchKey row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<DictionarySearchKey>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [DictionarySearchKey]s in the list and returns the resulting rows.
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
  /// The returned [DictionarySearchKey]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<DictionarySearchKey>> upsert(
    _is.DatabaseSession session,
    List<DictionarySearchKey> rows, {
    required _is.ColumnSelections<DictionarySearchKeyTable> conflictColumns,
    _is.ColumnSelections<DictionarySearchKeyTable>? updateColumns,
    _is.WhereExpressionBuilder<DictionarySearchKeyTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<DictionarySearchKey>(
      rows,
      conflictColumns: conflictColumns(DictionarySearchKey.t),
      updateColumns: updateColumns?.call(DictionarySearchKey.t),
      updateWhere: updateWhere?.call(DictionarySearchKey.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [DictionarySearchKey] and returns the resulting row.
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
  /// The returned [DictionarySearchKey] will have its `id` field set.
  Future<DictionarySearchKey?> upsertRow(
    _is.DatabaseSession session,
    DictionarySearchKey row, {
    required _is.ColumnSelections<DictionarySearchKeyTable> conflictColumns,
    _is.ColumnSelections<DictionarySearchKeyTable>? updateColumns,
    _is.WhereExpressionBuilder<DictionarySearchKeyTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<DictionarySearchKey>(
      row,
      conflictColumns: conflictColumns(DictionarySearchKey.t),
      updateColumns: updateColumns?.call(DictionarySearchKey.t),
      updateWhere: updateWhere?.call(DictionarySearchKey.t),
      transaction: transaction,
    );
  }

  /// Updates all [DictionarySearchKey]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<DictionarySearchKey>> update(
    _is.DatabaseSession session,
    List<DictionarySearchKey> rows, {
    _is.ColumnSelections<DictionarySearchKeyTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<DictionarySearchKey>(
      rows,
      columns: columns?.call(DictionarySearchKey.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [DictionarySearchKey]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<DictionarySearchKey> updateRow(
    _is.DatabaseSession session,
    DictionarySearchKey row, {
    _is.ColumnSelections<DictionarySearchKeyTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<DictionarySearchKey>(
      row,
      columns: columns?.call(DictionarySearchKey.t),
      transaction: transaction,
    );
  }

  /// Updates a single [DictionarySearchKey] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<DictionarySearchKey?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<DictionarySearchKeyUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<DictionarySearchKey>(
      id,
      columnValues: columnValues(DictionarySearchKey.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [DictionarySearchKey]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<DictionarySearchKey>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<DictionarySearchKeyUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<DictionarySearchKeyTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DictionarySearchKeyTable>? orderBy,
    _is.OrderByListBuilder<DictionarySearchKeyTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<DictionarySearchKey>(
      columnValues: columnValues(DictionarySearchKey.t.updateTable),
      where: where(DictionarySearchKey.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(DictionarySearchKey.t),
      orderByList: orderByList?.call(DictionarySearchKey.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [DictionarySearchKey]s in the list and returns the deleted rows.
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
  Future<List<DictionarySearchKey>> delete(
    _is.DatabaseSession session,
    List<DictionarySearchKey> rows, {
    _is.OrderByBuilder<DictionarySearchKeyTable>? orderBy,
    _is.OrderByListBuilder<DictionarySearchKeyTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<DictionarySearchKey>(
      rows,
      orderBy: orderBy?.call(DictionarySearchKey.t),
      orderByList: orderByList?.call(DictionarySearchKey.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [DictionarySearchKey].
  Future<DictionarySearchKey> deleteRow(
    _is.DatabaseSession session,
    DictionarySearchKey row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<DictionarySearchKey>(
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
  Future<List<DictionarySearchKey>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<DictionarySearchKeyTable> where,
    _is.OrderByBuilder<DictionarySearchKeyTable>? orderBy,
    _is.OrderByListBuilder<DictionarySearchKeyTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<DictionarySearchKey>(
      where: where(DictionarySearchKey.t),
      orderBy: orderBy?.call(DictionarySearchKey.t),
      orderByList: orderByList?.call(DictionarySearchKey.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DictionarySearchKeyTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<DictionarySearchKey>(
      where: where?.call(DictionarySearchKey.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [DictionarySearchKey] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<DictionarySearchKeyTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<DictionarySearchKey>(
      where: where(DictionarySearchKey.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
