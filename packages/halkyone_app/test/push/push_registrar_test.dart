import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_core/halkyone_core.dart';

const _instance = 'https://halkyon.example/';
const _other = 'https://other.example/';

/// Each signed-in person's registration of this device with the instance
/// (Halkyon's ADR 0054, D7): registered with the instance's key, the address
/// handed to the instance, a push syncing; never another instance's.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakePush push;
  late FakePushGateway server;
  late PushWake wake;
  late int pushes;

  Future<void> settle() => pumpEventQueue();

  setUp(() async {
    push = FakePush(distributors: ['io.heckel.ntfy']);
    server = FakePushGateway();
    wake = await PushWake.open(
      MemoryDocumentShelf().document('push.json'),
      distributor: push,
    );
    pushes = 0;
    addTearDown(wake.dispose);
  });

  PushRegistrar registrar({PushGateway? gateway}) {
    final r = PushRegistrar(
      wake,
      gateway ?? server,
      instance: _instance,
      onPush: () => pushes++,
    )..start();
    addTearDown(r.dispose);
    return r;
  }

  test("registers the instance with the instance's key, and hands the "
      'address given to it', () async {
    final r = registrar();
    await settle();
    expect(push.registered, {_instance: 'instance-vapid-key'});
    expect(r.instancePushes.value, isTrue);

    push.give(_instance, 'https://ntfy.sh/up123');
    await settle();

    expect(server.address, 'https://ntfy.sh/up123');
  });

  test("never hands another instance's address to this one", () async {
    registrar();
    await settle();

    push.give(_other, 'https://ntfy.sh/elsewhere');
    await settle();

    expect(server.address, isNull);
  });

  test('a push for the instance syncs; for another, nothing', () async {
    registrar();
    await settle();

    push
      ..push(_instance)
      ..push(_other);
    await settle();

    expect(pushes, 1);
  });

  test(
    'an instance pushing to nobody is not registered, and says so',
    () async {
      final r = registrar(gateway: FakePushGateway(vapid: null));
      await settle();

      expect(push.registered, isEmpty);
      expect(r.instancePushes.value, isFalse);
    },
  );

  test('switched off: unregistered, and the instance forgets the address; '
      'on again, registered anew', () async {
    registrar();
    await settle();
    push.give(_instance, 'https://ntfy.sh/up123');
    await settle();

    await wake.switchTo(on: false);
    await settle();
    expect(push.registered, isEmpty);
    expect(server.address, isNull);

    await wake.switchTo(on: true);
    await settle();
    expect(push.registered, contains(_instance));
  });

  test(
    'dropped by the distributor: the instance forgets the address',
    () async {
      registrar();
      await settle();
      push.give(_instance, 'https://ntfy.sh/up123');
      await settle();

      push.drop(_instance);
      await settle();

      expect(server.address, isNull);
    },
  );

  test('with several distributors and none chosen, nothing is registered '
      'until one is; choosing another registers again', () async {
    push = FakePush(distributors: ['io.heckel.ntfy', 'other.distributor']);
    wake = await PushWake.open(
      MemoryDocumentShelf().document('push.json'),
      distributor: push,
    );
    addTearDown(wake.dispose);
    registrar();
    await settle();
    expect(push.registered, isEmpty);

    await wake.choose('other.distributor');
    await settle();
    expect(push.registered, contains(_instance));

    await wake.choose('io.heckel.ntfy');
    await settle();
    expect(push.registrations, [_instance, _instance]);
  });

  test(
    'none installed: nothing registered, and the key not even asked',
    () async {
      push
        ..distributors = []
        ..choice = null;
      await wake.refresh();
      registrar();
      await settle();

      expect(push.registered, isEmpty);
      expect(server.asked, 0);
    },
  );

  test(
    'the instance unreachable: nothing registered, nothing said yet',
    () async {
      server.offline = true;
      final r = registrar();
      await settle();

      expect(push.registered, isEmpty);
      expect(r.instancePushes.value, isNull);
    },
  );

  test('once disposed it hands nothing on, and syncs on no push', () async {
    final r = registrar();
    await settle();
    await r.dispose();

    push
      ..give(_instance, 'https://ntfy.sh/up123')
      ..push(_instance);
    await settle();

    expect(server.address, isNull);
    expect(pushes, 0);
  });
}
