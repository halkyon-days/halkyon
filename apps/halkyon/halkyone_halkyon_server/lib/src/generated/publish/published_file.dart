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

/// A file of the latest release of a studyset on Explore, by its SHA-256
/// (Halkyon's ADR 0048, D8): rows for each listed studyset's latest release
/// alone, written as it is published, emptied as it is withdrawn, so a
/// device asks by a hash's first five characters which studysets hold a
/// file it has (D9).
abstract class PublishedFile
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  PublishedFile._({
    this.id,
    required this.publishedStudysetId,
    required this.version,
    required this.sha256,
    required this.prefix,
  });

  factory PublishedFile({
    int? id,
    required int publishedStudysetId,
    required int version,
    required String sha256,
    required String prefix,
  }) = _PublishedFileImpl;

  factory PublishedFile.fromJson(Map<String, dynamic> jsonSerialization) {
    return PublishedFile(
      id: jsonSerialization['id'] as int?,
      publishedStudysetId: jsonSerialization['publishedStudysetId'] as int,
      version: jsonSerialization['version'] as int,
      sha256: jsonSerialization['sha256'] as String,
      prefix: jsonSerialization['prefix'] as String,
    );
  }

  static final t = PublishedFileTable();

  static const db = PublishedFileRepository._();

  @override
  int? id;

  /// The published studyset whose latest release holds the file.
  int publishedStudysetId;

  /// That release's version.
  int version;

  /// The file's SHA-256, in lowercase hex.
  String sha256;

  /// Its first five characters, a column of its own so an equality an
  /// index answers finds them: Serverpod's indexes can't take
  /// `text_pattern_ops`, which `LIKE 'abcde%'` would need.
  String prefix;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [PublishedFile]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  PublishedFile copyWith({
    int? id,
    int? publishedStudysetId,
    int? version,
    String? sha256,
    String? prefix,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'PublishedFile',
      if (id != null) 'id': id,
      'publishedStudysetId': publishedStudysetId,
      'version': version,
      'sha256': sha256,
      'prefix': prefix,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static PublishedFileInclude include() {
    return PublishedFileInclude._();
  }

  static PublishedFileIncludeList includeList({
    _is.WhereExpressionBuilder<PublishedFileTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PublishedFileTable>? orderBy,
    _is.OrderByListBuilder<PublishedFileTable>? orderByList,
    PublishedFileInclude? include,
  }) {
    return PublishedFileIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(PublishedFile.t),
      orderByList: orderByList?.call(PublishedFile.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _PublishedFileImpl extends PublishedFile {
  _PublishedFileImpl({
    int? id,
    required int publishedStudysetId,
    required int version,
    required String sha256,
    required String prefix,
  }) : super._(
         id: id,
         publishedStudysetId: publishedStudysetId,
         version: version,
         sha256: sha256,
         prefix: prefix,
       );

  /// Returns a shallow copy of this [PublishedFile]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  PublishedFile copyWith({
    Object? id = _Undefined,
    int? publishedStudysetId,
    int? version,
    String? sha256,
    String? prefix,
  }) {
    return PublishedFile(
      id: id is int? ? id : this.id,
      publishedStudysetId: publishedStudysetId ?? this.publishedStudysetId,
      version: version ?? this.version,
      sha256: sha256 ?? this.sha256,
      prefix: prefix ?? this.prefix,
    );
  }
}

class PublishedFileUpdateTable extends _is.UpdateTable<PublishedFileTable> {
  PublishedFileUpdateTable(super.table);

  _is.ColumnValue<int, int> publishedStudysetId(int value) => _is.ColumnValue(
    table.publishedStudysetId,
    value,
  );

  _is.ColumnValue<int, int> version(int value) => _is.ColumnValue(
    table.version,
    value,
  );

  _is.ColumnValue<String, String> sha256(String value) => _is.ColumnValue(
    table.sha256,
    value,
  );

  _is.ColumnValue<String, String> prefix(String value) => _is.ColumnValue(
    table.prefix,
    value,
  );
}

class PublishedFileTable extends _is.Table<int?> {
  PublishedFileTable({super.tableRelation})
    : super(tableName: 'published_file') {
    updateTable = PublishedFileUpdateTable(this);
    publishedStudysetId = _is.ColumnInt(
      'publishedStudysetId',
      this,
    );
    version = _is.ColumnInt(
      'version',
      this,
    );
    sha256 = _is.ColumnString(
      'sha256',
      this,
    );
    prefix = _is.ColumnString(
      'prefix',
      this,
    );
  }

  late final PublishedFileUpdateTable updateTable;

  /// The published studyset whose latest release holds the file.
  late final _is.ColumnInt publishedStudysetId;

  /// That release's version.
  late final _is.ColumnInt version;

  /// The file's SHA-256, in lowercase hex.
  late final _is.ColumnString sha256;

  /// Its first five characters, a column of its own so an equality an
  /// index answers finds them: Serverpod's indexes can't take
  /// `text_pattern_ops`, which `LIKE 'abcde%'` would need.
  late final _is.ColumnString prefix;

  @override
  List<_is.Column> get columns => [
    id,
    publishedStudysetId,
    version,
    sha256,
    prefix,
  ];
}

class PublishedFileInclude extends _is.IncludeObject {
  PublishedFileInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => PublishedFile.t;
}

class PublishedFileIncludeList extends _is.IncludeList {
  PublishedFileIncludeList._({
    _is.WhereExpressionBuilder<PublishedFileTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(PublishedFile.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => PublishedFile.t;
}

class PublishedFileRepository {
  const PublishedFileRepository._();

  /// Returns a list of [PublishedFile]s matching the given query parameters.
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
  Future<List<PublishedFile>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PublishedFileTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PublishedFileTable>? orderBy,
    _is.OrderByListBuilder<PublishedFileTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<PublishedFile>(
      where: where?.call(PublishedFile.t),
      orderBy: orderBy?.call(PublishedFile.t),
      orderByList: orderByList?.call(PublishedFile.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [PublishedFile]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `PublishedFile.t`.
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
  _ida.Stream<List<PublishedFile>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PublishedFileTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PublishedFileTable>? orderBy,
    _is.OrderByListBuilder<PublishedFileTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<PublishedFile>(
      where: where?.call(PublishedFile.t),
      orderBy: orderBy?.call(PublishedFile.t),
      orderByList: orderByList?.call(PublishedFile.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [PublishedFile] matching the given query parameters.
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
  Future<PublishedFile?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PublishedFileTable>? where,
    int? offset,
    _is.OrderByBuilder<PublishedFileTable>? orderBy,
    _is.OrderByListBuilder<PublishedFileTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<PublishedFile>(
      where: where?.call(PublishedFile.t),
      orderBy: orderBy?.call(PublishedFile.t),
      orderByList: orderByList?.call(PublishedFile.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [PublishedFile] by its [id] or null if no such row exists.
  Future<PublishedFile?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<PublishedFile>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [PublishedFile]s in the list and returns the inserted rows.
  ///
  /// The returned [PublishedFile]s will have their `id` fields set.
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
  Future<List<PublishedFile>> insert(
    _is.DatabaseSession session,
    List<PublishedFile> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<PublishedFile>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [PublishedFile] and returns the inserted row.
  ///
  /// The returned [PublishedFile] will have its `id` field set.
  Future<PublishedFile> insertRow(
    _is.DatabaseSession session,
    PublishedFile row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<PublishedFile>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [PublishedFile]s in the list and returns the resulting rows.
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
  /// The returned [PublishedFile]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PublishedFile>> upsert(
    _is.DatabaseSession session,
    List<PublishedFile> rows, {
    required _is.ColumnSelections<PublishedFileTable> conflictColumns,
    _is.ColumnSelections<PublishedFileTable>? updateColumns,
    _is.WhereExpressionBuilder<PublishedFileTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<PublishedFile>(
      rows,
      conflictColumns: conflictColumns(PublishedFile.t),
      updateColumns: updateColumns?.call(PublishedFile.t),
      updateWhere: updateWhere?.call(PublishedFile.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [PublishedFile] and returns the resulting row.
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
  /// The returned [PublishedFile] will have its `id` field set.
  Future<PublishedFile?> upsertRow(
    _is.DatabaseSession session,
    PublishedFile row, {
    required _is.ColumnSelections<PublishedFileTable> conflictColumns,
    _is.ColumnSelections<PublishedFileTable>? updateColumns,
    _is.WhereExpressionBuilder<PublishedFileTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<PublishedFile>(
      row,
      conflictColumns: conflictColumns(PublishedFile.t),
      updateColumns: updateColumns?.call(PublishedFile.t),
      updateWhere: updateWhere?.call(PublishedFile.t),
      transaction: transaction,
    );
  }

  /// Updates all [PublishedFile]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PublishedFile>> update(
    _is.DatabaseSession session,
    List<PublishedFile> rows, {
    _is.ColumnSelections<PublishedFileTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<PublishedFile>(
      rows,
      columns: columns?.call(PublishedFile.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [PublishedFile]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<PublishedFile> updateRow(
    _is.DatabaseSession session,
    PublishedFile row, {
    _is.ColumnSelections<PublishedFileTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<PublishedFile>(
      row,
      columns: columns?.call(PublishedFile.t),
      transaction: transaction,
    );
  }

  /// Updates a single [PublishedFile] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<PublishedFile?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<PublishedFileUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<PublishedFile>(
      id,
      columnValues: columnValues(PublishedFile.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [PublishedFile]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PublishedFile>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<PublishedFileUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<PublishedFileTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PublishedFileTable>? orderBy,
    _is.OrderByListBuilder<PublishedFileTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<PublishedFile>(
      columnValues: columnValues(PublishedFile.t.updateTable),
      where: where(PublishedFile.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(PublishedFile.t),
      orderByList: orderByList?.call(PublishedFile.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [PublishedFile]s in the list and returns the deleted rows.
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
  Future<List<PublishedFile>> delete(
    _is.DatabaseSession session,
    List<PublishedFile> rows, {
    _is.OrderByBuilder<PublishedFileTable>? orderBy,
    _is.OrderByListBuilder<PublishedFileTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<PublishedFile>(
      rows,
      orderBy: orderBy?.call(PublishedFile.t),
      orderByList: orderByList?.call(PublishedFile.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [PublishedFile].
  Future<PublishedFile> deleteRow(
    _is.DatabaseSession session,
    PublishedFile row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<PublishedFile>(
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
  Future<List<PublishedFile>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<PublishedFileTable> where,
    _is.OrderByBuilder<PublishedFileTable>? orderBy,
    _is.OrderByListBuilder<PublishedFileTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<PublishedFile>(
      where: where(PublishedFile.t),
      orderBy: orderBy?.call(PublishedFile.t),
      orderByList: orderByList?.call(PublishedFile.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PublishedFileTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<PublishedFile>(
      where: where?.call(PublishedFile.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [PublishedFile] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<PublishedFileTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<PublishedFile>(
      where: where(PublishedFile.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
