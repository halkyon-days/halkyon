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

/// A space several people share (ADR 0044, D1): the host's sync engine
/// space of the same ID, which this mirrors with who may do what in it.
/// Kept on the service the space belongs to (D16), read by the server
/// alone.
abstract class SharedSpace
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  SharedSpace._({
    this.id,
    required this.kind,
    required this.createdAt,
    bool? joinByLink,
    this.joinToken,
    bool? membersInvite,
    bool? keyRollDue,
  }) : joinByLink = joinByLink ?? false,
       membersInvite = membersInvite ?? false,
       keyRollDue = keyRollDue ?? false;

  factory SharedSpace({
    _is.UuidValue? id,
    required String kind,
    required DateTime createdAt,
    bool? joinByLink,
    String? joinToken,
    bool? membersInvite,
    bool? keyRollDue,
  }) = _SharedSpaceImpl;

  factory SharedSpace.fromJson(Map<String, dynamic> jsonSerialization) {
    return SharedSpace(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      kind: jsonSerialization['kind'] as String,
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      joinByLink: jsonSerialization['joinByLink'] == null
          ? null
          : _is.BoolJsonExtension.fromJson(jsonSerialization['joinByLink']),
      joinToken: jsonSerialization['joinToken'] as String?,
      membersInvite: jsonSerialization['membersInvite'] == null
          ? null
          : _is.BoolJsonExtension.fromJson(jsonSerialization['membersInvite']),
      keyRollDue: jsonSerialization['keyRollDue'] == null
          ? null
          : _is.BoolJsonExtension.fromJson(jsonSerialization['keyRollDue']),
    );
  }

  static final t = SharedSpaceTable();

  static const db = SharedSpaceRepository._();

  @override
  _is.UuidValue? id;

  /// What the space holds, in the host's words (`studyset`).
  String kind;

  DateTime createdAt;

  /// Whether someone may join by its link (D5); off at first.
  bool joinByLink;

  /// The link's token while someone may join by it (D39): kept as it is,
  /// so that whoever may invite copies the link again; a new one each
  /// time the link is switched on, so switching it off ends a link that
  /// went too far for good.
  String? joinToken;

  /// Whether members other than the Owner may invite others (D5); off at
  /// first.
  bool membersInvite;

  /// Whether a member went since the space's latest key was made (ADR
  /// 0044, D22, D33): the next writer's device makes a new one, which
  /// clears it (D34).
  bool keyRollDue;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [SharedSpace]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  SharedSpace copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    String? kind,
    DateTime? createdAt,
    bool? joinByLink,
    String? joinToken,
    bool? membersInvite,
    bool? keyRollDue,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.SharedSpace',
      if (id != null) 'id': id?.toJson(),
      'kind': kind,
      'createdAt': createdAt.toJson(),
      'joinByLink': joinByLink,
      if (joinToken != null) 'joinToken': joinToken,
      'membersInvite': membersInvite,
      'keyRollDue': keyRollDue,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static SharedSpaceInclude include() {
    return SharedSpaceInclude._();
  }

  static SharedSpaceIncludeList includeList({
    _is.WhereExpressionBuilder<SharedSpaceTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SharedSpaceTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceTable>? orderByList,
    SharedSpaceInclude? include,
  }) {
    return SharedSpaceIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(SharedSpace.t),
      orderByList: orderByList?.call(SharedSpace.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _SharedSpaceImpl extends SharedSpace {
  _SharedSpaceImpl({
    _is.UuidValue? id,
    required String kind,
    required DateTime createdAt,
    bool? joinByLink,
    String? joinToken,
    bool? membersInvite,
    bool? keyRollDue,
  }) : super._(
         id: id,
         kind: kind,
         createdAt: createdAt,
         joinByLink: joinByLink,
         joinToken: joinToken,
         membersInvite: membersInvite,
         keyRollDue: keyRollDue,
       );

  /// Returns a shallow copy of this [SharedSpace]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  SharedSpace copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    String? kind,
    DateTime? createdAt,
    bool? joinByLink,
    Object? joinToken = _Undefined,
    bool? membersInvite,
    bool? keyRollDue,
  }) {
    return SharedSpace(
      id: id is _is.UndefinedSentinel ? this.id : id,
      kind: kind ?? this.kind,
      createdAt: createdAt ?? this.createdAt,
      joinByLink: joinByLink ?? this.joinByLink,
      joinToken: joinToken is String? ? joinToken : this.joinToken,
      membersInvite: membersInvite ?? this.membersInvite,
      keyRollDue: keyRollDue ?? this.keyRollDue,
    );
  }
}

