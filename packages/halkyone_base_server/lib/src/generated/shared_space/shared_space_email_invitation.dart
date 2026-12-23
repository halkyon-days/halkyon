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

/// An invitation to a shared space mailed to an address (ADR 0044, D37,
/// D38): whoever opens its link and proves the address with a mailed code
/// joins, until it lapses 14 days after it was mailed. The instance keeps
/// only the address's keyed hash, as it does for sign-in (Halkyon Learn's
/// ADR 0010), and the hash of the link's token: inviting again means
/// typing the address again.
abstract class SharedSpaceEmailInvitation
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  SharedSpaceEmailInvitation._({
    this.id,
    required this.sharedSpaceId,
    required this.addressHash,
    required this.tokenHash,
    required this.role,
    required this.invitedBy,
    required this.invitedAt,
  });

  factory SharedSpaceEmailInvitation({
    _is.UuidValue? id,
    required _is.UuidValue sharedSpaceId,
    required String addressHash,
    required String tokenHash,
    required _igsxp9el.SharedSpaceRole role,
    required _is.UuidValue invitedBy,
    required DateTime invitedAt,
  }) = _SharedSpaceEmailInvitationImpl;

  factory SharedSpaceEmailInvitation.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return SharedSpaceEmailInvitation(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      sharedSpaceId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['sharedSpaceId'],
      ),
      addressHash: jsonSerialization['addressHash'] as String,
      tokenHash: jsonSerialization['tokenHash'] as String,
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

  static final t = SharedSpaceEmailInvitationTable();

  static const db = SharedSpaceEmailInvitationRepository._();

  @override
  _is.UuidValue? id;

  _is.UuidValue sharedSpaceId;

  /// HMAC-SHA256 of the address, keyed with the register's pepper.
  String addressHash;

  /// SHA-256 of the link's token, in hex.
  String tokenHash;

  /// The role they will have; never the Owner's.
  _igsxp9el.SharedSpaceRole role;

  /// Who invited them.
  _is.UuidValue invitedBy;

  DateTime invitedAt;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [SharedSpaceEmailInvitation]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  SharedSpaceEmailInvitation copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    _is.UuidValue? sharedSpaceId,
    String? addressHash,
    String? tokenHash,
    _igsxp9el.SharedSpaceRole? role,
    _is.UuidValue? invitedBy,
    DateTime? invitedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.SharedSpaceEmailInvitation',
      if (id != null) 'id': id?.toJson(),
      'sharedSpaceId': sharedSpaceId.toJson(),
      'addressHash': addressHash,
      'tokenHash': tokenHash,
      'role': role.toJson(),
      'invitedBy': invitedBy.toJson(),
      'invitedAt': invitedAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static SharedSpaceEmailInvitationInclude include() {
    return SharedSpaceEmailInvitationInclude._();
  }

  static SharedSpaceEmailInvitationIncludeList includeList({
    _is.WhereExpressionBuilder<SharedSpaceEmailInvitationTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SharedSpaceEmailInvitationTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceEmailInvitationTable>? orderByList,
    SharedSpaceEmailInvitationInclude? include,
  }) {
    return SharedSpaceEmailInvitationIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(SharedSpaceEmailInvitation.t),
      orderByList: orderByList?.call(SharedSpaceEmailInvitation.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _SharedSpaceEmailInvitationImpl extends SharedSpaceEmailInvitation {
  _SharedSpaceEmailInvitationImpl({
    _is.UuidValue? id,
    required _is.UuidValue sharedSpaceId,
    required String addressHash,
    required String tokenHash,
    required _igsxp9el.SharedSpaceRole role,
    required _is.UuidValue invitedBy,
    required DateTime invitedAt,
  }) : super._(
         id: id,
         sharedSpaceId: sharedSpaceId,
         addressHash: addressHash,
         tokenHash: tokenHash,
         role: role,
         invitedBy: invitedBy,
         invitedAt: invitedAt,
       );

  /// Returns a shallow copy of this [SharedSpaceEmailInvitation]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  SharedSpaceEmailInvitation copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    _is.UuidValue? sharedSpaceId,
    String? addressHash,
    String? tokenHash,
    _igsxp9el.SharedSpaceRole? role,
    _is.UuidValue? invitedBy,
    DateTime? invitedAt,
  }) {
    return SharedSpaceEmailInvitation(
      id: id is _is.UndefinedSentinel ? this.id : id,
      sharedSpaceId: sharedSpaceId ?? this.sharedSpaceId,
      addressHash: addressHash ?? this.addressHash,
      tokenHash: tokenHash ?? this.tokenHash,
      role: role ?? this.role,
      invitedBy: invitedBy ?? this.invitedBy,
      invitedAt: invitedAt ?? this.invitedAt,
    );
  }
}

