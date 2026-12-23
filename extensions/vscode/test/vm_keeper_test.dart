import 'package:clock/clock.dart';
import 'package:halkyone_practice_link/halkyone_practice_link.dart';
import 'package:halkyone_vscode/halkyone_vscode.dart';
import 'package:test/test.dart';

import 'support/fake_halkyon.dart';
import 'support/fake_multipass.dart';

/// The VMs on the device (ADR 0082, D7).
void main() {
  late FakeMultipass multipass;
  late MemoryStore store;
  late FakeSshFolder ssh;
  late VmKeeper keeper;
  var atMost = 3;
  var day = 0;

  VmKeeper keeperOn(DeviceStore store) => VmKeeper(
    Multipass(multipass),
    store,
    ssh: SshAccess(ssh, ssh.keygen),
    atMost: () => atMost,
  );

  setUp(() {
    atMost = 3;
    day = 0;
    multipass = FakeMultipass();
    store = MemoryStore();
    ssh = FakeSshFolder();
    keeper = keeperOn(store);
  });

  String name(int end) => VmKeeper.nameOf(environment('$end').id);

  KeptVm kept(int end, int practised) => KeptVm(
    name: name(end),
    state: end == 3 && practised == 3 ? VmState.running : VmState.stopped,
    title: 'Git on Ubuntu',
    lastPractised: DateTime.utc(2026, 12, practised),
  );

  /// Practises in [environment], a day after the time before.
  Future<VmPlan> practise(LinkEnvironment environment) =>
      withClock(Clock.fixed(DateTime.utc(2026, 12, ++day)), () async {
        final plan = await keeper.plan(environment);
        await keeper.prepare(environment, plan);
        return plan;
      });

  test('is named by the end of the id, where ids made at once differ', () {
    expect(name(1), 'halkyon-000000000001');
    expect(() => VmKeeper.nameOf('--all'), throwsArgumentError);
  });

  test('launches one the first time, then takes it as it is', () async {
    final stages = <VmStage>[];
    final git = environment('1');
    final plan = await keeper.plan(git);
    expect(plan, const VmLaunch(replaces: false));
    expect(multipass.commands, isEmpty, reason: 'planning does nothing');

    expect(await keeper.prepare(git, plan, onStage: stages.add), name(1));
    expect(stages, [VmStage.launching, VmStage.installing]);
    expect(multipass.vms[name(1)]!.cloudInit, 'packages: [git]');
    expect(multipass.vms[name(1)]!.keys, ['ssh-ed25519 KEY1 halkyon']);

    await keeper.stop(name(1));
    expect(await keeper.plan(git), const VmThere());
    await keeper.prepare(git, const VmThere());
    expect(multipass.vms[name(1)]!.state, 'Running');
    expect(multipass.vms[name(1)]!.keys, hasLength(1));
  });

  test('a new title changes nothing, a new cloud-init makes it anew', () async {
    await practise(environment('1'));
    expect(
      await keeper.plan(environment('1', title: 'Git')),
      const VmThere(),
    );
    final changed = environment('1', cloudInit: 'packages: [git, tig]');
    expect(await practise(changed), const VmLaunch(replaces: true));
    expect(multipass.vms[name(1)]!.cloudInit, 'packages: [git, tig]');
  });

  test('keeps three, deleting the one practised in least recently, and says '
      'so before', () async {
    for (final end in ['1', '2', '3', '1']) {
      await practise(environment(end));
    }
    expect(
      await practise(environment('4')),
      VmLaunch(replaces: false, deletes: [kept(2, 2)]),
    );
    expect(multipass.vms.keys, {name(1), name(3), name(4)});
  });

  test('fewer allowed than there are, the rest go, but never the one '
      'practised in', () async {
    for (final end in ['1', '2', '3']) {
      await practise(environment(end));
    }
    atMost = 0;
    expect(await keeper.plan(environment('1')), const VmThere());
    expect(
      await practise(environment('4')),
      VmLaunch(replaces: false, deletes: [kept(3, 3), kept(2, 2), kept(1, 1)]),
    );
    expect(multipass.vms.keys, {name(4)});
  });

  test('one runs at a time', () async {
    await practise(environment('1'));
    await practise(environment('2'));
    expect(multipass.vms[name(1)]!.state, 'Stopped');
    await practise(environment('1'));
    expect(multipass.vms[name(1)]!.state, 'Running');
    expect(multipass.vms[name(2)]!.state, 'Stopped');
  });

  test("the learner's own VMs are never listed, stopped or "
      'deleted', () async {
    for (final own in ['primary', 'halkyon-mine', 'halkyon-000000000001x']) {
      multipass.vms[own] = FakeVm(release: '24.04', cloudInit: '');
      expect(() => keeper.delete(own), throwsArgumentError);
      expect(() => keeper.stop(own), throwsArgumentError);
    }
    atMost = 1;
    await practise(environment('1'));
    await practise(environment('2'));
    expect([for (final vm in await keeper.vms()) vm.name], [name(2)]);
    expect(await keeper.leftOver(const []), hasLength(1));
    expect(multipass.vms, hasLength(4));
    expect(multipass.vms['primary']!.state, 'Running');
  });

  test("another editor's VM on this device is taken as it is, and let into "
      'with the same key', () async {
    await practise(environment('1'));
    keeper = keeperOn(MemoryStore());
    expect(await practise(environment('1')), const VmThere());
    expect(multipass.vms[name(1)]!.keys, hasLength(1));
  });

  test('a window closed stops its VM in a while, unless it is back '
      'before', () async {
    await practise(environment('1'));
    await keeper.stopLater(name(1));
    expect(multipass.vms[name(1)]!.stopsLater, isTrue);
    await practise(environment('1'));
    expect(multipass.vms[name(1)]!.stopsLater, isFalse);
  });

  test('the editor finds each VM, and none deleted', () async {
    await practise(environment('1'));
    expect(
      ssh.files['halkyon/${name(1)}.conf'],
      contains('HostName 192.168.64.5'),
    );
    await keeper.delete(name(1));
    expect(ssh.files.keys.where((file) => file.contains(name(1))), isEmpty);
  });

  test('one never finished, or deleted by hand, is made anew', () async {
    multipass.launchExit = 75;
    await expectLater(
      practise(environment('1')),
      throwsA(isA<MultipassException>()),
    );
    multipass.launchExit = 0;
    expect(await practise(environment('1')), const VmLaunch(replaces: true));

    multipass.vms[name(1)]!.state = 'Deleted';
    expect(await practise(environment('1')), const VmLaunch(replaces: true));
    expect(multipass.vms[name(1)]!.state, 'Running');
  });

  test("tools that couldn't be installed are told with cloud-init's last "
      'words, and the VM is not taken for finished', () async {
    multipass.cloudInitExit = 1;
    await expectLater(
      practise(environment('1')),
      throwsA(
        isA<SetUpFailed>().having((e) => e.log, 'log', contains('gti')),
      ),
    );
    multipass.cloudInitExit = 2;
    expect(await practise(environment('1')), const VmLaunch(replaces: true));
  });

  group('an environment with a fresh VM for every scenario', () {
    final admin = environment('1', freshVm: true);

    Future<void> scenario() async => await keeper.prepare(
      admin,
      await keeper.plan(admin),
      forScenario: true,
    );

    test('keeps a snapshot of its VM as it was launched, and goes back to it '
        'for each scenario', () async {
      await scenario();
      final vm = multipass.vms[name(1)]!;
      expect(vm.snapshots, {'fresh'});
      expect(vm.state, 'Running');
      expect(
        multipass.did.where((command) => command.startsWith('restore')),
        isEmpty,
        reason: 'just launched, it is fresh',
      );

      vm.used = true;
      final stages = <VmStage>[];
      await keeper.prepare(
        admin,
        const VmThere(),
        forScenario: true,
        onStage: stages.add,
      );
      expect(stages, [VmStage.restoring, VmStage.starting]);
      expect(vm.used, isFalse);
      expect(vm.state, 'Running');
      expect(vm.keys, hasLength(1), reason: 'the editor is let in again');
    });

    test('is left as it is when a scenario goes on', () async {
      await scenario();
      multipass.vms[name(1)]!.used = true;
      await keeper.stop(name(1));
      await keeper.prepare(admin, const VmThere());
      expect(multipass.vms[name(1)]!.used, isTrue);
    });

    test('one to stop in a while, or stopped, goes back too', () async {
      await scenario();
      await keeper.stopLater(name(1));
      await scenario();
      expect(multipass.vms[name(1)]!.stopsLater, isFalse);
      await keeper.stop(name(1));
      await scenario();
      expect(multipass.vms[name(1)]!.state, 'Running');
    });

    test('one whose snapshot is missing is made anew', () async {
      multipass.snapshotExit = 2;
      await expectLater(scenario(), throwsA(isA<MultipassException>()));
      multipass.snapshotExit = 0;
      expect(await keeper.plan(admin), const VmLaunch(replaces: true));
      await scenario();
      expect(await keeper.plan(admin), const VmThere());

      multipass.vms[name(1)]!.snapshots.clear();
      expect(await keeper.plan(admin), const VmLaunch(replaces: true));
    });

    test('switched on, the VM used before is made anew; any other is never '
        'sent back', () async {
      final plain = environment('1');
      await keeper.prepare(plain, await keeper.plan(plain), forScenario: true);
      multipass.vms[name(1)]!.used = true;
      await keeper.prepare(plain, const VmThere(), forScenario: true);
      expect(multipass.vms[name(1)]!.used, isTrue);
      expect(multipass.vms[name(1)]!.snapshots, isEmpty);
      expect(await keeper.plan(admin), const VmLaunch(replaces: true));
    });
  });

  test('VMs of environments that are gone are found', () async {
    await practise(environment('1'));
    await practise(environment('2'));
    final left = await keeper.leftOver([environment('2').id]);
    expect(left.single.name, name(1));
    expect(left.single.lastPractised, DateTime.utc(2026, 12));
    await keeper.delete(name(1));
    expect(await keeper.vms(), hasLength(1));
  });
}
