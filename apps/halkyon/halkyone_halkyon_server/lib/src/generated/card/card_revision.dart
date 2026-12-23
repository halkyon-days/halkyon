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

import '../card/card.dart' as _i4926i81;

/// One version of a card's content, never changed once written (ADR 0001,
/// rule 2): editing appends a revision whose parents are the versions it
/// replaces, and a card's current versions are the revisions no other
/// replaces. Deleting a card blanks every revision's payload first (ADR 0002,
/// rule 2).
abstract class CardRevision
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  CardRevision._({
    this.id,
    this.spaceId,
    required this.cardId,
    this.card,
    required this.parents,
    required this.authorId,
    this.reportId,
    this.keyId,
    required this.payload,
    this.nonce,
  });

  factory CardRevision({
    _is.UuidValue? id,
    int? spaceId,
    required _is.UuidValue cardId,
    _i4926i81.Card? card,
    required List<_is.UuidValue> parents,
    required _is.UuidValue authorId,
    _is.UuidValue? reportId,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) = _CardRevisionImpl;

  factory CardRevision.fromJson(Map<String, dynamic> jsonSerialization) {
    return CardRevision(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      spaceId: jsonSerialization['spaceId'] as int?,
      cardId: _is.UuidValueJsonExtension.fromJson(jsonSerialization['cardId']),
      card: jsonSerialization['card'] == null
          ? null
          : _ig104ati.Protocol().deserialize<_i4926i81.Card>(
              jsonSerialization['card'],
            ),
      parents: _ig104ati.Protocol().deserialize<List<_is.UuidValue>>(
        jsonSerialization['parents'],
      ),
      authorId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authorId'],
      ),
      reportId: jsonSerialization['reportId'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['reportId']),
      keyId: jsonSerialization['keyId'] as String?,
      payload: _is.ByteDataJsonExtension.fromJson(jsonSerialization['payload']),
      nonce: jsonSerialization['nonce'] == null
          ? null
          : _is.ByteDataJsonExtension.fromJson(jsonSerialization['nonce']),
    );
  }

  static final t = CardRevisionTable();

  static const db = CardRevisionRepository._();

  @override
  _is.UuidValue? id;

  /// The space owning this row. Maintained by the sync engine.
  int? spaceId;

  _is.UuidValue cardId;

  /// The card this is a version of; its revisions go with it.
  _i4926i81.Card? card;

  /// The revisions this one replaces: none for a card's first, several when it
  /// resolves a conflict (decided 2026-09-30). Plain ids, since revisions can
  /// arrive in any order.
  List<_is.UuidValue> parents;

  /// Who wrote it: the AuthUser's id (a synced table can't relate to the
  /// server-only AuthUser).
  _is.UuidValue authorId;

  /// The report this revision answers, once reports exist; null otherwise.
  _is.UuidValue? reportId;

  /// The encryption key's id; always null (ADR 0002, rule 6).
  String? keyId;

  /// The content as UTF-8 JSON: {"schemaVersion", "front", "back"}.
  _idt.ByteData payload;

  /// The encryption nonce; always null, like keyId.
  _idt.ByteData? nonce;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [CardRevision]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  CardRevision copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    int? spaceId,
    _is.UuidValue? cardId,
    _i4926i81.Card? card = const _UndefinedCardRevision$card(),
    List<_is.UuidValue>? parents,
    _is.UuidValue? authorId,
    _is.UuidValue? reportId = const _is.$UndefinedUuidValue(),
    String? keyId,
    _idt.ByteData? payload,
    _idt.ByteData? nonce,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'CardRevision',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'cardId': cardId.toJson(),
      if (card != null) 'card': card?.toJson(),
      'parents': parents.toJson(valueToJson: (v) => v.toJson()),
      'authorId': authorId.toJson(),
      if (reportId != null) 'reportId': reportId?.toJson(),
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'CardRevision',
      if (id != null) 'id': id?.toJson(),
      if (spaceId != null) 'spaceId': spaceId,
      'cardId': cardId.toJson(),
      if (card != null) 'card': card?.toJsonForProtocol(),
      'parents': parents.toJson(valueToJson: (v) => v.toJson()),
      'authorId': authorId.toJson(),
      if (reportId != null) 'reportId': reportId?.toJson(),
      if (keyId != null) 'keyId': keyId,
      'payload': payload.toJson(),
      if (nonce != null) 'nonce': nonce?.toJson(),
    };
  }

  static CardRevisionInclude include({_i4926i81.CardInclude? card}) {
    return CardRevisionInclude._(card: card);
  }

  static CardRevisionIncludeList includeList({
    _is.WhereExpressionBuilder<CardRevisionTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CardRevisionTable>? orderBy,
    _is.OrderByListBuilder<CardRevisionTable>? orderByList,
    CardRevisionInclude? include,
  }) {
    return CardRevisionIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(CardRevision.t),
      orderByList: orderByList?.call(CardRevision.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedCardRevision$card extends _is.UndefinedSentinel
    implements _i4926i81.Card {
  const _UndefinedCardRevision$card();
}

class _CardRevisionImpl extends CardRevision {
  _CardRevisionImpl({
    _is.UuidValue? id,
    int? spaceId,
    required _is.UuidValue cardId,
    _i4926i81.Card? card,
    required List<_is.UuidValue> parents,
    required _is.UuidValue authorId,
    _is.UuidValue? reportId,
    String? keyId,
    required _idt.ByteData payload,
    _idt.ByteData? nonce,
  }) : super._(
         id: id,
         spaceId: spaceId,
         cardId: cardId,
         card: card,
         parents: parents,
         authorId: authorId,
         reportId: reportId,
         keyId: keyId,
         payload: payload,
         nonce: nonce,
       );

  /// Returns a shallow copy of this [CardRevision]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  CardRevision copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    Object? spaceId = _Undefined,
    _is.UuidValue? cardId,
    _i4926i81.Card? card = const _UndefinedCardRevision$card(),
    List<_is.UuidValue>? parents,
    _is.UuidValue? authorId,
    _is.UuidValue? reportId = const _is.$UndefinedUuidValue(),
    Object? keyId = _Undefined,
    _idt.ByteData? payload,
    Object? nonce = _Undefined,
  }) {
    return CardRevision(
      id: id is _is.UndefinedSentinel ? this.id : id,
      spaceId: spaceId is int? ? spaceId : this.spaceId,
      cardId: cardId ?? this.cardId,
      card: card is _is.UndefinedSentinel ? this.card?.copyWith() : card,
      parents: parents ?? this.parents.map((e0) => e0).toList(),
      authorId: authorId ?? this.authorId,
      reportId: reportId is _is.UndefinedSentinel ? this.reportId : reportId,
      keyId: keyId is String? ? keyId : this.keyId,
      payload: payload ?? this.payload.clone(),
      nonce: nonce is _idt.ByteData? ? nonce : this.nonce?.clone(),
    );
  }
}

