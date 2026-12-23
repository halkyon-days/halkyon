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

import '../shared_space/shared_space_role.dart' as _igsxp9el;

/// A person's membership of a shared space (ADR 0044, D2), with their
/// role; the sync engine's grant is kept in step with it. Exactly one
/// member of a space is its Owner, which the module's code holds to.
abstract class SharedSpaceMember
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  SharedSpaceMember._({
    this.id,
    required this.sharedSpaceId,
    required this.authUserId,
    required this.role,
    required this.joinedAt,
    this.addedBy,
    bool? isNew,
  }) : isNew = isNew ?? false;

  factory SharedSpaceMember({
    _is.UuidValue? id,
    required _is.UuidValue sharedSpaceId,
    required _is.UuidValue authUserId,
    required _igsxp9el.SharedSpaceRole role,
    required DateTime joinedAt,
    _is.UuidValue? addedBy,
    bool? isNew,
  }) = _SharedSpaceMemberImpl;

  factory SharedSpaceMember.fromJson(Map<String, dynamic> jsonSerialization) {
    return SharedSpaceMember(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      sharedSpaceId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['sharedSpaceId'],
      ),
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      role: _igsxp9el.SharedSpaceRole.fromJson(
        (jsonSerialization['role'] as String),
      ),
      joinedAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['joinedAt'],
      ),
      addedBy: jsonSerialization['addedBy'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['addedBy']),
      isNew: jsonSerialization['isNew'] == null
          ? null
          : _is.BoolJsonExtension.fromJson(jsonSerialization['isNew']),
    );
  }

  static final t = SharedSpaceMemberTable();

  static const db = SharedSpaceMemberRepository._();

  @override
  _is.UuidValue? id;

  _is.UuidValue sharedSpaceId;

  /// The person: the register's account ID (ADR 0016).
  _is.UuidValue authUserId;

  _igsxp9el.SharedSpaceRole role;

  /// When they joined, which decides who takes ownership on (D11).
  DateTime joinedAt;

  /// Who made them a member (D40): whoever invited them by handle; null
  /// where they joined by themselves, by a link or a mailed invitation, or
  /// made the space.
  _is.UuidValue? addedBy;

  /// Whether they haven't seen the space since someone else made them a
  /// member (D40): the Inbox lists it, and the library marks it New.
  bool isNew;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [SharedSpaceMember]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  SharedSpaceMember copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    _is.UuidValue? sharedSpaceId,
    _is.UuidValue? authUserId,
    _igsxp9el.SharedSpaceRole? role,
    DateTime? joinedAt,
    _is.UuidValue? addedBy = const _is.$UndefinedUuidValue(),
    bool? isNew,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.SharedSpaceMember',
      if (id != null) 'id': id?.toJson(),
      'sharedSpaceId': sharedSpaceId.toJson(),
      'authUserId': authUserId.toJson(),
      'role': role.toJson(),
      'joinedAt': joinedAt.toJson(),
      if (addedBy != null) 'addedBy': addedBy?.toJson(),
      'isNew': isNew,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static SharedSpaceMemberInclude include() {
    return SharedSpaceMemberInclude._();
  }

  static SharedSpaceMemberIncludeList includeList({
    _is.WhereExpressionBuilder<SharedSpaceMemberTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SharedSpaceMemberTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceMemberTable>? orderByList,
    SharedSpaceMemberInclude? include,
  }) {
    return SharedSpaceMemberIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(SharedSpaceMember.t),
      orderByList: orderByList?.call(SharedSpaceMember.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _SharedSpaceMemberImpl extends SharedSpaceMember {
  _SharedSpaceMemberImpl({
    _is.UuidValue? id,
    required _is.UuidValue sharedSpaceId,
    required _is.UuidValue authUserId,
    required _igsxp9el.SharedSpaceRole role,
    required DateTime joinedAt,
    _is.UuidValue? addedBy,
    bool? isNew,
  }) : super._(
         id: id,
         sharedSpaceId: sharedSpaceId,
         authUserId: authUserId,
         role: role,
         joinedAt: joinedAt,
         addedBy: addedBy,
         isNew: isNew,
       );

  /// Returns a shallow copy of this [SharedSpaceMember]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  SharedSpaceMember copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    _is.UuidValue? sharedSpaceId,
    _is.UuidValue? authUserId,
    _igsxp9el.SharedSpaceRole? role,
    DateTime? joinedAt,
    _is.UuidValue? addedBy = const _is.$UndefinedUuidValue(),
    bool? isNew,
  }) {
    return SharedSpaceMember(
      id: id is _is.UndefinedSentinel ? this.id : id,
      sharedSpaceId: sharedSpaceId ?? this.sharedSpaceId,
      authUserId: authUserId ?? this.authUserId,
      role: role ?? this.role,
      joinedAt: joinedAt ?? this.joinedAt,
      addedBy: addedBy is _is.UndefinedSentinel ? this.addedBy : addedBy,
      isNew: isNew ?? this.isNew,
    );
  }
}

