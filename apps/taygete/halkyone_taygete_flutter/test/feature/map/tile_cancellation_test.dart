import 'dart:async';
import 'dart:ui' as ui;

import 'package:executor_lib/executor_lib.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vector_map_tiles/src/raster/future_tile_provider.dart';

/// The patch of `third_party/vector_map_tiles` (its README): a tile's load
/// given up while a tile on the map still waits for it starts again, rather
/// than leaving that tile dark until the map drops it (the developer's
/// recording, 20 Nov 2026: blocks of the map dark for seconds after zooming).
void main() {
  late ui.Image image;
  late Completer<void> gate;
  late List<bool Function()> loads;

  /// A provider whose every load waits for [gate], then gives up where its
  /// own check says so, or where [givesUp] does, as the tile queue gives up
  /// the oldest jobs and a job joined by another request.
  FutureTileProvider provider({bool Function()? givesUp}) => FutureTileProvider(
    themeIdentity: 'test',
    loader: (coords, options, cancelled) async {
      loads.add(cancelled);
      await gate.future;
      if (cancelled() || (givesUp?.call() ?? false)) {
        throw CancellationException();
      }
      return ImageInfo(image: image.clone());
    },
  );

  const coords = TileCoordinates(1, 1, 3);

  /// Lets the loads run: they resolve outside the test's fake clock, as
  /// ImageProvider resolves in a zone of its own.
  Future<void> settle(WidgetTester tester) async {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
  }

  setUp(() {
    gate = Completer<void>();
    loads = [];
  });

  Future<void> makeImage(WidgetTester tester) => tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawPaint(Paint());
    image = await recorder.endRecording().toImage(1, 1);
  });

  testWidgets('a tile asked for again while it loads still loads once the '
      'tile first asking for it has gone', (tester) async {
    await makeImage(tester);
    final tiles = provider();
    final layer = TileLayer(tileProvider: tiles);
    final firstGone = Completer<void>();
    final first = tiles
        .getImageWithCancelLoadingSupport(coords, layer, firstGone.future)
        .resolve(ImageConfiguration.empty);
    final listener = ImageStreamListener((_, _) {});
    first.addListener(listener);
    final second = tiles
        .getImageWithCancelLoadingSupport(
          coords,
          layer,
          Completer<void>().future,
        )
        .resolve(ImageConfiguration.empty);
    var loaded = false;
    second.addListener(ImageStreamListener((_, _) => loaded = true));
    expect(second.completer, same(first.completer), reason: 'one load');

    // The first tile goes, as flutter_map disposes it while zooming.
    firstGone.complete();
    first.removeListener(listener);
    gate.complete();
    await settle(tester);
    expect(loaded, isTrue);
    expect(loads, hasLength(2), reason: 'loaded again for the second');
  });

  testWidgets('a tile whose load the queue gave up loads again', (
    tester,
  ) async {
    await makeImage(tester);
    var givenUp = 0;
    final tiles = provider(givesUp: () => givenUp++ == 0);
    final stream = tiles
        .getImageWithCancelLoadingSupport(
          coords,
          TileLayer(tileProvider: tiles),
          Completer<void>().future,
        )
        .resolve(ImageConfiguration.empty);
    var loaded = false;
    stream.addListener(ImageStreamListener((_, _) => loaded = true));
    gate.complete();
    await settle(tester);
    expect(loaded, isTrue);
  });

  testWidgets('a load nobody waits for any more is not started again', (
    tester,
  ) async {
    await makeImage(tester);
    final tiles = provider();
    final gone = Completer<void>();
    final stream = tiles
        .getImageWithCancelLoadingSupport(
          coords,
          TileLayer(tileProvider: tiles),
          gone.future,
        )
        .resolve(ImageConfiguration.empty);
    final listener = ImageStreamListener((_, _) {});
    stream.addListener(listener);
    gone.complete();
    stream.removeListener(listener);
    gate.complete();
    await settle(tester);
    expect(loads, hasLength(1));
  });
}