class CardRevisionUpdateTable extends _is.UpdateTable<CardRevisionTable> {
  CardRevisionUpdateTable(super.table);

  _is.ColumnValue<int, int> spaceId(int? value) => _is.ColumnValue(
    table.spaceId,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> cardId(_is.UuidValue value) =>
      _is.ColumnValue(
        table.cardId,
        value,
      );

  _is.ColumnValue<List<_is.UuidValue>, List<_is.UuidValue>> parents(
    List<_is.UuidValue> value,
  ) => _is.ColumnValue(
    table.parents,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authorId(_is.UuidValue value) =>
      _is.ColumnValue(
        table.authorId,
        value,
      );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> reportId(
    _is.UuidValue? value,
  ) => _is.ColumnValue(
    table.reportId,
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

class CardRevisionTable extends _is.Table<_is.UuidValue?> {
  CardRevisionTable({super.tableRelation}) : super(tableName: 'card_revision') {
    updateTable = CardRevisionUpdateTable(this);
    spaceId = _is.ColumnInt(
      'spaceId',
      this,
    );
    cardId = _is.ColumnUuid(
      'cardId',
      this,
    );
    parents = _is.ColumnSerializable<List<_is.UuidValue>>(
      'parents',
      this,
    );
    authorId = _is.ColumnUuid(
      'authorId',
      this,
    );
    reportId = _is.ColumnUuid(
      'reportId',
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

  late final CardRevisionUpdateTable updateTable;

  /// The space owning this row. Maintained by the sync engine.
  late final _is.ColumnInt spaceId;

  late final _is.ColumnUuid cardId;

  /// The card this is a version of; its revisions go with it.
  _i4926i81.CardTable? _card;

  /// The revisions this one replaces: none for a card's first, several when it
  /// resolves a conflict (decided 2026-09-30). Plain ids, since revisions can
  /// arrive in any order.
  late final _is.ColumnSerializable<List<_is.UuidValue>> parents;

  /// Who wrote it: the AuthUser's id (a synced table can't relate to the
  /// server-only AuthUser).
  late final _is.ColumnUuid authorId;

  /// The report this revision answers, once reports exist; null otherwise.
  late final _is.ColumnUuid reportId;

  /// The encryption key's id; always null (ADR 0002, rule 6).
  late final _is.ColumnString keyId;

  /// The content as UTF-8 JSON: {"schemaVersion", "front", "back"}.
  late final _is.ColumnByteData payload;

  /// The encryption nonce; always null, like keyId.
  late final _is.ColumnByteData nonce;

  _i4926i81.CardTable get card {
    if (_card != null) return _card!;
    _card = _is.createRelationTable(
      relationFieldName: 'card',
      field: CardRevision.t.cardId,
      foreignField: _i4926i81.Card.t.id,
      tableRelation: tableRelation,
      createTable: (foreignTableRelation) =>
          _i4926i81.CardTable(tableRelation: foreignTableRelation),
    );
    return _card!;
  }

  @override
  List<_is.Column> get columns => [
    id,
    spaceId,
    cardId,
    parents,
    authorId,
    reportId,
    keyId,
    payload,
    nonce,
  ];

  @override
  _is.Table? getRelationTable(String relationField) {
    if (relationField == 'card') {
      return card;
    }
    return null;
  }
}

class CardRevisionInclude extends _is.IncludeObject {
  CardRevisionInclude._({_i4926i81.CardInclude? card}) {
    _card = card;
  }

  _i4926i81.CardInclude? _card;

  @override
  Map<String, _is.Include?> get includes => {'card': _card};

  @override
  _is.Table<_is.UuidValue?> get table => CardRevision.t;
}

class CardRevisionIncludeList extends _is.IncludeList {
  CardRevisionIncludeList._({
    _is.WhereExpressionBuilder<CardRevisionTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(CardRevision.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => CardRevision.t;
}

class CardRevisionRepository {
  const CardRevisionRepository._();

  final attachRow = const CardRevisionAttachRowRepository._();

  /// Returns a list of [CardRevision]s matching the given query parameters.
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
  Future<List<CardRevision>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CardRevisionTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CardRevisionTable>? orderBy,
    _is.OrderByListBuilder<CardRevisionTable>? orderByList,
    _is.Transaction? transaction,
    CardRevisionInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<CardRevision>(
      where: where?.call(CardRevision.t),
      orderBy: orderBy?.call(CardRevision.t),
      orderByList: orderByList?.call(CardRevision.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [CardRevision]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `CardRevision.t`.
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
  _ida.Stream<List<CardRevision>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CardRevisionTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CardRevisionTable>? orderBy,
    _is.OrderByListBuilder<CardRevisionTable>? orderByList,
    CardRevisionInclude? include,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<CardRevision>(
      where: where?.call(CardRevision.t),
      orderBy: orderBy?.call(CardRevision.t),
      orderByList: orderByList?.call(CardRevision.t),
      limit: limit,
      offset: offset,
      include: include,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [CardRevision] matching the given query parameters.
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
  Future<CardRevision?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CardRevisionTable>? where,
    int? offset,
    _is.OrderByBuilder<CardRevisionTable>? orderBy,
    _is.OrderByListBuilder<CardRevisionTable>? orderByList,
    _is.Transaction? transaction,
    CardRevisionInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<CardRevision>(
      where: where?.call(CardRevision.t),
      orderBy: orderBy?.call(CardRevision.t),
      orderByList: orderByList?.call(CardRevision.t),
      offset: offset,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [CardRevision] by its [id] or null if no such row exists.
  Future<CardRevision?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    CardRevisionInclude? include,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<CardRevision>(
      id,
      transaction: transaction,
      include: include,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [CardRevision]s in the list and returns the inserted rows.
  ///
  /// The returned [CardRevision]s will have their `id` fields set.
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
  Future<List<CardRevision>> insert(
    _is.DatabaseSession session,
    List<CardRevision> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<CardRevision>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [CardRevision] and returns the inserted row.
  ///
  /// The returned [CardRevision] will have its `id` field set.
  Future<CardRevision> insertRow(
    _is.DatabaseSession session,
    CardRevision row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<CardRevision>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [CardRevision]s in the list and returns the resulting rows.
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
  /// The returned [CardRevision]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CardRevision>> upsert(
    _is.DatabaseSession session,
    List<CardRevision> rows, {
    required _is.ColumnSelections<CardRevisionTable> conflictColumns,
    _is.ColumnSelections<CardRevisionTable>? updateColumns,
    _is.WhereExpressionBuilder<CardRevisionTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<CardRevision>(
      rows,
      conflictColumns: conflictColumns(CardRevision.t),
      updateColumns: updateColumns?.call(CardRevision.t),
      updateWhere: updateWhere?.call(CardRevision.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [CardRevision] and returns the resulting row.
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
  /// The returned [CardRevision] will have its `id` field set.
  Future<CardRevision?> upsertRow(
    _is.DatabaseSession session,
    CardRevision row, {
    required _is.ColumnSelections<CardRevisionTable> conflictColumns,
    _is.ColumnSelections<CardRevisionTable>? updateColumns,
    _is.WhereExpressionBuilder<CardRevisionTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<CardRevision>(
      row,
      conflictColumns: conflictColumns(CardRevision.t),
      updateColumns: updateColumns?.call(CardRevision.t),
      updateWhere: updateWhere?.call(CardRevision.t),
      transaction: transaction,
    );
  }

  /// Updates all [CardRevision]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CardRevision>> update(
    _is.DatabaseSession session,
    List<CardRevision> rows, {
    _is.ColumnSelections<CardRevisionTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<CardRevision>(
      rows,
      columns: columns?.call(CardRevision.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [CardRevision]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<CardRevision> updateRow(
    _is.DatabaseSession session,
    CardRevision row, {
    _is.ColumnSelections<CardRevisionTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<CardRevision>(
      row,
      columns: columns?.call(CardRevision.t),
      transaction: transaction,
    );
  }

  /// Updates a single [CardRevision] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<CardRevision?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<CardRevisionUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<CardRevision>(
      id,
      columnValues: columnValues(CardRevision.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [CardRevision]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<CardRevision>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<CardRevisionUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<CardRevisionTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<CardRevisionTable>? orderBy,
    _is.OrderByListBuilder<CardRevisionTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<CardRevision>(
      columnValues: columnValues(CardRevision.t.updateTable),
      where: where(CardRevision.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(CardRevision.t),
      orderByList: orderByList?.call(CardRevision.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [CardRevision]s in the list and returns the deleted rows.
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
  Future<List<CardRevision>> delete(
    _is.DatabaseSession session,
    List<CardRevision> rows, {
    _is.OrderByBuilder<CardRevisionTable>? orderBy,
    _is.OrderByListBuilder<CardRevisionTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<CardRevision>(
      rows,
      orderBy: orderBy?.call(CardRevision.t),
      orderByList: orderByList?.call(CardRevision.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [CardRevision].
  Future<CardRevision> deleteRow(
    _is.DatabaseSession session,
    CardRevision row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<CardRevision>(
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
  Future<List<CardRevision>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<CardRevisionTable> where,
    _is.OrderByBuilder<CardRevisionTable>? orderBy,
    _is.OrderByListBuilder<CardRevisionTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<CardRevision>(
      where: where(CardRevision.t),
      orderBy: orderBy?.call(CardRevision.t),
      orderByList: orderByList?.call(CardRevision.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<CardRevisionTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<CardRevision>(
      where: where?.call(CardRevision.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [CardRevision] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<CardRevisionTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<CardRevision>(
      where: where(CardRevision.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}

class CardRevisionAttachRowRepository {
  const CardRevisionAttachRowRepository._();

  /// Creates a relation between the given [CardRevision] and [Card]
  /// by setting the [CardRevision]'s foreign key `cardId` to refer to the [Card].
  Future<void> card(
    _is.DatabaseSession session,
    CardRevision cardRevision,
    _i4926i81.Card card, {
    _is.Transaction? transaction,
  }) async {
    if (cardRevision.id == null) {
      throw ArgumentError.notNull('cardRevision.id');
    }
    if (card.id == null) {
      throw ArgumentError.notNull('card.id');
    }

    var $cardRevision = cardRevision.copyWith(cardId: card.id);
    await session.db.updateRow<CardRevision>(
      $cardRevision,
      columns: [CardRevision.t.cardId],
      transaction: transaction,
    );
  }
}
