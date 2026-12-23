import 'package:halkyone_content/halkyone_content.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// One sync's exchange with the server, telling [onMergeSuccess] of each
/// merge: `client.offlineSync.syncOnce` with the device's database.
typedef SyncRound = Future<void> Function(
  void Function(OfflineSyncMergeEvent merge) onMergeSuccess,
);

/// The tables whose changes may leave a person's row naming a deleted card.
final _namingTables = {
  protocol.Card.t.tableName,
  protocol.ReviewLog.t.tableName,
  protocol.CardTag.t.tableName,
  protocol.CardBurial.t.tableName,
};

/// Syncs once ([round]); if that brought changes of cards, or of the
/// person's ratings, tags or burials, forgets those of deleted cards
/// ([forgetRowsOfDeletedCards]) and, if there were any, syncs again to send
/// that. [onMergeSuccess] hears of every merge of both rounds.
Future<void> syncForgettingDeletedCards(
  SyncRound round,
  Future<bool> Function() forget,
  void Function(OfflineSyncMergeEvent merge) onMergeSuccess,
) async {
  var named = false;
  void merged(OfflineSyncMergeEvent merge) {
    if (merge is OfflineSyncReceivedMerge &&
        merge.affectedTables.any(_namingTables.contains)) {
      named = true;
    }
    onMergeSuccess(merge);
  }

  await round(merged);
  if (named && await forget()) {
    await round(merged);
  }
}

/// Deletes the person's ratings, tags and burials of cards deleted
/// elsewhere, and returns whether there were any.
///
/// They name their card by its ID alone (Halkyon's ADR 0044, D26), so a
/// card's deletion takes them only on the device that deletes it: one
/// written meanwhile on another device, offline, outlives the card, on both
/// devices and the server, hidden but personal data all the same (ADR 0084,
/// D15, D17). A card counts as deleted only once a synced delete hid it, which
/// is final (an Undo comes before the delete, `CardDeletions`): a card not
/// yet arrived, or out of sight because the person left its studyset, keeps
/// what names it.
Future<bool> forgetRowsOfDeletedCards(
  OfflineSyncDatabaseSession db,
  SpaceWrites writes,
) async {
  final deleted = await CrdtDataRow.db.find(
    db,
    where: (t) =>
        t.tbl.name.equals(protocol.Card.t.tableName) &
        t.visibility.inSet({
          CrdtDataRowVisibility.userDelete,
          CrdtDataRowVisibility.userCascadeDelete,
        }),
  );
  final ids = <protocol.UuidValue>[for (final row in deleted) row.uuidRowId];
  var forgot = false;
  for (var at = 0; at < ids.length; at += _chunk) {
    final cards = <protocol.UuidValue>{...ids.skip(at).take(_chunk)};
    // Read first: most sets name nothing, and a write would lock the
    // person's clock for nothing.
    final naming =
        await protocol.ReviewLog.db.count(
          db,
          where: (t) => t.cardId.inSet(cards),
        ) +
        await protocol.CardTag.db.count(
          db,
          where: (t) => t.cardId.inSet(cards),
        ) +
        await protocol.CardBurial.db.count(
          db,
          where: (t) => t.cardId.inSet(cards),
        );
    if (naming == 0) {
      continue;
    }
    forgot = true;
    // In the person's own space, where these rows are (D25).
    await writes.inSpace(null, (transaction) async {
      await protocol.ReviewLog.db.deleteWhere(
        db,
        where: (t) => t.cardId.inSet(cards),
        transaction: transaction,
      );
      await protocol.CardTag.db.deleteWhere(
        db,
        where: (t) => t.cardId.inSet(cards),
        transaction: transaction,
      );
      await protocol.CardBurial.db.deleteWhere(
        db,
        where: (t) => t.cardId.inSet(cards),
        transaction: transaction,
      );
    });
  }
  return forgot;
}

/// How many cards one statement names at most, as `SyncCardGateway`'s.
const _chunk = 500;
