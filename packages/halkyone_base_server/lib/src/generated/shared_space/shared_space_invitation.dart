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

/// An invitation by @handle waiting for someone with no account on this
/// service yet (ADR 0044, D13 and D17): made a membership the first time
/// they sign in here.
abstract class SharedSpaceInvitation
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  SharedSpaceInvitation._({
    this.id,
    required this.sharedSpaceId,
    required this.authUserId,
    required this.role,
    required this.invitedBy,
    required this.invitedAt,
  });

  factory SharedSpaceInvitation({
    _is.UuidValue? id,
    required _is.UuidValue sharedSpaceId,
    required _is.UuidValue authUserId,
    required _igsxp9el.SharedSpaceRole role,
    required _is.UuidValue invitedBy,
    required DateTime invitedAt,
  }) = _SharedSpaceInvitationImpl;

  factory SharedSpaceInvitation.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return SharedSpaceInvitation(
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
      invitedBy: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['invitedBy'],
      ),
      invitedAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['invitedAt'],
      ),
    );
  }

  static final t = SharedSpaceInvitationTable();

  static const db = SharedSpaceInvitationRepository._();

  @override
  _is.UuidValue? id;

  _is.UuidValue sharedSpaceId;

  /// The person invited: the register's account ID.
  _is.UuidValue authUserId;

  /// The role they will have; never the Owner's.
  _igsxp9el.SharedSpaceRole role;

  /// Who invited them.
  _is.UuidValue invitedBy;

  DateTime invitedAt;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [SharedSpaceInvitation]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  SharedSpaceInvitation copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    _is.UuidValue? sharedSpaceId,
    _is.UuidValue? authUserId,
    _igsxp9el.SharedSpaceRole? role,
    _is.UuidValue? invitedBy,
    DateTime? invitedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.SharedSpaceInvitation',
      if (id != null) 'id': id?.toJson(),
      'sharedSpaceId': sharedSpaceId.toJson(),
      'authUserId': authUserId.toJson(),
      'role': role.toJson(),
      'invitedBy': invitedBy.toJson(),
      'invitedAt': invitedAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static SharedSpaceInvitationInclude include() {
    return SharedSpaceInvitationInclude._();
  }

  static SharedSpaceInvitationIncludeList includeList({
    _is.WhereExpressionBuilder<SharedSpaceInvitationTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SharedSpaceInvitationTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceInvitationTable>? orderByList,
    SharedSpaceInvitationInclude? include,
  }) {
    return SharedSpaceInvitationIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(SharedSpaceInvitation.t),
      orderByList: orderByList?.call(SharedSpaceInvitation.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _SharedSpaceInvitationImpl extends SharedSpaceInvitation {
  _SharedSpaceInvitationImpl({
    _is.UuidValue? id,
    required _is.UuidValue sharedSpaceId,
    required _is.UuidValue authUserId,
    required _igsxp9el.SharedSpaceRole role,
    required _is.UuidValue invitedBy,
    required DateTime invitedAt,
  }) : super._(
         id: id,
         sharedSpaceId: sharedSpaceId,
         authUserId: authUserId,
         role: role,
         invitedBy: invitedBy,
         invitedAt: invitedAt,
       );

  /// Returns a shallow copy of this [SharedSpaceInvitation]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  SharedSpaceInvitation copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    _is.UuidValue? sharedSpaceId,
    _is.UuidValue? authUserId,
    _igsxp9el.SharedSpaceRole? role,
    _is.UuidValue? invitedBy,
    DateTime? invitedAt,
  }) {
    return SharedSpaceInvitation(
      id: id is _is.UndefinedSentinel ? this.id : id,
      sharedSpaceId: sharedSpaceId ?? this.sharedSpaceId,
      authUserId: authUserId ?? this.authUserId,
      role: role ?? this.role,
      invitedBy: invitedBy ?? this.invitedBy,
      invitedAt: invitedAt ?? this.invitedAt,
    );
  }
}

