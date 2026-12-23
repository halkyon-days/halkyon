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

import '../discussion/discussion_target.dart' as _iqswgn91;
import '../feedback/feedback_person.dart' as _i4q3oto5;

/// A question as a list shows it.
abstract class DiscussionSummary
    implements _isc.SerializableModel, _isc.ProtocolSerialization {
  DiscussionSummary._({
    required this.questionId,
    required this.publicId,
    required this.studysetTitle,
    required this.title,
    this.asker,
    required this.askerIsAuthor,
    required this.target,
    required this.createdAt,
    required this.activeAt,
    required this.answers,
    required this.accepted,
    required this.deleted,
    required this.hidden,
    required this.mine,
    required this.unseen,
  });

  factory DiscussionSummary({
    required _isc.UuidValue questionId,
    required _isc.UuidValue publicId,
    required String studysetTitle,
    required String title,
    _i4q3oto5.FeedbackPerson? asker,
    required bool askerIsAuthor,
    required _iqswgn91.DiscussionTarget target,
    required DateTime createdAt,
    required DateTime activeAt,
    required int answers,
    required bool accepted,
    required bool deleted,
    required bool hidden,
    required bool mine,
    required bool unseen,
  }) = _DiscussionSummaryImpl;

  factory DiscussionSummary.fromJson(Map<String, dynamic> jsonSerialization) {
    return DiscussionSummary(
      questionId: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['questionId'],
      ),
      publicId: _isc.UuidValueJsonExtension.fromJson(
        jsonSerialization['publicId'],
      ),
      studysetTitle: jsonSerialization['studysetTitle'] as String,
      title: jsonSerialization['title'] as String,
      asker: jsonSerialization['asker'] == null
          ? null
          : _it1aqsy8.Protocol().deserialize<_i4q3oto5.FeedbackPerson>(
              jsonSerialization['asker'],
            ),
      askerIsAuthor: _isc.BoolJsonExtension.fromJson(
        jsonSerialization['askerIsAuthor'],
      ),
      target: _it1aqsy8.Protocol().deserialize<_iqswgn91.DiscussionTarget>(
        jsonSerialization['target'],
      ),
      createdAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['createdAt'],
      ),
      activeAt: _isc.DateTimeJsonExtension.fromJson(
        jsonSerialization['activeAt'],
      ),
      answers: jsonSerialization['answers'] as int,
      accepted: _isc.BoolJsonExtension.fromJson(jsonSerialization['accepted']),
      deleted: _isc.BoolJsonExtension.fromJson(jsonSerialization['deleted']),
      hidden: _isc.BoolJsonExtension.fromJson(jsonSerialization['hidden']),
      mine: _isc.BoolJsonExtension.fromJson(jsonSerialization['mine']),
      unseen: _isc.BoolJsonExtension.fromJson(jsonSerialization['unseen']),
    );
  }

  _isc.UuidValue questionId;

  /// The published studyset it is on, and its title.
  _isc.UuidValue publicId;

  String studysetTitle;

  /// Its title; empty once deleted.
  String title;

  /// Who asked it; null once deleted, or without a public profile.
  _i4q3oto5.FeedbackPerson? asker;

  bool askerIsAuthor;

  /// What it is about.
  _iqswgn91.DiscussionTarget target;

  /// When it was asked, and when anything last happened in it, in UTC.
  DateTime createdAt;

  DateTime activeAt;

  /// How many answers the viewer sees, and whether one is accepted.
  int answers;

  bool accepted;

  bool deleted;

  bool hidden;

  /// Whether the viewer asked it.
  bool mine;

  /// Whether others wrote in it since the viewer last read it, where it is
  /// theirs to follow: they asked, answered or commented, or it is on their
  /// studyset.
  bool unseen;

  /// Returns a shallow copy of this [DiscussionSummary]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  DiscussionSummary copyWith({
    _isc.UuidValue? questionId,
    _isc.UuidValue? publicId,
    String? studysetTitle,
    String? title,
    _i4q3oto5.FeedbackPerson? asker = const _UndefinedDiscussionSummary$asker(),
    bool? askerIsAuthor,
    _iqswgn91.DiscussionTarget? target,
    DateTime? createdAt,
    DateTime? activeAt,
    int? answers,
    bool? accepted,
    bool? deleted,
    bool? hidden,
    bool? mine,
    bool? unseen,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'DiscussionSummary',
      'questionId': questionId.toJson(),
      'publicId': publicId.toJson(),
      'studysetTitle': studysetTitle,
      'title': title,
      if (asker != null) 'asker': asker?.toJson(),
      'askerIsAuthor': askerIsAuthor,
      'target': target.toJson(),
      'createdAt': createdAt.toJson(),
      'activeAt': activeAt.toJson(),
      'answers': answers,
      'accepted': accepted,
      'deleted': deleted,
      'hidden': hidden,
      'mine': mine,
      'unseen': unseen,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'DiscussionSummary',
      'questionId': questionId.toJson(),
      'publicId': publicId.toJson(),
      'studysetTitle': studysetTitle,
      'title': title,
      if (asker != null) 'asker': asker?.toJsonForProtocol(),
      'askerIsAuthor': askerIsAuthor,
      'target': target.toJsonForProtocol(),
      'createdAt': createdAt.toJson(),
      'activeAt': activeAt.toJson(),
      'answers': answers,
      'accepted': accepted,
      'deleted': deleted,
      'hidden': hidden,
      'mine': mine,
      'unseen': unseen,
    };
  }

  @override
  String toString() {
    return _isc.SerializationManager.encode(this);
  }
}

