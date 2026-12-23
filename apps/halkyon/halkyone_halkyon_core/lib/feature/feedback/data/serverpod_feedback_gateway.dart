import 'dart:convert';
import 'dart:developer';
import 'dart:typed_data';

import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/core/profile/public_person.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_envelopes.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_gateway.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_payload.dart';
import 'package:halkyone_halkyon_core/feature/feedback/model/feedback.dart';

/// [FeedbackServerGateway] asking the instance through the Serverpod
/// client. A thread or reply this app can't read is left out; one within a
/// shared space is opened through [_envelopes] (Halkyon's ADR 0044, D46),
/// and named by its studyset's title here.
class ServerpodFeedbackGateway(
  final protocol.Client _client,
  final FeedbackEnvelopes _envelopes,
) implements FeedbackServerGateway {
  @override
  Future<List<FeedbackThread>> threadsOf(String publicId) async =>
      await _threads(
        await _client.feedback.threadsOf(
          protocol.UuidValue.withValidation(publicId),
        ),
      );

  @override
  Future<List<FeedbackThread>> threadsInSpace(String space) async =>
      await _threads(
        await _client.feedback.threadsInSpace(
          protocol.UuidValue.withValidation(space),
        ),
      );

  @override
  Future<List<FeedbackThread>> inbox() async =>
      await _threads(await _client.inbox.inbox());

  @override
  Future<int> unseen() => _client.inbox.unseen();

  @override
  Future<void> markSeen(String threadId) =>
      _client.inbox.markSeen(protocol.UuidValue.withValidation(threadId));

  @override
  Future<void> block(String handle) => _client.inbox.block(handle);

  @override
  Future<void> unblock(String handle) => _client.inbox.unblock(handle);

  @override
  Future<List<String>> blockedPeople() => _client.inbox.blockedPeople();

  @override
  Future<Uint8List> file(String threadId, String sha256) async =>
      Uint8List.sublistView(
        await _client.inbox.file(
          protocol.UuidValue.withValidation(threadId),
          sha256,
        ),
      );

  @override
  Future<Uint8List> draftFile(String threadId, String assetId) async =>
      Uint8List.sublistView(
        await _client.feedback.draftFile(
          protocol.UuidValue.withValidation(threadId),
          protocol.UuidValue.withValidation(assetId),
        ),
      );

  Future<List<FeedbackThread>> _threads(
    List<protocol.FeedbackView> views,
  ) async => [
    for (final view in views) ?await _thread(view),
  ];

  Future<FeedbackThread?> _thread(protocol.FeedbackView view) async {
    try {
      final space = view.space?.uuid;
      final (
        :target,
        :body,
        :category,
        :proposed,
        :files,
        :studysetId,
        :draft,
      ) = switch (space) {
        null => decodeThreadPayload(view.payload),
        _ => decodeThreadBytes(
          _opened(
                view.payload,
                keyId: view.keyId,
                nonce: view.nonce,
                table: 'feedback_thread',
                id: view.threadId.uuid,
                bound: 'space:$space',
              ) ??
              (throw const FormatException('A thread not opened.')),
        ),
      };
      if (space != null && studysetId == null) {
        throw const FormatException('A thread in a space names no studyset.');
      }
      return FeedbackThread(
        threadId: view.threadId.uuid,
        publicId: view.publicId.uuid,
        studysetTitle: studysetId == null
            ? view.studysetTitle
            : await _envelopes.titleOf(studysetId),
        location: view.location,
        space: space,
        studysetId: studysetId,
        kind:
            _kinds[view.kind] ??
            (throw const FormatException('A thread of a kind not known.')),
        writer: _person(view.writer),
        target: target,
        createdAt: view.createdAt,
        category: category,
        body: body,
        proposed: proposed,
        files: files,
        draft: draft,
        messages: [
          for (final message in view.messages)
            if (_reply(message, view.threadId.uuid, space) case (
              :final body,
              :final draft,
              :final taken,
            ))
              FeedbackMessage(
                id: message.id.uuid,
                by: _person(message.by),
                fromAuthor: message.fromAuthor,
                body: body,
                createdAt: message.createdAt,
                draft: draft,
                taken: taken,
              ),
        ],
        status:
            FeedbackStatus.values.asNameMap()[view.status] ??
            FeedbackStatus.open,
        hidden: view.hidden,
        mine: view.mine,
        forMe: view.forMe,
        unseen: view.unseen,
      );
    } on FormatException catch (error) {
      log(
        'Skipped thread ${view.threadId}: ${error.message}',
        name: 'Feedback',
      );
      return null;
    }
  }

  /// A reply's text; null where it can't be read. Within a shared space
  /// it is opened as sealed for its thread.
  ({String body, DraftRef? draft, List<String>? taken})? _reply(
    protocol.FeedbackMessageView message,
    String threadId,
    String? space,
  ) {
    try {
      if (space == null) {
        return decodeReplyBytes(
          ByteData.sublistView(utf8.encode(message.payload)),
        );
      }
      final opened = _opened(
        message.payload,
        keyId: message.keyId,
        nonce: message.nonce,
        table: 'feedback_message',
        id: message.id.uuid,
        bound: 'thread:$threadId',
      );
      return opened == null ? null : decodeReplyBytes(opened);
    } on FormatException {
      return null;
    }
  }

  /// A payload within a shared space as the view passes it (sealed, in
  /// base64; readable, its JSON's text), opened; null where it doesn't.
  ByteData? _opened(
    String payload, {
    required String? keyId,
    required String? nonce,
    required String table,
    required String id,
    required String bound,
  }) => _envelopes.open(
    (
      keyId: keyId,
      nonce: nonce == null ? null : ByteData.sublistView(base64Decode(nonce)),
      payload: ByteData.sublistView(
        keyId == null ? utf8.encode(payload) : base64Decode(payload),
      ),
    ),
    table: table,
    id: id,
    bound: bound,
  );

  /// The kinds of thread, within a shared space too.
  static const _kinds = {
    'report': FeedbackKind.report,
    'suggestion': FeedbackKind.suggestion,
    'space-report': FeedbackKind.report,
    'space-suggestion': FeedbackKind.suggestion,
    'space-draft': FeedbackKind.draft,
  };

  PublicPerson _person(protocol.FeedbackPerson person) => PublicPerson(
    handle: person.handle,
    displayName: person.displayName,
    avatarUrl: person.avatarUrl,
    agentOf: person.agentOf,
  );
}
