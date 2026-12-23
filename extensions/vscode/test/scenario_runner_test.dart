import 'package:halkyone_vscode/halkyone_vscode.dart';
import 'package:test/test.dart';

import 'support/fake_halkyon.dart';
import 'support/fake_multipass.dart';

/// A scenario's scripts (ADR 0082, D4, D8).
void main() {
  late FakeMultipass multipass;
  late ScenarioRunner runner;

  setUp(() {
    multipass = FakeMultipass();
    multipass.vms['vm'] = FakeVm(release: '24.04', cloudInit: '');
    runner = ScenarioRunner(Multipass(multipass));
  });

  test('run in the VM with the seed, handed over as they are', () async {
    await runner.setUp('vm', scenario('a'), 42);
    await runner.check('vm', scenario('a'), 42);
    expect(multipass.scripts, [
      (vm: 'vm', seed: 'HALKYON_SEED=42', text: 'setup a'),
      (vm: 'vm', seed: 'HALKYON_SEED=42', text: 'check a'),
    ]);
  });

  test('how they end', () async {
    Future<ScriptOutcome> ended(int exitCode) async {
      multipass.script = (_) => (exitCode: exitCode, out: '', err: '');
      return (await runner.check('vm', scenario('a'), 1)).outcome;
    }

    expect(await ended(0), ScriptOutcome.passed);
    expect(await ended(1), ScriptOutcome.failed);
    expect(await ended(124), ScriptOutcome.timedOut);
    expect(await ended(255), ScriptOutcome.failed);
    multipass.vms['vm']!.state = 'Stopped';
    await expectLater(ended(0), throwsA(isA<MultipassException>()));
  });

  test('of a flood, the end is kept', () async {
    multipass.script = (_) =>
        (exitCode: 1, out: '${'x' * 100000}\nthe end\n', err: '');
    final run = await runner.check('vm', scenario('a'), 1);
    expect(run.said.length, lessThan(21000));
    expect(run.said, endsWith('the end'));
  });
}
