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

/// A question, an answer or a comment in a published studyset's discussions
/// (ADR 0013): written through the instance's endpoints and held by it, not
/// synced, for everyone signed in to read. Server only: the app gets views.
abstract class DiscussionPost
    implements _is.TableRow<_is.UuidValue?>, _is.ProtocolSerialization {
  DiscussionPost._({
    this.id,
    required this.publishedStudysetId,
    required this.kind,
    this.questionId,
    this.parentId,
    this.authUserId,
    this.targetKind,
    this.targetItem,
    this.targetVersion,
    this.topics,
    this.title,
    required this.body,
    required this.createdAt,
    this.editedAt,
    required this.activeAt,
    this.deletedAt,
    this.hiddenAt,
    this.acceptedAnswerId,
    this.acceptedAt,
  });

  factory DiscussionPost({
    _is.UuidValue? id,
    required int publishedStudysetId,
    required String kind,
    _is.UuidValue? questionId,
    _is.UuidValue? parentId,
    _is.UuidValue? authUserId,
    String? targetKind,
    String? targetItem,
    int? targetVersion,
    String? topics,
    String? title,
    required String body,
    required DateTime createdAt,
    DateTime? editedAt,
    required DateTime activeAt,
    DateTime? deletedAt,
    DateTime? hiddenAt,
    _is.UuidValue? acceptedAnswerId,
    DateTime? acceptedAt,
  }) = _DiscussionPostImpl;

  factory DiscussionPost.fromJson(Map<String, dynamic> jsonSerialization) {
    return DiscussionPost(
      id: jsonSerialization['id'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      publishedStudysetId: jsonSerialization['publishedStudysetId'] as int,
      kind: jsonSerialization['kind'] as String,
      questionId: jsonSerialization['questionId'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(
              jsonSerialization['questionId'],
            ),
      parentId: jsonSerialization['parentId'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(jsonSerialization['parentId']),
      authUserId: jsonSerialization['authUserId'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(
              jsonSerialization['authUserId'],
            ),
      targetKind: jsonSerialization['targetKind'] as String?,
      targetItem: jsonSerialization['targetItem'] as String?,
      targetVersion: jsonSerialization['targetVersion'] as int?,
      topics: jsonSerialization['topics'] as String?,
      title: jsonSerialization['title'] as String?,
      body: jsonSerialization['body'] as String,
      createdAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      editedAt: jsonSerialization['editedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['editedAt']),
      activeAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['activeAt'],
      ),
      deletedAt: jsonSerialization['deletedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['deletedAt']),
      hiddenAt: jsonSerialization['hiddenAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['hiddenAt']),
      acceptedAnswerId: jsonSerialization['acceptedAnswerId'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(
              jsonSerialization['acceptedAnswerId'],
            ),
      acceptedAt: jsonSerialization['acceptedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(jsonSerialization['acceptedAt']),
    );
  }

  static final t = DiscussionPostTable();

  static const db = DiscussionPostRepository._();

  @override
  _is.UuidValue? id;

  /// The published studyset discussed; its discussions go with it.
  int publishedStudysetId;

  /// 'question', 'answer' or 'comment'.
  String kind;

  /// The question an answer or a comment is in; null for a question. What
  /// is in a question goes with it.
  _is.UuidValue? questionId;

  /// What a comment is on, its question or an answer; null otherwise.
  _is.UuidValue? parentId;

  /// Who wrote it; null once it is deleted while others' replies are under
  /// it, which keep it, its title and text gone.
  _is.UuidValue? authUserId;

  /// A question's: what it is about, as the release names it ('studyset'
  /// for the published studyset or a topic in it, 'card', 'note', 'step'),
  /// the item's id, and the release.
  String? targetKind;

  String? targetItem;

  int? targetVersion;

  /// A question's topics, between bars: the studysets from the published
  /// one down to the one its target is in (`|<id>|<id>|`), so a topic lists
  /// what is asked within it.
  String? topics;

  /// A question's title.
  String? title;

  /// What it says: rich text (the app's document JSON) for a question or an
  /// answer, plain text for a comment; empty once deleted.
  String body;

  /// When it was written and last edited, in UTC.
  DateTime createdAt;

  DateTime? editedAt;

  /// A question's: when anything last happened in it (a post, an edit, an
  /// answer accepted), in UTC, which lists are ordered by; else when it was
  /// written.
  DateTime activeAt;

  /// When its writer deleted it, in UTC, while others' replies are under it.
  DateTime? deletedAt;

  /// When the studyset's author hid it, in UTC: then only its writer and the
  /// author see it.
  DateTime? hiddenAt;

  /// A question's answer its asker accepted, and when, in UTC.
  _is.UuidValue? acceptedAnswerId;

  DateTime? acceptedAt;

  @override
  _is.Table<_is.UuidValue?> get table => t;

  /// Returns a shallow copy of this [DiscussionPost]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  DiscussionPost copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    int? publishedStudysetId,
    String? kind,
    _is.UuidValue? questionId = const _is.$UndefinedUuidValue(),
    _is.UuidValue? parentId = const _is.$UndefinedUuidValue(),
    _is.UuidValue? authUserId = const _is.$UndefinedUuidValue(),
    String? targetKind,
    String? targetItem,
    int? targetVersion,
    String? topics,
    String? title,
    String? body,
    DateTime? createdAt,
    DateTime? editedAt = const _is.$UndefinedDateTime(),
    DateTime? activeAt,
    DateTime? deletedAt = const _is.$UndefinedDateTime(),
    DateTime? hiddenAt = const _is.$UndefinedDateTime(),
    _is.UuidValue? acceptedAnswerId = const _is.$UndefinedUuidValue(),
    DateTime? acceptedAt = const _is.$UndefinedDateTime(),
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'DiscussionPost',
      if (id != null) 'id': id?.toJson(),
      'publishedStudysetId': publishedStudysetId,
      'kind': kind,
      if (questionId != null) 'questionId': questionId?.toJson(),
      if (parentId != null) 'parentId': parentId?.toJson(),
      if (authUserId != null) 'authUserId': authUserId?.toJson(),
      if (targetKind != null) 'targetKind': targetKind,
      if (targetItem != null) 'targetItem': targetItem,
      if (targetVersion != null) 'targetVersion': targetVersion,
      if (topics != null) 'topics': topics,
      if (title != null) 'title': title,
      'body': body,
      'createdAt': createdAt.toJson(),
      if (editedAt != null) 'editedAt': editedAt?.toJson(),
      'activeAt': activeAt.toJson(),
      if (deletedAt != null) 'deletedAt': deletedAt?.toJson(),
      if (hiddenAt != null) 'hiddenAt': hiddenAt?.toJson(),
      if (acceptedAnswerId != null)
        'acceptedAnswerId': acceptedAnswerId?.toJson(),
      if (acceptedAt != null) 'acceptedAt': acceptedAt?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static DiscussionPostInclude include() {
    return DiscussionPostInclude._();
  }

  static DiscussionPostIncludeList includeList({
    _is.WhereExpressionBuilder<DiscussionPostTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DiscussionPostTable>? orderBy,
    _is.OrderByListBuilder<DiscussionPostTable>? orderByList,
    DiscussionPostInclude? include,
  }) {
    return DiscussionPostIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(DiscussionPost.t),
      orderByList: orderByList?.call(DiscussionPost.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _DiscussionPostImpl extends DiscussionPost {
  _DiscussionPostImpl({
    _is.UuidValue? id,
    required int publishedStudysetId,
    required String kind,
    _is.UuidValue? questionId,
    _is.UuidValue? parentId,
    _is.UuidValue? authUserId,
    String? targetKind,
    String? targetItem,
    int? targetVersion,
    String? topics,
    String? title,
    required String body,
    required DateTime createdAt,
    DateTime? editedAt,
    required DateTime activeAt,
    DateTime? deletedAt,
    DateTime? hiddenAt,
    _is.UuidValue? acceptedAnswerId,
    DateTime? acceptedAt,
  }) : super._(
         id: id,
         publishedStudysetId: publishedStudysetId,
         kind: kind,
         questionId: questionId,
         parentId: parentId,
         authUserId: authUserId,
         targetKind: targetKind,
         targetItem: targetItem,
         targetVersion: targetVersion,
         topics: topics,
         title: title,
         body: body,
         createdAt: createdAt,
         editedAt: editedAt,
         activeAt: activeAt,
         deletedAt: deletedAt,
         hiddenAt: hiddenAt,
         acceptedAnswerId: acceptedAnswerId,
         acceptedAt: acceptedAt,
       );

  /// Returns a shallow copy of this [DiscussionPost]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  DiscussionPost copyWith({
    _is.UuidValue? id = const _is.$UndefinedUuidValue(),
    int? publishedStudysetId,
    String? kind,
    _is.UuidValue? questionId = const _is.$UndefinedUuidValue(),
    _is.UuidValue? parentId = const _is.$UndefinedUuidValue(),
    _is.UuidValue? authUserId = const _is.$UndefinedUuidValue(),
    Object? targetKind = _Undefined,
    Object? targetItem = _Undefined,
    Object? targetVersion = _Undefined,
    Object? topics = _Undefined,
    Object? title = _Undefined,
    String? body,
    DateTime? createdAt,
    DateTime? editedAt = const _is.$UndefinedDateTime(),
    DateTime? activeAt,
    DateTime? deletedAt = const _is.$UndefinedDateTime(),
    DateTime? hiddenAt = const _is.$UndefinedDateTime(),
    _is.UuidValue? acceptedAnswerId = const _is.$UndefinedUuidValue(),
    DateTime? acceptedAt = const _is.$UndefinedDateTime(),
  }) {
    return DiscussionPost(
      id: id is _is.UndefinedSentinel ? this.id : id,
      publishedStudysetId: publishedStudysetId ?? this.publishedStudysetId,
      kind: kind ?? this.kind,
      questionId: questionId is _is.UndefinedSentinel
          ? this.questionId
          : questionId,
      parentId: parentId is _is.UndefinedSentinel ? this.parentId : parentId,
      authUserId: authUserId is _is.UndefinedSentinel
          ? this.authUserId
          : authUserId,
      targetKind: targetKind is String? ? targetKind : this.targetKind,
      targetItem: targetItem is String? ? targetItem : this.targetItem,
      targetVersion: targetVersion is int? ? targetVersion : this.targetVersion,
      topics: topics is String? ? topics : this.topics,
      title: title is String? ? title : this.title,
      body: body ?? this.body,
      createdAt: createdAt ?? this.createdAt,
      editedAt: editedAt is _is.UndefinedSentinel ? this.editedAt : editedAt,
      activeAt: activeAt ?? this.activeAt,
      deletedAt: deletedAt is _is.UndefinedSentinel
          ? this.deletedAt
          : deletedAt,
      hiddenAt: hiddenAt is _is.UndefinedSentinel ? this.hiddenAt : hiddenAt,
      acceptedAnswerId: acceptedAnswerId is _is.UndefinedSentinel
          ? this.acceptedAnswerId
          : acceptedAnswerId,
      acceptedAt: acceptedAt is _is.UndefinedSentinel
          ? this.acceptedAt
          : acceptedAt,
    );
  }
}

class DiscussionPostUpdateTable extends _is.UpdateTable<DiscussionPostTable> {
  DiscussionPostUpdateTable(super.table);

  _is.ColumnValue<int, int> publishedStudysetId(int value) => _is.ColumnValue(
    table.publishedStudysetId,
    value,
  );

  _is.ColumnValue<String, String> kind(String value) => _is.ColumnValue(
    table.kind,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> questionId(
    _is.UuidValue? value,
  ) => _is.ColumnValue(
    table.questionId,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> parentId(
    _is.UuidValue? value,
  ) => _is.ColumnValue(
    table.parentId,
    value,
  );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue? value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<String, String> targetKind(String? value) => _is.ColumnValue(
    table.targetKind,
    value,
  );

  _is.ColumnValue<String, String> targetItem(String? value) => _is.ColumnValue(
    table.targetItem,
    value,
  );

  _is.ColumnValue<int, int> targetVersion(int? value) => _is.ColumnValue(
    table.targetVersion,
    value,
  );

  _is.ColumnValue<String, String> topics(String? value) => _is.ColumnValue(
    table.topics,
    value,
  );

  _is.ColumnValue<String, String> title(String? value) => _is.ColumnValue(
    table.title,
    value,
  );

  _is.ColumnValue<String, String> body(String value) => _is.ColumnValue(
    table.body,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> createdAt(DateTime value) =>
      _is.ColumnValue(
        table.createdAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> editedAt(DateTime? value) =>
      _is.ColumnValue(
        table.editedAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> activeAt(DateTime value) =>
      _is.ColumnValue(
        table.activeAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> deletedAt(DateTime? value) =>
      _is.ColumnValue(
        table.deletedAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> hiddenAt(DateTime? value) =>
      _is.ColumnValue(
        table.hiddenAt,
        value,
      );

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> acceptedAnswerId(
    _is.UuidValue? value,
  ) => _is.ColumnValue(
    table.acceptedAnswerId,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> acceptedAt(DateTime? value) =>
      _is.ColumnValue(
        table.acceptedAt,
        value,
      );
}

class DiscussionPostTable extends _is.Table<_is.UuidValue?> {
  DiscussionPostTable({super.tableRelation})
    : super(tableName: 'discussion_post') {
    updateTable = DiscussionPostUpdateTable(this);
    publishedStudysetId = _is.ColumnInt(
      'publishedStudysetId',
      this,
    );
    kind = _is.ColumnString(
      'kind',
      this,
    );
    questionId = _is.ColumnUuid(
      'questionId',
      this,
    );
    parentId = _is.ColumnUuid(
      'parentId',
      this,
    );
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    targetKind = _is.ColumnString(
      'targetKind',
      this,
    );
    targetItem = _is.ColumnString(
      'targetItem',
      this,
    );
    targetVersion = _is.ColumnInt(
      'targetVersion',
      this,
    );
    topics = _is.ColumnString(
      'topics',
      this,
    );
    title = _is.ColumnString(
      'title',
      this,
    );
    body = _is.ColumnString(
      'body',
      this,
    );
    createdAt = _is.ColumnDateTime(
      'createdAt',
      this,
    );
    editedAt = _is.ColumnDateTime(
      'editedAt',
      this,
    );
    activeAt = _is.ColumnDateTime(
      'activeAt',
      this,
    );
    deletedAt = _is.ColumnDateTime(
      'deletedAt',
      this,
    );
    hiddenAt = _is.ColumnDateTime(
      'hiddenAt',
      this,
    );
    acceptedAnswerId = _is.ColumnUuid(
      'acceptedAnswerId',
      this,
    );
    acceptedAt = _is.ColumnDateTime(
      'acceptedAt',
      this,
    );
  }

  late final DiscussionPostUpdateTable updateTable;

  /// The published studyset discussed; its discussions go with it.
  late final _is.ColumnInt publishedStudysetId;

  /// 'question', 'answer' or 'comment'.
  late final _is.ColumnString kind;

  /// The question an answer or a comment is in; null for a question. What
  /// is in a question goes with it.
  late final _is.ColumnUuid questionId;

  /// What a comment is on, its question or an answer; null otherwise.
  late final _is.ColumnUuid parentId;

  /// Who wrote it; null once it is deleted while others' replies are under
  /// it, which keep it, its title and text gone.
  late final _is.ColumnUuid authUserId;

  /// A question's: what it is about, as the release names it ('studyset'
  /// for the published studyset or a topic in it, 'card', 'note', 'step'),
  /// the item's id, and the release.
  late final _is.ColumnString targetKind;

  late final _is.ColumnString targetItem;

  late final _is.ColumnInt targetVersion;

  /// A question's topics, between bars: the studysets from the published
  /// one down to the one its target is in (`|<id>|<id>|`), so a topic lists
  /// what is asked within it.
  late final _is.ColumnString topics;

  /// A question's title.
  late final _is.ColumnString title;

  /// What it says: rich text (the app's document JSON) for a question or an
  /// answer, plain text for a comment; empty once deleted.
  late final _is.ColumnString body;

  /// When it was written and last edited, in UTC.
  late final _is.ColumnDateTime createdAt;

  late final _is.ColumnDateTime editedAt;

  /// A question's: when anything last happened in it (a post, an edit, an
  /// answer accepted), in UTC, which lists are ordered by; else when it was
  /// written.
  late final _is.ColumnDateTime activeAt;

  /// When its writer deleted it, in UTC, while others' replies are under it.
  late final _is.ColumnDateTime deletedAt;

  /// When the studyset's author hid it, in UTC: then only its writer and the
  /// author see it.
  late final _is.ColumnDateTime hiddenAt;

  /// A question's answer its asker accepted, and when, in UTC.
  late final _is.ColumnUuid acceptedAnswerId;

  late final _is.ColumnDateTime acceptedAt;

  @override
  List<_is.Column> get columns => [
    id,
    publishedStudysetId,
    kind,
    questionId,
    parentId,
    authUserId,
    targetKind,
    targetItem,
    targetVersion,
    topics,
    title,
    body,
    createdAt,
    editedAt,
    activeAt,
    deletedAt,
    hiddenAt,
    acceptedAnswerId,
    acceptedAt,
  ];
}

class DiscussionPostInclude extends _is.IncludeObject {
  DiscussionPostInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<_is.UuidValue?> get table => DiscussionPost.t;
}

class DiscussionPostIncludeList extends _is.IncludeList {
  DiscussionPostIncludeList._({
    _is.WhereExpressionBuilder<DiscussionPostTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(DiscussionPost.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<_is.UuidValue?> get table => DiscussionPost.t;
}

class DiscussionPostRepository {
  const DiscussionPostRepository._();

  /// Returns a list of [DiscussionPost]s matching the given query parameters.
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
  Future<List<DiscussionPost>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DiscussionPostTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DiscussionPostTable>? orderBy,
    _is.OrderByListBuilder<DiscussionPostTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<DiscussionPost>(
      where: where?.call(DiscussionPost.t),
      orderBy: orderBy?.call(DiscussionPost.t),
      orderByList: orderByList?.call(DiscussionPost.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [DiscussionPost]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `DiscussionPost.t`.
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
  _ida.Stream<List<DiscussionPost>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DiscussionPostTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DiscussionPostTable>? orderBy,
    _is.OrderByListBuilder<DiscussionPostTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<DiscussionPost>(
      where: where?.call(DiscussionPost.t),
      orderBy: orderBy?.call(DiscussionPost.t),
      orderByList: orderByList?.call(DiscussionPost.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [DiscussionPost] matching the given query parameters.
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
  Future<DiscussionPost?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DiscussionPostTable>? where,
    int? offset,
    _is.OrderByBuilder<DiscussionPostTable>? orderBy,
    _is.OrderByListBuilder<DiscussionPostTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<DiscussionPost>(
      where: where?.call(DiscussionPost.t),
      orderBy: orderBy?.call(DiscussionPost.t),
      orderByList: orderByList?.call(DiscussionPost.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [DiscussionPost] by its [id] or null if no such row exists.
  Future<DiscussionPost?> findById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<DiscussionPost>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [DiscussionPost]s in the list and returns the inserted rows.
  ///
  /// The returned [DiscussionPost]s will have their `id` fields set.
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
  Future<List<DiscussionPost>> insert(
    _is.DatabaseSession session,
    List<DiscussionPost> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<DiscussionPost>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [DiscussionPost] and returns the inserted row.
  ///
  /// The returned [DiscussionPost] will have its `id` field set.
  Future<DiscussionPost> insertRow(
    _is.DatabaseSession session,
    DiscussionPost row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<DiscussionPost>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [DiscussionPost]s in the list and returns the resulting rows.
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
  /// The returned [DiscussionPost]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<DiscussionPost>> upsert(
    _is.DatabaseSession session,
    List<DiscussionPost> rows, {
    required _is.ColumnSelections<DiscussionPostTable> conflictColumns,
    _is.ColumnSelections<DiscussionPostTable>? updateColumns,
    _is.WhereExpressionBuilder<DiscussionPostTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<DiscussionPost>(
      rows,
      conflictColumns: conflictColumns(DiscussionPost.t),
      updateColumns: updateColumns?.call(DiscussionPost.t),
      updateWhere: updateWhere?.call(DiscussionPost.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [DiscussionPost] and returns the resulting row.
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
  /// The returned [DiscussionPost] will have its `id` field set.
  Future<DiscussionPost?> upsertRow(
    _is.DatabaseSession session,
    DiscussionPost row, {
    required _is.ColumnSelections<DiscussionPostTable> conflictColumns,
    _is.ColumnSelections<DiscussionPostTable>? updateColumns,
    _is.WhereExpressionBuilder<DiscussionPostTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<DiscussionPost>(
      row,
      conflictColumns: conflictColumns(DiscussionPost.t),
      updateColumns: updateColumns?.call(DiscussionPost.t),
      updateWhere: updateWhere?.call(DiscussionPost.t),
      transaction: transaction,
    );
  }

  /// Updates all [DiscussionPost]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<DiscussionPost>> update(
    _is.DatabaseSession session,
    List<DiscussionPost> rows, {
    _is.ColumnSelections<DiscussionPostTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<DiscussionPost>(
      rows,
      columns: columns?.call(DiscussionPost.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [DiscussionPost]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<DiscussionPost> updateRow(
    _is.DatabaseSession session,
    DiscussionPost row, {
    _is.ColumnSelections<DiscussionPostTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<DiscussionPost>(
      row,
      columns: columns?.call(DiscussionPost.t),
      transaction: transaction,
    );
  }

  /// Updates a single [DiscussionPost] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<DiscussionPost?> updateById(
    _is.DatabaseSession session,
    _is.UuidValue id, {
    required _is.ColumnValueListBuilder<DiscussionPostUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<DiscussionPost>(
      id,
      columnValues: columnValues(DiscussionPost.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [DiscussionPost]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<DiscussionPost>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<DiscussionPostUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<DiscussionPostTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<DiscussionPostTable>? orderBy,
    _is.OrderByListBuilder<DiscussionPostTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<DiscussionPost>(
      columnValues: columnValues(DiscussionPost.t.updateTable),
      where: where(DiscussionPost.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(DiscussionPost.t),
      orderByList: orderByList?.call(DiscussionPost.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [DiscussionPost]s in the list and returns the deleted rows.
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
  Future<List<DiscussionPost>> delete(
    _is.DatabaseSession session,
    List<DiscussionPost> rows, {
    _is.OrderByBuilder<DiscussionPostTable>? orderBy,
    _is.OrderByListBuilder<DiscussionPostTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<DiscussionPost>(
      rows,
      orderBy: orderBy?.call(DiscussionPost.t),
      orderByList: orderByList?.call(DiscussionPost.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [DiscussionPost].
  Future<DiscussionPost> deleteRow(
    _is.DatabaseSession session,
    DiscussionPost row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<DiscussionPost>(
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
  Future<List<DiscussionPost>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<DiscussionPostTable> where,
    _is.OrderByBuilder<DiscussionPostTable>? orderBy,
    _is.OrderByListBuilder<DiscussionPostTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<DiscussionPost>(
      where: where(DiscussionPost.t),
      orderBy: orderBy?.call(DiscussionPost.t),
      orderByList: orderByList?.call(DiscussionPost.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<DiscussionPostTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<DiscussionPost>(
      where: where?.call(DiscussionPost.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [DiscussionPost] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<DiscussionPostTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<DiscussionPost>(
      where: where(DiscussionPost.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
