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

/// An entry of a dictionary the instance holds (JMdict, …): reference data for
/// everyone, owned by no one and never synced. The server loads it from a
/// dictionary file (dictionary_loader.dart; the format is the curator's README).
/// A card made from it copies what it needs and keeps the source and id only as
/// a soft reference, so loading a newer version never touches cards.
abstract class DictionaryEntry
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  DictionaryEntry._({
    this.id,
    required this.source,
    required this.sourceId,
    required this.language,
    required this.glossLanguage,
    required this.headword,
    this.reading,
    required this.rank,
    required this.labels,
    required this.searchKeys,
    required this.looseKeys,
    required this.entry,
    String? version,
  }) : version = version ?? '';

  factory DictionaryEntry({
    int? id,
    required String source,
    required String sourceId,
    required String language,
    required String glossLanguage,
    required String headword,
    String? reading,
    required int rank,
    required String labels,
    required String searchKeys,
    required String looseKeys,
    required String entry,
    String? version,
  }) = _DictionaryEntryImpl;

  factory DictionaryEntry.fromJson(Map<String, dynamic> jsonSerialization) {
    return DictionaryEntry(
      id: jsonSerialization['id'] as int?,
      source: jsonSerialization['source'] as String,
      sourceId: jsonSerialization['sourceId'] as String,
      language: jsonSerialization['language'] as String,
      glossLanguage: jsonSerialization['glossLanguage'] as String,
      headword: jsonSerialization['headword'] as String,
      reading: jsonSerialization['reading'] as String?,
      rank: jsonSerialization['rank'] as int,
      labels: jsonSerialization['labels'] as String,
      searchKeys: jsonSerialization['searchKeys'] as String,
      looseKeys: jsonSerialization['looseKeys'] as String,
      entry: jsonSerialization['entry'] as String,
      version: jsonSerialization['version'] as String?,
    );
  }

  static final t = DictionaryEntryTable();

  static const db = DictionaryEntryRepository._();

  @override
  int? id;

  /// The source its file names (`jmdict`).
  String source;

  /// Its id in the source.
  String sourceId;

  /// The words' language, a BCP 47 tag (`ja`).
  String language;

  /// The meanings' language (`en`).
  String glossLanguage;

  /// How the word is shown.
  String headword;

  /// How it is read; null when the headword is its own reading.
  String? reading;

  /// Its order among the source's entries, lower first.
  int rank;

  /// Its labels between bars (`|common|jlpt:n5|`), for LIKE to find one.
  String labels;

  /// What a search matches, lower case, between bars
  /// (`|食べる|たべる|taberu|eat|`). A search reads them from
  /// `DictionarySearchKey` since 2026-10-17; these stay for a dictionary
  /// loaded before, until it loads again, and for the server a deploy
  /// replaces, until a later release drops them.
  String searchKeys;

  /// What a search matches after every searchKeys match: spellings people
  /// type that aren't quite right (`sushi` for すうし), between bars too;
  /// kept as searchKeys are.
  String looseKeys;

  /// The entry as cards take it: its JSON, as the file holds it.
  String entry;

  /// A digest of what cards take of it (headword, reading, entry): a card
  /// keeps the one it was made from, and a different one means the source
  /// corrected the entry since. Empty until the source is loaded again.
  String version;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [DictionaryEntry]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  DictionaryEntry copyWith({
    int? id,
    String? source,
    String? sourceId,
    String? language,
    String? glossLanguage,
    String? headword,
    String? reading,
    int? rank,
    String? labels,
    String? searchKeys,
    String? looseKeys,
    String? entry,
    String? version,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'DictionaryEntry',
      if (id != null) 'id': id,
      'source': source,
      'sourceId': sourceId,
      'language': language,
      'glossLanguage': glossLanguage,
      'headword': headword,
      if (reading != null) 'reading': reading,
      'rank': rank,
      'labels': labels,
      'searchKeys': searchKeys,
      'looseKeys': looseKeys,
      'entry': entry,
      'version': version,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'DictionaryEntry',
      if (id != null) 'id': id,
      'source': source,
      'sourceId': sourceId,
      'language': language,
      'glossLanguage': glossLanguage,
      'headword': headword,
      if (reading != null) 'reading': reading,
      'rank': rank,
      'labels': labels,
      'searchKeys': searchKeys,
      'looseKeys': looseKeys,
      'entry': entry,
      'version': version,
    };
  }

  static DictionaryEntryInclude include() {
    return DictionaryEntryInclude._();
  }

  static DictionaryEntryIncludeList includeList({
    _is.WhereExpressionBuilder<DictionaryEntryTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DictionaryEntryTable>? orderBy,
    _is.OrderByListBuilder<DictionaryEntryTable>? orderByList,
    DictionaryEntryInclude? include,
  }) {
    return DictionaryEntryIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(DictionaryEntry.t),
      orderByList: orderByList?.call(DictionaryEntry.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _DictionaryEntryImpl extends DictionaryEntry {
  _DictionaryEntryImpl({
    int? id,
    required String source,
    required String sourceId,
    required String language,
    required String glossLanguage,
    required String headword,
    String? reading,
    required int rank,
    required String labels,
    required String searchKeys,
    required String looseKeys,
    required String entry,
    String? version,
  }) : super._(
         id: id,
         source: source,
         sourceId: sourceId,
         language: language,
         glossLanguage: glossLanguage,
         headword: headword,
         reading: reading,
         rank: rank,
         labels: labels,
         searchKeys: searchKeys,
         looseKeys: looseKeys,
         entry: entry,
         version: version,
       );

  /// Returns a shallow copy of this [DictionaryEntry]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  DictionaryEntry copyWith({
    Object? id = _Undefined,
    String? source,
    String? sourceId,
    String? language,
    String? glossLanguage,
    String? headword,
    Object? reading = _Undefined,
    int? rank,
    String? labels,
    String? searchKeys,
    String? looseKeys,
    String? entry,
    String? version,
  }) {
    return DictionaryEntry(
      id: id is int? ? id : this.id,
      source: source ?? this.source,
      sourceId: sourceId ?? this.sourceId,
      language: language ?? this.language,
      glossLanguage: glossLanguage ?? this.glossLanguage,
      headword: headword ?? this.headword,
      reading: reading is String? ? reading : this.reading,
      rank: rank ?? this.rank,
      labels: labels ?? this.labels,
      searchKeys: searchKeys ?? this.searchKeys,
      looseKeys: looseKeys ?? this.looseKeys,
      entry: entry ?? this.entry,
      version: version ?? this.version,
    );
  }
}