class SharedSpaceUpdateTable extends _is.UpdateTable<SharedSpaceTable> {
  SharedSpaceUpdateTable(super.table);

  _is.ColumnValue<String, String> kind(String value) => _is.ColumnValue(
    table.kind,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );

  _is.ColumnValue<bool, bool> joinByLink(bool value) => _is.ColumnValue(
    table.joinByLink,
    value,
  );

  _is.ColumnValue<String, String> joinToken(String? value) => _is.ColumnValue(
    table.joinToken,
    value,
  );

  _is.ColumnValue<bool, bool> membersInvite(bool value) => _is.ColumnValue(
    table.membersInvite,
    value,
  );

  _is.ColumnValue<bool, bool> keyRollDue(bool value) => _is.ColumnValue(
    table.keyRollDue,
    value,
  );
}

class SharedSpaceTable extends _is.Table<_is.UuidValue?> {
  SharedSpaceTable({super.tableRelation}) : super(tableName: 'shared_space') {
    updateTable = SharedSpaceUpdateTable(this);
    kind = _is.ColumnString(
      'kind',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
    );
    joinByLink = _is.ColumnBool(
      'joinByLink',
      this,
      hasDefault: true,
    );
    joinToken = _is.ColumnString(
      'joinToken',
      this,
    );
    membersInvite = _is.ColumnBool(
      'membersInvite',
      this,
      hasDefault: true,
    );
    keyRollDue = _is.ColumnBool(
      'keyRollDue',
      this,
      hasDefault: true,
    );
  }

  late final SharedSpaceUpdateTable updateTable;

  /// What the space holds, in the host's words (`studyset`).
  late final _is.ColumnString kind;

  late final _is.ColumnDateTime createdAt;

  /// Whether someone may join by its link (D5); off at first.
  late final _is.ColumnBool joinByLink;

  /// The link's token while someone may join by it (D39): kept as it is,
  /// so that whoever may invite copies the link again; a new one each
  /// time the link is switched on, so switching it off ends a link that
  /// went too far for good.
  late final _is.ColumnString joinToken;

  /// Whether members other than the Owner may invite others (D5); off at
  /// first.
  late final _is.ColumnBool membersInvite;

  /// Whether a member went since the space's latest key was made (ADR
  /// 0044, D22, D33): the next writer's device makes a new one, which
  /// clears it (D34).
  late final _is.ColumnBool keyRollDue;

  @override
  List<_is.Column> get columns => [
    id,
    kind,
    createdAt,
    joinByLink,
    joinToken,
    membersInvite,
    keyRollDue,
  ];
}

class SharedSpaceInclude extends _is.IncludeObject {
  SharedSpaceInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<_is.UuidValue?> get table => SharedSpace.t;
}

