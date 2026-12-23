import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_content/halkyone_content.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_envelopes.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_gateway.dart';
import 'package:halkyone_halkyon_core/feature/feedback/model/feedback.dart';

/// A [FeedbackWriteGateway] in memory: what was written, in order.
class FakeFeedbackWriteGateway() implements FeedbackWriteGateway {
  /// The threads written: their published studyset, kind and payload JSON
  /// (opened, where [FakeFeedbackEnvelopes] sealed it), and within a shared
  /// space, the space, its row id and its key.
  final threads =
      <
        ({
          String publicationId,
          FeedbackKind kind,
          Map<String, Object?> json,
          String? space,
          String? id,
          String? keyId,
        })
      >[];

  /// The replies written, by thread, with their key.
  final messages =
      <({String threadId, Map<String, Object?> json, String? keyId})>[];

  /// The decisions written, by thread, and the shared space they went in.
  final decisions =
      <({String threadId, FeedbackDecision decision, String? space})>[];

  /// When set, writing a decision fails with it.
  Exception? failDecisions;

  /// While set, writing a decision waits for it to complete.
  Completer<void>? holdDecisions;

  @override
  Future<String> insertThread({
    required String publicationId,
    required FeedbackKind kind,
    required ByteData payload,
    String? space,
    String? id,
    String? keyId,
    ByteData? nonce,
  }) async {
    threads.add((
      publicationId: publicationId,
      kind: kind,
      json: _json(payload),
      space: space,
      id: id,
      keyId: keyId,
    ));
    return id ?? 'thread-${threads.length}';
  }

  @override
  Future<void> insertMessage(
    String threadId,
    ByteData payload, {
    String? id,
    String? keyId,
    ByteData? nonce,
  }) async =>
      messages.add((threadId: threadId, json: _json(payload), keyId: keyId));

  @override
  Future<void> insertDecision(
    String threadId,
    FeedbackDecision decision, {
    String? space,
  }) async {
    await holdDecisions?.future;
    if (failDecisions case final error?) {
      throw error;
    }
    decisions.add((threadId: threadId, decision: decision, space: space));
  }

  /// Whether files are kept ([keepFile]); the instance's sync keeps none.
  bool keepsFiles = false;

  /// The files kept, by root CID (`cid-1`, `cid-2`, …): the space each is
  /// in and its bytes.
  final kept = <String, ({String space, Uint8List bytes})>{};

  /// The root CIDs dropped, in order.
  final dropped = <String>[];

  @override
  Future<({String rootCid, String fileKey})?> keepFile(
    String space,
    Uint8List bytes,
  ) async {
    if (!keepsFiles) {
      return null;
    }
    final cid = 'cid-${kept.length + 1}';
    kept[cid] = (space: space, bytes: bytes);
    return (rootCid: cid, fileKey: base64Encode([kept.length]));
  }

  @override
  Future<void> dropFiles(FeedbackThread thread) async {
    for (final file in thread.files) {
      if (file.kept && kept.remove(file.rootCid) != null) {
        dropped.add(file.rootCid);
      }
    }
  }

  static Map<String, Object?> _json(ByteData payload) =>
      jsonDecode(utf8.decode(Uint8List.sublistView(payload)))
          as Map<String, Object?>;
}

/// A [FeedbackServerGateway] in memory: [threads] as the instance gathers
/// them (all public, for the inbox too), [files] by SHA-256.
class FakeFeedbackServerGateway({
  final List<FeedbackThread> threads = const [],
  final Map<String, Uint8List> files = const {},
}) implements FeedbackServerGateway {
  late var _threads = [...threads];

  /// The threads read, and the people blocked.
  final seen = <String>[];
  final blocked = <String>[];

  /// When set, every request fails with it.
  Exception? fail;

  /// While set, marking a thread read waits for it to complete.
  Completer<void>? holdSeen;

  /// Replaces what the instance gathers.
  set gathered(List<FeedbackThread> threads) => _threads = [...threads];

  Future<void> _maybeFail() async {
    if (fail case final error?) {
      throw error;
    }
  }

  @override
  Future<List<FeedbackThread>> threadsOf(String publicId) async {
    await _maybeFail();
    return [
      for (final thread in _threads)
        if (thread.publicId == publicId) thread,
    ];
  }

  @override
  Future<List<FeedbackThread>> threadsInSpace(String space) async {
    await _maybeFail();
    return [
      for (final thread in _threads)
        if (thread.space == space) thread,
    ];
  }

  @override
  Future<List<FeedbackThread>> inbox() async {
    await _maybeFail();
    return [
      for (final thread in _threads)
        if (thread.mine || thread.forMe) thread,
    ];
  }

  @override
  Future<int> unseen() async =>
      (await inbox()).where((thread) => thread.unseen).length;

  @override
  Future<void> markSeen(String threadId) async {
    await holdSeen?.future;
    await _maybeFail();
    seen.add(threadId);
  }

  @override
  Future<void> block(String handle) async => blocked.add(handle);

  @override
  Future<void> unblock(String handle) async => blocked.remove(handle);

  @override
  Future<List<String>> blockedPeople() async => [...blocked];

  @override
  Future<Uint8List> file(String threadId, String sha256) async {
    await _maybeFail();
    return files[sha256]!;
  }

  /// The files each draft brings, by its thread and their asset IDs.
  final draftFiles = <(String, String), Uint8List>{};

  @override
  Future<Uint8List> draftFile(String threadId, String assetId) async {
    await _maybeFail();
    return draftFiles[(threadId, assetId)] ??
        (throw StateError('No file $assetId in $threadId.'));
  }
}

/// [FeedbackEnvelopes] in memory: the studysets [spaces] holds are shared
/// in those spaces, those [keys] holds private under those keys; sealing
/// marks a payload with its key and leaves it readable, so tests read what
/// was written, and opening refuses a key not in [keys]'s values or a row
/// sealed for another.
class FakeFeedbackEnvelopes({
  final Map<String, String> spaces = const {},
  final Map<String, String> keys = const {},
  final Map<String, String> titles = const {},
}) implements FeedbackEnvelopes {
  var _ids = 0;

  @override
  Future<String?> spaceOf(String studysetId) async => spaces[studysetId];

  @override
  Future<String?> keyToWriteIn(String studysetId) async => keys[studysetId];

  @override
  String newId() => 'row-${++_ids}';

  @override
  Envelope seal(
    ByteData plain, {
    required String? keyId,
    required String table,
    required String id,
    required String bound,
  }) => (
    keyId: keyId,
    nonce: keyId == null
        ? null
        : ByteData.sublistView(utf8.encode('$table|$id|$bound')),
    payload: plain,
  );

  @override
  ByteData? open(
    Envelope envelope, {
    required String table,
    required String id,
    required String bound,
  }) {
    if (envelope.keyId case final keyId?) {
      final nonce = envelope.nonce;
      if (!keys.containsValue(keyId) ||
          nonce == null ||
          utf8.decode(Uint8List.sublistView(nonce)) != '$table|$id|$bound') {
        return null;
      }
    }
    return envelope.payload;
  }

  @override
  Future<String> titleOf(String studysetId) async => titles[studysetId] ?? '';
}
