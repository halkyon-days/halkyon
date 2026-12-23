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

import 'package:halkyone_base_server/src/generated/protocol.dart' as _i4jw3l1y;
import 'package:serverpod/serverpod.dart' as _is;

/// A person's public face (Halkyon's ADR 0005, rule 2; ADR 0016): the
/// handle others find them by on the instance's account domain
/// (`ada@halkyon.eu`), a display name, a bio, links and an avatar,
/// the same in every service of the instance. Only people with an identity
/// have one; deleting the person deletes it. Never sent as it is: apps get a
/// `Profile`, without the person's id.
abstract class PublicProfile
    implements _is.TableRow<int?>, _is.ProtocolSerialization {
  PublicProfile._({
    this.id,
    required this.authUserId,
    required this.handle,
    required this.handleKey,
    required this.displayName,
    required this.bio,
    required this.links,
    this.verifiedLinks,
    this.avatarHash,
    this.firstPublishedAt,
    required this.updatedAt,
  });

  factory PublicProfile({
    int? id,
    required _is.UuidValue authUserId,
    required String handle,
    required String handleKey,
    required String displayName,
    required String bio,
    required List<String> links,
    List<String>? verifiedLinks,
    String? avatarHash,
    DateTime? firstPublishedAt,
    required DateTime updatedAt,
  }) = _PublicProfileImpl;

  factory PublicProfile.fromJson(Map<String, dynamic> jsonSerialization) {
    return PublicProfile(
      id: jsonSerialization['id'] as int?,
      authUserId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['authUserId'],
      ),
      handle: jsonSerialization['handle'] as String,
      handleKey: jsonSerialization['handleKey'] as String,
      displayName: jsonSerialization['displayName'] as String,
      bio: jsonSerialization['bio'] as String,
      links: _i4jw3l1y.Protocol().deserialize<List<String>>(
        jsonSerialization['links'],
      ),
      verifiedLinks: jsonSerialization['verifiedLinks'] == null
          ? null
          : _i4jw3l1y.Protocol().deserialize<List<String>>(
              jsonSerialization['verifiedLinks'],
            ),
      avatarHash: jsonSerialization['avatarHash'] as String?,
      firstPublishedAt: jsonSerialization['firstPublishedAt'] == null
          ? null
          : _is.DateTimeJsonExtension.fromJson(
              jsonSerialization['firstPublishedAt'],
            ),
      updatedAt: _is.DateTimeJsonExtension.fromJson(
        jsonSerialization['updatedAt'],
      ),
    );
  }

  static final t = PublicProfileTable();

  static const db = PublicProfileRepository._();

  @override
  int? id;

  /// The person: the AuthUser's id.
  _is.UuidValue authUserId;

  /// The handle as its person wrote it (`Ada`).
  String handle;

  /// The handle in lower case: handles are one whatever their case.
  String handleKey;

  /// The name shown beside the handle; empty for none.
  String displayName;

  /// A few words about the person; empty for none.
  String bio;

  /// Pages about the person (their site, their other accounts), absolute
  /// HTTP(S) URLs, in their order.
  List<String> links;

  /// Those of [links] whose pages link back to the profile's page with
  /// `rel="me"`, as checked when asked (ADR 0011); null for none. A link
  /// changed, or a handle, loses its check.
  List<String>? verifiedLinks;

  /// The SHA-256 of their avatar, a PNG in the public storage at
  /// `avatars/<hash>.png` (named by its content, never by the person, so its
  /// URL tells nothing about whose it is); null for none.
  String? avatarHash;

  /// When the person first published; the handle can't change from then
  /// on, as followers and links refer to it. Null until then.
  DateTime? firstPublishedAt;

  /// When the profile last changed, in UTC.
  DateTime updatedAt;

  @override
  _is.Table<int?> get table => t;

  /// Returns a shallow copy of this [PublicProfile]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  PublicProfile copyWith({
    int? id,
    _is.UuidValue? authUserId,
    String? handle,
    String? handleKey,
    String? displayName,
    String? bio,
    List<String>? links,
    List<String>? verifiedLinks = const _is.$UndefinedList<String>(),
    String? avatarHash,
    DateTime? firstPublishedAt = const _is.$UndefinedDateTime(),
    DateTime? updatedAt,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'halkyone_base.PublicProfile',
      if (id != null) 'id': id,
      'authUserId': authUserId.toJson(),
      'handle': handle,
      'handleKey': handleKey,
      'displayName': displayName,
      'bio': bio,
      'links': links.toJson(),
      if (verifiedLinks != null) 'verifiedLinks': verifiedLinks?.toJson(),
      if (avatarHash != null) 'avatarHash': avatarHash,
      if (firstPublishedAt != null)
        'firstPublishedAt': firstPublishedAt?.toJson(),
      'updatedAt': updatedAt.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {};
  }

  static PublicProfileInclude include() {
    return PublicProfileInclude._();
  }

  static PublicProfileIncludeList includeList({
    _is.WhereExpressionBuilder<PublicProfileTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PublicProfileTable>? orderBy,
    _is.OrderByListBuilder<PublicProfileTable>? orderByList,
    PublicProfileInclude? include,
  }) {
    return PublicProfileIncludeList._(
      where: where,
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(PublicProfile.t),
      orderByList: orderByList?.call(PublicProfile.t),
      include: include,
    );
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _PublicProfileImpl extends PublicProfile {
  _PublicProfileImpl({
    int? id,
    required _is.UuidValue authUserId,
    required String handle,
    required String handleKey,
    required String displayName,
    required String bio,
    required List<String> links,
    List<String>? verifiedLinks,
    String? avatarHash,
    DateTime? firstPublishedAt,
    required DateTime updatedAt,
  }) : super._(
         id: id,
         authUserId: authUserId,
         handle: handle,
         handleKey: handleKey,
         displayName: displayName,
         bio: bio,
         links: links,
         verifiedLinks: verifiedLinks,
         avatarHash: avatarHash,
         firstPublishedAt: firstPublishedAt,
         updatedAt: updatedAt,
       );

  /// Returns a shallow copy of this [PublicProfile]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  PublicProfile copyWith({
    Object? id = _Undefined,
    _is.UuidValue? authUserId,
    String? handle,
    String? handleKey,
    String? displayName,
    String? bio,
    List<String>? links,
    List<String>? verifiedLinks = const _is.$UndefinedList<String>(),
    Object? avatarHash = _Undefined,
    DateTime? firstPublishedAt = const _is.$UndefinedDateTime(),
    DateTime? updatedAt,
  }) {
    return PublicProfile(
      id: id is int? ? id : this.id,
      authUserId: authUserId ?? this.authUserId,
      handle: handle ?? this.handle,
      handleKey: handleKey ?? this.handleKey,
      displayName: displayName ?? this.displayName,
      bio: bio ?? this.bio,
      links: links ?? this.links.map((e0) => e0).toList(),
      verifiedLinks: verifiedLinks is _is.UndefinedSentinel
          ? this.verifiedLinks?.map((e0) => e0).toList()
          : verifiedLinks,
      avatarHash: avatarHash is String? ? avatarHash : this.avatarHash,
      firstPublishedAt: firstPublishedAt is _is.UndefinedSentinel
          ? this.firstPublishedAt
          : firstPublishedAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class PublicProfileUpdateTable extends _is.UpdateTable<PublicProfileTable> {
  PublicProfileUpdateTable(super.table);

  _is.ColumnValue<_is.UuidValue, _is.UuidValue> authUserId(
    _is.UuidValue value,
  ) => _is.ColumnValue(
    table.authUserId,
    value,
  );

  _is.ColumnValue<String, String> handle(String value) => _is.ColumnValue(
    table.handle,
    value,
  );

  _is.ColumnValue<String, String> handleKey(String value) => _is.ColumnValue(
    table.handleKey,
    value,
  );

  _is.ColumnValue<String, String> displayName(String value) => _is.ColumnValue(
    table.displayName,
    value,
  );

  _is.ColumnValue<String, String> bio(String value) => _is.ColumnValue(
    table.bio,
    value,
  );

  _is.ColumnValue<List<String>, List<String>> links(List<String> value) =>
      _is.ColumnValue(
        table.links,
        value,
      );

  _is.ColumnValue<List<String>, List<String>> verifiedLinks(
    List<String>? value,
  ) => _is.ColumnValue(
    table.verifiedLinks,
    value,
  );

  _is.ColumnValue<String, String> avatarHash(String? value) => _is.ColumnValue(
    table.avatarHash,
    value,
  );

  _is.ColumnValue<DateTime, DateTime> firstPublishedAt(DateTime? value) =>
      _is.ColumnValue(
        table.firstPublishedAt,
        value,
      );

  _is.ColumnValue<DateTime, DateTime> updatedAt(DateTime value) =>
      _is.ColumnValue(
        table.updatedAt,
        value,
      );
}

class PublicProfileTable extends _is.Table<int?> {
  PublicProfileTable({super.tableRelation})
    : super(tableName: 'public_profile') {
    updateTable = PublicProfileUpdateTable(this);
    authUserId = _is.ColumnUuid(
      'authUserId',
      this,
    );
    handle = _is.ColumnString(
      'handle',
      this,
    );
    handleKey = _is.ColumnString(
      'handleKey',
      this,
    );
    displayName = _is.ColumnString(
      'displayName',
      this,
    );
    bio = _is.ColumnString(
      'bio',
      this,
    );
    links = _is.ColumnSerializable<List<String>>(
      'links',
      this,
    );
    verifiedLinks = _is.ColumnSerializable<List<String>>(
      'verifiedLinks',
      this,
    );
    avatarHash = _is.ColumnString(
      'avatarHash',
      this,
    );
    firstPublishedAt = _is.ColumnDateTime(
      'firstPublishedAt',
      this,
    );
    updatedAt = _is.ColumnDateTime(
      'updatedAt',
      this,
    );
  }

  late final PublicProfileUpdateTable updateTable;

  /// The person: the AuthUser's id.
  late final _is.ColumnUuid authUserId;

  /// The handle as its person wrote it (`Ada`).
  late final _is.ColumnString handle;

  /// The handle in lower case: handles are one whatever their case.
  late final _is.ColumnString handleKey;

  /// The name shown beside the handle; empty for none.
  late final _is.ColumnString displayName;

  /// A few words about the person; empty for none.
  late final _is.ColumnString bio;

  /// Pages about the person (their site, their other accounts), absolute
  /// HTTP(S) URLs, in their order.
  late final _is.ColumnSerializable<List<String>> links;

  /// Those of [links] whose pages link back to the profile's page with
  /// `rel="me"`, as checked when asked (ADR 0011); null for none. A link
  /// changed, or a handle, loses its check.
  late final _is.ColumnSerializable<List<String>> verifiedLinks;

  /// The SHA-256 of their avatar, a PNG in the public storage at
  /// `avatars/<hash>.png` (named by its content, never by the person, so its
  /// URL tells nothing about whose it is); null for none.
  late final _is.ColumnString avatarHash;

  /// When the person first published; the handle can't change from then
  /// on, as followers and links refer to it. Null until then.
  late final _is.ColumnDateTime firstPublishedAt;

  /// When the profile last changed, in UTC.
  late final _is.ColumnDateTime updatedAt;

  @override
  List<_is.Column> get columns => [
    id,
    authUserId,
    handle,
    handleKey,
    displayName,
    bio,
    links,
    verifiedLinks,
    avatarHash,
    firstPublishedAt,
    updatedAt,
  ];
}

class PublicProfileInclude extends _is.IncludeObject {
  PublicProfileInclude._();

  @override
  Map<String, _is.Include?> get includes => {};

  @override
  _is.Table<int?> get table => PublicProfile.t;
}

class PublicProfileIncludeList extends _is.IncludeList {
  PublicProfileIncludeList._({
    _is.WhereExpressionBuilder<PublicProfileTable>? where,
    super.limit,
    super.offset,
    super.orderBy,
    super.orderByList,
    super.include,
  }) {
    super.where = where?.call(PublicProfile.t);
  }

  @override
  Map<String, _is.Include?> get includes => include?.includes ?? {};

  @override
  _is.Table<int?> get table => PublicProfile.t;
}

class PublicProfileRepository {
  const PublicProfileRepository._();

  /// Returns a list of [PublicProfile]s matching the given query parameters.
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
  Future<List<PublicProfile>> find(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PublicProfileTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PublicProfileTable>? orderBy,
    _is.OrderByListBuilder<PublicProfileTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.find<PublicProfile>(
      where: where?.call(PublicProfile.t),
      orderBy: orderBy?.call(PublicProfile.t),
      orderByList: orderByList?.call(PublicProfile.t),
      limit: limit,
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Emits [PublicProfile]s matching the given query parameters every time the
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
  /// to that set. Pass [Table] instances such as `PublicProfile.t`.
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
  _ida.Stream<List<PublicProfile>> watch(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PublicProfileTable>? where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PublicProfileTable>? orderBy,
    _is.OrderByListBuilder<PublicProfileTable>? orderByList,
    Duration? throttle = const Duration(milliseconds: 30),
    Iterable<_is.Table>? alsoTriggerOnTables,
  }) {
    return session.db.watch<PublicProfile>(
      where: where?.call(PublicProfile.t),
      orderBy: orderBy?.call(PublicProfile.t),
      orderByList: orderByList?.call(PublicProfile.t),
      limit: limit,
      offset: offset,
      throttle: throttle,
      alsoTriggerOnTables: alsoTriggerOnTables,
    );
  }

  /// Returns the first matching [PublicProfile] matching the given query parameters.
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
  Future<PublicProfile?> findFirstRow(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PublicProfileTable>? where,
    int? offset,
    _is.OrderByBuilder<PublicProfileTable>? orderBy,
    _is.OrderByListBuilder<PublicProfileTable>? orderByList,
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findFirstRow<PublicProfile>(
      where: where?.call(PublicProfile.t),
      orderBy: orderBy?.call(PublicProfile.t),
      orderByList: orderByList?.call(PublicProfile.t),
      offset: offset,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Finds a single [PublicProfile] by its [id] or null if no such row exists.
  Future<PublicProfile?> findById(
    _is.DatabaseSession session,
    int id, {
    _is.Transaction? transaction,
    _is.LockMode? lockMode,
    _is.LockBehavior? lockBehavior,
  }) async {
    return session.db.findById<PublicProfile>(
      id,
      transaction: transaction,
      lockMode: lockMode,
      lockBehavior: lockBehavior,
    );
  }

  /// Inserts all [PublicProfile]s in the list and returns the inserted rows.
  ///
  /// The returned [PublicProfile]s will have their `id` fields set.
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
  Future<List<PublicProfile>> insert(
    _is.DatabaseSession session,
    List<PublicProfile> rows, {
    _is.Transaction? transaction,
    bool ignoreConflicts = false,
    bool noReturn = false,
  }) async {
    return session.db.insert<PublicProfile>(
      rows,
      transaction: transaction,
      ignoreConflicts: ignoreConflicts,
      noReturn: noReturn,
    );
  }

  /// Inserts a single [PublicProfile] and returns the inserted row.
  ///
  /// The returned [PublicProfile] will have its `id` field set.
  Future<PublicProfile> insertRow(
    _is.DatabaseSession session,
    PublicProfile row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.insertRow<PublicProfile>(
      row,
      transaction: transaction,
    );
  }

  /// Upserts all [PublicProfile]s in the list and returns the resulting rows.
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
  /// The returned [PublicProfile]s will have their `id` fields set.
  ///
  /// This is an atomic operation, meaning that if one of the rows fails,
  /// none of the rows will be affected.
  ///
  /// If [noReturn] is set to `true`, the resulting rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PublicProfile>> upsert(
    _is.DatabaseSession session,
    List<PublicProfile> rows, {
    required _is.ColumnSelections<PublicProfileTable> conflictColumns,
    _is.ColumnSelections<PublicProfileTable>? updateColumns,
    _is.WhereExpressionBuilder<PublicProfileTable>? updateWhere,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.upsert<PublicProfile>(
      rows,
      conflictColumns: conflictColumns(PublicProfile.t),
      updateColumns: updateColumns?.call(PublicProfile.t),
      updateWhere: updateWhere?.call(PublicProfile.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Upserts a single [PublicProfile] and returns the resulting row.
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
  /// The returned [PublicProfile] will have its `id` field set.
  Future<PublicProfile?> upsertRow(
    _is.DatabaseSession session,
    PublicProfile row, {
    required _is.ColumnSelections<PublicProfileTable> conflictColumns,
    _is.ColumnSelections<PublicProfileTable>? updateColumns,
    _is.WhereExpressionBuilder<PublicProfileTable>? updateWhere,
    _is.Transaction? transaction,
  }) async {
    return session.db.upsertRow<PublicProfile>(
      row,
      conflictColumns: conflictColumns(PublicProfile.t),
      updateColumns: updateColumns?.call(PublicProfile.t),
      updateWhere: updateWhere?.call(PublicProfile.t),
      transaction: transaction,
    );
  }

  /// Updates all [PublicProfile]s in the list and returns the updated rows. If
  /// [columns] is provided, only those columns will be updated. Defaults to
  /// all columns.
  /// This is an atomic operation, meaning that if one of the rows fails to
  /// update, none of the rows will be updated.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PublicProfile>> update(
    _is.DatabaseSession session,
    List<PublicProfile> rows, {
    _is.ColumnSelections<PublicProfileTable>? columns,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.update<PublicProfile>(
      rows,
      columns: columns?.call(PublicProfile.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Updates a single [PublicProfile]. The row needs to have its id set.
  /// Optionally, a list of [columns] can be provided to only update those
  /// columns. Defaults to all columns.
  Future<PublicProfile> updateRow(
    _is.DatabaseSession session,
    PublicProfile row, {
    _is.ColumnSelections<PublicProfileTable>? columns,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateRow<PublicProfile>(
      row,
      columns: columns?.call(PublicProfile.t),
      transaction: transaction,
    );
  }

  /// Updates a single [PublicProfile] by its [id] with the specified [columnValues].
  /// Returns the updated row or null if no row with the given id exists.
  Future<PublicProfile?> updateById(
    _is.DatabaseSession session,
    int id, {
    required _is.ColumnValueListBuilder<PublicProfileUpdateTable> columnValues,
    _is.Transaction? transaction,
  }) async {
    return session.db.updateById<PublicProfile>(
      id,
      columnValues: columnValues(PublicProfile.t.updateTable),
      transaction: transaction,
    );
  }

  /// Updates all [PublicProfile]s matching the [where] expression with the specified [columnValues].
  /// Returns the list of updated rows.
  ///
  /// If [noReturn] is set to `true`, the updated rows are not read back from
  /// the database and an empty list is returned. This avoids the overhead of
  /// transferring and deserializing the rows when the result is not needed.
  Future<List<PublicProfile>> updateWhere(
    _is.DatabaseSession session, {
    required _is.ColumnValueListBuilder<PublicProfileUpdateTable> columnValues,
    required _is.WhereExpressionBuilder<PublicProfileTable> where,
    int? limit,
    int? offset,
    _is.OrderByBuilder<PublicProfileTable>? orderBy,
    _is.OrderByListBuilder<PublicProfileTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.updateWhere<PublicProfile>(
      columnValues: columnValues(PublicProfile.t.updateTable),
      where: where(PublicProfile.t),
      limit: limit,
      offset: offset,
      orderBy: orderBy?.call(PublicProfile.t),
      orderByList: orderByList?.call(PublicProfile.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes all [PublicProfile]s in the list and returns the deleted rows.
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
  Future<List<PublicProfile>> delete(
    _is.DatabaseSession session,
    List<PublicProfile> rows, {
    _is.OrderByBuilder<PublicProfileTable>? orderBy,
    _is.OrderByListBuilder<PublicProfileTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.delete<PublicProfile>(
      rows,
      orderBy: orderBy?.call(PublicProfile.t),
      orderByList: orderByList?.call(PublicProfile.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Deletes a single [PublicProfile].
  Future<PublicProfile> deleteRow(
    _is.DatabaseSession session,
    PublicProfile row, {
    _is.Transaction? transaction,
  }) async {
    return session.db.deleteRow<PublicProfile>(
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
  Future<List<PublicProfile>> deleteWhere(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<PublicProfileTable> where,
    _is.OrderByBuilder<PublicProfileTable>? orderBy,
    _is.OrderByListBuilder<PublicProfileTable>? orderByList,
    _is.Transaction? transaction,
    bool noReturn = false,
  }) async {
    return session.db.deleteWhere<PublicProfile>(
      where: where(PublicProfile.t),
      orderBy: orderBy?.call(PublicProfile.t),
      orderByList: orderByList?.call(PublicProfile.t),
      transaction: transaction,
      noReturn: noReturn,
    );
  }

  /// Counts the number of rows matching the [where] expression. If omitted,
  /// will return the count of all rows in the table.
  Future<int> count(
    _is.DatabaseSession session, {
    _is.WhereExpressionBuilder<PublicProfileTable>? where,
    int? limit,
    _is.Transaction? transaction,
  }) async {
    return session.db.count<PublicProfile>(
      where: where?.call(PublicProfile.t),
      limit: limit,
      transaction: transaction,
    );
  }

  /// Acquires row-level locks on [PublicProfile] rows matching the [where] expression.
  Future<void> lockRows(
    _is.DatabaseSession session, {
    required _is.WhereExpressionBuilder<PublicProfileTable> where,
    required _is.LockMode lockMode,
    required _is.Transaction transaction,
    _is.LockBehavior lockBehavior = _is.LockBehavior.wait,
  }) async {
    return session.db.lockRows<PublicProfile>(
      where: where(PublicProfile.t),
      lockMode: lockMode,
      lockBehavior: lockBehavior,
      transaction: transaction,
    );
  }
}
