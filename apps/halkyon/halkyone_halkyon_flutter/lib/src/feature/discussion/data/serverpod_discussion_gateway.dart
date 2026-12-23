import 'dart:convert';
import 'dart:developer';

import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/core/profile/public_person.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/data/discussion_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/discussion/model/discussion.dart';

/// [DiscussionGateway] asking the instance through the Serverpod client.
/// A question of a kind this app doesn't know, or rich text in a newer
/// format, is left out or shown without it.
class ServerpodDiscussionGateway(final protocol.Client _client)
    implements DiscussionGateway {
  @override
  Future<List<DiscussionSummary>> list(
    String publicId, {
    String? topic,
    DiscussionTarget? item,
    String? query,
    int page = 0,
  }) => _call(
    () async => [
      for (final summary in await _client.discussions.list(
        _uuid(publicId),
        topic: topic,
        item: item == null ? null : _targetOut(item),
        query: query,
        page: page,
      ))
        ?_summary(summary),
    ],
  );

  @override
  Future<Discussion> read(String questionId) => _call(
    () async => _discussion(await _client.discussions.read(_uuid(questionId))),
  );

  @override
  Future<DiscussionRefusal?> askRefusal(String publicId) => _call(
    () async => switch (await _client.discussions.askRefusal(_uuid(publicId))) {
      final refusal? => _refusal(refusal),
      null => null,
    },
  );

  @override
  Future<String> ask(
    String publicId,
    DiscussionTarget target,
    String title,
    RichContent content,
  ) => _call(
    () async => (await _client.discussion.ask(
      _uuid(publicId),
      _targetOut(target),
      title,
      jsonEncode(content.toJson()),
    )).uuid,
  );

  @override
  Future<String> answer(String questionId, RichContent content) => _call(
    () async => (await _client.discussion.answer(
      _uuid(questionId),
      jsonEncode(content.toJson()),
    )).uuid,
  );

  @override
  Future<String> comment(String onId, String text) => _call(
    () async => (await _client.discussion.comment(_uuid(onId), text)).uuid,
  );

  @override
  Future<void> edit(String postId, RichContent content, {String? title}) =>
      _call(
        () => _client.discussion.edit(
          _uuid(postId),
          jsonEncode(content.toJson()),
          title: title,
        ),
      );

  @override
  Future<void> editComment(String commentId, String text) =>
      _call(() => _client.discussion.edit(_uuid(commentId), text));

  @override
  Future<void> delete(String postId) =>
      _call(() => _client.discussion.delete(_uuid(postId)));

  @override
  Future<void> accept(String questionId, String? answerId) => _call(
    () => _client.discussion.accept(
      _uuid(questionId),
      answerId == null ? null : _uuid(answerId),
    ),
  );

  @override
  Future<void> hide(String postId, {required bool hidden}) =>
      _call(() => _client.discussion.hide(_uuid(postId), hidden));

  @override
  Future<List<DiscussionSummary>> inbox() => _call(
    () async => [
      for (final summary in await _client.discussion.inbox())
        ?_summary(summary),
    ],
  );

  @override
  Future<int> unseen() => _call(_client.discussion.unseen);

  @override
  Future<void> markSeen(String questionId) =>
      _call(() => _client.discussion.markSeen(_uuid(questionId)));

  @override
  Future<void> block(String handle) => _call(() => _client.inbox.block(handle));

  /// Runs [call], its refusals and what is missing as this app's own.
  static Future<T> _call<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on protocol.DiscussionRefusedException catch (error) {
      throw DiscussionRefusedException(_refusal(error.reason));
    } on protocol.NotFoundException {
      throw DiscussionMissing();
    }
  }

  static protocol.UuidValue _uuid(String id) =>
      protocol.UuidValue.withValidation(id);

  static protocol.DiscussionTarget _targetOut(DiscussionTarget target) =>
      protocol.DiscussionTarget(
        kind: target.kind.name,
        item: target.item,
        version: target.version,
      );

  static DiscussionTarget? _target(protocol.DiscussionTarget target) =>
      switch (DiscussionTargetKind.values.asNameMap()[target.kind]) {
        final kind? => DiscussionTarget(
          kind: kind,
          item: target.item,
          version: target.version,
        ),
        null => null,
      };

  static DiscussionRefusal _refusal(protocol.DiscussionRefusal refusal) =>
      DiscussionRefusal.values.asNameMap()[refusal.name] ??
      DiscussionRefusal.empty;

  static PublicPerson? _person(protocol.FeedbackPerson? person) =>
      person == null
      ? null
      : PublicPerson(
          handle: person.handle,
          displayName: person.displayName,
          avatarUrl: person.avatarUrl,
        );

  DiscussionSummary? _summary(protocol.DiscussionSummary summary) {
    final target = _target(summary.target);
    if (target == null) {
      return null;
    }
    return DiscussionSummary(
      questionId: summary.questionId.uuid,
      publicId: summary.publicId.uuid,
      studysetTitle: summary.studysetTitle,
      title: summary.title,
      asker: _person(summary.asker),
      askerIsAuthor: summary.askerIsAuthor,
      target: target,
      createdAt: summary.createdAt,
      activeAt: summary.activeAt,
      answers: summary.answers,
      accepted: summary.accepted,
      deleted: summary.deleted,
      hidden: summary.hidden,
      mine: summary.mine,
      unseen: summary.unseen,
    );
  }

  Discussion _discussion(protocol.DiscussionView view) => Discussion(
    question: _post(view.question),
    publicId: view.publicId.uuid,
    studysetTitle: view.studysetTitle,
    location: view.location,
    target:
        _target(view.target) ??
        DiscussionTarget(
          kind: DiscussionTargetKind.studyset,
          item: view.target.item,
          version: view.target.version,
        ),
    answers: [for (final answer in view.answers) _post(answer)],
    comments: [for (final comment in view.comments) _post(comment)],
    acceptedAnswerId: view.acceptedAnswerId?.uuid,
    asker: view.asker,
    author: view.author,
    refusal: switch (view.refusal) {
      final refusal? => _refusal(refusal),
      null => null,
    },
  );

  DiscussionPost _post(protocol.DiscussionPostView post) {
    final kind =
        DiscussionPostKind.values.asNameMap()[post.kind] ??
        DiscussionPostKind.comment;
    return DiscussionPost(
      id: post.id.uuid,
      kind: kind,
      createdAt: post.createdAt,
      parentId: post.parentId?.uuid,
      by: _person(post.by),
      fromAuthor: post.fromAuthor,
      title: post.title ?? '',
      content: kind == DiscussionPostKind.comment || post.deleted
          ? null
          : _content(post.body),
      text: kind == DiscussionPostKind.comment ? post.body : '',
      editedAt: post.editedAt,
      deleted: post.deleted,
      hidden: post.hidden,
      mine: post.mine,
    );
  }

  /// [body] as rich text; null for what this app can't read.
  static RichContent? _content(String body) {
    try {
      return RichContent.fromJson(jsonDecode(body) as Map<String, Object?>);
    } on Object catch (error) {
      log('A post this app can’t read', name: 'Discussions', error: error);
      return null;
    }
  }
}
