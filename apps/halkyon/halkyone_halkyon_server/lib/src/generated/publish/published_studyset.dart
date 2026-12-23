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

/// A studyset its person published (ADR 0005, rule 3): found at
/// `<account domain>/@<handle>/<slug>`, its releases kept in a git repository
/// of its own, named by its public id. Server only.
abstract class PublishedStudyset
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  PublishedStudyset._({
    this.id,
    required this.publicId,
    required this.studysetId,
    required this.authUserId,
    required this.slug,
    required this.createdAt,
    this.withdrawnAt,
    int? learners,
  }) : learners = learners ?? 0;

  factory PublishedStudyset({
    int? id,
    required _is.UuidValue publicId,
    required _is.UuidValue studysetId,
    required _is.UuidValue authUserId,
    required String slug,
    required DateTime createdAt,
    DateTime? withdrawnAt,
    int? learners,
  }) = _PublishedStudysetImpl;

  factory PublishedStudyset.fromJson(Map<String, dynamic> jsonSerialization) {
    return PublishedStudyset(
      id: jsonSerialization['id'] as int?,
      publicId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['publicId'],
      ),
      studysetId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['studysetId'],
      ),
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      slug: jsonSerialization['slug'] as String,
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      withdrawnAt: jsonSerialization['withdrawnAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(
              jsonSerialization['withdrawnAt'],
            ),
      learners: jsonSerialization['learners'] as int?,
    );
  }

  static final t = PublishedStudysetTable();

  static const db = PublishedStudysetRepository._();

  @override
  int? id;

  /// Its identity for good, made at its first publish: never a synced row's
  /// id, which devices make (anyone could make one with another's id in
  /// their own space).
  _is.UuidValue publicId;

  /// The studyset published, in its person's space: the root of what each
  /// release holds.
  _is.UuidValue studysetId;

  /// Who published it: the AuthUser's id.
  _is.UuidValue authUserId;

  /// Its name in its location, chosen at the first publish and fixed from
  /// then on (`japanese`).
  String slug;

  /// When it was first published, in UTC.
  DateTime createdAt;

  /// When its author took it off Explore, in UTC; null while it is on.
  /// Nobody can add it then, and copies get no updates; its releases stay.
  DateTime? withdrawnAt;

  /// How many people learn it here, as last counted (`countLearnersOf`):
  /// with an identity, having chosen to be counted, studying a copy of it
  /// on 3 or more days of the last 30. Only ever shown rounded, from 5 on.
  int learners;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [PublishedStudyset]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  PublishedStudyset copyWith({
    int? id,
    _is.UuidValue? publicId,
    _is.UuidValue? studysetId,
    _is.UuidValue? authUserId,
    String? slug,
    DateTime? createdAt,
    DateTime? withdrawnAt = const _is.$UndefinedDateTime(),
    int? learners,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'PublishedStudyset',
      if (id != null) 'id': id,
      'publicId': publicId.toJson(),
      'studysetId': studysetId.toJson(),
      'authUserId': authUserId.toJson(),
      'slug': slug,
      'createdAt': createdAt.toJson(),
      if (withdrawnAt != null) 'withdrawnAt': withdrawnAt?.toJson(),
      'learners': learners,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static PublishedStudysetInclude include() {
    return PublishedStudysetInclude._();
  }

  static PublishedStudysetIncludeList includeList({
    _is.WhereExpressionBuilder<PublishedStudysetTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PublishedStudysetTable>? orderBy,
    _is.OrderByListBuilder<PublishedStudysetTable>? orderByList,
    PublishedStudysetInclude? include,
  }) {
    return PublishedStudysetIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(PublishedStudyset.t),
      orderByList: orderByList?.call(PublishedStudyset.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _PublishedStudysetImpl extends PublishedStudyset {
  _PublishedStudysetImpl({
    int? id,
    required _is.UuidValue publicId,
    required _is.UuidValue studysetId,
    required _is.UuidValue authUserId,
    required String slug,
    required DateTime createdAt,
    DateTime? withdrawnAt,
    int? learners,
  }) : super._(
         id: id,
         publicId: publicId,
         studysetId: studysetId,
         authUserId: authUserId,
         slug: slug,
         createdAt: createdAt,
         withdrawnAt: withdrawnAt,
         learners: learners,
       );

  /// Returns a shallow copy of this [PublishedStudyset]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  PublishedStudyset copyWith({
    Object? id = _Undefined,
    _is.UuidValue? publicId,
    _is.UuidValue? studysetId,
    _is.UuidValue? authUserId,
    String? slug,
    DateTime? createdAt,
    DateTime? withdrawnAt = const _is.$UndefinedDateTime(),
    int? learners,
  }) {
    return PublishedStudyset(
      id: id is int? ? id : this.id,
      publicId: publicId ?? this.publicId,
      studysetId: studysetId ?? this.studysetId,
      authUserId: authUserId ?? this.authUserId,
      slug: slug ?? this.slug,
      createdAt: createdAt ?? this.createdAt,
      withdrawnAt: withdrawnAt is _is.UndefinedSentinel
          ? this.withdrawnAt
          : withdrawnAt,
      learners: learners ?? this.learners,
    );
  }
}

class PublishedStudysetUpdateTable
    extends _is.UpdateTable<PublishedStudysetTable> {
  PublishedStudysetUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> publicId(_is.UuidValue value) =>
      _is.ColumnValue(
        table.publicId,
        value,
      );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> studysetId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.studysetId,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<String, String> slug(String value) => _is.ColumnValue(
    table.slug,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> withdrawnAt(DateTime? value) =>
      _is.ColumnValue(
        table.withdrawnAt,
        value,
      );

  _is.ColumnValue<int, int> learners(int value) => _is.ColumnValue(
    table.learners,
    value,
  );
}

class PublishedStudysetTable extends _is.Table<int?> {
  PublishedStudysetTable({super.tableRelation})
    : super(tableName: 'published_studyset') {
    updateTable = PublishedStudysetUpdateTable(this);
    publicId = _is.ColumnUuid(
      'publicId',
      this,
    );
    studysetId = _is.ColumnUuid(
      'studysetId',
      this,
    );
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    slug = _is.ColumnString(
      'slug',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
    );
    withdrawnAt = _is.ColumnDateTime(
      'withdrawnAt',
      this,
    );
    learners = _is.ColumnInt(
      'learners',
      this,
      hasDefault: true,
    );
  }

  late final PublishedStudysetUpdateTable updateTable;

  /// Its identity for good, made at its first publish: never a synced row's
  /// id, which devices make (anyone could make one with another's id in
  /// their own space).
  late final _is.ColumnUuid publicId;

  /// The studyset published, in its person's space: the root of what each
  /// release holds.
  late final _is.ColumnUuid studysetId;

  /// Who published it: the AuthUser's id.
  late final _is.ColumnUuid authUserId;

  /// Its name in its location, chosen at the first publish and fixed from
  /// then on (`japanese`).
  late final _is.ColumnString slug;

  /// When it was first published, in UTC.
  late final _is.ColumnDateTime createdAt;

  /// When its author took it off Explore, in UTC; null while it is on.
  /// Nobody can add it then, and copies get no updates; its releases stay.
  late final _is.ColumnDateTime withdrawnAt;

  /// How many people learn it here, as last counted (`countLearnersOf`):
  /// with an identity, having chosen to be counted, studying a copy of it
  /// on 3 or more days of the last 30. Only ever shown rounded, from 5 on.
  late final _is.ColumnInt learners;

  @override
  List<_is.Column> get columns => [
    id,
    publicId,
    studysetId,
    authUserId,
    slug,
    createdAt,
    withdrawnAt,
    learners,
  ];
}

class PublishedStudysetInclude extends _is.IncludeObject {
  PublishedStudysetInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => PublishedStudyset.t;
}

class PublishedStudysetIncludeList extends _is.IncludeList {
  PublishedStudysetIncludeList._({
    _is.WhereExpressionBuilder<PublishedStudysetTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(PublishedStudyset.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => PublishedStudyset.t;
}

class PublishedStudysetRepository {
  const PublishedStudysetRepository._();

  /// Returns a list of [PublishedStudyset]s matching the given query parameters.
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
  Future<List<PublishedStudyset>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PublishedStudysetTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PublishedStudysetTable>? orderBy,
    _is.OrderByListBuilder<PublishedStudysetTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<PublishedStudyset>(
      where: where?.call(PublishedStudyset.t),
      orderBy: orderBy?.call(PublishedStudyset.t),
      orderByList: orderByList?.call(PublishedStudyset.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [PublishedStudyset]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `PublishedStudyset.t`.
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
  _ida.Stream<List<PublishedStudyset>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PublishedStudysetTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PublishedStudysetTable>? orderBy,
    _is.OrderByListBuilder<PublishedStudysetTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<PublishedStudyset>(
      where: where?.call(PublishedStudyset.t),
      orderBy: orderBy?.call(PublishedStudyset.t),
      orderByList: orderByList?.call(PublishedStudyset.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [PublishedStudyset] matching the given query parameters.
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
  Future<PublishedStudyset?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PublishedStudysetTable>? where,
    int? offset,
    _is.OrderByBuilder<PublishedStudysetTable>? orderBy,
    _is.OrderByListBuilder<PublishedStudysetTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<PublishedStudyset>(
      where: where?.call(PublishedStudyset.t),
      orderBy: orderBy?.call(PublishedStudyset.t),
      orderByList: orderByList?.call(PublishedStudyset.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [PublishedStudyset] by its [id] or null if no such row exists.
  Future<PublishedStudyset?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<PublishedStudyset>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [PublishedStudyset]s in the list and returns the inserted rows.
  ///
  /// The returned [PublishedStudyset]s will have their `id` fields set.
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
  Future<List<PublishedStudyset>> insert(
    _is.DatabaseSession session,
    List<PublishedStudyset> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<PublishedStudyset>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [PublishedStudyset] and returns the inserted row.
  ///
  /// The returned [PublishedStudyset] will have its `id` field set.
  Future<PublishedStudyset> insertRow(
    _is.DatabaseSession session,
    PublishedStudyset row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<PublishedStudyset>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [PublishedStudyset]s in the list and returns the resulting rows.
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
  /// The returned [PublishedStudyset]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PublishedStudyset>> upsert(
    _is.DatabaseSession session,
    List<PublishedStudyset> rows, {
    required _is.ColumnSelections<PublishedStudysetTable> conflictColumns,
    _is.ColumnSelections<PublishedStudysetTable>? updateColumns,
    _is.WhereExpressionBuilder<PublishedStudysetTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<PublishedStudyset>(
      rows,
      conflictColumns: conflictColumns(PublishedStudyset.t),
      updateColumns: updateColumns?.call(PublishedStudyset.t),
      updateWhere: updateWhere?.call(PublishedStudyset.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [PublishedStudyset] and returns the resulting row.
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
  /// The returned [PublishedStudyset] will have its `id` field set.
  Future<PublishedStudyset?> upsertRow(
    _is.DatabaseSession session,
    PublishedStudyset row, {
    required _is.ColumnSelections<PublishedStudysetTable> conflictColumns,
    _is.ColumnSelections<PublishedStudysetTable>? updateColumns,
    _is.WhereExpressionBuilder<PublishedStudysetTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<PublishedStudyset>(
      row,
      conflictColumns: conflictColumns(PublishedStudyset.t),
      updateColumns: updateColumns?.call(PublishedStudyset.t),
      updateWhere: updateWhere?.call(PublishedStudyset.t),
      transaction: transaction,
    );
  }

  /// Updates all [PublishedStudyset]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PublishedStudyset>> update(
    _is.DatabaseSession session,
    List<PublishedStudyset> rows, {
    _is.ColumnSelections<PublishedStudysetTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<PublishedStudyset>(
      rows,
      columns: columns?.call(PublishedStudyset.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [PublishedStudyset]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<PublishedStudyset> updateRow(
    _is.DatabaseSession session,
    PublishedStudyset row, {
    _is.ColumnSelections<PublishedStudysetTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<PublishedStudyset>(
      row,
      columns: columns?.call(PublishedStudyset.t),
      transaction: transaction,
    );
  }

  /// Updates a single [PublishedStudyset] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<PublishedStudyset?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<PublishedStudysetUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<PublishedStudyset>(
      id,
      columnValues: columnValues(PublishedStudyset.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [PublishedStudyset]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PublishedStudyset>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<PublishedStudysetUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<PublishedStudysetTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PublishedStudysetTable>? orderBy,
    _is.OrderByListBuilder<PublishedStudysetTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<PublishedStudyset>(
      columnValues: columnValues(PublishedStudyset.t.updateTable),
      where: where(PublishedStudyset.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(PublishedStudyset.t),
      orderByList: orderByList?.call(PublishedStudyset.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [PublishedStudyset]s in the list and returns the deleted rows.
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
  Future<List<PublishedStudyset>> delete(
    _is.DatabaseSession session,
    List<PublishedStudyset> rows, {
    _is.OrderByBuilder<PublishedStudysetTable>? orderBy,
    _is.OrderByListBuilder<PublishedStudysetTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<PublishedStudyset>(
      rows,
      orderBy: orderBy?.call(PublishedStudyset.t),
      orderByList: orderByList?.call(PublishedStudyset.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [PublishedStudyset].
  Future<PublishedStudyset> deleteRow(
    _is.DatabaseSession session,
    PublishedStudyset row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<PublishedStudyset>(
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
  Future<List<PublishedStudyset>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<PublishedStudysetTable> where,
    _is.OrderByBuilder<PublishedStudysetTable>? orderBy,
    _is.OrderByListBuilder<PublishedStudysetTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<PublishedStudyset>(
      where: where(PublishedStudyset.t),
      orderBy: orderBy?.call(PublishedStudyset.t),
      orderByList: orderByList?.call(PublishedStudyset.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PublishedStudysetTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<PublishedStudyset>(
      where: where?.call(PublishedStudyset.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [PublishedStudyset] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<PublishedStudysetTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<PublishedStudyset>(
      where: where(PublishedStudyset.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