class SharedSpaceMemberUpdateTable
    extends _is.UpdateTable<SharedSpaceMemberTable> {
  SharedSpaceMemberUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> sharedSpaceId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.sharedSpaceId,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<_igsxp9el.SharedSpaceRole, _igsxp9el.SharedSpaceRole> role(
    _igsxp9el.SharedSpaceRole value,
  ) => _is.ColumnValue(
    table.role,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> joinedAt(DateTime value) =>
      _is.ColumnValue(
        table.joinedAt,
        value,
      );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> addedBy(_is.UuidValue? value) =>
      _is.ColumnValue(
        table.addedBy,
        value,
      );

  _is.ColumnValue<bool, bool> isNew(bool value) => _is.ColumnValue(
    table.isNew,
    value,
  );
}

class SharedSpaceMemberTable extends _is.Table<_is.UuidValue?> {
  SharedSpaceMemberTable({super.tableRelation})
    : super(tableName: 'shared_space_member') {
    updateTable = SharedSpaceMemberUpdateTable(this);
    sharedSpaceId = _is.ColumnUuid(
      'sharedSpaceId',
      this,
    );
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    role = _is.ColumnEnum(
      'role',
      this,
      _is.EnumSerialization.byName,
    );
    joinedAt = _is.ColumnDateTime(
      'joinedAt',
      this,
    );
    addedBy = _is.ColumnUuid(
      'addedBy',
      this,
    );
    isNew = _is.ColumnBool(
      'isNew',
      this,
      hasDefault: true,
    );
  }

  late final SharedSpaceMemberUpdateTable updateTable;

  late final _is.ColumnUuid sharedSpaceId;

  /// The person: the register's account ID (ADR 0016).
  late final _is.ColumnUuid authUserId;

  late final _is.ColumnEnum<_igsxp9el.SharedSpaceRole> role;

  /// When they joined, which decides who takes ownership on (D11).
  late final _is.ColumnDateTime joinedAt;

  /// Who made them a member (D40): whoever invited them by handle; null
  /// where they joined by themselves, by a link or a mailed invitation, or
  /// made the space.
  late final _is.ColumnUuid addedBy;

  /// Whether they haven't seen the space since someone else made them a
  /// member (D40): the Inbox lists it, and the library marks it New.
  late final _is.ColumnBool isNew;

  @override
  List<_is.Column> get columns => [
    id,
    sharedSpaceId,
    authUserId,
    role,
    joinedAt,
    addedBy,
    isNew,
  ];
}

class SharedSpaceMemberInclude extends _is.IncludeObject {
  SharedSpaceMemberInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<_is.UuidValue?> get table => SharedSpaceMember.t;
}

class SharedSpaceMemberIncludeList extends _is.IncludeList {
  SharedSpaceMemberIncludeList._({
    _is.WhereExpressionBuilder<SharedSpaceMemberTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(SharedSpaceMember.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => SharedSpaceMember.t;
}

class SharedSpaceMemberRepository {
  const SharedSpaceMemberRepository._();

  /// Returns a list of [SharedSpaceMember]s matching the given query parameters.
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
  Future<List<SharedSpaceMember>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SharedSpaceMemberTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SharedSpaceMemberTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceMemberTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<SharedSpaceMember>(
      where: where?.call(SharedSpaceMember.t),
      orderBy: orderBy?.call(SharedSpaceMember.t),
      orderByList: orderByList?.call(SharedSpaceMember.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [SharedSpaceMember]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `SharedSpaceMember.t`.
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
  _ida.Stream<List<SharedSpaceMember>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SharedSpaceMemberTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SharedSpaceMemberTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceMemberTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<SharedSpaceMember>(
      where: where?.call(SharedSpaceMember.t),
      orderBy: orderBy?.call(SharedSpaceMember.t),
      orderByList: orderByList?.call(SharedSpaceMember.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [SharedSpaceMember] matching the given query parameters.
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
  Future<SharedSpaceMember?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SharedSpaceMemberTable>? where,
    int? offset,
    _is.OrderByBuilder<SharedSpaceMemberTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceMemberTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<SharedSpaceMember>(
      where: where?.call(SharedSpaceMember.t),
      orderBy: orderBy?.call(SharedSpaceMember.t),
      orderByList: orderByList?.call(SharedSpaceMember.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [SharedSpaceMember] by its [id] or null if no such row exists.
  Future<SharedSpaceMember?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<SharedSpaceMember>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [SharedSpaceMember]s in the list and returns the inserted rows.
  ///
  /// The returned [SharedSpaceMember]s will have their `id` fields set.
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
  Future<List<SharedSpaceMember>> insert(
    _is.DatabaseSession session,
    List<SharedSpaceMember> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<SharedSpaceMember>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [SharedSpaceMember] and returns the inserted row.
  ///
  /// The returned [SharedSpaceMember] will have its `id` field set.
  Future<SharedSpaceMember> insertRow(
    _is.DatabaseSession session,
    SharedSpaceMember row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<SharedSpaceMember>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [SharedSpaceMember]s in the list and returns the resulting rows.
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
  /// The returned [SharedSpaceMember]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SharedSpaceMember>> upsert(
    _is.DatabaseSession session,
    List<SharedSpaceMember> rows, {
    required _is.ColumnSelections<SharedSpaceMemberTable> conflictColumns,
    _is.ColumnSelections<SharedSpaceMemberTable>? updateColumns,
    _is.WhereExpressionBuilder<SharedSpaceMemberTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<SharedSpaceMember>(
      rows,
      conflictColumns: conflictColumns(SharedSpaceMember.t),
      updateColumns: updateColumns?.call(SharedSpaceMember.t),
      updateWhere: updateWhere?.call(SharedSpaceMember.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [SharedSpaceMember] and returns the resulting row.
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
  /// The returned [SharedSpaceMember] will have its `id` field set.
  Future<SharedSpaceMember?> upsertRow(
    _is.DatabaseSession session,
    SharedSpaceMember row, {
    required _is.ColumnSelections<SharedSpaceMemberTable> conflictColumns,
    _is.ColumnSelections<SharedSpaceMemberTable>? updateColumns,
    _is.WhereExpressionBuilder<SharedSpaceMemberTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<SharedSpaceMember>(
      row,
      conflictColumns: conflictColumns(SharedSpaceMember.t),
      updateColumns: updateColumns?.call(SharedSpaceMember.t),
      updateWhere: updateWhere?.call(SharedSpaceMember.t),
      transaction: transaction,
    );
  }

  /// Updates all [SharedSpaceMember]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SharedSpaceMember>> update(
    _is.DatabaseSession session,
    List<SharedSpaceMember> rows, {
    _is.ColumnSelections<SharedSpaceMemberTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<SharedSpaceMember>(
      rows,
      columns: columns?.call(SharedSpaceMember.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [SharedSpaceMember]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<SharedSpaceMember> updateRow(
    _is.DatabaseSession session,
    SharedSpaceMember row, {
    _is.ColumnSelections<SharedSpaceMemberTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<SharedSpaceMember>(
      row,
      columns: columns?.call(SharedSpaceMember.t),
      transaction: transaction,
    );
  }

  /// Updates a single [SharedSpaceMember] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<SharedSpaceMember?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<SharedSpaceMemberUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<SharedSpaceMember>(
      id,
      columnValues: columnValues(SharedSpaceMember.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [SharedSpaceMember]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SharedSpaceMember>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<SharedSpaceMemberUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<SharedSpaceMemberTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SharedSpaceMemberTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceMemberTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<SharedSpaceMember>(
      columnValues: columnValues(SharedSpaceMember.t.updateTable),
      where: where(SharedSpaceMember.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(SharedSpaceMember.t),
      orderByList: orderByList?.call(SharedSpaceMember.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [SharedSpaceMember]s in the list and returns the deleted rows.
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
  Future<List<SharedSpaceMember>> delete(
    _is.DatabaseSession session,
    List<SharedSpaceMember> rows, {
    _is.OrderByBuilder<SharedSpaceMemberTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceMemberTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<SharedSpaceMember>(
      rows,
      orderBy: orderBy?.call(SharedSpaceMember.t),
      orderByList: orderByList?.call(SharedSpaceMember.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [SharedSpaceMember].
  Future<SharedSpaceMember> deleteRow(
    _is.DatabaseSession session,
    SharedSpaceMember row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<SharedSpaceMember>(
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
  Future<List<SharedSpaceMember>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<SharedSpaceMemberTable> where,
    _is.OrderByBuilder<SharedSpaceMemberTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceMemberTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<SharedSpaceMember>(
      where: where(SharedSpaceMember.t),
      orderBy: orderBy?.call(SharedSpaceMember.t),
      orderByList: orderByList?.call(SharedSpaceMember.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SharedSpaceMemberTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<SharedSpaceMember>(
      where: where?.call(SharedSpaceMember.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [SharedSpaceMember] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<SharedSpaceMemberTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<SharedSpaceMember>(
      where: where(SharedSpaceMember.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
