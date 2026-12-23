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

import '../course/course.dart' as _iwk1ejl5;

/// A step of a course (Halkyon's ADR 0079): its own row, so two devices changing
/// different steps both keep their change; its content in the payload, last writer
/// wins. Synced; it goes with its course.
abstract class CourseStep
    implements _isd.TableRow<_isc.UuidValue?>, _isc.ProtocolSerialization {
  CourseStep._({
    this.id,
    this.spaceId,
    required this.courseId,
    this.course,
    required this.position,
    this.keyId,
    required this.payload,
    this.nonce,
  });

  factory CourseStep({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue courseId,
    _iwk1ejl5.Course? course,
    required String position,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) = _CourseStepImpl;

  factory CourseStep.fromJson(Map<String, dynamic> jsonSerialization) {
    return CourseStep(
      id: jsonSerialization['id'] == null
          ? null
          : _isc.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      spaceId: jsonSerialization['spaceId'] as int?,
      courseId: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['courseId'],
      ),
      course: jsonSerialization['course'] == null
          ? null
          : _it1aqsy8.Protocol().deserialize<_iwk1ejl5.Course>(
              jsonSerialization['course'],
            ),
      position: jsonSerialization['position'] as String,
      keyId: jsonSerialization['keyId'] as String?,
      payload: _isc.ByteDataJsonExtension.fromJson(
        jsonSerialization['payload'],
      ),
      nonce: jsonSerialization['nonce'] == null
          ? null
          : _isc.ByteDataJsonExtension.fromJson(jsonSerialization['nonce']),
    );
  }

  static final t = CourseStepTable();

  static const db = CourseStepRepository._();

  @override
  _isc.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  _isc.UuidValue courseId;

  /// The course the step belongs to; the step goes with it.
  _iwk1ejl5.Course? course;

  /// Where the step stands in its course: a fractional index, last writer wins.
  String position;

  /// The key it is sealed with, its course's; null when readable.
  String? keyId;

  /// The content as UTF-8 JSON (course_payload.dart); its sealed form where keyId
  /// names a key.
  _idt.ByteData payload;

  /// The encryption nonce; null when readable, like keyId.
  _idt.ByteData? nonce;

  @override
  _isd.Table<_isc.UuidValue?> get table => t;

  /// Returns a shallow copy of this [CourseStep]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  CourseStep copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    int? spaceId,
    _isc.UuidValue? courseId,
    _iwk1ejl5.Course? course = const _UndefinedCourseStep$course(),
    String? position,
    String? keyId,
    _idt.ByteData? payload,
    _idt.ByteData? nonce,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'CourseStep',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'courseId': courseId.toJson(),
      if (course != null) 'course': course?.toJson(),
      'position': position,
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'CourseStep',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'courseId': courseId.toJson(),
      if (course != null) 'course': course?.toJsonForProtocol(),
      'position': position,
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  static CourseStepInclude include({_iwk1ejl5.CourseInclude? course}) {
    return CourseStepInclude._(course: course);
  }

  static CourseStepIncludeList includeList({
    _isd.WhereExpressionBuilder<CourseStepTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<CourseStepTable>? orderBy,
    _isd.OrderByListBuilder<CourseStepTable>? orderByList,
    CourseStepInclude? include,
  }) {
    return CourseStepIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(CourseStep.t),
      orderByList: orderByList?.call(CourseStep.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedCourseStep$course extends _isc.UndefinedSentinel
    implements _iwk1ejl5.Course {
  const _UndefinedCourseStep$course();
}

class _CourseStepImpl extends CourseStep {
  _CourseStepImpl({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue courseId,
    _iwk1ejl5.Course? course,
    required String position,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) : super._(
         id: id,
         spaceId: spaceId,
         courseId: courseId,
         course: course,
         position: position,
         keyId: keyId,
         payload: payload,
         nonce: nonce,
       );

  /// Returns a shallow copy of this [CourseStep]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  CourseStep copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    _isc.UuidValue? courseId,
    _iwk1ejl5.Course? course = const _UndefinedCourseStep$course(),
    String? position,
    Object? keyId = _Undefined,
    _idt.ByteData? payload,
    Object? nonce = _Undefined,
  }) {
    return CourseStep(
      id: id is _isc.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      courseId: courseId ?? this.courseId,
      course: course is _isc.UndefinedSentinel
          ? this.course?.copyWith()
          : course,
      position: position ?? this.position,
      keyId: keyId is String? ? keyId : this.keyId,
      payload: payload ?? this.payload.clone(),
      nonce: nonce is _idt.ByteData? ? nonce : this.nonce?.clone(),
    );
  }
}

class CourseStepUpdateTable extends _isd.UpdateTable<CourseStepTable> {
  CourseStepUpdateTable(super.table);

  _isd.ColumnValue<int, int> spaceId(int? value) => _isd.ColumnValue(
    table.spaceId,
    value,
  );

  _isd.ColumnValue<_isc.UuidValue, _isc.UuidValue> courseId(
    _isc.UuidValue value,
  ) => _isd.ColumnValue(
    table.courseId,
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

class CourseStepTable extends _isd.Table<_isc.UuidValue?> {
  CourseStepTable({super.tableRelation}) : super(tableName: 'course_step') {
    updateTable = CourseStepUpdateTable(this);
    spaceId = _isd.ColumnInt(
      'spaceId',
      this,
    );
    courseId = _isd.ColumnUuid(
      'courseId',
      this,
    );
    position = _isd.ColumnString(
      'position',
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

  late final CourseStepUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _isd.ColumnInt spaceId;

  late final _isd.ColumnUuid courseId;

  /// The course the step belongs to; the step goes with it.
  _iwk1ejl5.CourseTable? _course;

  /// Where the step stands in its course: a fractional index, last writer wins.
  late final _isd.ColumnString position;

  /// The key it is sealed with, its course's; null when readable.
  late final _isd.ColumnString keyId;

  /// The content as UTF-8 JSON (course_payload.dart); its sealed form where keyId
  /// names a key.
  late final _isd.ColumnByteData payload;

  /// The encryption nonce; null when readable, like keyId.
  late final _isd.ColumnByteData nonce;

  _iwk1ejl5.CourseTable get course {
    if (_course != null) return _course!;
    _course = _isd.createRelationTable(
      relationFieldName: 'course',
      field: CourseStep.t.courseId,
      foreignField: _iwk1ejl5.Course.t.id,
      tableRelation: tableRelation,
      createTable: (foreignTableRelation) =>
          _iwk1ejl5.CourseTable(tableRelation: foreignTableRelation),
    );
    return _course!;
  }

  @override
  List<_isd.Column> get columns => [
    id,
    spaceId,
    courseId,
    position,
    keyId,
    payload,
    nonce,
  ];

  @override
  _isd.Table? getRelationTable(String relationField) {
    if (relationField == 'course') {
      return course;
    }
    return null;
  }
}

class CourseStepInclude extends _isd.IncludeObject {
  CourseStepInclude._({_iwk1ejl5.CourseInclude? course}) {
    _course = course;
  }

  _iwk1ejl5.CourseInclude? _course;

  @override
  Map<String, _isd.Include?> get includes => {'course': _course};

  @override
  _isd.Table<_isc.UuidValue?> get table => CourseStep.t;
}

class CourseStepIncludeList extends _isd.IncludeList {
  CourseStepIncludeList._({
    _isd.WhereExpressionBuilder<CourseStepTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(CourseStep.t);
  }

  @override
  Map<String, _isd.Include?> get includes => include?.includes ?? {};

  @override
  _isd.Table<_isc.UuidValue?> get table => CourseStep.t;
}

class CourseStepRepository {
  const CourseStepRepository._();

  final attachRow = const CourseStepAttachRowRepository._();

  /// Returns a list of [CourseStep]s matching the given query parameters.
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
  Future<List<CourseStep>> find(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<CourseStepTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<CourseStepTable>? orderBy,
    _isd.OrderByListBuilder<CourseStepTable>? orderByList,
    _isd.Transaction? transaction,
    CourseStepInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<CourseStep>(
      where: where?.call(CourseStep.t),
      orderBy: orderBy?.call(CourseStep.t),
      orderByList: orderByList?.call(CourseStep.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [CourseStep]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `CourseStep.t`.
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
  _ida.Stream<List<CourseStep>> watch(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<CourseStepTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<CourseStepTable>? orderBy,
    _isd.OrderByListBuilder<CourseStepTable>? orderByList,
    CourseStepInclude? include,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_isd.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<CourseStep>(
      where: where?.call(CourseStep.t),
      orderBy: orderBy?.call(CourseStep.t),
      orderByList: orderByList?.call(CourseStep.t),
      limit: limit,
      offset: offset,
      include: include,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [CourseStep] matching the given query parameters.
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
  Future<CourseStep?> findFirstRow(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<CourseStepTable>? where,
    int? offset,
    _isd.OrderByBuilder<CourseStepTable>? orderBy,
    _isd.OrderByListBuilder<CourseStepTable>? orderByList,
    _isd.Transaction? transaction,
    CourseStepInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<CourseStep>(
      where: where?.call(CourseStep.t),
      orderBy: orderBy?.call(CourseStep.t),
      orderByList: orderByList?.call(CourseStep.t),
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [CourseStep] by its [id] or null if no such row exists.
  Future<CourseStep?> findById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    _isd.Transaction? transaction,
    CourseStepInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<CourseStep>(
      id,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [CourseStep]s in the list and returns the inserted rows.
  ///
  /// The returned [CourseStep]s will have their `id` fields set.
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
  Future<List<CourseStep>> insert(
    _isd.DatabaseSession session,
    List<CourseStep> rows, {
    _isd.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<CourseStep>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [CourseStep] and returns the inserted row.
  ///
  /// The returned [CourseStep] will have its `id` field set.
  Future<CourseStep> insertRow(
    _isd.DatabaseSession session,
    CourseStep row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.insertRow<CourseStep>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [CourseStep]s in the list and returns the resulting rows.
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
  /// The returned [CourseStep]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CourseStep>> upsert(
    _isd.DatabaseSession session,
    List<CourseStep> rows, {
    required _isd.ColumnSelections<CourseStepTable> conflictColumns,
    _isd.ColumnSelections<CourseStepTable>? updateColumns,
    _isd.WhereExpressionBuilder<CourseStepTable>? updateWhere,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<CourseStep>(
      rows,
      conflictColumns: conflictColumns(CourseStep.t),
      updateColumns: updateColumns?.call(CourseStep.t),
      updateWhere: updateWhere?.call(CourseStep.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [CourseStep] and returns the resulting row.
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
  /// The returned [CourseStep] will have its `id` field set.
  Future<CourseStep?> upsertRow(
    _isd.DatabaseSession session,
    CourseStep row, {
    required _isd.ColumnSelections<CourseStepTable> conflictColumns,
    _isd.ColumnSelections<CourseStepTable>? updateColumns,
    _isd.WhereExpressionBuilder<CourseStepTable>? updateWhere,
    _isd.Transaction? transaction,
  }) async {
    return session.db.upsertRow<CourseStep>(
      row,
      conflictColumns: conflictColumns(CourseStep.t),
      updateColumns: updateColumns?.call(CourseStep.t),
      updateWhere: updateWhere?.call(CourseStep.t),
      transaction: transaction,
    );
  }

  /// Updates all [CourseStep]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CourseStep>> update(
    _isd.DatabaseSession session,
    List<CourseStep> rows, {
    _isd.ColumnSelections<CourseStepTable>? columns,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<CourseStep>(
      rows,
      columns: columns?.call(CourseStep.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [CourseStep]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<CourseStep> updateRow(
    _isd.DatabaseSession session,
    CourseStep row, {
    _isd.ColumnSelections<CourseStepTable>? columns,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateRow<CourseStep>(
      row,
      columns: columns?.call(CourseStep.t),
      transaction: transaction,
    );
  }

  /// Updates a single [CourseStep] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<CourseStep?> updateById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    required _isd.ColumnValueListBuilder<CourseStepUpdateTable> columnValues,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateById<CourseStep>(
      id,
      columnValues: columnValues(CourseStep.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [CourseStep]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CourseStep>> updateWhere(
    _isd.DatabaseSession session, {
    required _isd.ColumnValueListBuilder<CourseStepUpdateTable> columnValues,
    required _isd.WhereExpressionBuilder<CourseStepTable> where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<CourseStepTable>? orderBy,
    _isd.OrderByListBuilder<CourseStepTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<CourseStep>(
      columnValues: columnValues(CourseStep.t.updateTable),
      where: where(CourseStep.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(CourseStep.t),
      orderByList: orderByList?.call(CourseStep.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [CourseStep]s in the list and returns the deleted rows.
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
  Future<List<CourseStep>> delete(
    _isd.DatabaseSession session,
    List<CourseStep> rows, {
    _isd.OrderByBuilder<CourseStepTable>? orderBy,
    _isd.OrderByListBuilder<CourseStepTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<CourseStep>(
      rows,
      orderBy: orderBy?.call(CourseStep.t),
      orderByList: orderByList?.call(CourseStep.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [CourseStep].
  Future<CourseStep> deleteRow(
    _isd.DatabaseSession session,
    CourseStep row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.deleteRow<CourseStep>(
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
  Future<List<CourseStep>> deleteWhere(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<CourseStepTable> where,
    _isd.OrderByBuilder<CourseStepTable>? orderBy,
    _isd.OrderByListBuilder<CourseStepTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<CourseStep>(
      where: where(CourseStep.t),
      orderBy: orderBy?.call(CourseStep.t),
      orderByList: orderByList?.call(CourseStep.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<CourseStepTable>? where,
    int? limit,
    _isd.Transaction? transaction,
  }) async {
    return session.db.count<CourseStep>(
      where: where?.call(CourseStep.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [CourseStep] rows matching the [where] expression.
  Future<void> lockRows(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<CourseStepTable> where,
    required _isd.LockMode lockMode,
    required _isd.Transaction transaction,
    _isd.LockBehavior lockBehavior = _isd.LockBehavior.wait,
  }) async {
    return session.db.lockRows<CourseStep>(
      where: where(CourseStep.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}

class CourseStepAttachRowRepository {
  const CourseStepAttachRowRepository._();

  /// Creates a relation between the given [CourseStep] and [Course]
  /// by setting the [CourseStep]'s foreign key `courseId` to refer to the [Course].
  Future<void> course(
    _isd.DatabaseSession session,
    CourseStep courseStep,
    _iwk1ejl5.Course course, {
    _isd.Transaction? transaction,
  }) async {
    if (courseStep.id == null) {
      throw ArgumentError.notNull('courseStep.id');
    }
    if (course.id == null) {
      throw ArgumentError.notNull('course.id');
    }

    var $courseStep = courseStep.copyWith(courseId: course.id);
    await session.db.updateRow<CourseStep>(
      $courseStep,
      columns: [CourseStep.t.courseId],
      transaction: transaction,
    );
  }
}
