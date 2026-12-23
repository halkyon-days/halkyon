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

import 'package:halkyone_halkyon_server/src/generated/protocol.dart'
    as _ig104ati;
import 'package:serverpod/serverpod.dart' as _is;

import '../studyset/studyset.dart' as _ie5k1jc2;

/// A studyset: the cards, notes and paths that belong together; what people study and
/// share. Synced between a person's devices; its space owns it, so it has no owner column.
///
/// Only the envelope is a column: the content (title, description, …) lives in the
/// payload, so a new content field changes the payload's schema version instead of this
/// synced table, and older app versions keep syncing (ADR 0002, rule 3).
abstract class Studyset
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  Studyset._({
    this.id,
    this.spaceId,
    this.parentId,
    this.parent,
    String? position,
    this.archivedAt,
    this.deletedAt,
    this.starredAt,
    this.updatedAt,
    this.keyId,
    required this.payload,
    this.nonce,
  }) : position = position ?? 'a0';

  factory Studyset({
    _is.UuidValue? id,
    int? spaceId,
    _is.UuidValue? parentId,
    _ie5k1jc2.Studyset? parent,
    String? position,
    DateTime? archivedAt,
    DateTime? deletedAt,
    DateTime? starredAt,
    DateTime? updatedAt,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) = _StudysetImpl;

  factory Studyset.fromJson(Map<String, dynamic> jsonSerialization) {
    return Studyset(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      spaceId: jsonSerialization['spaceId'] as int?,
      parentId: jsonSerialization['parentId'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['parentId']),
      parent: jsonSerialization['parent'] == null
          ? null
          : _ig104ati.Protocol().deserialize<_ie5k1jc2.Studyset>(
              jsonSerialization['parent'],
            ),
      position: jsonSerialization['position'] as String?,
      archivedAt: jsonSerialization['archivedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['archivedAt']),
      deletedAt: jsonSerialization['deletedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['deletedAt']),
      starredAt: jsonSerialization['starredAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['starredAt']),
      updatedAt: jsonSerialization['updatedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['updatedAt']),
      keyId: jsonSerialization['keyId'] as String?,
      payload: _is.ByteDataJsonExtension.fromJson(jsonSerialization['payload']),
      nonce: jsonSerialization['nonce'] == null
          ? null
          : _is.ByteDataJsonExtension.fromJson(jsonSerialization['nonce']),
    );
  }

  static final t = StudysetTable();

  static const db = StudysetRepository._();

  @override
  _is.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  _is.UuidValue? parentId;

  /// The studyset this one sits in; null at the top level (ADR 0004). A move is
  /// an update of this column, and the last writer wins. Two devices moving
  /// studysets into each other make a cycle, and a studyset whose parent is gone
  /// has none: the app shows both at the top level until someone moves them.
  _ie5k1jc2.Studyset? parent;

  /// Where the studyset stands among its siblings: a fractional index, like a
  /// card's (ADR 0003). Studysets from before the tree all start at 'a0'; ties
  /// sort by id.
  String position;

  /// When the person archived it (ADR 0004); null while active. An archived
  /// studyset rests in its own section and is left out of studying, together with
  /// everything below it. A column of its own, not part of the payload, so that
  /// archiving on one device and editing on another don't overwrite each other.
  DateTime? archivedAt;

  /// When the person deleted it (decided 2026-10-12); null while it isn't. A
  /// deleted studyset waits in the library's Recently deleted for 14 days,
  /// together with everything below it, out of every list and of studying, and
  /// can be restored until then; after that the person's devices delete it for
  /// good, its content blanked first (ADR 0002, rule 2). A column of its own,
  /// like archivedAt, so that deleting on one device and editing on another
  /// don't overwrite each other.
  DateTime? deletedAt;

  /// When the person starred it, to keep it at the top of the library; null when
  /// not starred. A column of its own, like archivedAt.
  DateTime? starredAt;

  /// When the studyset itself last changed (its content, place, star or archive
  /// date), set by the device making the change, with it; the last writer wins.
  /// Null for studysets from before this column. The library lists the most
  /// recently changed first (decided 2026-10-01).
  DateTime? updatedAt;

  /// The encryption key's id; always null, since content isn't end-to-end encrypted
  /// (ADR 0002). Kept so opt-in encryption of single studysets stays possible.
  String? keyId;

  /// The content as UTF-8 JSON: {"schemaVersion", "title", "description", …}; the
  /// app's studyset_payload.dart describes each schema.
  _idt.ByteData payload;

  /// The encryption nonce; always null, like keyId.
  _idt.ByteData? nonce;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [Studyset]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  Studyset copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    int? spaceId,
    _is.UuidValue? parentId = const _is.$UndefinedUuidValue(),
    _ie5k1jc2.Studyset? parent = const _UndefinedStudyset$parent(),
    String? position,
    DateTime? archivedAt = const _is.$UndefinedDateTime(),
    DateTime? deletedAt = const _is.$UndefinedDateTime(),
    DateTime? starredAt = const _is.$UndefinedDateTime(),
    DateTime? updatedAt = const _is.$UndefinedDateTime(),
    String? keyId,
    _idt.ByteData? payload,
    _idt.ByteData? nonce,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'Studyset',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      if (parentId != null) 'parentId': parentId?.toJson(),
      if (parent != null) 'parent': parent?.toJson(),
      'position': position,
      if (archivedAt != null) 'archivedAt': archivedAt?.toJson(),
      if (deletedAt != null) 'deletedAt': deletedAt?.toJson(),
      if (starredAt != null) 'starredAt': starredAt?.toJson(),
      if (updatedAt != null) 'updatedAt': updatedAt?.toJson(),
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'Studyset',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      if (parentId != null) 'parentId': parentId?.toJson(),
      if (parent != null) 'parent': parent?.toJsonForProtocol(),
      'position': position,
      if (archivedAt != null) 'archivedAt': archivedAt?.toJson(),
      if (deletedAt != null) 'deletedAt': deletedAt?.toJson(),
      if (starredAt != null) 'starredAt': starredAt?.toJson(),
      if (updatedAt != null) 'updatedAt': updatedAt?.toJson(),
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  static StudysetInclude include({_ie5k1jc2.StudysetInclude? parent}) {
    return StudysetInclude._(parent: parent);
  }

  static StudysetIncludeList includeList({
    _is.WhereExpressionBuilder<StudysetTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<StudysetTable>? orderBy,
    _is.OrderByListBuilder<StudysetTable>? orderByList,
    StudysetInclude? include,
  }) {
    return StudysetIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Studyset.t),
      orderByList: orderByList?.call(Studyset.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedStudyset$parent extends _is.UndefinedSentinel
    implements _ie5k1jc2.Studyset {
  const _UndefinedStudyset$parent();
}

class _StudysetImpl extends Studyset {
  _StudysetImpl({
    _is.UuidValue? id,
    int? spaceId,
    _is.UuidValue? parentId,
    _ie5k1jc2.Studyset? parent,
    String? position,
    DateTime? archivedAt,
    DateTime? deletedAt,
    DateTime? starredAt,
    DateTime? updatedAt,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) : super._(
         id: id,
         spaceId: spaceId,
         parentId: parentId,
         parent: parent,
         position: position,
         archivedAt: archivedAt,
         deletedAt: deletedAt,
         starredAt: starredAt,
         updatedAt: updatedAt,
         keyId: keyId,
         payload: payload,
         nonce: nonce,
       );

  /// Returns a shallow copy of this [Studyset]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  Studyset copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    _is.UuidValue? parentId = const _is.$UndefinedUuidValue(),
    _ie5k1jc2.Studyset? parent = const _UndefinedStudyset$parent(),
    String? position,
    DateTime? archivedAt = const _is.$UndefinedDateTime(),
    DateTime? deletedAt = const _is.$UndefinedDateTime(),
    DateTime? starredAt = const _is.$UndefinedDateTime(),
    DateTime? updatedAt = const _is.$UndefinedDateTime(),
    Object? keyId = _Undefined,
    _idt.ByteData? payload,
    Object? nonce = _Undefined,
  }) {
    return Studyset(
      id: id is _is.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      parentId: parentId is _is.UndefinedSentinel ? this.parentId : parentId,
      parent: parent is _is.UndefinedSentinel
          ? this.parent?.copyWith()
          : parent,
      position: position ?? this.position,
      archivedAt: archivedAt is _is.UndefinedSentinel
          ? this.archivedAt
          : archivedAt,
      deletedAt: deletedAt is _is.UndefinedSentinel
          ? this.deletedAt
          : deletedAt,
      starredAt: starredAt is _is.UndefinedSentinel
          ? this.starredAt
          : starredAt,
      updatedAt: updatedAt is _is.UndefinedSentinel
          ? this.updatedAt
          : updatedAt,
      keyId: keyId is String? ? keyId : this.keyId,
      payload: payload ?? this.payload.clone(),
      nonce: nonce is _idt.ByteData? ? nonce : this.nonce?.clone(),
    );
  }
}

class StudysetUpdateTable extends _is.UpdateTable<StudysetTable> {
  StudysetUpdateTable(super.table);

  _is.ColumnValue<int, int> spaceId(int? value) => _is.ColumnValue(
    table.spaceId,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> parentId(
    _is.UuidValue? value,
  ) => _is.ColumnValue(
    table.parentId,
    value,
  );

  _is.ColumnValue<String, String> position(String value) => _is.ColumnValue(
    table.position,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> archivedAt(DateTime? value) =>
      _is.ColumnValue(
        table.archivedAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> deletedAt(DateTime? value) =>
      _is.ColumnValue(
        table.deletedAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> starredAt(DateTime? value) =>
      _is.ColumnValue(
        table.starredAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> updatedAt(DateTime? value) =>
      _is.ColumnValue(
        table.updatedAt,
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

class StudysetTable extends _is.Table<_is.UuidValue?> {
  StudysetTable({super.tableRelation}) : super(tableName: 'studyset') {
    updateTable = StudysetUpdateTable(this);
    spaceId = _is.ColumnInt(
      'spaceId',
      this,
    );
    parentId = _is.ColumnUuid(
      'parentId',
      this,
    );
    position = _is.ColumnString(
      'position',
      this,
      hasDefault: true,
    );
    archivedAt = _is.ColumnDateTime(
      'archivedAt',
      this,
    );
    deletedAt = _is.ColumnDateTime(
      'deletedAt',
      this,
    );
    starredAt = _is.ColumnDateTime(
      'starredAt',
      this,
    );
    updatedAt = _is.ColumnDateTime(
      'updatedAt',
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

  late final StudysetUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _is.ColumnInt spaceId;

  late final _is.ColumnUuid parentId;

  /// The studyset this one sits in; null at the top level (ADR 0004). A move is
  /// an update of this column, and the last writer wins. Two devices moving
  /// studysets into each other make a cycle, and a studyset whose parent is gone
  /// has none: the app shows both at the top level until someone moves them.
  _ie5k1jc2.StudysetTable? _parent;

  /// Where the studyset stands among its siblings: a fractional index, like a
  /// card's (ADR 0003). Studysets from before the tree all start at 'a0'; ties
  /// sort by id.
  late final _is.ColumnString position;

  /// When the person archived it (ADR 0004); null while active. An archived
  /// studyset rests in its own section and is left out of studying, together with
  /// everything below it. A column of its own, not part of the payload, so that
  /// archiving on one device and editing on another don't overwrite each other.
  late final _is.ColumnDateTime archivedAt;

  /// When the person deleted it (decided 2026-10-12); null while it isn't. A
  /// deleted studyset waits in the library's Recently deleted for 14 days,
  /// together with everything below it, out of every list and of studying, and
  /// can be restored until then; after that the person's devices delete it for
  /// good, its content blanked first (ADR 0002, rule 2). A column of its own,
  /// like archivedAt, so that deleting on one device and editing on another
  /// don't overwrite each other.
  late final _is.ColumnDateTime deletedAt;

  /// When the person starred it, to keep it at the top of the library; null when
  /// not starred. A column of its own, like archivedAt.
  late final _is.ColumnDateTime starredAt;

  /// When the studyset itself last changed (its content, place, star or archive
  /// date), set by the device making the change, with it; the last writer wins.
  /// Null for studysets from before this column. The library lists the most
  /// recently changed first (decided 2026-10-01).
  late final _is.ColumnDateTime updatedAt;

  /// The encryption key's id; always null, since content isn't end-to-end encrypted
  /// (ADR 0002). Kept so opt-in encryption of single studysets stays possible.
  late final _is.ColumnString keyId;

  /// The content as UTF-8 JSON: {"schemaVersion", "title", "description", …}; the
  /// app's studyset_payload.dart describes each schema.
  late final _is.ColumnByteData payload;

  /// The encryption nonce; always null, like keyId.
  late final _is.ColumnByteData nonce;

  _ie5k1jc2.StudysetTable get parent {
    if (_parent != null) return _parent!;
    _parent = _is.createRelationTable(
      relationFieldName: 'parent',
      field: Studyset.t.parentId,
      foreignField: _ie5k1jc2.Studyset.t.id,
      tableRelation: tableRelation,
      createTable: (foreignTableRelation) =>
          _ie5k1jc2.StudysetTable(tableRelation: foreignTableRelation),
    );
    return _parent!;
  }

  @override
  List<_is.Column> get columns => [
    id,
    spaceId,
    parentId,
    position,
    archivedAt,
    deletedAt,
    starredAt,
    updatedAt,
    keyId,
    payload,
    nonce,
  ];

  @override
  _is.Table? getRelationTable(String relationField) {
    if (relationField == 'parent') {
      return parent;
    }
    return null;
  }
}

class StudysetInclude extends _is.IncludeObject {
  StudysetInclude._({_ie5k1jc2.StudysetInclude? parent}) {
    _parent = parent;
  }

  _ie5k1jc2.StudysetInclude? _parent;

  @override
  Map<String, _is.Include?> get includes => {'parent': _parent};

  @override
  _is.Table<_is.UuidValue?> get table => Studyset.t;
}

class StudysetIncludeList extends _is.IncludeList {
  StudysetIncludeList._({
    _is.WhereExpressionBuilder<StudysetTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(Studyset.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => Studyset.t;
}

class StudysetRepository {
  const StudysetRepository._();

  final attachRow = const StudysetAttachRowRepository._();

  final detachRow = const StudysetDetachRowRepository._();

  /// Returns a list of [Studyset]s matching the given query parameters.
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
  Future<List<Studyset>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<StudysetTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<StudysetTable>? orderBy,
    _is.OrderByListBuilder<StudysetTable>? orderByList,
    _is.Transaction? transaction,
    StudysetInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<Studyset>(
      where: where?.call(Studyset.t),
      orderBy: orderBy?.call(Studyset.t),
      orderByList: orderByList?.call(Studyset.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [Studyset]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `Studyset.t`.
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
  _ida.Stream<List<Studyset>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<StudysetTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<StudysetTable>? orderBy,
    _is.OrderByListBuilder<StudysetTable>? orderByList,
    StudysetInclude? include,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<Studyset>(
      where: where?.call(Studyset.t),
      orderBy: orderBy?.call(Studyset.t),
      orderByList: orderByList?.call(Studyset.t),
      limit: limit,
      offset: offset,
      include: include,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [Studyset] matching the given query parameters.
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
  Future<Studyset?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<StudysetTable>? where,
    int? offset,
    _is.OrderByBuilder<StudysetTable>? orderBy,
    _is.OrderByListBuilder<StudysetTable>? orderByList,
    _is.Transaction? transaction,
    StudysetInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<Studyset>(
      where: where?.call(Studyset.t),
      orderBy: orderBy?.call(Studyset.t),
      orderByList: orderByList?.call(Studyset.t),
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [Studyset] by its [id] or null if no such row exists.
  Future<Studyset?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    StudysetInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<Studyset>(
      id,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [Studyset]s in the list and returns the inserted rows.
  ///
  /// The returned [Studyset]s will have their `id` fields set.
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
  Future<List<Studyset>> insert(
    _is.DatabaseSession session,
    List<Studyset> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<Studyset>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [Studyset] and returns the inserted row.
  ///
  /// The returned [Studyset] will have its `id` field set.
  Future<Studyset> insertRow(
    _is.DatabaseSession session,
    Studyset row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<Studyset>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [Studyset]s in the list and returns the resulting rows.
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
  /// The returned [Studyset]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Studyset>> upsert(
    _is.DatabaseSession session,
    List<Studyset> rows, {
    required _is.ColumnSelections<StudysetTable> conflictColumns,
    _is.ColumnSelections<StudysetTable>? updateColumns,
    _is.WhereExpressionBuilder<StudysetTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<Studyset>(
      rows,
      conflictColumns: conflictColumns(Studyset.t),
      updateColumns: updateColumns?.call(Studyset.t),
      updateWhere: updateWhere?.call(Studyset.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [Studyset] and returns the resulting row.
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
  /// The returned [Studyset] will have its `id` field set.
  Future<Studyset?> upsertRow(
    _is.DatabaseSession session,
    Studyset row, {
    required _is.ColumnSelections<StudysetTable> conflictColumns,
    _is.ColumnSelections<StudysetTable>? updateColumns,
    _is.WhereExpressionBuilder<StudysetTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<Studyset>(
      row,
      conflictColumns: conflictColumns(Studyset.t),
      updateColumns: updateColumns?.call(Studyset.t),
      updateWhere: updateWhere?.call(Studyset.t),
      transaction: transaction,
    );
  }

  /// Updates all [Studyset]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Studyset>> update(
    _is.DatabaseSession session,
    List<Studyset> rows, {
    _is.ColumnSelections<StudysetTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<Studyset>(
      rows,
      columns: columns?.call(Studyset.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [Studyset]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<Studyset> updateRow(
    _is.DatabaseSession session,
    Studyset row, {
    _is.ColumnSelections<StudysetTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<Studyset>(
      row,
      columns: columns?.call(Studyset.t),
      transaction: transaction,
    );
  }

  /// Updates a single [Studyset] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<Studyset?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<StudysetUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<Studyset>(
      id,
      columnValues: columnValues(Studyset.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [Studyset]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<Studyset>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<StudysetUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<StudysetTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<StudysetTable>? orderBy,
    _is.OrderByListBuilder<StudysetTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<Studyset>(
      columnValues: columnValues(Studyset.t.updateTable),
      where: where(Studyset.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(Studyset.t),
      orderByList: orderByList?.call(Studyset.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [Studyset]s in the list and returns the deleted rows.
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
  Future<List<Studyset>> delete(
    _is.DatabaseSession session,
    List<Studyset> rows, {
    _is.OrderByBuilder<StudysetTable>? orderBy,
    _is.OrderByListBuilder<StudysetTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<Studyset>(
      rows,
      orderBy: orderBy?.call(Studyset.t),
      orderByList: orderByList?.call(Studyset.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [Studyset].
  Future<Studyset> deleteRow(
    _is.DatabaseSession session,
    Studyset row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<Studyset>(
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
  Future<List<Studyset>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<StudysetTable> where,
    _is.OrderByBuilder<StudysetTable>? orderBy,
    _is.OrderByListBuilder<StudysetTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<Studyset>(
      where: where(Studyset.t),
      orderBy: orderBy?.call(Studyset.t),
      orderByList: orderByList?.call(Studyset.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<StudysetTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<Studyset>(
      where: where?.call(Studyset.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [Studyset] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<StudysetTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<Studyset>(
      where: where(Studyset.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}

class StudysetAttachRowRepository {
  const StudysetAttachRowRepository._();

  /// Creates a relation between the given [Studyset] and [Studyset]
  /// by setting the [Studyset]'s foreign key `parentId` to refer to the [Studyset].
  Future<void> parent(
    _is.DatabaseSession session,
    Studyset studyset,
    _ie5k1jc2.Studyset parent, {
    _is.Transaction? transaction,
  }) async {
    if (studyset.id == null) {
      throw ArgumentError.notNull('studyset.id');
    }
    if (parent.id == null) {
      throw ArgumentError.notNull('parent.id');
    }

    var $studyset = studyset.copyWith(parentId: parent.id);
    await session.db.updateRow<Studyset>(
      $studyset,
      columns: [Studyset.t.parentId],
      transaction: transaction,
    );
  }
}

class StudysetDetachRowRepository {
  const StudysetDetachRowRepository._();

  /// Detaches the relation between this [Studyset] and the [Studyset] set in `parent`
  /// by setting the [Studyset]'s foreign key `parentId` to `null`.
  ///
  /// This removes the association between the two models without deleting
  /// the related record.
  Future<void> parent(
    _is.DatabaseSession session,
    Studyset studyset, {
    _is.Transaction? transaction,
  }) async {
    if (studyset.id == null) {
      throw ArgumentError.notNull('studyset.id');
    }

    var $studyset = studyset.copyWith(parentId: null);
    await session.db.updateRow<Studyset>(
      $studyset,
      columns: [Studyset.t.parentId],
      transaction: transaction,
    );
  }
}
