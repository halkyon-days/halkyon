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

import 'package:serverpod/serverpod.dart' as _is;

/// A person's settings that follow them to every device (ADR 0004): study goals
/// now, other preferences later. The content lives in the payload, so a new
/// setting changes the payload's schema version, not this synced table.
///
/// Meant as one row per person. Two devices creating it while offline make two;
/// the app then keeps the one with the smallest id, folding the other's settings
/// in. Its id is random like every other row's: an id derived from the person
/// could be claimed first by someone else, and would then break their sync.
abstract class PersonSettings
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  PersonSettings._({
    this.id,
    this.spaceId,
    this.keyId,
    required this.payload,
    this.nonce,
  });

  factory PersonSettings({
    _is.UuidValue? id,
    int? spaceId,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) = _PersonSettingsImpl;

  factory PersonSettings.fromJson(Map<String, dynamic> jsonSerialization) {
    return PersonSettings(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      spaceId: jsonSerialization['spaceId'] as int?,
      keyId: jsonSerialization['keyId'] as String?,
      payload: _is.ByteDataJsonExtension.fromJson(jsonSerialization['payload']),
      nonce: jsonSerialization['nonce'] == null
          ? null
          : _is.ByteDataJsonExtension.fromJson(jsonSerialization['nonce']),
    );
  }

  static final t = PersonSettingsTable();

  static const db = PersonSettingsRepository._();

  @override
  _is.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  /// The encryption key's id; always null (ADR 0002), as on studysets.
  String? keyId;

  /// The content as UTF-8 JSON: {"schemaVersion", …}.
  _idt.ByteData payload;

  /// The encryption nonce; always null, like keyId.
  _idt.ByteData? nonce;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [PersonSettings]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  PersonSettings copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    int? spaceId,
    String? keyId,
    _idt.ByteData? payload,
    _idt.ByteData? nonce,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'PersonSettings',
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
      '__className__': 'PersonSettings',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  static PersonSettingsInclude include() {
    return PersonSettingsInclude._();
  }

  static PersonSettingsIncludeList includeList({
    _is.WhereExpressionBuilder<PersonSettingsTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PersonSettingsTable>? orderBy,
    _is.OrderByListBuilder<PersonSettingsTable>? orderByList,
    PersonSettingsInclude? include,
  }) {
    return PersonSettingsIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(PersonSettings.t),
      orderByList: orderByList?.call(PersonSettings.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _PersonSettingsImpl extends PersonSettings {
  _PersonSettingsImpl({
    _is.UuidValue? id,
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

  /// Returns a shallow copy of this [PersonSettings]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  PersonSettings copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    Object? keyId = _Undefined,
    _idt.ByteData? payload,
    Object? nonce = _Undefined,
  }) {
    return PersonSettings(
      id: id is _is.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      keyId: keyId is String? ? keyId : this.keyId,
      payload: payload ?? this.payload.clone(),
      nonce: nonce is _idt.ByteData? ? nonce : this.nonce?.clone(),
    );
  }
}

class PersonSettingsUpdateTable extends _is.UpdateTable<PersonSettingsTable> {
  PersonSettingsUpdateTable(super.table);

  _is.ColumnValue<int, int> spaceId(int? value) => _is.ColumnValue(
    table.spaceId,
    value,
  );

  _is.ColumnValue<String, String> keyId(String? value) => _is.ColumnValue(
    table.keyId,
    value,
  );

  _is.ColumnValue<_idt.ByteData, _idt.ByteData> payload(_idt.ByteData value) =>
      _is.ColumnValue(
        table.payload,
        value,
      );

  _is.ColumnValue<_idt.ByteData, _idt.ByteData> nonce(_idt.ByteData? value) =>
      _is.ColumnValue(
        table.nonce,
        value,
      );
}

class PersonSettingsTable extends _is.Table<_is.UuidValue?> {
  PersonSettingsTable({super.tableRelation})
    : super(tableName: 'person_settings') {
    updateTable = PersonSettingsUpdateTable(this);
    spaceId = _is.ColumnInt(
      'spaceId',
      this,
    );
    keyId = _is.ColumnString(
      'keyId',
      this,
    );
    payload = _is.ColumnByteData(
      'payload',
      this,
    );
    nonce = _is.ColumnByteData(
      'nonce',
      this,
    );
  }

  late final PersonSettingsUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _is.ColumnInt spaceId;

  /// The encryption key's id; always null (ADR 0002), as on studysets.
  late final _is.ColumnString keyId;

  /// The content as UTF-8 JSON: {"schemaVersion", …}.
  late final _is.ColumnByteData payload;

  /// The encryption nonce; always null, like keyId.
  late final _is.ColumnByteData nonce;

  @override
  List<_is.Column> get columns => [
    id,
    spaceId,
    keyId,
    payload,
    nonce,
  ];
}

class PersonSettingsInclude extends _is.IncludeObject {
  PersonSettingsInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<_is.UuidValue?> get table => PersonSettings.t;
}

class PersonSettingsIncludeList extends _is.IncludeList {
  PersonSettingsIncludeList._({
    _is.WhereExpressionBuilder<PersonSettingsTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(PersonSettings.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => PersonSettings.t;
}

class PersonSettingsRepository {
  const PersonSettingsRepository._();

  /// Returns a list of [PersonSettings]s matching the given query parameters.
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
  Future<List<PersonSettings>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PersonSettingsTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PersonSettingsTable>? orderBy,
    _is.OrderByListBuilder<PersonSettingsTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<PersonSettings>(
      where: where?.call(PersonSettings.t),
      orderBy: orderBy?.call(PersonSettings.t),
      orderByList: orderByList?.call(PersonSettings.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [PersonSettings]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `PersonSettings.t`.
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
  _ida.Stream<List<PersonSettings>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PersonSettingsTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PersonSettingsTable>? orderBy,
    _is.OrderByListBuilder<PersonSettingsTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<PersonSettings>(
      where: where?.call(PersonSettings.t),
      orderBy: orderBy?.call(PersonSettings.t),
      orderByList: orderByList?.call(PersonSettings.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [PersonSettings] matching the given query parameters.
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
  Future<PersonSettings?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PersonSettingsTable>? where,
    int? offset,
    _is.OrderByBuilder<PersonSettingsTable>? orderBy,
    _is.OrderByListBuilder<PersonSettingsTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<PersonSettings>(
      where: where?.call(PersonSettings.t),
      orderBy: orderBy?.call(PersonSettings.t),
      orderByList: orderByList?.call(PersonSettings.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [PersonSettings] by its [id] or null if no such row exists.
  Future<PersonSettings?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<PersonSettings>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [PersonSettings]s in the list and returns the inserted rows.
  ///
  /// The returned [PersonSettings]s will have their `id` fields set.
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
  Future<List<PersonSettings>> insert(
    _is.DatabaseSession session,
    List<PersonSettings> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<PersonSettings>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [PersonSettings] and returns the inserted row.
  ///
  /// The returned [PersonSettings] will have its `id` field set.
  Future<PersonSettings> insertRow(
    _is.DatabaseSession session,
    PersonSettings row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<PersonSettings>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [PersonSettings]s in the list and returns the resulting rows.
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
  /// The returned [PersonSettings]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PersonSettings>> upsert(
    _is.DatabaseSession session,
    List<PersonSettings> rows, {
    required _is.ColumnSelections<PersonSettingsTable> conflictColumns,
    _is.ColumnSelections<PersonSettingsTable>? updateColumns,
    _is.WhereExpressionBuilder<PersonSettingsTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<PersonSettings>(
      rows,
      conflictColumns: conflictColumns(PersonSettings.t),
      updateColumns: updateColumns?.call(PersonSettings.t),
      updateWhere: updateWhere?.call(PersonSettings.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [PersonSettings] and returns the resulting row.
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
  /// The returned [PersonSettings] will have its `id` field set.
  Future<PersonSettings?> upsertRow(
    _is.DatabaseSession session,
    PersonSettings row, {
    required _is.ColumnSelections<PersonSettingsTable> conflictColumns,
    _is.ColumnSelections<PersonSettingsTable>? updateColumns,
    _is.WhereExpressionBuilder<PersonSettingsTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<PersonSettings>(
      row,
      conflictColumns: conflictColumns(PersonSettings.t),
      updateColumns: updateColumns?.call(PersonSettings.t),
      updateWhere: updateWhere?.call(PersonSettings.t),
      transaction: transaction,
    );
  }

  /// Updates all [PersonSettings]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PersonSettings>> update(
    _is.DatabaseSession session,
    List<PersonSettings> rows, {
    _is.ColumnSelections<PersonSettingsTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<PersonSettings>(
      rows,
      columns: columns?.call(PersonSettings.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [PersonSettings]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<PersonSettings> updateRow(
    _is.DatabaseSession session,
    PersonSettings row, {
    _is.ColumnSelections<PersonSettingsTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<PersonSettings>(
      row,
      columns: columns?.call(PersonSettings.t),
      transaction: transaction,
    );
  }

  /// Updates a single [PersonSettings] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<PersonSettings?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<PersonSettingsUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<PersonSettings>(
      id,
      columnValues: columnValues(PersonSettings.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [PersonSettings]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PersonSettings>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<PersonSettingsUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<PersonSettingsTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PersonSettingsTable>? orderBy,
    _is.OrderByListBuilder<PersonSettingsTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<PersonSettings>(
      columnValues: columnValues(PersonSettings.t.updateTable),
      where: where(PersonSettings.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(PersonSettings.t),
      orderByList: orderByList?.call(PersonSettings.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [PersonSettings]s in the list and returns the deleted rows.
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
  Future<List<PersonSettings>> delete(
    _is.DatabaseSession session,
    List<PersonSettings> rows, {
    _is.OrderByBuilder<PersonSettingsTable>? orderBy,
    _is.OrderByListBuilder<PersonSettingsTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<PersonSettings>(
      rows,
      orderBy: orderBy?.call(PersonSettings.t),
      orderByList: orderByList?.call(PersonSettings.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [PersonSettings].
  Future<PersonSettings> deleteRow(
    _is.DatabaseSession session,
    PersonSettings row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<PersonSettings>(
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
  Future<List<PersonSettings>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<PersonSettingsTable> where,
    _is.OrderByBuilder<PersonSettingsTable>? orderBy,
    _is.OrderByListBuilder<PersonSettingsTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<PersonSettings>(
      where: where(PersonSettings.t),
      orderBy: orderBy?.call(PersonSettings.t),
      orderByList: orderByList?.call(PersonSettings.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PersonSettingsTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<PersonSettings>(
      where: where?.call(PersonSettings.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [PersonSettings] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<PersonSettingsTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<PersonSettings>(
      where: where(PersonSettings.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
