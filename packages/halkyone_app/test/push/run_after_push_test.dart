import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';

/// A push woke the closed app (Halkyon's ADR 0054, D4, D5): for each
/// instance someone is signed in on, the person opened, one sync, then the
/// app's catching up; nothing while the app is open or another run holds
/// the lock.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final anna = Instance.parse('https://anna.example')!;
  final nobody = Instance.parse('https://nobody.example')!;
  final ben = Instance.parse('https://ben.example')!;

  late FakeRunLock lock;
  late FakePush push;
  late List<String> done;
  late Map<Instance, Exception> syncFails;

  setUp(() {
    lock = FakeRunLock();
    push = FakePush(distributors: ['io.heckel.ntfy']);
    done = [];
    syncFails = {};
  });

  /// [instance]'s person, signed in but on [nobody].
  Future<PushedPerson?> open(Instance instance) async {
    if (instance == nobody) {
      return null;
    }
    done.add('open ${instance.name}');
    final fails = syncFails[instance];
    final sync = SyncService(({required onMerge}) async {
      done.add('sync ${instance.name}');
      if (fails != null) {
        throw fails;
      }
    })..start();
    return PushedPerson(
      sync: sync,
      catchUp: () async => done.add('catch up ${instance.name}'),
      close: () async {
        await sync.dispose();
        done.add('close ${instance.name}');
      },
    );
  }

  Future<void> run({List<Instance>? instances}) => runAfterPush(
    lock: lock,
    instances: instances ?? [anna, nobody, ben],
    open: open,
    distributor: push,
  );

  test('syncs each person, then catches up, one instance after another, and '
      'releases the lock', () async {
    await run();

    expect(done, [
      'open anna.example',
      'sync anna.example',
      'catch up anna.example',
      'close anna.example',
      'open ben.example',
      'sync ben.example',
      'catch up ben.example',
      'close ben.example',
    ]);
    expect(lock.running, isFalse);
    expect(lock.released, 1);
  });

  test('is denied while the app is open: nothing opened', () async {
    await lock.openApp();

    await run();

    expect(done, isEmpty);
    expect(lock.released, 0);
  });

  test('is denied while another run holds the lock', () async {
    await lock.claimRun();

    await run();

    expect(done, isEmpty);
  });

  test('unregisters an instance nobody is signed in on', () async {
    push.registered['$nobody'] = 'key';
    push.registered['$anna'] = 'key';

    await run();

    expect(push.registered.keys, ['$anna']);
  });

  test(
    "a failed sync doesn't catch up, and the next instance still runs",
    () async {
      syncFails[anna] = Exception('offline');

      await run();

      expect(done, [
        'open anna.example',
        'sync anna.example',
        'close anna.example',
        'open ben.example',
        'sync ben.example',
        'catch up ben.example',
        'close ben.example',
      ]);
    },
  );

  test('an instance failing to open leaves the others, and the lock is '
      'released', () async {
    await runAfterPush(
      lock: lock,
      instances: [anna, ben],
      open: (instance) =>
          instance == anna ? throw StateError('broken') : open(instance),
      distributor: push,
    );

    expect(done, contains('catch up ben.example'));
    expect(lock.running, isFalse);
  });
}
