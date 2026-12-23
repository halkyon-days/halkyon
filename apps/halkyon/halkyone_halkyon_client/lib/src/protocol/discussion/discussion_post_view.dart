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
import 'package:halkyone_halkyon_client/src/protocol/protocol.dart'
    as _it1aqsy8;
import 'package:serverpod_client/serverpod_client.dart' as _isc;

import '../feedback/feedback_person.dart' as _i4q3oto5;

/// A question, an answer or a comment as the app shows it.
abstract class DiscussionPostView
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  DiscussionPostView._({
    required this.id,
    required this.kind,
    this.parentId,
    this.by,
    required this.fromAuthor,
    this.title,
    required this.body,
    required this.createdAt,
    this.editedAt,
    required this.deleted,
    required this.hidden,
    required this.mine,
  });

  factory DiscussionPostView({
    required _isc.UuidValue id,
    required String kind,
    _isc.UuidValue? parentId,
    _i4q3oto5.FeedbackPerson? by,
    required bool fromAuthor,
    String? title,
    required String body,
    required DateTime createdAt,
    DateTime? editedAt,
    required bool deleted,
    required bool hidden,
    required bool mine,
  }) = _DiscussionPostViewImpl;

  factory DiscussionPostView.fromJson(Map<String, dynamic> jsonSerialization) {
    return DiscussionPostView(
      id: _isc.UuidValueJsonExtension.fromJson(jsonSerialization['id']),
      kind: jsonSerialization['kind'] as String,
      parentId: jsonSerialization['parentId'] == null
          ? null
          : _isc.UuidValueJsonExtension.fromJson(jsonSerialization['parentId']),
      by: jsonSerialization['by'] == null
          ? null
          : _it1aqsy8.Protocol().deserialize<_i4q3oto5.FeedbackPerson>(
              jsonSerialization['by'],
            ),
      fromAuthor: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['fromAuthor'],
      ),
      title: jsonSerialization['title'] as String?,
      body: jsonSerialization['body'] as String,
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      editedAt: jsonSerialization['editedAt'] == null
          ? null
          : _isc.DateTimeJsonExtension.fromJson(jsonSerialization['editedAt']),
      deleted: _isc.BoolJsonExtension.fromJson(jsonSerialization['deleted']),
      hidden: _isc.BoolJsonExtension.fromJson(jsonSerialization['hidden']),
      mine: _isc.BoolJsonExtension.fromJson(jsonSerialization['mine']),
    );
  }

  _isc.UuidValue id;

  /// 'question', 'answer' or 'comment'.
  String kind;

  /// What a comment is on, its question or an answer; null otherwise.
  _isc.UuidValue? parentId;

  /// Who wrote it, as their public profile shows them; null once deleted,
  /// or when its writer has no public profile any more.
  _i4q3oto5.FeedbackPerson? by;

  /// Whether its writer is the published studyset's author.
  bool fromAuthor;

  /// A question's title.
  String? title;

  /// What it says: rich text (the document's JSON), a comment's plain text;
  /// empty once deleted.
  String body;

  /// When it was written and last edited, in UTC.
  DateTime createdAt;

  DateTime? editedAt;

  bool deleted;

  /// Whether the author hid it: then only its writer and the author see it.
  bool hidden;

  /// Whether the viewer wrote it.
  bool mine;

  /// Returns a shallow copy of this [DiscussionPostView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  DiscussionPostView copyWith({
    _isc.UuidValue? id,
    String? kind,
    _isc.UuidValue? parentId = const _isc.$UndefinedUuidValue(),
    _i4q3oto5.FeedbackPerson? by = const _UndefinedDiscussionPostView$by(),
    bool? fromAuthor,
    String? title,
    String? body,
    DateTime? createdAt,
    DateTime? editedAt = const _isc.$UndefinedDateTime(),
    bool? deleted,
    bool? hidden,
    bool? mine,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'DiscussionPostView',
      'id': id.toJson(),
      'kind': kind,
      if (parentId != null) 'parentId': parentId?.toJson(),
      if (by != null) 'by': by?.toJson(),
      'fromAuthor': fromAuthor,
      if (title != null) 'title': title,
      'body': body,
      'createdAt': createdAt.toJson(),
      if (editedAt != null) 'editedAt': editedAt?.toJson(),
      'deleted': deleted,
      'hidden': hidden,
      'mine': mine,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'DiscussionPostView',
      'id': id.toJson(),
      'kind': kind,
      if (parentId != null) 'parentId': parentId?.toJson(),
      if (by != null) 'by': by?.toJsonForProtocol(),
      'fromAuthor': fromAuthor,
      if (title != null) 'title': title,
      'body': body,
      'createdAt': createdAt.toJson(),
      if (editedAt != null) 'editedAt': editedAt?.toJson(),
      'deleted': deleted,
      'hidden': hidden,
      'mine': mine,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _UndefinedDiscussionPostView$by extends _isc.UndefinedSentinel
    implements _i4q3oto5.FeedbackPerson {
  const _UndefinedDiscussionPostView$by();
}

class _DiscussionPostViewImpl extends DiscussionPostView {
  _DiscussionPostViewImpl({
    required _isc.UuidValue id,
    required String kind,
    _isc.UuidValue? parentId,
    _i4q3oto5.FeedbackPerson? by,
    required bool fromAuthor,
    String? title,
    required String body,
    required DateTime createdAt,
    DateTime? editedAt,
    required bool deleted,
    required bool hidden,
    required bool mine,
  }) : super._(
         id: id,
         kind: kind,
         parentId: parentId,
         by: by,
         fromAuthor: fromAuthor,
         title: title,
         body: body,
         createdAt: createdAt,
         editedAt: editedAt,
         deleted: deleted,
         hidden: hidden,
         mine: mine,
       );

  /// Returns a shallow copy of this [DiscussionPostView]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  DiscussionPostView copyWith({
    _isc.UuidValue? id,
    String? kind,
    _isc.UuidValue? parentId = const _isc.$UndefinedUuidValue(),
    _i4q3oto5.FeedbackPerson? by = const _UndefinedDiscussionPostView$by(),
    bool? fromAuthor,
    Object? title = _Undefined,
    String? body,
    DateTime? createdAt,
    DateTime? editedAt = const _isc.$UndefinedDateTime(),
    bool? deleted,
    bool? hidden,
    bool? mine,
  }) {
    return DiscussionPostView(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      parentId: parentId is _isc.UndefinedSentinel ? this.parentId : parentId,
      by: by is _isc.UndefinedSentinel ? this.by?.copyWith() : by,
      fromAuthor: fromAuthor ?? this.fromAuthor,
      title: title is String? ? title : this.title,
      body: body ?? this.body,
      createdAt: createdAt ?? this.createdAt,
      editedAt: editedAt is _isc.UndefinedSentinel ? this.editedAt : editedAt,
      deleted: deleted ?? this.deleted,
      hidden: hidden ?? this.hidden,
      mine: mine ?? this.mine,
    );
  }
}
