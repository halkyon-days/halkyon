import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/data/completion_feedback.dart';

void main() {
  late int ticks;
  late int chimes;

  setUp(() {
    ticks = 0;
    chimes = 0;
  });

  Future<void> tick() async => ticks++;
  Future<void> chime() async => chimes++;

  test('a phone ticks once a task is done, and offers no sound', () async {
    final feedback = CompletionFeedback(tick: tick, chime: chime);

    await feedback.completed();

    expect(feedback.offersSound, isFalse);
    expect((ticks, chimes), (1, 0));
  });

  test('a desktop chimes, while its sound is on, and never ticks', () async {
    final feedback = CompletionFeedback(
      sounds: true,
      tick: tick,
      chime: chime,
    );
    expect(feedback.offersSound, isTrue);
    expect(feedback.soundOn, isTrue, reason: 'on at first');

    await feedback.completed();
    expect((ticks, chimes), (0, 1));

    await feedback.setSoundOn(on: false);
    await feedback.completed();
    expect((ticks, chimes), (0, 1));
  });

  test("a sound that can't play takes nothing with it", () async {
    final feedback = CompletionFeedback(
      sounds: true,
      chime: () async => throw StateError('no GStreamer'),
    );

    await expectLater(feedback.completed(), completes);
  });

  group('kept on the device', () {
    late StoredDocument document;

    setUp(
      () => document = MemoryDocumentShelf().document(
        'completion_feedback.json',
      ),
    );

    test('the sound turned off stays off when the app opens again', () async {
      final feedback = await CompletionFeedback.open(document, sounds: true);
      var changes = 0;
      feedback.addListener(() => changes++);

      await feedback.setSoundOn(on: false);
      expect(changes, 1);

      final again = await CompletionFeedback.open(document, sounds: true);
      expect(again.soundOn, isFalse);
    });

    test('a document that is no setting leaves the sound on', () async {
      await document.write('not json');
      expect(
        (await CompletionFeedback.open(document, sounds: true)).soundOn,
        true,
      );
      await document.write('[1]');
      expect(
        (await CompletionFeedback.open(document, sounds: true)).soundOn,
        true,
      );
    });
  });
}