class DictionaryEntryUpdateTable extends _is.UpdateTable<DictionaryEntryTable> {
  DictionaryEntryUpdateTable(super.table);

  _is.ColumnValue<String, String> source(String value) => _is.ColumnValue(
    table.source,
    value,
  );

  _is.ColumnValue<String, String> sourceId(String value) => _is.ColumnValue(
    table.sourceId,
    value,
  );

  _is.ColumnValue<String, String> language(String value) => _is.ColumnValue(
    table.language,
    value,
  );

  _is.ColumnValue<String, String> glossLanguage(String value) =>
      _is.ColumnValue(
        table.glossLanguage,
        value,
      );

  _is.ColumnValue<String, String> headword(String value) => _is.ColumnValue(
    table.headword,
    value,
  );

  _is.ColumnValue<String, String> reading(String? value) => _is.ColumnValue(
    table.reading,
    value,
  );

  _is.ColumnValue<int, int> rank(int value) => _is.ColumnValue(
    table.rank,
    value,
  );

  _is.ColumnValue<String, String> labels(String value) => _is.ColumnValue(
    table.labels,
    value,
  );

  _is.ColumnValue<String, String> searchKeys(String value) => _is.ColumnValue(
    table.searchKeys,
    value,
  );

  _is.ColumnValue<String, String> looseKeys(String value) => _is.ColumnValue(
    table.looseKeys,
    value,
  );

  _is.ColumnValue<String, String> entry(String value) => _is.ColumnValue(
    table.entry,
    value,
  );

  _is.ColumnValue<String, String> version(String value) => _is.ColumnValue(
    table.version,
    value,
  );
}

class DictionaryEntryTable extends _is.Table<int?> {
  DictionaryEntryTable({super.tableRelation})
    : super(tableName: 'dictionary_entry') {
    updateTable = DictionaryEntryUpdateTable(this);
    source = _is.ColumnString(
      'source',
      this,
    );
    sourceId = _is.ColumnString(
      'sourceId',
      this,
    );
    language = _is.ColumnString(
      'language',
      this,
    );
    glossLanguage = _is.ColumnString(
      'glossLanguage',
      this,
    );
    headword = _is.ColumnString(
      'headword',
      this,
    );
    reading = _is.ColumnString(
      'reading',
      this,
    );
    rank = _is.ColumnInt(
      'rank',
      this,
    );
    labels = _is.ColumnString(
      'labels',
      this,
    );
    searchKeys = _is.ColumnString(
      'searchKeys',
      this,
    );
    looseKeys = _is.ColumnString(
      'looseKeys',
      this,
    );
    entry = _is.ColumnString(
      'entry',
      this,
    );
    version = _is.ColumnString(
      'version',
      this,
      hasDefault: true,
    );
  }

