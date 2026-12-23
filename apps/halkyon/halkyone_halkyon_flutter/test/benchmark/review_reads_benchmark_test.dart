@Tags(['benchmark'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_flutter/src/feature/study/data/sync_review_gateway.dart';

/// How long the review log takes to read on today's gateway, the sync
/// engine's local SQLite database, as the core's gateway is timed beside it
/// (halkyone_halkyon_core's `core_review_gateway_test.dart`, ADR 0071, A34):
/// 21,000 reviews over 8,000 cards, a real library's, read whole as
/// ReviewRepository's cache reads them, and 1,000 cards' alone.
///
/// Slow, so out of the normal run: `HALKYON_BENCHMARK=1 flutter test -t
/// benchmark test/benchmark/`.
void main() {
  final skip = Platform.environment['HALKYON_BENCHMARK'] == null
      ? 'a benchmark: set HALKYON_BENCHMARK=1 to run it'
      : null;

  test(
    'reading 21,000 reviews',
    () async {
      final folder = await Directory.systemTemp.createTemp('review_benchmark');
      addTearDown(() async {
        try {
          await folder.delete(recursive: true);
        } on FileSystemException {
          // Windows keeps the database's file open until the process ends; the
          // system's temporary folder takes it then
        }
      });
      final client = protocol.Client('http://127.0.0.1:9/');
      final db = await client.createSyncSession(
        '${folder.path}/sync.sqlite',
        persistentUserId: const protocol.Uuid().v7obj(),
      );
      final sync = SyncService(
        ({required onMerge}) async {},
        debounce: const Duration(days: 1),
      );
      addTearDown(sync.dispose);
      final reviews = SyncReviewGateway(db, sync);
      final cards = [for (var i = 0; i < 8000; i++) const protocol.Uuid().v7()];
      final start = DateTime.utc(2025);

      final write = Stopwatch()..start();
      await reviews.insert([
        for (var i = 0; i < 21000; i++)
          (
            id: '',
            cardId: cards[i % cards.length],
            rating: 3,
            reviewedAt: start.add(Duration(minutes: i)),
            durationMs: 4200,
            mode: 'review',
          ),
      ]);
      write.stop();
      final times = <int>[];
      for (var run = 0; run < 5; run++) {
        final read = Stopwatch()..start();
        expect(await reviews.allReviews(), hasLength(21000));
        times.add(read.elapsedMilliseconds);
      }
      final some = Stopwatch()..start();
      final ofCards = await reviews.reviewsOf({...cards.take(1000)});
      some.stop();
      // ignore: avoid_print it is what a benchmark reports
      print(
        '21,000 reviews on SQLite: written in ${write.elapsedMilliseconds} ms, '
        'read whole in $times ms, '
        "1,000 cards' ${ofCards.length} in ${some.elapsedMilliseconds} ms",
      );
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 10)),
  );
}
