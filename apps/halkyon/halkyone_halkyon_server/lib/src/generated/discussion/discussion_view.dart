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
import 'package:halkyone_halkyon_server/src/generated/protocol.dart'
    as _ig104ati;
import 'package:serverpod/serverpod.dart' as _is;

import '../discussion/discussion_post_view.dart' as _iv1wx9mv;
import '../discussion/discussion_refusal.dart' as _i5ff9exj;
import '../discussion/discussion_target.dart' as _iqswgn91;

/// A discussion as the app shows it: the question, its answers, the accepted
/// one first, then the oldest first, and the comments on both, oldest first.
abstract class DiscussionView
    implements _is.SerializableModel, _is.ProtocolSerialization {
  DiscussionView._({
    required this.question,
    required this.publicId,
    required this.studysetTitle,
    required this.location,
    required this.target,
    required this.answers,
    required this.comments,
    this.acceptedAnswerId,
    required this.asker,
    required this.author,
    this.refusal,
  });

  factory DiscussionView({
    required _iv1wx9mv.DiscussionPostView question,
    required _is.UuidValue publicId,
    required String studysetTitle,
    required String location,
    required _iqswgn91.DiscussionTarget target,
    required List<_iv1wx9mv.DiscussionPostView> answers,
    required List<_iv1wx9mv.DiscussionPostView> comments,
    _is.UuidValue? acceptedAnswerId,
    required bool asker,
    required bool author,
    _i5ff9exj.DiscussionRefusal? refusal,
  }) = _DiscussionViewImpl;

  factory DiscussionView.fromJson(Map<String, dynamic> jsonSerialization) {
    return DiscussionView(
      question: _ig104ati.Protocol().deserialize<_iv1wx9mv.DiscussionPostView>(
        jsonSerialization['question'],
      ),
      publicId: _is.UuidValueJsonExtension.fromJson(
        jsonSerialization['publicId'],
      ),
      studysetTitle: jsonSerialization['studysetTitle'] as String,
      location: jsonSerialization['location'] as String,
      target: _ig104ati.Protocol().deserialize<_iqswgn91.DiscussionTarget>(
        jsonSerialization['target'],
      ),
      answers: _ig104ati.Protocol()
          .deserialize<List<_iv1wx9mv.DiscussionPostView>>(
            jsonSerialization['answers'],
          ),
      comments: _ig104ati.Protocol()
          .deserialize<List<_iv1wx9mv.DiscussionPostView>>(
            jsonSerialization['comments'],
          ),
      acceptedAnswerId: jsonSerialization['acceptedAnswerId'] == null
          ? null
          : _is.UuidValueJsonExtension.fromJson(
              jsonSerialization['acceptedAnswerId'],
            ),
      asker: _is.BoolJsonExtension.fromJson(jsonSerialization['asker']),
      author: _is.BoolJsonExtension.fromJson(jsonSerialization['author']),
      refusal: jsonSerialization['refusal'] == null
          ? null
          : _i5ff9exj.DiscussionRefusal.fromJson(
              (jsonSerialization['refusal'] as String),
            ),
    );
  }

  _iv1wx9mv.DiscussionPostView question;

  /// The published studyset it is on: its public id, title and location.
  _is.UuidValue publicId;

  String studysetTitle;

  String location;

  /// What it is about.
  _iqswgn91.DiscussionTarget target;

  List<_iv1wx9mv.DiscussionPostView> answers;

  List<_iv1wx9mv.DiscussionPostView> comments;

  _is.UuidValue? acceptedAnswerId;

  /// Whether the viewer asked it, and so may accept an answer.
  bool asker;

  /// Whether the viewer is the studyset's author, and so may hide posts.
  bool author;

  /// Why the viewer may not write in it; null when they may.
  _i5ff9exj.DiscussionRefusal? refusal;

  /// Returns a shallow copy of this [DiscussionView]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  DiscussionView copyWith({
    _iv1wx9mv.DiscussionPostView? question,
    _is.UuidValue? publicId,
    String? studysetTitle,
    String? location,
    _iqswgn91.DiscussionTarget? target,
    List<_iv1wx9mv.DiscussionPostView>? answers,
    List<_iv1wx9mv.DiscussionPostView>? comments,
    _is.UuidValue? acceptedAnswerId = const _is.$UndefinedUuidValue(),
    bool? asker,
    bool? author,
    _i5ff9exj.DiscussionRefusal? refusal,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      '__className__': 'DiscussionView',
      'question': question.toJson(),
      'publicId': publicId.toJson(),
      'studysetTitle': studysetTitle,
      'location': location,
      'target': target.toJson(),
      'answers': answers.toJson(valueToJson: (v) => v.toJson()),
      'comments': comments.toJson(valueToJson: (v) => v.toJson()),
      if (acceptedAnswerId != null)
        'acceptedAnswerId': acceptedAnswerId?.toJson(),
      'asker': asker,
      'author': author,
      if (refusal != null) 'refusal': refusal?.toJson(),
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      '__className__': 'DiscussionView',
      'question': question.toJsonForProtocol(),
      'publicId': publicId.toJson(),
      'studysetTitle': studysetTitle,
      'location': location,
      'target': target.toJsonForProtocol(),
      'answers': answers.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      'comments': comments.toJson(valueToJson: (v) => v.toJsonForProtocol()),
      if (acceptedAnswerId != null)
        'acceptedAnswerId': acceptedAnswerId?.toJson(),
      'asker': asker,
      'author': author,
      if (refusal != null) 'refusal': refusal?.toJson(),
    };
  }

  @override
  String toString() {
    return _is.SerializationManager.encode(this);
  }
}