  late final DictionaryEntryUpdateTable updateTable;

  /// The source its file names (`jmdict`).
  late final _is.ColumnString source;

  /// Its id in the source.
  late final _is.ColumnString sourceId;

  /// The words' language, a BCP 47 tag (`ja`).
  late final _is.ColumnString language;

  /// The meanings' language (`en`).
  late final _is.ColumnString glossLanguage;

  /// How the word is shown.
  late final _is.ColumnString headword;

  /// How it is read; null when the headword is its own reading.
  late final _is.ColumnString reading;

  /// Its order among the source's entries, lower first.
  late final _is.ColumnInt rank;

  /// Its labels between bars (`|common|jlpt:n5|`), for LIKE to find one.
  late final _is.ColumnString labels;

  /// What a search matches, lower case, between bars
  /// (`|食べる|たべる|taberu|eat|`). A search reads them from
  /// `DictionarySearchKey` since 2026-10-17; these stay for a dictionary
  /// loaded before, until it loads again, and for the server a deploy
  /// replaces, until a later release drops them.
  late final _is.ColumnString searchKeys;

  /// What a search matches after every searchKeys match: spellings people
  /// type that aren't quite right (`sushi` for すうし), between bars too;
  /// kept as searchKeys are.
  late final _is.ColumnString looseKeys;

  /// The entry as cards take it: its JSON, as the file holds it.
  late final _is.ColumnString entry;

  /// A digest of what cards take of it (headword, reading, entry): a card
  /// keeps the one it was made from, and a different one means the source
  /// corrected the entry since. Empty until the source is loaded again.
  late final _is.ColumnString version;

  @override
  List<_is.Column> get columns => [
    id,
    source,
    sourceId,
    language,
    glossLanguage,
    headword,
    reading,
    rank,
    labels,
    searchKeys,
    looseKeys,
    entry,
    version,
  ];
}

class DictionaryEntryInclude extends _is.IncludeObject {
  DictionaryEntryInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => DictionaryEntry.t;
}

