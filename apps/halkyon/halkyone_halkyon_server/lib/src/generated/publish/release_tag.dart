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

/// A tag its author gave a release (the developer's, 27 Nov 2026: a name
/// such as "Serverpod 3 – Industrial" for v13): within a published studyset
/// a tag names one release at a time, whatever its case, and given to
/// another release it moves there. Releases themselves never change, nor
/// their git tags `v<N>`, so tags are kept here alone. Server only.
abstract class ReleaseTag
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  ReleaseTag._({
    this.id,
    required this.publishedStudysetId,
    required this.version,
    required this.name,
    required this.nameKey,
  });

  factory ReleaseTag({
    int? id,
    required int publishedStudysetId,
    required int version,
    required String name,
    required String nameKey,
  }) = _ReleaseTagImpl;

  factory ReleaseTag.fromJson(Map<String, dynamic> jsonSerialization) {
    return ReleaseTag(
      id: jsonSerialization['id'] as int?,
      publishedStudysetId: jsonSerialization['publishedStudysetId'] as int,
      version: jsonSerialization['version'] as int,
      name: jsonSerialization['name'] as String,
      nameKey: jsonSerialization['nameKey'] as String,
    );
  }

  static final t = ReleaseTagTable();

  static const db = ReleaseTagRepository._();

  @override
  int? id;

  /// The published studyset; its tags go with it.
  int publishedStudysetId;

  /// The release it names, by its version.
  int version;

  /// The tag as its author spelled it last, 1 to 60 characters.
  String name;

  /// The tag in lower case, which is unique within the published studyset.
  String nameKey;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [ReleaseTag]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  ReleaseTag copyWith({
    int? id,
    int? publishedStudysetId,
    int? version,
    String? name,
    String? nameKey,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'ReleaseTag',
      if (id != null) 'id': id,
      'publishedStudysetId': publishedStudysetId,
      'version': version,
      'name': name,
      'nameKey': nameKey,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static ReleaseTagInclude include() {
    return ReleaseTagInclude._();
  }

  static ReleaseTagIncludeList includeList({
    _is.WhereExpressionBuilder<ReleaseTagTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ReleaseTagTable>? orderBy,
    _is.OrderByListBuilder<ReleaseTagTable>? orderByList,
    ReleaseTagInclude? include,
  }) {
    return ReleaseTagIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ReleaseTag.t),
      orderByList: orderByList?.call(ReleaseTag.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _ReleaseTagImpl extends ReleaseTag {
  _ReleaseTagImpl({
    int? id,
    required int publishedStudysetId,
    required int version,
    required String name,
    required String nameKey,
  }) : super._(
         id: id,
         publishedStudysetId: publishedStudysetId,
         version: version,
         name: name,
         nameKey: nameKey,
       );

  /// Returns a shallow copy of this [ReleaseTag]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  ReleaseTag copyWith({
    Object? id = _Undefined,
    int? publishedStudysetId,
    int? version,
    String? name,
    String? nameKey,
  }) {
    return ReleaseTag(
      id: id is int? ? id : this.id,
      publishedStudysetId: publishedStudysetId ?? this.publishedStudysetId,
      version: version ?? this.version,
      name: name ?? this.name,
      nameKey: nameKey ?? this.nameKey,
    );
  }
}

class ReleaseTagUpdateTable extends _is.UpdateTable<ReleaseTagTable> {
  ReleaseTagUpdateTable(super.table);

  _is.ColumnValue<int, int> publishedStudysetId(int value) => _is.ColumnValue(
    table.publishedStudysetId,
    value,
  );

  _is.ColumnValue<int, int> version(int value) => _is.ColumnValue(
    table.version,
    value,
  );

  _is.ColumnValue<String, String> name(String value) => _is.ColumnValue(
    table.name,
    value,
  );

  _is.ColumnValue<String, String> nameKey(String value) => _is.ColumnValue(
    table.nameKey,
    value,
  );
}

class ReleaseTagTable extends _is.Table<int?> {
  ReleaseTagTable({super.tableRelation}) : super(tableName: 'release_tag') {
    updateTable = ReleaseTagUpdateTable(this);
    publishedStudysetId = _is.ColumnInt(
      'publishedStudysetId',
      this,
    );
    version = _is.ColumnInt(
      'version',
      this,
    );
    name = _is.ColumnString(
      'name',
      this,
    );
    nameKey = _is.ColumnString(
      'nameKey',
      this,
    );
  }

  late final ReleaseTagUpdateTable updateTable;

  /// The published studyset; its tags go with it.
  late final _is.ColumnInt publishedStudysetId;

  /// The release it names, by its version.
  late final _is.ColumnInt version;

  /// The tag as its author spelled it last, 1 to 60 characters.
  late final _is.ColumnString name;

  /// The tag in lower case, which is unique within the published studyset.
  late final _is.ColumnString nameKey;

  @override
  List<_is.Column> get columns => [
    id,
    publishedStudysetId,
    version,
    name,
    nameKey,
  ];
}

class ReleaseTagInclude extends _is.IncludeObject {
  ReleaseTagInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => ReleaseTag.t;
}

class ReleaseTagIncludeList extends _is.IncludeList {
  ReleaseTagIncludeList._({
    _is.WhereExpressionBuilder<ReleaseTagTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(ReleaseTag.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => ReleaseTag.t;
}

class ReleaseTagRepository {
  const ReleaseTagRepository._();

  /// Returns a list of [ReleaseTag]s matching the given query parameters.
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
  Future<List<ReleaseTag>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ReleaseTagTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ReleaseTagTable>? orderBy,
    _is.OrderByListBuilder<ReleaseTagTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<ReleaseTag>(
      where: where?.call(ReleaseTag.t),
      orderBy: orderBy?.call(ReleaseTag.t),
      orderByList: orderByList?.call(ReleaseTag.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [ReleaseTag]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `ReleaseTag.t`.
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
  _ida.Stream<List<ReleaseTag>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ReleaseTagTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ReleaseTagTable>? orderBy,
    _is.OrderByListBuilder<ReleaseTagTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<ReleaseTag>(
      where: where?.call(ReleaseTag.t),
      orderBy: orderBy?.call(ReleaseTag.t),
      orderByList: orderByList?.call(ReleaseTag.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [ReleaseTag] matching the given query parameters.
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
  Future<ReleaseTag?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ReleaseTagTable>? where,
    int? offset,
    _is.OrderByBuilder<ReleaseTagTable>? orderBy,
    _is.OrderByListBuilder<ReleaseTagTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<ReleaseTag>(
      where: where?.call(ReleaseTag.t),
      orderBy: orderBy?.call(ReleaseTag.t),
      orderByList: orderByList?.call(ReleaseTag.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [ReleaseTag] by its [id] or null if no such row exists.
  Future<ReleaseTag?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<ReleaseTag>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [ReleaseTag]s in the list and returns the inserted rows.
  ///
  /// The returned [ReleaseTag]s will have their `id` fields set.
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
  Future<List<ReleaseTag>> insert(
    _is.DatabaseSession session,
    List<ReleaseTag> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<ReleaseTag>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [ReleaseTag] and returns the inserted row.
  ///
  /// The returned [ReleaseTag] will have its `id` field set.
  Future<ReleaseTag> insertRow(
    _is.DatabaseSession session,
    ReleaseTag row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<ReleaseTag>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [ReleaseTag]s in the list and returns the resulting rows.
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
  /// The returned [ReleaseTag]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ReleaseTag>> upsert(
    _is.DatabaseSession session,
    List<ReleaseTag> rows, {
    required _is.ColumnSelections<ReleaseTagTable> conflictColumns,
    _is.ColumnSelections<ReleaseTagTable>? updateColumns,
    _is.WhereExpressionBuilder<ReleaseTagTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<ReleaseTag>(
      rows,
      conflictColumns: conflictColumns(ReleaseTag.t),
      updateColumns: updateColumns?.call(ReleaseTag.t),
      updateWhere: updateWhere?.call(ReleaseTag.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [ReleaseTag] and returns the resulting row.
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
  /// The returned [ReleaseTag] will have its `id` field set.
  Future<ReleaseTag?> upsertRow(
    _is.DatabaseSession session,
    ReleaseTag row, {
    required _is.ColumnSelections<ReleaseTagTable> conflictColumns,
    _is.ColumnSelections<ReleaseTagTable>? updateColumns,
    _is.WhereExpressionBuilder<ReleaseTagTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<ReleaseTag>(
      row,
      conflictColumns: conflictColumns(ReleaseTag.t),
      updateColumns: updateColumns?.call(ReleaseTag.t),
      updateWhere: updateWhere?.call(ReleaseTag.t),
      transaction: transaction,
    );
  }

  /// Updates all [ReleaseTag]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ReleaseTag>> update(
    _is.DatabaseSession session,
    List<ReleaseTag> rows, {
    _is.ColumnSelections<ReleaseTagTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<ReleaseTag>(
      rows,
      columns: columns?.call(ReleaseTag.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [ReleaseTag]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<ReleaseTag> updateRow(
    _is.DatabaseSession session,
    ReleaseTag row, {
    _is.ColumnSelections<ReleaseTagTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<ReleaseTag>(
      row,
      columns: columns?.call(ReleaseTag.t),
      transaction: transaction,
    );
  }

  /// Updates a single [ReleaseTag] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<ReleaseTag?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<ReleaseTagUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<ReleaseTag>(
      id,
      columnValues: columnValues(ReleaseTag.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [ReleaseTag]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<ReleaseTag>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<ReleaseTagUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<ReleaseTagTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<ReleaseTagTable>? orderBy,
    _is.OrderByListBuilder<ReleaseTagTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<ReleaseTag>(
      columnValues: columnValues(ReleaseTag.t.updateTable),
      where: where(ReleaseTag.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(ReleaseTag.t),
      orderByList: orderByList?.call(ReleaseTag.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [ReleaseTag]s in the list and returns the deleted rows.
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
  Future<List<ReleaseTag>> delete(
    _is.DatabaseSession session,
    List<ReleaseTag> rows, {
    _is.OrderByBuilder<ReleaseTagTable>? orderBy,
    _is.OrderByListBuilder<ReleaseTagTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<ReleaseTag>(
      rows,
      orderBy: orderBy?.call(ReleaseTag.t),
      orderByList: orderByList?.call(ReleaseTag.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [ReleaseTag].
  Future<ReleaseTag> deleteRow(
    _is.DatabaseSession session,
    ReleaseTag row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<ReleaseTag>(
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
  Future<List<ReleaseTag>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ReleaseTagTable> where,
    _is.OrderByBuilder<ReleaseTagTable>? orderBy,
    _is.OrderByListBuilder<ReleaseTagTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<ReleaseTag>(
      where: where(ReleaseTag.t),
      orderBy: orderBy?.call(ReleaseTag.t),
      orderByList: orderByList?.call(ReleaseTag.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<ReleaseTagTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<ReleaseTag>(
      where: where?.call(ReleaseTag.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [ReleaseTag] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<ReleaseTagTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<ReleaseTag>(
      where: where(ReleaseTag.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