class _Undefined {}

class _DiscussionViewImpl extends DiscussionView {
  _DiscussionViewImpl({
    required _iv1wx9mv.DiscussionPostView question,
    required _is.UuidValue publicId,
    required String studysetTitle,
    required String location,
    required _iqswgn91.DiscussionTarget target,
    required List<_iv1wx9mv.DiscussionPostView> answers,
    required List<_iv1wx9mv.DiscussionPostView> comments,
    _is.UuidValue? acceptedAnswerId,
    required bool asker,
    required bool author,
    _i5ff9exj.DiscussionRefusal? refusal,
  }) : super._(
         question: question,
         publicId: publicId,
         studysetTitle: studysetTitle,
         location: location,
         target: target,
         answers: answers,
         comments: comments,
         acceptedAnswerId: acceptedAnswerId,
         asker: asker,
         author: author,
         refusal: refusal,
       );

  /// Returns a shallow copy of this [DiscussionView]
  /// with some or all fields replaced by the given arguments.
  @_is.useResult
  @override
  DiscussionView copyWith({
    _iv1wx9mv.DiscussionPostView? question,
    _is.UuidValue? publicId,
    String? studysetTitle,
    String? location,
    _iqswgn91.DiscussionTarget? target,
    List<_iv1wx9mv.DiscussionPostView>? answers,
    List<_iv1wx9mv.DiscussionPostView>? comments,
    _is.UuidValue? acceptedAnswerId = const _is.$UndefinedUuidValue(),
    bool? asker,
    bool? author,
    Object? refusal = _Undefined,
  }) {
    return DiscussionView(
      question: question ?? this.question.copyWith(),
      publicId: publicId ?? this.publicId,
      studysetTitle: studysetTitle ?? this.studysetTitle,
      location: location ?? this.location,
      target: target ?? this.target.copyWith(),
      answers: answers ?? this.answers.map((e0) => e0.copyWith()).toList(),
      comments: comments ?? this.comments.map((e0) => e0.copyWith()).toList(),
      acceptedAnswerId: acceptedAnswerId is _is.UndefinedSentinel
          ? this.acceptedAnswerId
          : acceptedAnswerId,
      asker: asker ?? this.asker,
      author: author ?? this.author,
      refusal: refusal is _i5ff9exj.DiscussionRefusal? ? refusal : this.refusal,
    );
  }
}
