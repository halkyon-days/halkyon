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

/// A key of a dictionary entry, one row each, for finding words as a text
/// writes them (`食べる`, `たべる`): `DictionaryEndpoint.withKeys` asks for
/// hundreds at once, which the entries' barred `searchKeys` could only
/// answer by reading the whole dictionary (1.2 s for JMdict); an index on
/// these answers at once. Written by the loader beside the entries, keys
/// with a space left out: text is looked up a word at a time.
abstract class DictionaryKey
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  DictionaryKey._({
    this.id,
    required this.source,
    required this.glossLanguage,
    required this.key,
    required this.sourceId,
    required this.rank,
  });

  factory DictionaryKey({
    int? id,
    required String source,
    required String glossLanguage,
    required String key,
    required String sourceId,
    required int rank,
  }) = _DictionaryKeyImpl;

  factory DictionaryKey.fromJson(Map<String, dynamic> jsonSerialization) {
    return DictionaryKey(
      id: jsonSerialization['id'] as int?,
      source: jsonSerialization['source'] as String,
      glossLanguage: jsonSerialization['glossLanguage'] as String,
      key: jsonSerialization['key'] as String,
      sourceId: jsonSerialization['sourceId'] as String,
      rank: jsonSerialization['rank'] as int,
    );
  }

  static final t = DictionaryKeyTable();

  static const db = DictionaryKeyRepository._();

  @override
  int? id;

  /// The entry's source and meaning language, as on the entry.
  String source;

  String glossLanguage;

  /// The key, in lower case, as the entry's `searchKeys` hold it.
  String key;

  /// The entry's id in its source, which with the two above finds it.
  String sourceId;

  /// The entry's rank, so the best entries of a key come first.
  int rank;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [DictionaryKey]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  DictionaryKey copyWith({
    int? id,
    String? source,
    String? glossLanguage,
    String? key,
    String? sourceId,
    int? rank,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'DictionaryKey',
      if (id != null) 'id': id,
      'source': source,
      'glossLanguage': glossLanguage,
      'key': key,
      'sourceId': sourceId,
      'rank': rank,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'DictionaryKey',
      if (id != null) 'id': id,
      'source': source,
      'glossLanguage': glossLanguage,
      'key': key,
      'sourceId': sourceId,
      'rank': rank,
    };
  }

  static DictionaryKeyInclude include() {
    return DictionaryKeyInclude._();
  }

  static DictionaryKeyIncludeList includeList({
    _is.WhereExpressionBuilder<DictionaryKeyTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DictionaryKeyTable>? orderBy,
    _is.OrderByListBuilder<DictionaryKeyTable>? orderByList,
    DictionaryKeyInclude? include,
  }) {
    return DictionaryKeyIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(DictionaryKey.t),
      orderByList: orderByList?.call(DictionaryKey.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _DictionaryKeyImpl extends DictionaryKey {
  _DictionaryKeyImpl({
    int? id,
    required String source,
    required String glossLanguage,
    required String key,
    required String sourceId,
    required int rank,
  }) : super._(
         id: id,
         source: source,
         glossLanguage: glossLanguage,
         key: key,
         sourceId: sourceId,
         rank: rank,
       );

  /// Returns a shallow copy of this [DictionaryKey]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  DictionaryKey copyWith({
    Object? id = _Undefined,
    String? source,
    String? glossLanguage,
    String? key,
    String? sourceId,
    int? rank,
  }) {
    return DictionaryKey(
      id: id is int? ? id : this.id,
      source: source ?? this.source,
      glossLanguage: glossLanguage ?? this.glossLanguage,
      key: key ?? this.key,
      sourceId: sourceId ?? this.sourceId,
      rank: rank ?? this.rank,
    );
  }
}

class DictionaryKeyUpdateTable extends _is.UpdateTable<DictionaryKeyTable> {
  DictionaryKeyUpdateTable(super.table);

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

  _is.ColumnValue<String, String> sourceId(String value) => _is.ColumnValue(
    table.sourceId,
    value,
  );

  _is.ColumnValue<int, int> rank(int value) => _is.ColumnValue(
    table.rank,
    value,
  );
}

class DictionaryKeyTable extends _is.Table<int?> {
  DictionaryKeyTable({super.tableRelation})
    : super(tableName: 'dictionary_key') {
    updateTable = DictionaryKeyUpdateTable(this);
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
    sourceId = _is.ColumnString(
      'sourceId',
      this,
    );
    rank = _is.ColumnInt(
      'rank',
      this,
    );
  }

  late final DictionaryKeyUpdateTable updateTable;

  /// The entry's source and meaning language, as on the entry.
  late final _is.ColumnString source;

  late final _is.ColumnString glossLanguage;

  /// The key, in lower case, as the entry's `searchKeys` hold it.
  late final _is.ColumnString key;

  /// The entry's id in its source, which with the two above finds it.
  late final _is.ColumnString sourceId;

  /// The entry's rank, so the best entries of a key come first.
  late final _is.ColumnInt rank;

  @override
  List<_is.Column> get columns => [
    id,
    source,
    glossLanguage,
    key,
    sourceId,
    rank,
  ];
}

class DictionaryKeyInclude extends _is.IncludeObject {
  DictionaryKeyInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => DictionaryKey.t;
}