class SharedSpaceInvitationUpdateTable
    extends _is.UpdateTable<SharedSpaceInvitationTable> {
  SharedSpaceInvitationUpdateTable(super.table);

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

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> invitedBy(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.invitedBy,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> invitedAt(DateTime value) =>
      _is.ColumnValue(
        table.invitedAt,
        value,
      );
}

class SharedSpaceInvitationTable extends _is.Table<_is.UuidValue?> {
  SharedSpaceInvitationTable({super.tableRelation})
    : super(tableName: 'shared_space_invitation') {
    updateTable = SharedSpaceInvitationUpdateTable(this);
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
    invitedBy = _is.ColumnUuid(
      'invitedBy',
      this,
    );
    invitedAt = _is.ColumnDateTime(
      'invitedAt',
      this,
    );
  }

  late final SharedSpaceInvitationUpdateTable updateTable;

  late final _is.ColumnUuid sharedSpaceId;

  /// The person invited: the register's account ID.
  late final _is.ColumnUuid authUserId;

  /// The role they will have; never the Owner's.
  late final _is.ColumnEnum<_igsxp9el.SharedSpaceRole> role;

  /// Who invited them.
  late final _is.ColumnUuid invitedBy;

  late final _is.ColumnDateTime invitedAt;

  @override
  List<_is.Column> get columns => [
    id,
    sharedSpaceId,
    authUserId,
    role,
    invitedBy,
    invitedAt,
  ];
}

class SharedSpaceInvitationInclude extends _is.IncludeObject {
  SharedSpaceInvitationInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<_is.UuidValue?> get table => SharedSpaceInvitation.t;
}

class SharedSpaceInvitationIncludeList extends _is.IncludeList {
  SharedSpaceInvitationIncludeList._({
    _is.WhereExpressionBuilder<SharedSpaceInvitationTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(SharedSpaceInvitation.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => SharedSpaceInvitation.t;
}

class SharedSpaceInvitationRepository {
  const SharedSpaceInvitationRepository._();

  /// Returns a list of [SharedSpaceInvitation]s matching the given query parameters.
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
  Future<List<SharedSpaceInvitation>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SharedSpaceInvitationTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SharedSpaceInvitationTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceInvitationTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<SharedSpaceInvitation>(
      where: where?.call(SharedSpaceInvitation.t),
      orderBy: orderBy?.call(SharedSpaceInvitation.t),
      orderByList: orderByList?.call(SharedSpaceInvitation.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [SharedSpaceInvitation]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `SharedSpaceInvitation.t`.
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
  _ida.Stream<List<SharedSpaceInvitation>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SharedSpaceInvitationTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SharedSpaceInvitationTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceInvitationTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<SharedSpaceInvitation>(
      where: where?.call(SharedSpaceInvitation.t),
      orderBy: orderBy?.call(SharedSpaceInvitation.t),
      orderByList: orderByList?.call(SharedSpaceInvitation.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [SharedSpaceInvitation] matching the given query parameters.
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
  Future<SharedSpaceInvitation?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SharedSpaceInvitationTable>? where,
    int? offset,
    _is.OrderByBuilder<SharedSpaceInvitationTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceInvitationTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<SharedSpaceInvitation>(
      where: where?.call(SharedSpaceInvitation.t),
      orderBy: orderBy?.call(SharedSpaceInvitation.t),
      orderByList: orderByList?.call(SharedSpaceInvitation.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [SharedSpaceInvitation] by its [id] or null if no such row exists.
  Future<SharedSpaceInvitation?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<SharedSpaceInvitation>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [SharedSpaceInvitation]s in the list and returns the inserted rows.
  ///
  /// The returned [SharedSpaceInvitation]s will have their `id` fields set.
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
  Future<List<SharedSpaceInvitation>> insert(
    _is.DatabaseSession session,
    List<SharedSpaceInvitation> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<SharedSpaceInvitation>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [SharedSpaceInvitation] and returns the inserted row.
  ///
  /// The returned [SharedSpaceInvitation] will have its `id` field set.
  Future<SharedSpaceInvitation> insertRow(
    _is.DatabaseSession session,
    SharedSpaceInvitation row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<SharedSpaceInvitation>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [SharedSpaceInvitation]s in the list and returns the resulting rows.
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
  /// The returned [SharedSpaceInvitation]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SharedSpaceInvitation>> upsert(
    _is.DatabaseSession session,
    List<SharedSpaceInvitation> rows, {
    required _is.ColumnSelections<SharedSpaceInvitationTable> conflictColumns,
    _is.ColumnSelections<SharedSpaceInvitationTable>? updateColumns,
    _is.WhereExpressionBuilder<SharedSpaceInvitationTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<SharedSpaceInvitation>(
      rows,
      conflictColumns: conflictColumns(SharedSpaceInvitation.t),
      updateColumns: updateColumns?.call(SharedSpaceInvitation.t),
      updateWhere: updateWhere?.call(SharedSpaceInvitation.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [SharedSpaceInvitation] and returns the resulting row.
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
  /// The returned [SharedSpaceInvitation] will have its `id` field set.
  Future<SharedSpaceInvitation?> upsertRow(
    _is.DatabaseSession session,
    SharedSpaceInvitation row, {
    required _is.ColumnSelections<SharedSpaceInvitationTable> conflictColumns,
    _is.ColumnSelections<SharedSpaceInvitationTable>? updateColumns,
    _is.WhereExpressionBuilder<SharedSpaceInvitationTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<SharedSpaceInvitation>(
      row,
      conflictColumns: conflictColumns(SharedSpaceInvitation.t),
      updateColumns: updateColumns?.call(SharedSpaceInvitation.t),
      updateWhere: updateWhere?.call(SharedSpaceInvitation.t),
      transaction: transaction,
    );
  }

  /// Updates all [SharedSpaceInvitation]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SharedSpaceInvitation>> update(
    _is.DatabaseSession session,
    List<SharedSpaceInvitation> rows, {
    _is.ColumnSelections<SharedSpaceInvitationTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<SharedSpaceInvitation>(
      rows,
      columns: columns?.call(SharedSpaceInvitation.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [SharedSpaceInvitation]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<SharedSpaceInvitation> updateRow(
    _is.DatabaseSession session,
    SharedSpaceInvitation row, {
    _is.ColumnSelections<SharedSpaceInvitationTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<SharedSpaceInvitation>(
      row,
      columns: columns?.call(SharedSpaceInvitation.t),
      transaction: transaction,
    );
  }

  /// Updates a single [SharedSpaceInvitation] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<SharedSpaceInvitation?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<SharedSpaceInvitationUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<SharedSpaceInvitation>(
      id,
      columnValues: columnValues(SharedSpaceInvitation.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [SharedSpaceInvitation]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SharedSpaceInvitation>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<SharedSpaceInvitationUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<SharedSpaceInvitationTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SharedSpaceInvitationTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceInvitationTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<SharedSpaceInvitation>(
      columnValues: columnValues(SharedSpaceInvitation.t.updateTable),
      where: where(SharedSpaceInvitation.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(SharedSpaceInvitation.t),
      orderByList: orderByList?.call(SharedSpaceInvitation.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [SharedSpaceInvitation]s in the list and returns the deleted rows.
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
  Future<List<SharedSpaceInvitation>> delete(
    _is.DatabaseSession session,
    List<SharedSpaceInvitation> rows, {
    _is.OrderByBuilder<SharedSpaceInvitationTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceInvitationTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<SharedSpaceInvitation>(
      rows,
      orderBy: orderBy?.call(SharedSpaceInvitation.t),
      orderByList: orderByList?.call(SharedSpaceInvitation.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [SharedSpaceInvitation].
  Future<SharedSpaceInvitation> deleteRow(
    _is.DatabaseSession session,
    SharedSpaceInvitation row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<SharedSpaceInvitation>(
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
  Future<List<SharedSpaceInvitation>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<SharedSpaceInvitationTable> where,
    _is.OrderByBuilder<SharedSpaceInvitationTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceInvitationTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<SharedSpaceInvitation>(
      where: where(SharedSpaceInvitation.t),
      orderBy: orderBy?.call(SharedSpaceInvitation.t),
      orderByList: orderByList?.call(SharedSpaceInvitation.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SharedSpaceInvitationTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<SharedSpaceInvitation>(
      where: where?.call(SharedSpaceInvitation.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [SharedSpaceInvitation] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<SharedSpaceInvitationTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<SharedSpaceInvitation>(
      where: where(SharedSpaceInvitation.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
