import 'dart:typed_data';

import 'package:halkyone_content/halkyone_content.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_gateway.dart';
import 'package:halkyone_halkyon_core/feature/feedback/model/feedback.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// [FeedbackWriteGateway] on the person's local database, which the sync
/// engine takes to the instance. Threads and replies go in the person's
/// own space always; a decision on a thread within a shared space goes in
/// that space, written there through [_writes] (Halkyon's ADR 0044, D46).
class SyncFeedbackGateway(
  final OfflineSyncDatabaseSession _db,
  final SyncRequests _sync,
  final SpaceWrites _writes,
) implements FeedbackWriteGateway {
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
    final thread = await protocol.FeedbackThread.db.insertRow(
      _db,
      protocol.FeedbackThread(
        id: id == null ? null : protocol.UuidValue.withValidation(id),
        publicationId: protocol.UuidValue.withValidation(
          space ?? publicationId,
        ),
        kind: space == null ? kind.name : 'space-${kind.name}',
        keyId: keyId,
        nonce: nonce,
        payload: payload,
      ),
    );
    _sync.requestSync();
    return thread.id!.uuid;
  }

  @override
  Future<void> insertMessage(
    String threadId,
    ByteData payload, {
    String? id,
    String? keyId,
    ByteData? nonce,
  }) async {
    await protocol.FeedbackMessage.db.insertRow(
      _db,
      protocol.FeedbackMessage(
        id: id == null ? null : protocol.UuidValue.withValidation(id),
        threadId: protocol.UuidValue.withValidation(threadId),
        keyId: keyId,
        nonce: nonce,
        payload: payload,
      ),
    );
    _sync.requestSync();
  }

  @override
  Future<void> insertDecision(
    String threadId,
    FeedbackDecision decision, {
    String? space,
  }) async {
    // In the thread's space where it is within one (D46), which names no
    // studyset.
    await _writes.inSpace(
      space,
      (transaction) => protocol.FeedbackDecision.db.insertRow(
        _db,
        protocol.FeedbackDecision(
          threadId: protocol.UuidValue.withValidation(threadId),
          decision: decision.value,
        ),
        transaction: transaction,
      ),
    );
    _sync.requestSync();
  }

  /// None on the instance's sync: a suggestion within a space names the
  /// studyset's files alone there (Halkyon's ADR 0044, D48).
  @override
  Future<({String rootCid, String fileKey})?> keepFile(
    String space,
    Uint8List bytes,
  ) async => null;

  @override
  Future<void> dropFiles(FeedbackThread thread) async {}
}