class DictionaryKeyIncludeList extends _is.IncludeList {
  DictionaryKeyIncludeList._({
    _is.WhereExpressionBuilder<DictionaryKeyTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(DictionaryKey.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => DictionaryKey.t;
}

class DictionaryKeyRepository {
  const DictionaryKeyRepository._();

  /// Returns a list of [DictionaryKey]s matching the given query parameters.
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
  Future<List<DictionaryKey>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DictionaryKeyTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DictionaryKeyTable>? orderBy,
    _is.OrderByListBuilder<DictionaryKeyTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<DictionaryKey>(
      where: where?.call(DictionaryKey.t),
      orderBy: orderBy?.call(DictionaryKey.t),
      orderByList: orderByList?.call(DictionaryKey.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [DictionaryKey]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `DictionaryKey.t`.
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
  _ida.Stream<List<DictionaryKey>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DictionaryKeyTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DictionaryKeyTable>? orderBy,
    _is.OrderByListBuilder<DictionaryKeyTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<DictionaryKey>(
      where: where?.call(DictionaryKey.t),
      orderBy: orderBy?.call(DictionaryKey.t),
      orderByList: orderByList?.call(DictionaryKey.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [DictionaryKey] matching the given query parameters.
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
  Future<DictionaryKey?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DictionaryKeyTable>? where,
    int? offset,
    _is.OrderByBuilder<DictionaryKeyTable>? orderBy,
    _is.OrderByListBuilder<DictionaryKeyTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<DictionaryKey>(
      where: where?.call(DictionaryKey.t),
      orderBy: orderBy?.call(DictionaryKey.t),
      orderByList: orderByList?.call(DictionaryKey.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [DictionaryKey] by its [id] or null if no such row exists.
  Future<DictionaryKey?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<DictionaryKey>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [DictionaryKey]s in the list and returns the inserted rows.
  ///
  /// The returned [DictionaryKey]s will have their `id` fields set.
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
  Future<List<DictionaryKey>> insert(
    _is.DatabaseSession session,
    List<DictionaryKey> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<DictionaryKey>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [DictionaryKey] and returns the inserted row.
  ///
  /// The returned [DictionaryKey] will have its `id` field set.
  Future<DictionaryKey> insertRow(
    _is.DatabaseSession session,
    DictionaryKey row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<DictionaryKey>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [DictionaryKey]s in the list and returns the resulting rows.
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
  /// The returned [DictionaryKey]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<DictionaryKey>> upsert(
    _is.DatabaseSession session,
    List<DictionaryKey> rows, {
    required _is.ColumnSelections<DictionaryKeyTable> conflictColumns,
    _is.ColumnSelections<DictionaryKeyTable>? updateColumns,
    _is.WhereExpressionBuilder<DictionaryKeyTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<DictionaryKey>(
      rows,
      conflictColumns: conflictColumns(DictionaryKey.t),
      updateColumns: updateColumns?.call(DictionaryKey.t),
      updateWhere: updateWhere?.call(DictionaryKey.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [DictionaryKey] and returns the resulting row.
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
  /// The returned [DictionaryKey] will have its `id` field set.
  Future<DictionaryKey?> upsertRow(
    _is.DatabaseSession session,
    DictionaryKey row, {
    required _is.ColumnSelections<DictionaryKeyTable> conflictColumns,
    _is.ColumnSelections<DictionaryKeyTable>? updateColumns,
    _is.WhereExpressionBuilder<DictionaryKeyTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<DictionaryKey>(
      row,
      conflictColumns: conflictColumns(DictionaryKey.t),
      updateColumns: updateColumns?.call(DictionaryKey.t),
      updateWhere: updateWhere?.call(DictionaryKey.t),
      transaction: transaction,
    );
  }

  /// Updates all [DictionaryKey]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<DictionaryKey>> update(
    _is.DatabaseSession session,
    List<DictionaryKey> rows, {
    _is.ColumnSelections<DictionaryKeyTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<DictionaryKey>(
      rows,
      columns: columns?.call(DictionaryKey.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [DictionaryKey]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<DictionaryKey> updateRow(
    _is.DatabaseSession session,
    DictionaryKey row, {
    _is.ColumnSelections<DictionaryKeyTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<DictionaryKey>(
      row,
      columns: columns?.call(DictionaryKey.t),
      transaction: transaction,
    );
  }

  /// Updates a single [DictionaryKey] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<DictionaryKey?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<DictionaryKeyUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<DictionaryKey>(
      id,
      columnValues: columnValues(DictionaryKey.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [DictionaryKey]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<DictionaryKey>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<DictionaryKeyUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<DictionaryKeyTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DictionaryKeyTable>? orderBy,
    _is.OrderByListBuilder<DictionaryKeyTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<DictionaryKey>(
      columnValues: columnValues(DictionaryKey.t.updateTable),
      where: where(DictionaryKey.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(DictionaryKey.t),
      orderByList: orderByList?.call(DictionaryKey.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [DictionaryKey]s in the list and returns the deleted rows.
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
  Future<List<DictionaryKey>> delete(
    _is.DatabaseSession session,
    List<DictionaryKey> rows, {
    _is.OrderByBuilder<DictionaryKeyTable>? orderBy,
    _is.OrderByListBuilder<DictionaryKeyTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<DictionaryKey>(
      rows,
      orderBy: orderBy?.call(DictionaryKey.t),
      orderByList: orderByList?.call(DictionaryKey.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [DictionaryKey].
  Future<DictionaryKey> deleteRow(
    _is.DatabaseSession session,
    DictionaryKey row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<DictionaryKey>(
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
  Future<List<DictionaryKey>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<DictionaryKeyTable> where,
    _is.OrderByBuilder<DictionaryKeyTable>? orderBy,
    _is.OrderByListBuilder<DictionaryKeyTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<DictionaryKey>(
      where: where(DictionaryKey.t),
      orderBy: orderBy?.call(DictionaryKey.t),
      orderByList: orderByList?.call(DictionaryKey.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DictionaryKeyTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<DictionaryKey>(
      where: where?.call(DictionaryKey.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [DictionaryKey] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<DictionaryKeyTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<DictionaryKey>(
      where: where(DictionaryKey.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