class DictionaryEntryIncludeList extends _is.IncludeList {
  DictionaryEntryIncludeList._({
    _is.WhereExpressionBuilder<DictionaryEntryTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(DictionaryEntry.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => DictionaryEntry.t;
}

class DictionaryEntryRepository {
  const DictionaryEntryRepository._();

  /// Returns a list of [DictionaryEntry]s matching the given query parameters.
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
  Future<List<DictionaryEntry>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DictionaryEntryTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DictionaryEntryTable>? orderBy,
    _is.OrderByListBuilder<DictionaryEntryTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<DictionaryEntry>(
      where: where?.call(DictionaryEntry.t),
      orderBy: orderBy?.call(DictionaryEntry.t),
      orderByList: orderByList?.call(DictionaryEntry.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [DictionaryEntry]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `DictionaryEntry.t`.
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
  _ida.Stream<List<DictionaryEntry>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DictionaryEntryTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DictionaryEntryTable>? orderBy,
    _is.OrderByListBuilder<DictionaryEntryTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<DictionaryEntry>(
      where: where?.call(DictionaryEntry.t),
      orderBy: orderBy?.call(DictionaryEntry.t),
      orderByList: orderByList?.call(DictionaryEntry.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [DictionaryEntry] matching the given query parameters.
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
  Future<DictionaryEntry?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DictionaryEntryTable>? where,
    int? offset,
    _is.OrderByBuilder<DictionaryEntryTable>? orderBy,
    _is.OrderByListBuilder<DictionaryEntryTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<DictionaryEntry>(
      where: where?.call(DictionaryEntry.t),
      orderBy: orderBy?.call(DictionaryEntry.t),
      orderByList: orderByList?.call(DictionaryEntry.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [DictionaryEntry] by its [id] or null if no such row exists.
  Future<DictionaryEntry?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<DictionaryEntry>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [DictionaryEntry]s in the list and returns the inserted rows.
  ///
  /// The returned [DictionaryEntry]s will have their `id` fields set.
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
  Future<List<DictionaryEntry>> insert(
    _is.DatabaseSession session,
    List<DictionaryEntry> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<DictionaryEntry>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [DictionaryEntry] and returns the inserted row.
  ///
  /// The returned [DictionaryEntry] will have its `id` field set.
  Future<DictionaryEntry> insertRow(
    _is.DatabaseSession session,
    DictionaryEntry row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<DictionaryEntry>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [DictionaryEntry]s in the list and returns the resulting rows.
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
  /// The returned [DictionaryEntry]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<DictionaryEntry>> upsert(
    _is.DatabaseSession session,
    List<DictionaryEntry> rows, {
    required _is.ColumnSelections<DictionaryEntryTable> conflictColumns,
    _is.ColumnSelections<DictionaryEntryTable>? updateColumns,
    _is.WhereExpressionBuilder<DictionaryEntryTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<DictionaryEntry>(
      rows,
      conflictColumns: conflictColumns(DictionaryEntry.t),
      updateColumns: updateColumns?.call(DictionaryEntry.t),
      updateWhere: updateWhere?.call(DictionaryEntry.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [DictionaryEntry] and returns the resulting row.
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
  /// The returned [DictionaryEntry] will have its `id` field set.
  Future<DictionaryEntry?> upsertRow(
    _is.DatabaseSession session,
    DictionaryEntry row, {
    required _is.ColumnSelections<DictionaryEntryTable> conflictColumns,
    _is.ColumnSelections<DictionaryEntryTable>? updateColumns,
    _is.WhereExpressionBuilder<DictionaryEntryTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<DictionaryEntry>(
      row,
      conflictColumns: conflictColumns(DictionaryEntry.t),
      updateColumns: updateColumns?.call(DictionaryEntry.t),
      updateWhere: updateWhere?.call(DictionaryEntry.t),
      transaction: transaction,
    );
  }

  /// Updates all [DictionaryEntry]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<DictionaryEntry>> update(
    _is.DatabaseSession session,
    List<DictionaryEntry> rows, {
    _is.ColumnSelections<DictionaryEntryTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<DictionaryEntry>(
      rows,
      columns: columns?.call(DictionaryEntry.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [DictionaryEntry]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<DictionaryEntry> updateRow(
    _is.DatabaseSession session,
    DictionaryEntry row, {
    _is.ColumnSelections<DictionaryEntryTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<DictionaryEntry>(
      row,
      columns: columns?.call(DictionaryEntry.t),
      transaction: transaction,
    );
  }

  /// Updates a single [DictionaryEntry] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<DictionaryEntry?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<DictionaryEntryUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<DictionaryEntry>(
      id,
      columnValues: columnValues(DictionaryEntry.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [DictionaryEntry]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<DictionaryEntry>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<DictionaryEntryUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<DictionaryEntryTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DictionaryEntryTable>? orderBy,
    _is.OrderByListBuilder<DictionaryEntryTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<DictionaryEntry>(
      columnValues: columnValues(DictionaryEntry.t.updateTable),
      where: where(DictionaryEntry.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(DictionaryEntry.t),
      orderByList: orderByList?.call(DictionaryEntry.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [DictionaryEntry]s in the list and returns the deleted rows.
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
  Future<List<DictionaryEntry>> delete(
    _is.DatabaseSession session,
    List<DictionaryEntry> rows, {
    _is.OrderByBuilder<DictionaryEntryTable>? orderBy,
    _is.OrderByListBuilder<DictionaryEntryTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<DictionaryEntry>(
      rows,
      orderBy: orderBy?.call(DictionaryEntry.t),
      orderByList: orderByList?.call(DictionaryEntry.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [DictionaryEntry].
  Future<DictionaryEntry> deleteRow(
    _is.DatabaseSession session,
    DictionaryEntry row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<DictionaryEntry>(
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
  Future<List<DictionaryEntry>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<DictionaryEntryTable> where,
    _is.OrderByBuilder<DictionaryEntryTable>? orderBy,
    _is.OrderByListBuilder<DictionaryEntryTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<DictionaryEntry>(
      where: where(DictionaryEntry.t),
      orderBy: orderBy?.call(DictionaryEntry.t),
      orderByList: orderByList?.call(DictionaryEntry.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DictionaryEntryTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<DictionaryEntry>(
      where: where?.call(DictionaryEntry.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [DictionaryEntry] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<DictionaryEntryTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<DictionaryEntry>(
      where: where(DictionaryEntry.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
