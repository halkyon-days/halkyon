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

import '../practice/practice_item.dart' as _i3v3aoi8;

/// One version of a practice item's content, never changed once written (ADR 0001,
/// rule 2), merged as a card's revisions are (ADR 0003). Deleting an item blanks
/// every revision's payload first (ADR 0002, rule 2).
abstract class PracticeItemRevision
    implements _isd.TableRow<_isc.UuidValue?>, _isc.ProtocolSerialization {
  PracticeItemRevision._({
    this.id,
    this.spaceId,
    required this.itemId,
    this.item,
    required this.parents,
    required this.authorId,
    this.keyId,
    required this.payload,
    this.nonce,
  });

  factory PracticeItemRevision({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue itemId,
    _i3v3aoi8.PracticeItem? item,
    required List<_isc.UuidValue> parents,
    required _isc.UuidValue authorId,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) = _PracticeItemRevisionImpl;

  factory PracticeItemRevision.fromJson(
    Map<String, dynamic> jsonSerialization,
  ) {
    return PracticeItemRevision(
      id: jsonSerialization['id'] == null
          ? null
          : _isc.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      spaceId: jsonSerialization['spaceId'] as int?,
      itemId: _isc.UuidValueJsonExtension.fromJson(jsonSerialization['itemId']),
      item: jsonSerialization['item'] == null
          ? null
          : _it1aqsy8.Protocol().deserialize<_i3v3aoi8.PracticeItem>(
              jsonSerialization['item'],
            ),
      parents: _it1aqsy8.Protocol().deserialize<List<_isc.UuidValue>>(
        jsonSerialization['parents'],
      ),
      authorId: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['authorId'],
      ),
      keyId: jsonSerialization['keyId'] as String?,
      payload: _isc.ByteDataJsonExtension.fromJson(
        jsonSerialization['payload'],
      ),
      nonce: jsonSerialization['nonce'] == null
          ? null
          : _isc.ByteDataJsonExtension.fromJson(jsonSerialization['nonce']),
    );
  }

  static final t = PracticeItemRevisionTable();

  static const db = PracticeItemRevisionRepository._();

  @override
  _isc.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  _isc.UuidValue itemId;

  /// The item this is a version of; its revisions go with it.
  _i3v3aoi8.PracticeItem? item;

  /// The revisions this one replaces: none for an item's first, several when it
  /// resolves a conflict. Plain ids, since revisions can arrive in any order.
  List<_isc.UuidValue> parents;

  /// Who wrote it: the AuthUser's id (a synced table can't relate to the
  /// server-only AuthUser).
  _isc.UuidValue authorId;

  /// The key it is sealed with, its tree's (ADR 0019); null when readable.
  String? keyId;

  /// The content as UTF-8 JSON (ADR 0082, D12): an environment's {"schemaVersion",
  /// "title", "release", "cpus", "memoryMb", "diskGb", "cloudInit"}, a scenario's
  /// {"schemaVersion", "title", "task", "setup", "check", "hints", "solution"}; its
  /// sealed form where keyId names a key.
  _idt.ByteData payload;

  /// The encryption nonce; null when readable, like keyId.
  _idt.ByteData? nonce;

  @override
  _isd.Table<_isc.UuidValue?> get table => t;

  /// Returns a shallow copy of this [PracticeItemRevision]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  PracticeItemRevision copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    int? spaceId,
    _isc.UuidValue? itemId,
    _i3v3aoi8.PracticeItem? item = const _UndefinedPracticeItemRevision$item(),
    List<_isc.UuidValue>? parents,
    _isc.UuidValue? authorId,
    String? keyId,
    _idt.ByteData? payload,
    _idt.ByteData? nonce,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'PracticeItemRevision',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'itemId': itemId.toJson(),
      if (item != null) 'item': item?.toJson(),
      'parents': parents.toJson(valueToJson: (v) => v.toJson()),
      'authorId': authorId.toJson(),
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'PracticeItemRevision',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'itemId': itemId.toJson(),
      if (item != null) 'item': item?.toJsonForProtocol(),
      'parents': parents.toJson(valueToJson: (v) => v.toJson()),
      'authorId': authorId.toJson(),
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  static PracticeItemRevisionInclude include({
    _i3v3aoi8.PracticeItemInclude? item,
  }) {
    return PracticeItemRevisionInclude._(item: item);
  }

  static PracticeItemRevisionIncludeList includeList({
    _isd.WhereExpressionBuilder<PracticeItemRevisionTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<PracticeItemRevisionTable>? orderBy,
    _isd.OrderByListBuilder<PracticeItemRevisionTable>? orderByList,
    PracticeItemRevisionInclude? include,
  }) {
    return PracticeItemRevisionIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(PracticeItemRevision.t),
      orderByList: orderByList?.call(PracticeItemRevision.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedPracticeItemRevision$item extends _isc.UndefinedSentinel
    implements _i3v3aoi8.PracticeItem {
  const _UndefinedPracticeItemRevision$item();
}

class _PracticeItemRevisionImpl extends PracticeItemRevision {
  _PracticeItemRevisionImpl({
    _isc.UuidValue? id,
    int? spaceId,
    required _isc.UuidValue itemId,
    _i3v3aoi8.PracticeItem? item,
    required List<_isc.UuidValue> parents,
    required _isc.UuidValue authorId,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) : super._(
         id: id,
         spaceId: spaceId,
         itemId: itemId,
         item: item,
         parents: parents,
         authorId: authorId,
         keyId: keyId,
         payload: payload,
         nonce: nonce,
       );

  /// Returns a shallow copy of this [PracticeItemRevision]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  PracticeItemRevision copyWith({
    _isc.UuidValue? id = const _isc.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    _isc.UuidValue? itemId,
    _i3v3aoi8.PracticeItem? item = const _UndefinedPracticeItemRevision$item(),
    List<_isc.UuidValue>? parents,
    _isc.UuidValue? authorId,
    Object? keyId = _Undefined,
    _idt.ByteData? payload,
    Object? nonce = _Undefined,
  }) {
    return PracticeItemRevision(
      id: id is _isc.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      itemId: itemId ?? this.itemId,
      item: item is _isc.UndefinedSentinel ? this.item?.copyWith() : item,
      parents: parents ?? this.parents.map((e0) => e0).toList(),
      authorId: authorId ?? this.authorId,
      keyId: keyId is String? ? keyId : this.keyId,
      payload: payload ?? this.payload.clone(),
      nonce: nonce is _idt.ByteData? ? nonce : this.nonce?.clone(),
    );
  }
}

class PracticeItemRevisionUpdateTable
    extends _isd.UpdateTable<PracticeItemRevisionTable> {
  PracticeItemRevisionUpdateTable(super.table);

  _isd.ColumnValue<int, int> spaceId(int? value) => _isd.ColumnValue(
    table.spaceId,
    value,
  );

  _isd.ColumnValue<_isc.UuidValue, _isc.UuidValue> itemId(
    _isc.UuidValue value,
  ) => _isd.ColumnValue(
    table.itemId,
    value,
  );

  _isd.ColumnValue<List<_isc.UuidValue>, List<_isc.UuidValue>> parents(
    List<_isc.UuidValue> value,
  ) => _isd.ColumnValue(
    table.parents,
    value,
  );

  _isd.ColumnValue<_isc.UuidValue, _isc.UuidValue> authorId(
    _isc.UuidValue value,
  ) => _isd.ColumnValue(
    table.authorId,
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

class PracticeItemRevisionTable extends _isd.Table<_isc.UuidValue?> {
  PracticeItemRevisionTable({super.tableRelation})
    : super(tableName: 'practice_item_revision') {
    updateTable = PracticeItemRevisionUpdateTable(this);
    spaceId = _isd.ColumnInt(
      'spaceId',
      this,
    );
    itemId = _isd.ColumnUuid(
      'itemId',
      this,
    );
    parents = _isd.ColumnSerializable<List<_isc.UuidValue>>(
      'parents',
      this,
    );
    authorId = _isd.ColumnUuid(
      'authorId',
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

  late final PracticeItemRevisionUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _isd.ColumnInt spaceId;

  late final _isd.ColumnUuid itemId;

  /// The item this is a version of; its revisions go with it.
  _i3v3aoi8.PracticeItemTable? _item;

  /// The revisions this one replaces: none for an item's first, several when it
  /// resolves a conflict. Plain ids, since revisions can arrive in any order.
  late final _isd.ColumnSerializable<List<_isc.UuidValue>> parents;

  /// Who wrote it: the AuthUser's id (a synced table can't relate to the
  /// server-only AuthUser).
  late final _isd.ColumnUuid authorId;

  /// The key it is sealed with, its tree's (ADR 0019); null when readable.
  late final _isd.ColumnString keyId;

  /// The content as UTF-8 JSON (ADR 0082, D12): an environment's {"schemaVersion",
  /// "title", "release", "cpus", "memoryMb", "diskGb", "cloudInit"}, a scenario's
  /// {"schemaVersion", "title", "task", "setup", "check", "hints", "solution"}; its
  /// sealed form where keyId names a key.
  late final _isd.ColumnByteData payload;

  /// The encryption nonce; null when readable, like keyId.
  late final _isd.ColumnByteData nonce;

  _i3v3aoi8.PracticeItemTable get item {
    if (_item != null) return _item!;
    _item = _isd.createRelationTable(
      relationFieldName: 'item',
      field: PracticeItemRevision.t.itemId,
      foreignField: _i3v3aoi8.PracticeItem.t.id,
      tableRelation: tableRelation,
      createTable: (foreignTableRelation) =>
          _i3v3aoi8.PracticeItemTable(tableRelation: foreignTableRelation),
    );
    return _item!;
  }

  @override
  List<_isd.Column> get columns => [
    id,
    spaceId,
    itemId,
    parents,
    authorId,
    keyId,
    payload,
    nonce,
  ];

  @override
  _isd.Table? getRelationTable(String relationField) {
    if (relationField == 'item') {
      return item;
    }
    return null;
  }
}

class PracticeItemRevisionInclude extends _isd.IncludeObject {
  PracticeItemRevisionInclude._({_i3v3aoi8.PracticeItemInclude? item}) {
    _item = item;
  }

  _i3v3aoi8.PracticeItemInclude? _item;

  @override
  Map<String, _isd.Include?> get includes => {'item': _item};

  @override
  _isd.Table<_isc.UuidValue?> get table => PracticeItemRevision.t;
}

class PracticeItemRevisionIncludeList extends _isd.IncludeList {
  PracticeItemRevisionIncludeList._({
    _isd.WhereExpressionBuilder<PracticeItemRevisionTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(PracticeItemRevision.t);
  }

  @override
  Map<String, _isd.Include?> get includes => include?.includes ?? {};

  @override
  _isd.Table<_isc.UuidValue?> get table => PracticeItemRevision.t;
}

class PracticeItemRevisionRepository {
  const PracticeItemRevisionRepository._();

  final attachRow = const PracticeItemRevisionAttachRowRepository._();

  /// Returns a list of [PracticeItemRevision]s matching the given query parameters.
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
  Future<List<PracticeItemRevision>> find(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<PracticeItemRevisionTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<PracticeItemRevisionTable>? orderBy,
    _isd.OrderByListBuilder<PracticeItemRevisionTable>? orderByList,
    _isd.Transaction? transaction,
    PracticeItemRevisionInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<PracticeItemRevision>(
      where: where?.call(PracticeItemRevision.t),
      orderBy: orderBy?.call(PracticeItemRevision.t),
      orderByList: orderByList?.call(PracticeItemRevision.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [PracticeItemRevision]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `PracticeItemRevision.t`.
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
  _ida.Stream<List<PracticeItemRevision>> watch(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<PracticeItemRevisionTable>? where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<PracticeItemRevisionTable>? orderBy,
    _isd.OrderByListBuilder<PracticeItemRevisionTable>? orderByList,
    PracticeItemRevisionInclude? include,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_isd.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<PracticeItemRevision>(
      where: where?.call(PracticeItemRevision.t),
      orderBy: orderBy?.call(PracticeItemRevision.t),
      orderByList: orderByList?.call(PracticeItemRevision.t),
      limit: limit,
      offset: offset,
      include: include,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [PracticeItemRevision] matching the given query parameters.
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
  Future<PracticeItemRevision?> findFirstRow(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<PracticeItemRevisionTable>? where,
    int? offset,
    _isd.OrderByBuilder<PracticeItemRevisionTable>? orderBy,
    _isd.OrderByListBuilder<PracticeItemRevisionTable>? orderByList,
    _isd.Transaction? transaction,
    PracticeItemRevisionInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<PracticeItemRevision>(
      where: where?.call(PracticeItemRevision.t),
      orderBy: orderBy?.call(PracticeItemRevision.t),
      orderByList: orderByList?.call(PracticeItemRevision.t),
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [PracticeItemRevision] by its [id] or null if no such row exists.
  Future<PracticeItemRevision?> findById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    _isd.Transaction? transaction,
    PracticeItemRevisionInclude? include,
    _isd.LockMode? lockMode,
    _isd.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<PracticeItemRevision>(
      id,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [PracticeItemRevision]s in the list and returns the inserted rows.
  ///
  /// The returned [PracticeItemRevision]s will have their `id` fields set.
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
  Future<List<PracticeItemRevision>> insert(
    _isd.DatabaseSession session,
    List<PracticeItemRevision> rows, {
    _isd.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<PracticeItemRevision>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [PracticeItemRevision] and returns the inserted row.
  ///
  /// The returned [PracticeItemRevision] will have its `id` field set.
  Future<PracticeItemRevision> insertRow(
    _isd.DatabaseSession session,
    PracticeItemRevision row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.insertRow<PracticeItemRevision>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [PracticeItemRevision]s in the list and returns the resulting rows.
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
  /// The returned [PracticeItemRevision]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PracticeItemRevision>> upsert(
    _isd.DatabaseSession session,
    List<PracticeItemRevision> rows, {
    required _isd.ColumnSelections<PracticeItemRevisionTable> conflictColumns,
    _isd.ColumnSelections<PracticeItemRevisionTable>? updateColumns,
    _isd.WhereExpressionBuilder<PracticeItemRevisionTable>? updateWhere,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<PracticeItemRevision>(
      rows,
      conflictColumns: conflictColumns(PracticeItemRevision.t),
      updateColumns: updateColumns?.call(PracticeItemRevision.t),
      updateWhere: updateWhere?.call(PracticeItemRevision.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [PracticeItemRevision] and returns the resulting row.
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
  /// The returned [PracticeItemRevision] will have its `id` field set.
  Future<PracticeItemRevision?> upsertRow(
    _isd.DatabaseSession session,
    PracticeItemRevision row, {
    required _isd.ColumnSelections<PracticeItemRevisionTable> conflictColumns,
    _isd.ColumnSelections<PracticeItemRevisionTable>? updateColumns,
    _isd.WhereExpressionBuilder<PracticeItemRevisionTable>? updateWhere,
    _isd.Transaction? transaction,
  }) async {
    return session.db.upsertRow<PracticeItemRevision>(
      row,
      conflictColumns: conflictColumns(PracticeItemRevision.t),
      updateColumns: updateColumns?.call(PracticeItemRevision.t),
      updateWhere: updateWhere?.call(PracticeItemRevision.t),
      transaction: transaction,
    );
  }

  /// Updates all [PracticeItemRevision]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PracticeItemRevision>> update(
    _isd.DatabaseSession session,
    List<PracticeItemRevision> rows, {
    _isd.ColumnSelections<PracticeItemRevisionTable>? columns,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<PracticeItemRevision>(
      rows,
      columns: columns?.call(PracticeItemRevision.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [PracticeItemRevision]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<PracticeItemRevision> updateRow(
    _isd.DatabaseSession session,
    PracticeItemRevision row, {
    _isd.ColumnSelections<PracticeItemRevisionTable>? columns,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateRow<PracticeItemRevision>(
      row,
      columns: columns?.call(PracticeItemRevision.t),
      transaction: transaction,
    );
  }

  /// Updates a single [PracticeItemRevision] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<PracticeItemRevision?> updateById(
    _isd.DatabaseSession session,
    _isc.UuidValue id, {
    required _isd.ColumnValueListBuilder<PracticeItemRevisionUpdateTable>
    columnValues,
    _isd.Transaction? transaction,
  }) async {
    return session.db.updateById<PracticeItemRevision>(
      id,
      columnValues: columnValues(PracticeItemRevision.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [PracticeItemRevision]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PracticeItemRevision>> updateWhere(
    _isd.DatabaseSession session, {
    required _isd.ColumnValueListBuilder<PracticeItemRevisionUpdateTable>
    columnValues,
    required _isd.WhereExpressionBuilder<PracticeItemRevisionTable> where,
    int? limit,
    int? offset,
    _isd.OrderByBuilder<PracticeItemRevisionTable>? orderBy,
    _isd.OrderByListBuilder<PracticeItemRevisionTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<PracticeItemRevision>(
      columnValues: columnValues(PracticeItemRevision.t.updateTable),
      where: where(PracticeItemRevision.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(PracticeItemRevision.t),
      orderByList: orderByList?.call(PracticeItemRevision.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [PracticeItemRevision]s in the list and returns the deleted rows.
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
  Future<List<PracticeItemRevision>> delete(
    _isd.DatabaseSession session,
    List<PracticeItemRevision> rows, {
    _isd.OrderByBuilder<PracticeItemRevisionTable>? orderBy,
    _isd.OrderByListBuilder<PracticeItemRevisionTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<PracticeItemRevision>(
      rows,
      orderBy: orderBy?.call(PracticeItemRevision.t),
      orderByList: orderByList?.call(PracticeItemRevision.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [PracticeItemRevision].
  Future<PracticeItemRevision> deleteRow(
    _isd.DatabaseSession session,
    PracticeItemRevision row, {
    _isd.Transaction? transaction,
  }) async {
    return session.db.deleteRow<PracticeItemRevision>(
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
  Future<List<PracticeItemRevision>> deleteWhere(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<PracticeItemRevisionTable> where,
    _isd.OrderByBuilder<PracticeItemRevisionTable>? orderBy,
    _isd.OrderByListBuilder<PracticeItemRevisionTable>? orderByList,
    _isd.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<PracticeItemRevision>(
      where: where(PracticeItemRevision.t),
      orderBy: orderBy?.call(PracticeItemRevision.t),
      orderByList: orderByList?.call(PracticeItemRevision.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _isd.DatabaseSession session, {
    _isd.WhereExpressionBuilder<PracticeItemRevisionTable>? where,
    int? limit,
    _isd.Transaction? transaction,
  }) async {
    return session.db.count<PracticeItemRevision>(
      where: where?.call(PracticeItemRevision.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [PracticeItemRevision] rows matching the [where] expression.
  Future<void> lockRows(
    _isd.DatabaseSession session, {
    required _isd.WhereExpressionBuilder<PracticeItemRevisionTable> where,
    required _isd.LockMode lockMode,
    required _isd.Transaction transaction,
    _isd.LockBehavior lockBehavior = _isd.LockBehavior.wait,
  }) async {
    return session.db.lockRows<PracticeItemRevision>(
      where: where(PracticeItemRevision.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}

class PracticeItemRevisionAttachRowRepository {
  const PracticeItemRevisionAttachRowRepository._();

  /// Creates a relation between the given [PracticeItemRevision] and [PracticeItem]
  /// by setting the [PracticeItemRevision]'s foreign key `itemId` to refer to the [PracticeItem].
  Future<void> item(
    _isd.DatabaseSession session,
    PracticeItemRevision practiceItemRevision,
    _i3v3aoi8.PracticeItem item, {
    _isd.Transaction? transaction,
  }) async {
    if (practiceItemRevision.id == null) {
      throw ArgumentError.notNull('practiceItemRevision.id');
    }
    if (item.id == null) {
      throw ArgumentError.notNull('item.id');
    }

    var $practiceItemRevision = practiceItemRevision.copyWith(itemId: item.id);
    await session.db.updateRow<PracticeItemRevision>(
      $practiceItemRevision,
      columns: [PracticeItemRevision.t.itemId],
      transaction: transaction,
    );
  }
}
