import 'dart:typed_data';

import 'package:halkyone_halkyon_core/feature/feedback/model/feedback.dart';

/// The person's own feedback rows, in their synced database: what they
/// write works offline and reaches the instance with the next sync. Tests
/// replace it with a fake.
abstract interface class FeedbackWriteGateway() {
  /// Stores a thread of [kind] on the published studyset [publicationId],
  /// or within the shared [space] (Halkyon's ADR 0044, D46), as the row
  /// [id] (made here where null), its [payload] sealed with [keyId] and
  /// [nonce] where they are given.
  Future<String> insertThread({
    required String publicationId,
    required FeedbackKind kind,
    required ByteData payload,
    String? space,
    String? id,
    String? keyId,
    ByteData? nonce,
  });

  /// Stores a reply in the thread [threadId], as [insertThread] stores a
  /// thread.
  Future<void> insertMessage(
    String threadId,
    ByteData payload, {
    String? id,
    String? keyId,
    ByteData? nonce,
  });

  /// Stores an author's [decision] on the thread [threadId]: in the shared
  /// [space] it is within, else in the person's own.
  Future<void> insertDecision(
    String threadId,
    FeedbackDecision decision, {
    String? space,
  });

  /// Keeps [bytes], a file of the person's own a suggestion within the
  /// shared [space] brings, where the studyset's members read it
  /// (Halkyon's ADR 0071, A43). Where it is kept; null where suggestions
  /// bring no files of their own (the instance's sync: there a suggestion
  /// names the studyset's files alone).
  Future<({String rootCid, String fileKey})?> keepFile(
    String space,
    Uint8List bytes,
  );

  /// Takes the files the suggestion [thread] brought ([keepFile]) out of
  /// where they were kept, once it is decided.
  Future<void> dropFiles(FeedbackThread thread);
}

/// The feedback the instance gathers from everyone (ADR 0005, rule 6).
/// Tests replace it with a fake.
abstract interface class FeedbackServerGateway() {
  /// The threads on the published studyset [publicId] the person may see.
  Future<List<FeedbackThread>> threadsOf(String publicId);

  /// The threads within the shared space [space] (D46, D47).
  Future<List<FeedbackThread>> threadsInSpace(String space);

  /// The threads on the person's published studysets and those they wrote,
  /// and within the shared spaces they decide in and those they wrote there.
  Future<List<FeedbackThread>> inbox();

  /// How many threads of the inbox have something new.
  Future<int> unseen();

  /// Records that the person has read the thread [threadId].
  Future<void> markSeen(String threadId);

  /// Keeps the person with [handle] from writing on the person's published
  /// studysets, or lets them again.
  Future<void> block(String handle);
  Future<void> unblock(String handle);

  /// The handles of the people the person blocked.
  Future<List<String>> blockedPeople();

  /// The file [sha256] the suggestion [threadId] names, from its writer.
  Future<Uint8List> file(String threadId, String sha256);

  /// The file [assetId] the draft [threadId] brings, its pack or one of its
  /// files, from its writer's own space (Halkyon's ADR 0065, D15), as it
  /// was uploaded: sealed where the studyset is private.
  Future<Uint8List> draftFile(String threadId, String assetId);
}