class _UndefinedDiscussionSummary$asker extends _isc.UndefinedSentinel
    implements _i4q3oto5.FeedbackPerson {
  const _UndefinedDiscussionSummary$asker();
}

class _DiscussionSummaryImpl extends DiscussionSummary {
  _DiscussionSummaryImpl({
    required _isc.UuidValue questionId,
    required _isc.UuidValue publicId,
    required String studysetTitle,
    required String title,
    _i4q3oto5.FeedbackPerson? asker,
    required bool askerIsAuthor,
    required _iqswgn91.DiscussionTarget target,
    required DateTime createdAt,
    required DateTime activeAt,
    required int answers,
    required bool accepted,
    required bool deleted,
    required bool hidden,
    required bool mine,
    required bool unseen,
  }) : super._(
         questionId: questionId,
         publicId: publicId,
         studysetTitle: studysetTitle,
         title: title,
         asker: asker,
         askerIsAuthor: askerIsAuthor,
         target: target,
         createdAt: createdAt,
         activeAt: activeAt,
         answers: answers,
         accepted: accepted,
         deleted: deleted,
         hidden: hidden,
         mine: mine,
         unseen: unseen,
       );

  /// Returns a shallow copy of this [DiscussionSummary]
  /// with some or all fields replaced by the given arguments.
  @_isc.useResult
  @override
  DiscussionSummary copyWith({
    _isc.UuidValue? questionId,
    _isc.UuidValue? publicId,
    String? studysetTitle,
    String? title,
    _i4q3oto5.FeedbackPerson? asker = const _UndefinedDiscussionSummary$asker(),
    bool? askerIsAuthor,
    _iqswgn91.DiscussionTarget? target,
    DateTime? createdAt,
    DateTime? activeAt,
    int? answers,
    bool? accepted,
    bool? deleted,
    bool? hidden,
    bool? mine,
    bool? unseen,
  }) {
    return DiscussionSummary(
      questionId: questionId ?? this.questionId,
      publicId: publicId ?? this.publicId,
      studysetTitle: studysetTitle ?? this.studysetTitle,
      title: title ?? this.title,
      asker: asker is _isc.UndefinedSentinel ? this.asker?.copyWith() : asker,
      askerIsAuthor: askerIsAuthor ?? this.askerIsAuthor,
      target: target ?? this.target.copyWith(),
      createdAt: createdAt ?? this.createdAt,
      activeAt: activeAt ?? this.activeAt,
      answers: answers ?? this.answers,
      accepted: accepted ?? this.accepted,
      deleted: deleted ?? this.deleted,
      hidden: hidden ?? this.hidden,
      mine: mine ?? this.mine,
      unseen: unseen ?? this.unseen,
    );
  }
}