class SharedSpaceEmailInvitationUpdateTable
    extends _is.UpdateTable<SharedSpaceEmailInvitationTable> {
  SharedSpaceEmailInvitationUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> sharedSpaceId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.sharedSpaceId,
    value,
  );

  _is.ColumnValue<String, String> addressHash(String value) => _is.ColumnValue(
    table.addressHash,
    value,
  );

  _is.ColumnValue<String, String> tokenHash(String value) => _is.ColumnValue(
    table.tokenHash,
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

class SharedSpaceEmailInvitationTable extends _is.Table<_is.UuidValue?> {
  SharedSpaceEmailInvitationTable({super.tableRelation})
    : super(tableName: 'shared_space_email_invitation') {
    updateTable = SharedSpaceEmailInvitationUpdateTable(this);
    sharedSpaceId = _is.ColumnUuid(
      'sharedSpaceId',
      this,
    );
    addressHash = _is.ColumnString(
      'addressHash',
      this,
    );
    tokenHash = _is.ColumnString(
      'tokenHash',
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

  late final SharedSpaceEmailInvitationUpdateTable updateTable;

  late final _is.ColumnUuid sharedSpaceId;

  /// HMAC-SHA256 of the address, keyed with the register's pepper.
  late final _is.ColumnString addressHash;

  /// SHA-256 of the link's token, in hex.
  late final _is.ColumnString tokenHash;

  /// The role they will have; never the Owner's.
  late final _is.ColumnEnum<_igsxp9el.SharedSpaceRole> role;

  /// Who invited them.
  late final _is.ColumnUuid invitedBy;

  late final _is.ColumnDateTime invitedAt;

  @override
  List<_is.Column> get columns => [
    id,
    sharedSpaceId,
    addressHash,
    tokenHash,
    role,
    invitedBy,
    invitedAt,
  ];
}

class SharedSpaceEmailInvitationInclude extends _is.IncludeObject {
  SharedSpaceEmailInvitationInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<_is.UuidValue?> get table => SharedSpaceEmailInvitation.t;
}

class SharedSpaceEmailInvitationIncludeList extends _is.IncludeList {
  SharedSpaceEmailInvitationIncludeList._({
    _is.WhereExpressionBuilder<SharedSpaceEmailInvitationTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(SharedSpaceEmailInvitation.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => SharedSpaceEmailInvitation.t;
}

class SharedSpaceEmailInvitationRepository {
  const SharedSpaceEmailInvitationRepository._();

  /// Returns a list of [SharedSpaceEmailInvitation]s matching the given query parameters.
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
  Future<List<SharedSpaceEmailInvitation>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SharedSpaceEmailInvitationTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SharedSpaceEmailInvitationTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceEmailInvitationTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<SharedSpaceEmailInvitation>(
      where: where?.call(SharedSpaceEmailInvitation.t),
      orderBy: orderBy?.call(SharedSpaceEmailInvitation.t),
      orderByList: orderByList?.call(SharedSpaceEmailInvitation.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [SharedSpaceEmailInvitation]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `SharedSpaceEmailInvitation.t`.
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
  _ida.Stream<List<SharedSpaceEmailInvitation>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SharedSpaceEmailInvitationTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SharedSpaceEmailInvitationTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceEmailInvitationTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<SharedSpaceEmailInvitation>(
      where: where?.call(SharedSpaceEmailInvitation.t),
      orderBy: orderBy?.call(SharedSpaceEmailInvitation.t),
      orderByList: orderByList?.call(SharedSpaceEmailInvitation.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [SharedSpaceEmailInvitation] matching the given query parameters.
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
  Future<SharedSpaceEmailInvitation?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SharedSpaceEmailInvitationTable>? where,
    int? offset,
    _is.OrderByBuilder<SharedSpaceEmailInvitationTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceEmailInvitationTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<SharedSpaceEmailInvitation>(
      where: where?.call(SharedSpaceEmailInvitation.t),
      orderBy: orderBy?.call(SharedSpaceEmailInvitation.t),
      orderByList: orderByList?.call(SharedSpaceEmailInvitation.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [SharedSpaceEmailInvitation] by its [id] or null if no such row exists.
  Future<SharedSpaceEmailInvitation?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<SharedSpaceEmailInvitation>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [SharedSpaceEmailInvitation]s in the list and returns the inserted rows.
  ///
  /// The returned [SharedSpaceEmailInvitation]s will have their `id` fields set.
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
  Future<List<SharedSpaceEmailInvitation>> insert(
    _is.DatabaseSession session,
    List<SharedSpaceEmailInvitation> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<SharedSpaceEmailInvitation>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [SharedSpaceEmailInvitation] and returns the inserted row.
  ///
  /// The returned [SharedSpaceEmailInvitation] will have its `id` field set.
  Future<SharedSpaceEmailInvitation> insertRow(
    _is.DatabaseSession session,
    SharedSpaceEmailInvitation row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<SharedSpaceEmailInvitation>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [SharedSpaceEmailInvitation]s in the list and returns the resulting rows.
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
  /// The returned [SharedSpaceEmailInvitation]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SharedSpaceEmailInvitation>> upsert(
    _is.DatabaseSession session,
    List<SharedSpaceEmailInvitation> rows, {
    required _is.ColumnSelections<SharedSpaceEmailInvitationTable>
    conflictColumns,
    _is.ColumnSelections<SharedSpaceEmailInvitationTable>? updateColumns,
    _is.WhereExpressionBuilder<SharedSpaceEmailInvitationTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<SharedSpaceEmailInvitation>(
      rows,
      conflictColumns: conflictColumns(SharedSpaceEmailInvitation.t),
      updateColumns: updateColumns?.call(SharedSpaceEmailInvitation.t),
      updateWhere: updateWhere?.call(SharedSpaceEmailInvitation.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [SharedSpaceEmailInvitation] and returns the resulting row.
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
  /// The returned [SharedSpaceEmailInvitation] will have its `id` field set.
  Future<SharedSpaceEmailInvitation?> upsertRow(
    _is.DatabaseSession session,
    SharedSpaceEmailInvitation row, {
    required _is.ColumnSelections<SharedSpaceEmailInvitationTable>
    conflictColumns,
    _is.ColumnSelections<SharedSpaceEmailInvitationTable>? updateColumns,
    _is.WhereExpressionBuilder<SharedSpaceEmailInvitationTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<SharedSpaceEmailInvitation>(
      row,
      conflictColumns: conflictColumns(SharedSpaceEmailInvitation.t),
      updateColumns: updateColumns?.call(SharedSpaceEmailInvitation.t),
      updateWhere: updateWhere?.call(SharedSpaceEmailInvitation.t),
      transaction: transaction,
    );
  }

  /// Updates all [SharedSpaceEmailInvitation]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SharedSpaceEmailInvitation>> update(
    _is.DatabaseSession session,
    List<SharedSpaceEmailInvitation> rows, {
    _is.ColumnSelections<SharedSpaceEmailInvitationTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<SharedSpaceEmailInvitation>(
      rows,
      columns: columns?.call(SharedSpaceEmailInvitation.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [SharedSpaceEmailInvitation]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<SharedSpaceEmailInvitation> updateRow(
    _is.DatabaseSession session,
    SharedSpaceEmailInvitation row, {
    _is.ColumnSelections<SharedSpaceEmailInvitationTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<SharedSpaceEmailInvitation>(
      row,
      columns: columns?.call(SharedSpaceEmailInvitation.t),
      transaction: transaction,
    );
  }

  /// Updates a single [SharedSpaceEmailInvitation] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<SharedSpaceEmailInvitation?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<SharedSpaceEmailInvitationUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<SharedSpaceEmailInvitation>(
      id,
      columnValues: columnValues(SharedSpaceEmailInvitation.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [SharedSpaceEmailInvitation]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SharedSpaceEmailInvitation>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<SharedSpaceEmailInvitationUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<SharedSpaceEmailInvitationTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SharedSpaceEmailInvitationTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceEmailInvitationTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<SharedSpaceEmailInvitation>(
      columnValues: columnValues(SharedSpaceEmailInvitation.t.updateTable),
      where: where(SharedSpaceEmailInvitation.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(SharedSpaceEmailInvitation.t),
      orderByList: orderByList?.call(SharedSpaceEmailInvitation.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [SharedSpaceEmailInvitation]s in the list and returns the deleted rows.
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
  Future<List<SharedSpaceEmailInvitation>> delete(
    _is.DatabaseSession session,
    List<SharedSpaceEmailInvitation> rows, {
    _is.OrderByBuilder<SharedSpaceEmailInvitationTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceEmailInvitationTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<SharedSpaceEmailInvitation>(
      rows,
      orderBy: orderBy?.call(SharedSpaceEmailInvitation.t),
      orderByList: orderByList?.call(SharedSpaceEmailInvitation.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [SharedSpaceEmailInvitation].
  Future<SharedSpaceEmailInvitation> deleteRow(
    _is.DatabaseSession session,
    SharedSpaceEmailInvitation row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<SharedSpaceEmailInvitation>(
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
  Future<List<SharedSpaceEmailInvitation>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<SharedSpaceEmailInvitationTable> where,
    _is.OrderByBuilder<SharedSpaceEmailInvitationTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceEmailInvitationTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<SharedSpaceEmailInvitation>(
      where: where(SharedSpaceEmailInvitation.t),
      orderBy: orderBy?.call(SharedSpaceEmailInvitation.t),
      orderByList: orderByList?.call(SharedSpaceEmailInvitation.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SharedSpaceEmailInvitationTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<SharedSpaceEmailInvitation>(
      where: where?.call(SharedSpaceEmailInvitation.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [SharedSpaceEmailInvitation] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<SharedSpaceEmailInvitationTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<SharedSpaceEmailInvitation>(
      where: where(SharedSpaceEmailInvitation.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
