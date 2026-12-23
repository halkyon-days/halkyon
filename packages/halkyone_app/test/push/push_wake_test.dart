import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_core/halkyone_core.dart';

/// Whether this device is woken to sync while the app is closed (Halkyon's
/// ADR 0054, D6, D9): on at first, through the distributor the person
/// chose, the one installed where there is one alone.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MemoryDocumentShelf shelf;

  setUp(() => shelf = MemoryDocumentShelf());

  Future<PushWake> open(FakePush? distributor) async {
    final wake = await PushWake.open(
      shelf.document('push.json'),
      distributor: distributor,
    );
    addTearDown(wake.dispose);
    return wake;
  }

  test('a device without a distributor library is offered nothing', () async {
    final wake = await open(null);

    expect(wake.offered, isFalse);
    expect(wake.ready, isFalse);
  });

  test(
    'on at first, and through the one distributor installed, unasked',
    () async {
      final push = FakePush(distributors: ['io.heckel.ntfy']);
      final wake = await open(push);

      expect(wake.offered, isTrue);
      expect(wake.on, isTrue);
      expect(wake.distributor, 'io.heckel.ntfy');
      expect(push.choice, 'io.heckel.ntfy');
      expect(wake.ready, isTrue);
    },
  );

  test('with several installed, waits for the person to choose', () async {
    final push = FakePush(
      distributors: ['io.heckel.ntfy', 'org.unifiedpush.distributor.nextpush'],
    );
    final wake = await open(push);
    expect(wake.installed, hasLength(2));
    expect(wake.distributor, isNull);
    expect(wake.ready, isFalse);

    await wake.choose('org.unifiedpush.distributor.nextpush');

    expect(wake.distributor, 'org.unifiedpush.distributor.nextpush');
    expect(push.choice, 'org.unifiedpush.distributor.nextpush');
    expect(wake.ready, isTrue);
  });

  test('none installed: not ready, and nothing chosen', () async {
    final wake = await open(FakePush());

    expect(wake.installed, isEmpty);
    expect(wake.distributor, isNull);
    expect(wake.ready, isFalse);
  });

  test(
    'a distributor installed later is found as the app comes back',
    () async {
      final push = FakePush();
      final wake = await open(push);
      push.distributors = ['io.heckel.ntfy'];

      await wake.refresh();

      expect(wake.distributor, 'io.heckel.ntfy');
      expect(wake.ready, isTrue);
    },
  );

  test('a chosen distributor uninstalled since counts as none', () async {
    final push = FakePush(distributors: ['io.heckel.ntfy', 'other.distributor'])
      ..choice = 'gone.distributor';
    final wake = await open(push);

    expect(wake.distributor, isNull);
    expect(wake.ready, isFalse);
  });

  test('switched off, it stays off, on this device alone', () async {
    final push = FakePush(distributors: ['io.heckel.ntfy']);
    final wake = await open(push);
    var told = 0;
    wake.addListener(() => told++);

    await wake.switchTo(on: false);
    expect(wake.on, isFalse);
    expect(wake.ready, isFalse);
    expect(told, greaterThan(0));

    final again = await open(push);
    expect(again.on, isFalse);
    final elsewhere = await PushWake.open(
      MemoryDocumentShelf().document('push.json'),
      distributor: push,
    );
    addTearDown(elsewhere.dispose);
    expect(elsewhere.on, isTrue);
  });

  test('names the distributors people know, others by their package', () {
    expect(PushWake.nameOf('io.heckel.ntfy'), 'ntfy');
    expect(PushWake.nameOf('org.unifiedpush.distributor.nextpush'), 'NextPush');
    expect(PushWake.nameOf('org.unifiedpush.distributor.sunup'), 'Sunup');
    expect(PushWake.nameOf('com.example.pusher'), 'com.example.pusher');
  });
}
