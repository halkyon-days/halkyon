import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/feature/study/data/review_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// [ReviewGateway] on the person's local database, which the sync engine
/// keeps in step with their other devices.
class SyncReviewGateway(
  final OfflineSyncDatabaseSession _db,
  final SyncService _sync,
) implements ReviewGateway {
  @override
  Future<List<ReviewRow>> reviewsOf(Set<String> cardIds) async {
    if (cardIds.isEmpty) {
      return const [];
    }
    return [
      for (final review in await protocol.ReviewLog.db.find(
        _db,
        where: (t) => t.cardId.inSet({
          for (final id in cardIds) protocol.UuidValue.withValidation(id),
        }),
      ))
        (
          id: review.id!.uuid,
          cardId: review.cardId.uuid,
          rating: review.rating,
          reviewedAt: review.reviewedAt,
          durationMs: review.durationMs,
          mode: review.mode,
        ),
    ];
  }

  @override
  Future<List<ReviewRow>> allReviews() async => [
    for (final review in await protocol.ReviewLog.db.find(_db))
      (
        id: review.id!.uuid,
        cardId: review.cardId.uuid,
        rating: review.rating,
        reviewedAt: review.reviewedAt,
        durationMs: review.durationMs,
        mode: review.mode,
      ),
  ];

  @override
  Future<List<ReviewRow>> insert(Iterable<ReviewRow> reviews) async {
    final rows = [
      for (final review in reviews)
        protocol.ReviewLog(
          cardId: protocol.UuidValue.withValidation(review.cardId),
          rating: review.rating,
          reviewedAt: review.reviewedAt,
          durationMs: review.durationMs,
          mode: review.mode,
        ),
    ];
    if (rows.isEmpty) {
      return const [];
    }
    // Each row gets its UUID v7 on the device; the ids given are ignored.
    final stored = await protocol.ReviewLog.db.insert(_db, rows);
    _sync.requestSync();
    return [
      for (final review in stored)
        (
          id: review.id!.uuid,
          cardId: review.cardId.uuid,
          rating: review.rating,
          reviewedAt: review.reviewedAt,
          durationMs: review.durationMs,
          mode: review.mode,
        ),
    ];
  }

  @override
  Future<void> deleteReviews(
    Set<String> cardIds,
    DateTime at,
    String mode,
  ) async {
    if (cardIds.isEmpty) {
      return;
    }
    await protocol.ReviewLog.db.deleteWhere(
      _db,
      where: (t) =>
          t.cardId.inSet({
            for (final id in cardIds) protocol.UuidValue.withValidation(id),
          }) &
          t.mode.equals(mode) &
          t.reviewedAt.equals(at),
    );
    _sync.requestSync();
  }

  @override
  Stream<void> get remoteChanges => _sync.merges;
}
