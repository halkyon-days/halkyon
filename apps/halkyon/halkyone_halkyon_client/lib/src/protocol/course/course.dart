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
import 'dart:typed_data' as _idt;

import 'package:serverpod_client/serverpod_client.dart' as _isc;
import 'package:serverpod_database/serverpod_database.dart' as _isd;

/// A course (Halkyon's ADR 0079): the person's plan through what they learn, its
/// steps in CourseStep. Made in the person's own space; shared, it is copied into a
/// space of its own the server makes, as a studyset is (ADR 0084, D15). Its content
/// lives in the payload, last writer wins. Synced; its space owns it.
abstract class Course
    implements _isd.TableRow<_isc.UuidValue?>, _isc.ProtocolSerialization {
  Course._({
    this.id,
    this.spaceId,
    this.keyId,
    required this.payload,
    this.nonce,
  });

  factory Course({
    _isc.UuidValue? id,
    int? spaceId,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) = _CourseImpl;

  factory Course.fromJson(Map<String, dynamic> jsonSerialization) {
    return Course(
      id: jsonSerialization['id'] == null
          ? null
          : _isc.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      spaceId: jsonSerialization['spaceId'] as int?,
      keyId: jsonSerialization['keyId'] as String?,
      payload: _isc.ByteDataJsonExtension.fromJson(
        jsonSerialization['payload'],
      ),
      nonce: jsonSerialization['nonce'] == null
          ? null
          : _isc.ByteDataJsonExtension.fromJson(jsonSerialization['nonce']),
    );
  }

  static final t = CourseTable();

  static const db = CourseRepository._();

  @override
  _isc.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  /// The key it is sealed with (ADR 0019): the person's own in their space, the
  /// shared space's in one; null when readable.
  String? keyId;

  /// The content as UTF-8 JSON, course_payload.dart's {"schemaVersion", "title",
  /// …}; its sealed form where keyId names a key.
  _idt.ByteData payload;

  /// The encryption nonce; null when readable, like keyId.
  _idt.ByteData? nonce;

  @override
  _isd.Table<_isc.UuidValue?> get table => t;

  /// Returns a shallow copy of this [Course]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  Course copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    int? spaceId,
    String? keyId,
    _idt.ByteData? payload,
    _idt.ByteData? nonce,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Course',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'Course',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  static CourseInclude include() {
    return CourseInclude._();
  }

  static CourseIncludeList includeList({
    _isd.WhereExpressionBuilder<CourseTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<CourseTable>? orderBy,
    _isd.OrderByListBuilder<CourseTable>? orderByList,
    CourseInclude? include,
  }) {
    return CourseIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Course.t),
      orderByList: orderByList?.call(Course.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _CourseImpl extends Course {
  _CourseImpl({
    _isc.UuidValue? id,
    int? spaceId,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) : super._(
         id: id,
         spaceId: spaceId,
         keyId: keyId,
         payload: payload,
         nonce: nonce,
       );

  /// Returns a shallow copy of this [Course]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  Course copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    Object? keyId = _Undefined,
    _idt.ByteData? payload,
    Object? nonce = _Undefined,
  }) {
    return Course(
      id: id is _isc.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      keyId: keyId is String? ? keyId : this.keyId,
      payload: payload ?? this.payload.clone(),
      nonce: nonce is _idt.ByteData? ? nonce : this.nonce?.clone(),
    );
  }
}

class CourseUpdateTable extends _isd.UpdateTable<CourseTable> {
  CourseUpdateTable(super.table);

  _isd.ColumnValue<int, int> spaceId(int? value) => _isd.ColumnValue(
    table.spaceId,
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

class CourseTable extends _isd.Table<_isc.UuidValue?> {
  CourseTable({super.tableRelation}) : super(tableName: 'course') {
    updateTable = CourseUpdateTable(this);
    spaceId = _isd.ColumnInt(
      'spaceId',
      this,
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

  late final CourseUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _isd.ColumnInt spaceId;

  /// The key it is sealed with (ADR 0019): the person's own in their space, the
  /// shared space's in one; null when readable.
  late final _isd.ColumnString keyId;

  /// The content as UTF-8 JSON, course_payload.dart's {"schemaVersion", "title",
  /// …}; its sealed form where keyId names a key.
  late final _isd.ColumnByteData payload;

  /// The encryption nonce; null when readable, like keyId.
  late final _isd.ColumnByteData nonce;

  @override
  List<_isd.Column> get columns => [
    id,
    spaceId,
    keyId,
    payload,
    nonce,
  ];
}

class CourseInclude extends _isd.IncludeObject {
  CourseInclude._();

  @override
  Map<String, _isd.Include?> get includes => {};

  @override
  _isd.Table<_isc.UuidValue?> get table => Course.t;
}

class CourseIncludeList extends _isd.IncludeList {
  CourseIncludeList._({
    _isd.WhereExpressionBuilder<CourseTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(Course.t);
  }

  @override
  Map<String, _isd.Include?> get includes => include?.includes ?? {};

  @override
  _isd.Table<_isc.UuidValue?> get table => Course.t;
}

class CourseRepository {
  const CourseRepository._();

  /// Returns a list of [Course]s matching the given query parameters.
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
  Future<List<Course>> find(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<CourseTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<CourseTable>? orderBy,
    _isd.OrderByListBuilder<CourseTable>? orderByList,
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<Course>(
      where: where?.call(Course.t),
      orderBy: orderBy?.call(Course.t),
      orderByList: orderByList?.call(Course.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [Course]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `Course.t`.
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
  _ida.Stream<List<Course>> watch(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<CourseTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<CourseTable>? orderBy,
    _isd.OrderByListBuilder<CourseTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_isd.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<Course>(
      where: where?.call(Course.t),
      orderBy: orderBy?.call(Course.t),
      orderByList: orderByList?.call(Course.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [Course] matching the given query parameters.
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
  Future<Course?> findFirstRow(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<CourseTable>? where,
    int? offset,
    _isd.OrderByBuilder<CourseTable>? orderBy,
    _isd.OrderByListBuilder<CourseTable>? orderByList,
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<Course>(
      where: where?.call(Course.t),
      orderBy: orderBy?.call(Course.t),
      orderByList: orderByList?.call(Course.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [Course] by its [id] or null if no such row exists.
  Future<Course?> findById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    _isd.Transaction? transaction,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<Course>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [Course]s in the list and returns the inserted rows.
  ///
  /// The returned [Course]s will have their `id` fields set.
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
  Future<List<Course>> insert(
    _isd.DatabaseSession session,
    List<Course> rows, {
    _isd.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<Course>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [Course] and returns the inserted row.
  ///
  /// The returned [Course] will have its `id` field set.
  Future<Course> insertRow(
    _isd.DatabaseSession session,
    Course row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.insertRow<Course>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [Course]s in the list and returns the resulting rows.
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
  /// The returned [Course]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Course>> upsert(
    _isd.DatabaseSession session,
    List<Course> rows, {
    required _isd.ColumnSelections<CourseTable> conflictColumns,
    _isd.ColumnSelections<CourseTable>? updateColumns,
    _isd.WhereExpressionBuilder<CourseTable>? updateWhere,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<Course>(
      rows,
      conflictColumns: conflictColumns(Course.t),
      updateColumns: updateColumns?.call(Course.t),
      updateWhere: updateWhere?.call(Course.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [Course] and returns the resulting row.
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
  /// The returned [Course] will have its `id` field set.
  Future<Course?> upsertRow(
    _isd.DatabaseSession session,
    Course row, {
    required _isd.ColumnSelections<CourseTable> conflictColumns,
    _isd.ColumnSelections<CourseTable>? updateColumns,
    _isd.WhereExpressionBuilder<CourseTable>? updateWhere,
    _isd.Transaction? transaction,
  }) async {
    return session.db.upsertRow<Course>(
      row,
      conflictColumns: conflictColumns(Course.t),
      updateColumns: updateColumns?.call(Course.t),
      updateWhere: updateWhere?.call(Course.t),
      transaction: transaction,
    );
  }

  /// Updates all [Course]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Course>> update(
    _isd.DatabaseSession session,
    List<Course> rows, {
    _isd.ColumnSelections<CourseTable>? columns,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<Course>(
      rows,
      columns: columns?.call(Course.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [Course]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<Course> updateRow(
    _isd.DatabaseSession session,
    Course row, {
    _isd.ColumnSelections<CourseTable>? columns,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateRow<Course>(
      row,
      columns: columns?.call(Course.t),
      transaction: transaction,
    );
  }

  /// Updates a single [Course] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<Course?> updateById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    required _isd.ColumnValueListBuilder<CourseUpdateTable> columnValues,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateById<Course>(
      id,
      columnValues: columnValues(Course.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [Course]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Course>> updateWhere(
    _isd.DatabaseSession session, {
    required _isd.ColumnValueListBuilder<CourseUpdateTable> columnValues,
    required _isd.WhereExpressionBuilder<CourseTable> where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<CourseTable>? orderBy,
    _isd.OrderByListBuilder<CourseTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<Course>(
      columnValues: columnValues(Course.t.updateTable),
      where: where(Course.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Course.t),
      orderByList: orderByList?.call(Course.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [Course]s in the list and returns the deleted rows.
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
  Future<List<Course>> delete(
    _isd.DatabaseSession session,
    List<Course> rows, {
    _isd.OrderByBuilder<CourseTable>? orderBy,
    _isd.OrderByListBuilder<CourseTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<Course>(
      rows,
      orderBy: orderBy?.call(Course.t),
      orderByList: orderByList?.call(Course.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [Course].
  Future<Course> deleteRow(
    _isd.DatabaseSession session,
    Course row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.deleteRow<Course>(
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
  Future<List<Course>> deleteWhere(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<CourseTable> where,
    _isd.OrderByBuilder<CourseTable>? orderBy,
    _isd.OrderByListBuilder<CourseTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<Course>(
      where: where(Course.t),
      orderBy: orderBy?.call(Course.t),
      orderByList: orderByList?.call(Course.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<CourseTable>? where,
    int? limit,
    _isd.Transaction? transaction,
  }) async {
    return session.db.count<Course>(
      where: where?.call(Course.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [Course] rows matching the [where] expression.
  Future<void> lockRows(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<CourseTable> where,
    required _isd.LockMode lockMode,
    required _isd.Transaction transaction,
    _isd.LockBehavior lockBehavior = _isd.LockBehavior.wait,
  }) async {
    return session.db.lockRows<Course>(
      where: where(Course.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
