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

/// One release of a published studyset (ADR 0005, rule 3): a commit and the tag
/// `v<version>` in its repository, never changed. Server only.
abstract class StudysetRelease
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  StudysetRelease._({
    this.id,
    required this.publishedStudysetId,
    required this.version,
    required this.commit,
    required this.tree,
    required this.notes,
    required this.license,
    required this.studysetCount,
    required this.cardCount,
    required this.noteCount,
    required this.pathCount,
    required this.pdfCount,
    required this.releasedAt,
    String? title,
    this.secondaryTitle,
    this.description,
    this.frontLanguage,
    this.backLanguage,
    this.licenseHolder,
    this.licenseYear,
    this.basedOn,
    this.colorName,
  }) : title = title ?? '';

  factory StudysetRelease({
    int? id,
    required int publishedStudysetId,
    required int version,
    required String commit,
    required String tree,
    required String notes,
    required String license,
    required int studysetCount,
    required int cardCount,
    required int noteCount,
    required int pathCount,
    required int pdfCount,
    required DateTime releasedAt,
    String? title,
    String? secondaryTitle,
    String? description,
    String? frontLanguage,
    String? backLanguage,
    String? licenseHolder,
    int? licenseYear,
    String? basedOn,
    String? colorName,
  }) = _StudysetReleaseImpl;

  factory StudysetRelease.fromJson(Map<String, dynamic> jsonSerialization) {
    return StudysetRelease(
      id: jsonSerialization['id'] as int?,
      publishedStudysetId: jsonSerialization['publishedStudysetId'] as int,
      version: jsonSerialization['version'] as int,
      commit: jsonSerialization['commit'] as String,
      tree: jsonSerialization['tree'] as String,
      notes: jsonSerialization['notes'] as String,
      license: jsonSerialization['license'] as String,
      studysetCount: jsonSerialization['studysetCount'] as int,
      cardCount: jsonSerialization['cardCount'] as int,
      noteCount: jsonSerialization['noteCount'] as int,
      pathCount: jsonSerialization['pathCount'] as int,
      pdfCount: jsonSerialization['pdfCount'] as int,
      releasedAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['releasedAt'],
      ),
      title: jsonSerialization['title'] as String?,
      secondaryTitle: jsonSerialization['secondaryTitle'] as String?,
      description: jsonSerialization['description'] as String?,
      frontLanguage: jsonSerialization['frontLanguage'] as String?,
      backLanguage: jsonSerialization['backLanguage'] as String?,
      licenseHolder: jsonSerialization['licenseHolder'] as String?,
      licenseYear: jsonSerialization['licenseYear'] as int?,
      basedOn: jsonSerialization['basedOn'] as String?,
      colorName: jsonSerialization['colorName'] as String?,
    );
  }

  static final t = StudysetReleaseTable();

  static const db = StudysetReleaseRepository._();

  @override
  int? id;

  /// The published studyset; its releases go with it.
  int publishedStudysetId;

  /// 1, 2, 3, … in the order released.
  int version;

  /// The commit and its tree in the repository (SHA-1, as git names them).
  String commit;

  String tree;

  /// What changed, in its person's words; empty for nothing said.
  String notes;

  /// The licence it is under, as its studyset gave it then.
  String license;

  /// What it holds.
  int studysetCount;

  int cardCount;

  int noteCount;

  int pathCount;

  int pdfCount;

  /// When it was released, in UTC.
  DateTime releasedAt;

  /// What Explore shows of it, as its studyset said then: the title, the
  /// secondary title, the description (rich text, as its JSON; the one its
  /// author wrote for Explore when publishing, else the studyset's), the
  /// languages (BCP 47) and the licence's credits. Kept beside the
  /// repository so the listing never reads git.
  String title;

  String? secondaryTitle;

  String? description;

  String? frontLanguage;

  String? backLanguage;

  String? licenseHolder;

  int? licenseYear;

  /// For a copy of a published studyset, where that one is
  /// (`halkyon.eu/@alice/japanese`): what it is based on.
  String? basedOn;

  /// Its colour, by the name the app's palette gives it (`cobalt`), as
  /// the library shows it; null for none. Kept since 2026-10-14: releases
  /// before have none.
  String? colorName;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [StudysetRelease]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  StudysetRelease copyWith({
    int? id,
    int? publishedStudysetId,
    int? version,
    String? commit,
    String? tree,
    String? notes,
    String? license,
    int? studysetCount,
    int? cardCount,
    int? noteCount,
    int? pathCount,
    int? pdfCount,
    DateTime? releasedAt,
    String? title,
    String? secondaryTitle,
    String? description,
    String? frontLanguage,
    String? backLanguage,
    String? licenseHolder,
    int? licenseYear,
    String? basedOn,
    String? colorName,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'StudysetRelease',
      if (id != null) 'id': id,
      'publishedStudysetId': publishedStudysetId,
      'version': version,
      'commit': commit,
      'tree': tree,
      'notes': notes,
      'license': license,
      'studysetCount': studysetCount,
      'cardCount': cardCount,
      'noteCount': noteCount,
      'pathCount': pathCount,
      'pdfCount': pdfCount,
      'releasedAt': releasedAt.toJson(),
      'title': title,
      if (secondaryTitle != null) 'secondaryTitle': secondaryTitle,
      if (description != null) 'description': description,
      if (frontLanguage != null) 'frontLanguage': frontLanguage,
      if (backLanguage != null) 'backLanguage': backLanguage,
      if (licenseHolder != null) 'licenseHolder': licenseHolder,
      if (licenseYear != null) 'licenseYear': licenseYear,
      if (basedOn != null) 'basedOn': basedOn,
      if (colorName != null) 'colorName': colorName,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static StudysetReleaseInclude include() {
    return StudysetReleaseInclude._();
  }

  static StudysetReleaseIncludeList includeList({
    _is.WhereExpressionBuilder<StudysetReleaseTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<StudysetReleaseTable>? orderBy,
    _is.OrderByListBuilder<StudysetReleaseTable>? orderByList,
    StudysetReleaseInclude? include,
  }) {
    return StudysetReleaseIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(StudysetRelease.t),
      orderByList: orderByList?.call(StudysetRelease.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _StudysetReleaseImpl extends StudysetRelease {
  _StudysetReleaseImpl({
    int? id,
    required int publishedStudysetId,
    required int version,
    required String commit,
    required String tree,
    required String notes,
    required String license,
    required int studysetCount,
    required int cardCount,
    required int noteCount,
    required int pathCount,
    required int pdfCount,
    required DateTime releasedAt,
    String? title,
    String? secondaryTitle,
    String? description,
    String? frontLanguage,
    String? backLanguage,
    String? licenseHolder,
    int? licenseYear,
    String? basedOn,
    String? colorName,
  }) : super._(
         id: id,
         publishedStudysetId: publishedStudysetId,
         version: version,
         commit: commit,
         tree: tree,
         notes: notes,
         license: license,
         studysetCount: studysetCount,
         cardCount: cardCount,
         noteCount: noteCount,
         pathCount: pathCount,
         pdfCount: pdfCount,
         releasedAt: releasedAt,
         title: title,
         secondaryTitle: secondaryTitle,
         description: description,
         frontLanguage: frontLanguage,
         backLanguage: backLanguage,
         licenseHolder: licenseHolder,
         licenseYear: licenseYear,
         basedOn: basedOn,
         colorName: colorName,
       );

  /// Returns a shallow copy of this [StudysetRelease]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  StudysetRelease copyWith({
    Object? id = _Undefined,
    int? publishedStudysetId,
    int? version,
    String? commit,
    String? tree,
    String? notes,
    String? license,
    int? studysetCount,
    int? cardCount,
    int? noteCount,
    int? pathCount,
    int? pdfCount,
    DateTime? releasedAt,
    String? title,
    Object? secondaryTitle = _Undefined,
    Object? description = _Undefined,
    Object? frontLanguage = _Undefined,
    Object? backLanguage = _Undefined,
    Object? licenseHolder = _Undefined,
    Object? licenseYear = _Undefined,
    Object? basedOn = _Undefined,
    Object? colorName = _Undefined,
  }) {
    return StudysetRelease(
      id: id is int? ? id : this.id,
      publishedStudysetId: publishedStudysetId ?? this.publishedStudysetId,
      version: version ?? this.version,
      commit: commit ?? this.commit,
      tree: tree ?? this.tree,
      notes: notes ?? this.notes,
      license: license ?? this.license,
      studysetCount: studysetCount ?? this.studysetCount,
      cardCount: cardCount ?? this.cardCount,
      noteCount: noteCount ?? this.noteCount,
      pathCount: pathCount ?? this.pathCount,
      pdfCount: pdfCount ?? this.pdfCount,
      releasedAt: releasedAt ?? this.releasedAt,
      title: title ?? this.title,
      secondaryTitle: secondaryTitle is String?
          ? secondaryTitle
          : this.secondaryTitle,
      description: description is String? ? description : this.description,
      frontLanguage: frontLanguage is String?
          ? frontLanguage
          : this.frontLanguage,
      backLanguage: backLanguage is String? ? backLanguage : this.backLanguage,
      licenseHolder: licenseHolder is String?
          ? licenseHolder
          : this.licenseHolder,
      licenseYear: licenseYear is int? ? licenseYear : this.licenseYear,
      basedOn: basedOn is String? ? basedOn : this.basedOn,
      colorName: colorName is String? ? colorName : this.colorName,
    );
  }
}

class StudysetReleaseUpdateTable extends _is.UpdateTable<StudysetReleaseTable> {
  StudysetReleaseUpdateTable(super.table);

  _is.ColumnValue<int, int> publishedStudysetId(int value) => _is.ColumnValue(
    table.publishedStudysetId,
    value,
  );

  _is.ColumnValue<int, int> version(int value) => _is.ColumnValue(
    table.version,
    value,
  );

  _is.ColumnValue<String, String> commit(String value) => _is.ColumnValue(
    table.commit,
    value,
  );

  _is.ColumnValue<String, String> tree(String value) => _is.ColumnValue(
    table.tree,
    value,
  );

  _is.ColumnValue<String, String> notes(String value) => _is.ColumnValue(
    table.notes,
    value,
  );

  _is.ColumnValue<String, String> license(String value) => _is.ColumnValue(
    table.license,
    value,
  );

  _is.ColumnValue<int, int> studysetCount(int value) => _is.ColumnValue(
    table.studysetCount,
    value,
  );

  _is.ColumnValue<int, int> cardCount(int value) => _is.ColumnValue(
    table.cardCount,
    value,
  );

  _is.ColumnValue<int, int> noteCount(int value) => _is.ColumnValue(
    table.noteCount,
    value,
  );

  _is.ColumnValue<int, int> pathCount(int value) => _is.ColumnValue(
    table.pathCount,
    value,
  );

  _is.ColumnValue<int, int> pdfCount(int value) => _is.ColumnValue(
    table.pdfCount,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> releasedAt(DateTime value) =>
      _is.ColumnValue(
        table.releasedAt,
        value,
      );

  _is.ColumnValue<String, String> title(String value) => _is.ColumnValue(
    table.title,
    value,
  );

  _is.ColumnValue<String, String> secondaryTitle(String? value) =>
      _is.ColumnValue(
        table.secondaryTitle,
        value,
      );

  _is.ColumnValue<String, String> description(String? value) => _is.ColumnValue(
    table.description,
    value,
  );

  _is.ColumnValue<String, String> frontLanguage(String? value) =>
      _is.ColumnValue(
        table.frontLanguage,
        value,
      );

  _is.ColumnValue<String, String> backLanguage(String? value) =>
      _is.ColumnValue(
        table.backLanguage,
        value,
      );

  _is.ColumnValue<String, String> licenseHolder(String? value) =>
      _is.ColumnValue(
        table.licenseHolder,
        value,
      );

  _is.ColumnValue<int, int> licenseYear(int? value) => _is.ColumnValue(
    table.licenseYear,
    value,
  );

  _is.ColumnValue<String, String> basedOn(String? value) => _is.ColumnValue(
    table.basedOn,
    value,
  );

  _is.ColumnValue<String, String> colorName(String? value) => _is.ColumnValue(
    table.colorName,
    value,
  );
}

class StudysetReleaseTable extends _is.Table<int?> {
  StudysetReleaseTable({super.tableRelation})
    : super(tableName: 'studyset_release') {
    updateTable = StudysetReleaseUpdateTable(this);
    publishedStudysetId = _is.ColumnInt(
      'publishedStudysetId',
      this,
    );
    version = _is.ColumnInt(
      'version',
      this,
    );
    commit = _is.ColumnString(
      'commit',
      this,
    );
    tree = _is.ColumnString(
      'tree',
      this,
    );
    notes = _is.ColumnString(
      'notes',
      this,
    );
    license = _is.ColumnString(
      'license',
      this,
    );
    studysetCount = _is.ColumnInt(
      'studysetCount',
      this,
    );
    cardCount = _is.ColumnInt(
      'cardCount',
      this,
    );
    noteCount = _is.ColumnInt(
      'noteCount',
      this,
    );
    pathCount = _is.ColumnInt(
      'pathCount',
      this,
    );
    pdfCount = _is.ColumnInt(
      'pdfCount',
      this,
    );
    releasedAt = _is.ColumnDateTime(
      'releasedAt',
      this,
    );
    title = _is.ColumnString(
      'title',
      this,
      hasDefault: true,
    );
    secondaryTitle = _is.ColumnString(
      'secondaryTitle',
      this,
    );
    description = _is.ColumnString(
      'description',
      this,
    );
    frontLanguage = _is.ColumnString(
      'frontLanguage',
      this,
    );
    backLanguage = _is.ColumnString(
      'backLanguage',
      this,
    );
    licenseHolder = _is.ColumnString(
      'licenseHolder',
      this,
    );
    licenseYear = _is.ColumnInt(
      'licenseYear',
      this,
    );
    basedOn = _is.ColumnString(
      'basedOn',
      this,
    );
    colorName = _is.ColumnString(
      'colorName',
      this,
    );
  }

  late final StudysetReleaseUpdateTable updateTable;

  /// The published studyset; its releases go with it.
  late final _is.ColumnInt publishedStudysetId;

  /// 1, 2, 3, … in the order released.
  late final _is.ColumnInt version;

  /// The commit and its tree in the repository (SHA-1, as git names them).
  late final _is.ColumnString commit;

  late final _is.ColumnString tree;

  /// What changed, in its person's words; empty for nothing said.
  late final _is.ColumnString notes;

  /// The licence it is under, as its studyset gave it then.
  late final _is.ColumnString license;

  /// What it holds.
  late final _is.ColumnInt studysetCount;

  late final _is.ColumnInt cardCount;

  late final _is.ColumnInt noteCount;

  late final _is.ColumnInt pathCount;

  late final _is.ColumnInt pdfCount;

  /// When it was released, in UTC.
  late final _is.ColumnDateTime releasedAt;

  /// What Explore shows of it, as its studyset said then: the title, the
  /// secondary title, the description (rich text, as its JSON; the one its
  /// author wrote for Explore when publishing, else the studyset's), the
  /// languages (BCP 47) and the licence's credits. Kept beside the
  /// repository so the listing never reads git.
  late final _is.ColumnString title;

  late final _is.ColumnString secondaryTitle;

  late final _is.ColumnString description;

  late final _is.ColumnString frontLanguage;

  late final _is.ColumnString backLanguage;

  late final _is.ColumnString licenseHolder;

  late final _is.ColumnInt licenseYear;

  /// For a copy of a published studyset, where that one is
  /// (`halkyon.eu/@alice/japanese`): what it is based on.
  late final _is.ColumnString basedOn;

  /// Its colour, by the name the app's palette gives it (`cobalt`), as
  /// the library shows it; null for none. Kept since 2026-10-14: releases
  /// before have none.
  late final _is.ColumnString colorName;

  @override
  List<_is.Column> get columns => [
    id,
    publishedStudysetId,
    version,
    commit,
    tree,
    notes,
    license,
    studysetCount,
    cardCount,
    noteCount,
    pathCount,
    pdfCount,
    releasedAt,
    title,
    secondaryTitle,
    description,
    frontLanguage,
    backLanguage,
    licenseHolder,
    licenseYear,
    basedOn,
    colorName,
  ];
}

class StudysetReleaseInclude extends _is.IncludeObject {
  StudysetReleaseInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => StudysetRelease.t;
}

class StudysetReleaseIncludeList extends _is.IncludeList {
  StudysetReleaseIncludeList._({
    _is.WhereExpressionBuilder<StudysetReleaseTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(StudysetRelease.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => StudysetRelease.t;
}

class StudysetReleaseRepository {
  const StudysetReleaseRepository._();

  /// Returns a list of [StudysetRelease]s matching the given query parameters.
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
  Future<List<StudysetRelease>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<StudysetReleaseTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<StudysetReleaseTable>? orderBy,
    _is.OrderByListBuilder<StudysetReleaseTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<StudysetRelease>(
      where: where?.call(StudysetRelease.t),
      orderBy: orderBy?.call(StudysetRelease.t),
      orderByList: orderByList?.call(StudysetRelease.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [StudysetRelease]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `StudysetRelease.t`.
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
  _ida.Stream<List<StudysetRelease>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<StudysetReleaseTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<StudysetReleaseTable>? orderBy,
    _is.OrderByListBuilder<StudysetReleaseTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<StudysetRelease>(
      where: where?.call(StudysetRelease.t),
      orderBy: orderBy?.call(StudysetRelease.t),
      orderByList: orderByList?.call(StudysetRelease.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [StudysetRelease] matching the given query parameters.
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
  Future<StudysetRelease?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<StudysetReleaseTable>? where,
    int? offset,
    _is.OrderByBuilder<StudysetReleaseTable>? orderBy,
    _is.OrderByListBuilder<StudysetReleaseTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<StudysetRelease>(
      where: where?.call(StudysetRelease.t),
      orderBy: orderBy?.call(StudysetRelease.t),
      orderByList: orderByList?.call(StudysetRelease.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [StudysetRelease] by its [id] or null if no such row exists.
  Future<StudysetRelease?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<StudysetRelease>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [StudysetRelease]s in the list and returns the inserted rows.
  ///
  /// The returned [StudysetRelease]s will have their `id` fields set.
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
  Future<List<StudysetRelease>> insert(
    _is.DatabaseSession session,
    List<StudysetRelease> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<StudysetRelease>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [StudysetRelease] and returns the inserted row.
  ///
  /// The returned [StudysetRelease] will have its `id` field set.
  Future<StudysetRelease> insertRow(
    _is.DatabaseSession session,
    StudysetRelease row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<StudysetRelease>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [StudysetRelease]s in the list and returns the resulting rows.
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
  /// The returned [StudysetRelease]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<StudysetRelease>> upsert(
    _is.DatabaseSession session,
    List<StudysetRelease> rows, {
    required _is.ColumnSelections<StudysetReleaseTable> conflictColumns,
    _is.ColumnSelections<StudysetReleaseTable>? updateColumns,
    _is.WhereExpressionBuilder<StudysetReleaseTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<StudysetRelease>(
      rows,
      conflictColumns: conflictColumns(StudysetRelease.t),
      updateColumns: updateColumns?.call(StudysetRelease.t),
      updateWhere: updateWhere?.call(StudysetRelease.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [StudysetRelease] and returns the resulting row.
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
  /// The returned [StudysetRelease] will have its `id` field set.
  Future<StudysetRelease?> upsertRow(
    _is.DatabaseSession session,
    StudysetRelease row, {
    required _is.ColumnSelections<StudysetReleaseTable> conflictColumns,
    _is.ColumnSelections<StudysetReleaseTable>? updateColumns,
    _is.WhereExpressionBuilder<StudysetReleaseTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<StudysetRelease>(
      row,
      conflictColumns: conflictColumns(StudysetRelease.t),
      updateColumns: updateColumns?.call(StudysetRelease.t),
      updateWhere: updateWhere?.call(StudysetRelease.t),
      transaction: transaction,
    );
  }

  /// Updates all [StudysetRelease]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<StudysetRelease>> update(
    _is.DatabaseSession session,
    List<StudysetRelease> rows, {
    _is.ColumnSelections<StudysetReleaseTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<StudysetRelease>(
      rows,
      columns: columns?.call(StudysetRelease.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [StudysetRelease]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<StudysetRelease> updateRow(
    _is.DatabaseSession session,
    StudysetRelease row, {
    _is.ColumnSelections<StudysetReleaseTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<StudysetRelease>(
      row,
      columns: columns?.call(StudysetRelease.t),
      transaction: transaction,
    );
  }

  /// Updates a single [StudysetRelease] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<StudysetRelease?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<StudysetReleaseUpdateTable>
    columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<StudysetRelease>(
      id,
      columnValues: columnValues(StudysetRelease.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [StudysetRelease]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<StudysetRelease>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<StudysetReleaseUpdateTable>
    columnValues,
    required _is.WhereExpressionBuilder<StudysetReleaseTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<StudysetReleaseTable>? orderBy,
    _is.OrderByListBuilder<StudysetReleaseTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<StudysetRelease>(
      columnValues: columnValues(StudysetRelease.t.updateTable),
      where: where(StudysetRelease.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(StudysetRelease.t),
      orderByList: orderByList?.call(StudysetRelease.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [StudysetRelease]s in the list and returns the deleted rows.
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
  Future<List<StudysetRelease>> delete(
    _is.DatabaseSession session,
    List<StudysetRelease> rows, {
    _is.OrderByBuilder<StudysetReleaseTable>? orderBy,
    _is.OrderByListBuilder<StudysetReleaseTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<StudysetRelease>(
      rows,
      orderBy: orderBy?.call(StudysetRelease.t),
      orderByList: orderByList?.call(StudysetRelease.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [StudysetRelease].
  Future<StudysetRelease> deleteRow(
    _is.DatabaseSession session,
    StudysetRelease row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<StudysetRelease>(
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
  Future<List<StudysetRelease>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<StudysetReleaseTable> where,
    _is.OrderByBuilder<StudysetReleaseTable>? orderBy,
    _is.OrderByListBuilder<StudysetReleaseTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<StudysetRelease>(
      where: where(StudysetRelease.t),
      orderBy: orderBy?.call(StudysetRelease.t),
      orderByList: orderByList?.call(StudysetRelease.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<StudysetReleaseTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<StudysetRelease>(
      where: where?.call(StudysetRelease.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [StudysetRelease] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<StudysetReleaseTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<StudysetRelease>(
      where: where(StudysetRelease.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