class SharedSpaceIncludeList extends _is.IncludeList {
  SharedSpaceIncludeList._({
    _is.WhereExpressionBuilder<SharedSpaceTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(SharedSpace.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => SharedSpace.t;
}

class SharedSpaceRepository {
  const SharedSpaceRepository._();

  /// Returns a list of [SharedSpace]s matching the given query parameters.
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
  Future<List<SharedSpace>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SharedSpaceTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SharedSpaceTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<SharedSpace>(
      where: where?.call(SharedSpace.t),
      orderBy: orderBy?.call(SharedSpace.t),
      orderByList: orderByList?.call(SharedSpace.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [SharedSpace]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `SharedSpace.t`.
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
  _ida.Stream<List<SharedSpace>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SharedSpaceTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SharedSpaceTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<SharedSpace>(
      where: where?.call(SharedSpace.t),
      orderBy: orderBy?.call(SharedSpace.t),
      orderByList: orderByList?.call(SharedSpace.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [SharedSpace] matching the given query parameters.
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
  Future<SharedSpace?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SharedSpaceTable>? where,
    int? offset,
    _is.OrderByBuilder<SharedSpaceTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<SharedSpace>(
      where: where?.call(SharedSpace.t),
      orderBy: orderBy?.call(SharedSpace.t),
      orderByList: orderByList?.call(SharedSpace.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [SharedSpace] by its [id] or null if no such row exists.
  Future<SharedSpace?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<SharedSpace>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [SharedSpace]s in the list and returns the inserted rows.
  ///
  /// The returned [SharedSpace]s will have their `id` fields set.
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
  Future<List<SharedSpace>> insert(
    _is.DatabaseSession session,
    List<SharedSpace> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<SharedSpace>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [SharedSpace] and returns the inserted row.
  ///
  /// The returned [SharedSpace] will have its `id` field set.
  Future<SharedSpace> insertRow(
    _is.DatabaseSession session,
    SharedSpace row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<SharedSpace>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [SharedSpace]s in the list and returns the resulting rows.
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
  /// The returned [SharedSpace]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SharedSpace>> upsert(
    _is.DatabaseSession session,
    List<SharedSpace> rows, {
    required _is.ColumnSelections<SharedSpaceTable> conflictColumns,
    _is.ColumnSelections<SharedSpaceTable>? updateColumns,
    _is.WhereExpressionBuilder<SharedSpaceTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<SharedSpace>(
      rows,
      conflictColumns: conflictColumns(SharedSpace.t),
      updateColumns: updateColumns?.call(SharedSpace.t),
      updateWhere: updateWhere?.call(SharedSpace.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [SharedSpace] and returns the resulting row.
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
  /// The returned [SharedSpace] will have its `id` field set.
  Future<SharedSpace?> upsertRow(
    _is.DatabaseSession session,
    SharedSpace row, {
    required _is.ColumnSelections<SharedSpaceTable> conflictColumns,
    _is.ColumnSelections<SharedSpaceTable>? updateColumns,
    _is.WhereExpressionBuilder<SharedSpaceTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<SharedSpace>(
      row,
      conflictColumns: conflictColumns(SharedSpace.t),
      updateColumns: updateColumns?.call(SharedSpace.t),
      updateWhere: updateWhere?.call(SharedSpace.t),
      transaction: transaction,
    );
  }

  /// Updates all [SharedSpace]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SharedSpace>> update(
    _is.DatabaseSession session,
    List<SharedSpace> rows, {
    _is.ColumnSelections<SharedSpaceTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<SharedSpace>(
      rows,
      columns: columns?.call(SharedSpace.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [SharedSpace]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<SharedSpace> updateRow(
    _is.DatabaseSession session,
    SharedSpace row, {
    _is.ColumnSelections<SharedSpaceTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<SharedSpace>(
      row,
      columns: columns?.call(SharedSpace.t),
      transaction: transaction,
    );
  }

  /// Updates a single [SharedSpace] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<SharedSpace?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<SharedSpaceUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<SharedSpace>(
      id,
      columnValues: columnValues(SharedSpace.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [SharedSpace]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<SharedSpace>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<SharedSpaceUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<SharedSpaceTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<SharedSpaceTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<SharedSpace>(
      columnValues: columnValues(SharedSpace.t.updateTable),
      where: where(SharedSpace.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(SharedSpace.t),
      orderByList: orderByList?.call(SharedSpace.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [SharedSpace]s in the list and returns the deleted rows.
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
  Future<List<SharedSpace>> delete(
    _is.DatabaseSession session,
    List<SharedSpace> rows, {
    _is.OrderByBuilder<SharedSpaceTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<SharedSpace>(
      rows,
      orderBy: orderBy?.call(SharedSpace.t),
      orderByList: orderByList?.call(SharedSpace.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [SharedSpace].
  Future<SharedSpace> deleteRow(
    _is.DatabaseSession session,
    SharedSpace row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<SharedSpace>(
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
  Future<List<SharedSpace>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<SharedSpaceTable> where,
    _is.OrderByBuilder<SharedSpaceTable>? orderBy,
    _is.OrderByListBuilder<SharedSpaceTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<SharedSpace>(
      where: where(SharedSpace.t),
      orderBy: orderBy?.call(SharedSpace.t),
      orderByList: orderByList?.call(SharedSpace.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<SharedSpaceTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<SharedSpace>(
      where: where?.call(SharedSpace.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [SharedSpace] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<SharedSpaceTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<SharedSpace>(
      where: where(SharedSpace.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
