import 'package:clock/clock.dart';
import 'package:halkyone_practice_link/halkyone_practice_link.dart';
import 'package:halkyone_vscode/halkyone_vscode.dart';
import 'package:test/test.dart';

import 'support/fake_halkyon.dart';
import 'support/fake_multipass.dart';

/// A session through today's practice (ADR 0082, D6, D7).
void main() {
  late FakeHalkyon halkyon;
  late FakeMultipass multipass;
  late PracticeSession session;
  late MemoryStore store;
  late FakeSshFolder ssh;
  final vm = VmKeeper.nameOf(environment('1').id);

  /// As each window has one, over what the device keeps.
  PracticeSession newSession() => PracticeSession(
    HalkyonClient(halkyon, halkyon.code),
    VmKeeper(
      Multipass(multipass),
      store,
      ssh: SshAccess(ssh, ssh.keygen),
      atMost: () => 3,
    ),
    ScenarioRunner(Multipass(multipass)),
    studysetId: 'git',
  );

  setUp(() {
    halkyon = FakeHalkyon()..scenarios.addAll([scenario('a'), scenario('b')]);
    multipass = FakeMultipass();
    store = MemoryStore();
    ssh = FakeSshFolder();
    session = newSession();
    addTearDown(session.close);
  });

  /// Up to the first scenario set up.
  Future<void> start() async {
    await session.next();
    await session.launch();
    expect(session.state, isA<SessionWorking>());
  }

  /// Scripts that fail while [failing] says so of them.
  void scriptsFail(bool Function(String text) failing) =>
      multipass.script = (text) => failing(text)
      ? (exitCode: 1, out: 'not yet', err: '')
      : FakeMultipass.ok('fine');

  test('asks before it launches anything, shows how far it is, and sets the '
      'scenario up', () async {
    await session.next();
    expect(
      session.state,
      SessionAsks(scenario('a'), const VmLaunch(replaces: false)),
    );
    expect(multipass.vms, isEmpty);

    final states = <SessionState>[];
    session.states.listen(states.add);
    await session.launch();
    await pumpEventQueue();
    expect(
      [
        for (final state in states)
          if (state is SessionPreparing) state.stage,
      ],
      [null, VmStage.launching, VmStage.installing, null],
    );
    expect(
      session.state,
      SessionWorking(scenario: scenario('a'), vm: vm, left: 2),
    );
    expect(multipass.scripts.single.text, 'setup a');
  });

  test('a check that fails shows what it said; passed, it is rated with the '
      'time since the setup, and the next needs no launch', () async {
    var now = DateTime.utc(2026, 12, 20, 9);
    await withClock(Clock(() => now), () async {
      await start();
      scriptsFail((text) => text == 'check a');
      await session.check();
      expect(
        (session.state as SessionWorking).lastCheck,
        const ScriptRun(ScriptOutcome.failed, 'not yet'),
      );
      await session.rate(SolvedRating.good);
      expect(halkyon.ratings, isEmpty, reason: 'not solved yet');

      multipass.script = (_) => FakeMultipass.ok('fine');
      await session.check();
      expect(session.state, isA<SessionSolved>());
      now = now.add(const Duration(minutes: 12));
      await session.rate(SolvedRating.good);
      expect(
        session.state,
        SessionRated(scenario('a'), rating: SolvedRating.good),
      );
      expect(halkyon.ratings, {('a', now): SolvedRating.good});
      expect(halkyon.took, [const Duration(minutes: 12)]);

      await session.next();
      expect((session.state as SessionWorking).scenario.id, 'b');
      expect(
        halkyon.asks.whereType<AskNext>().last,
        AskNext('git', done: const {'a'}, environmentId: environment('1').id),
      );
    });
  });

  test('a rating is taken back and given again', () async {
    await start();
    await session.check();
    await session.rate(SolvedRating.easy);
    await session.undo();
    expect(session.state, isA<SessionSolved>());
    expect(halkyon.ratings, isEmpty);
    await session.rate(SolvedRating.hard);
    expect(halkyon.ratings.values, [SolvedRating.hard]);
  });

  test('a rating whose answer was lost counts once, and as it is given '
      'last', () async {
    await start();
    await session.check();
    halkyon.losesAnswer = true;
    await session.rate(SolvedRating.good);
    expect(session.state, isA<SessionTrouble>());
    await session.retry();
    expect(session.state, isA<SessionRated>());
    expect(halkyon.ratings, hasLength(1));

    await session.next();
    await session.check();
    halkyon.losesAnswer = true;
    await session.rate(SolvedRating.good);
    session.goBack();
    expect(session.state, isA<SessionSolved>());
    await session.rate(SolvedRating.easy);
    expect(halkyon.ratings.values, [SolvedRating.good, SolvedRating.easy]);
  });

  test('the way rates it Again, and the scenario is over', () async {
    await start();
    await session.way();
    expect(session.state, SessionRated(scenario('a'), way: 'Edit the file.'));
    expect(halkyon.ratings.values, [null]);
    await session.undo();
    expect(halkyon.ratings, hasLength(1), reason: 'seen is seen');
    await session.next();
    expect((session.state as SessionWorking).scenario.id, 'b');
  });

  test('Halkyon away, the way is not shown and the work goes on', () async {
    await start();
    halkyon.port = null;
    await session.way();
    expect(session.state, isA<SessionTrouble>());
    session.goBack();
    expect(session.state, isA<SessionWorking>());
  });

  test('hints show one at a time, and stay through a check', () async {
    await start();
    session.hint();
    scriptsFail((text) => text == 'check a');
    await session.check();
    expect((session.state as SessionWorking).hints, 1);
    session
      ..hint()
      ..hint();
    expect((session.state as SessionWorking).hints, 2);
  });

  test('reset sets it up anew with another seed', () async {
    await start();
    await session.reset();
    expect(multipass.scripts.map((run) => run.text), ['setup a', 'setup a']);
    expect(multipass.scripts.map((run) => run.seed).toSet(), hasLength(2));
  });

  test('where every scenario gets a fresh VM, a reset and the next one send it '
      'back, a check and another window never', () async {
    final admin = environment('1', freshVm: true);
    halkyon.scenarios.setAll(0, [
      scenario('a', inside: admin),
      scenario('b', inside: admin),
    ]);
    int restored() =>
        multipass.did.where((command) => command.startsWith('restore')).length;
    await start();
    expect(restored(), 0);
    await session.reset();
    expect(restored(), 1);
    expect(session.state, isA<SessionWorking>());
    expect(multipass.scripts.map((run) => run.text), ['setup a', 'setup a']);

    scriptsFail((text) => text == 'check a');
    await session.check();
    final kept = session.snapshot!;
    await session.handOver();
    session = newSession();
    await session.resume(kept);
    expect(restored(), 1, reason: 'the work goes on');

    multipass.script = (_) => FakeMultipass.ok('fine');
    await session.check();
    await session.rate(SolvedRating.good);
    await session.next();
    expect(restored(), 2);
    expect(multipass.scripts.last.text, 'setup b');
  });

  test('a setup that fails is told and skipped, unrated', () async {
    scriptsFail((text) => text == 'setup a');
    await session.next();
    await session.launch();
    expect(session.state, isA<SessionSetupFailed>());
    await session.next();
    expect((session.state as SessionWorking).scenario.id, 'b');
    expect(halkyon.ratings, isEmpty);
  });

  test('a VM stopped meanwhile is started to check again', () async {
    await start();
    multipass.vms[vm]!.state = 'Stopped';
    await session.check();
    expect(session.state, isA<SessionTrouble>());
    await session.retry();
    expect(session.state, isA<SessionSolved>());
  });

  test('a launch that failed is asked about again', () async {
    multipass.launchExit = 2;
    await session.next();
    await session.launch();
    expect(session.state, isA<SessionTrouble>());
    multipass.launchExit = 0;
    await session.retry();
    expect(
      session.state,
      SessionAsks(scenario('a'), const VmLaunch(replaces: true)),
    );
  });

  test('two presses at once do one thing', () async {
    await start();
    await session.check();
    await Future.wait([
      session.rate(SolvedRating.good),
      session.rate(SolvedRating.easy),
    ]);
    expect(halkyon.ratings.values, [SolvedRating.good]);
  });

  test('ends once nothing is left, and closed stops the VM, also one '
      'still being launched', () async {
    halkyon.scenarios.removeLast();
    await start();
    await session.check();
    await session.rate(SolvedRating.good);
    await session.next();
    expect(session.state, const SessionDone());
    await session.close();
    expect(multipass.vms[vm]!.state, 'Stopped');
  });

  test('closed while its VM is launched, the VM is stopped after', () async {
    await session.next();
    final launching = session.launch();
    await session.close();
    await launching;
    expect(multipass.vms[vm]!.state, 'Stopped');
    expect(multipass.scripts, isEmpty);
  });

  test('another window goes on with it: the seed, the hints and the time '
      'are the same', () async {
    var now = DateTime.utc(2026, 12, 20, 9);
    await withClock(Clock(() => now), () async {
      await start();
      session.hint();
      final kept = SessionSnapshot.of(session.snapshot!.toText())!;
      expect(kept, session.snapshot);
      await session.handOver();
      expect(multipass.vms[vm]!.state, 'Running');

      // the window took long, and the VM was stopped meanwhile
      multipass.vms[vm]!.state = 'Stopped';
      now = now.add(const Duration(minutes: 20));
      final other = newSession();
      addTearDown(other.close);
      await other.resume(kept);
      expect(other.state, kept.working);
      expect(multipass.scripts, hasLength(1), reason: 'not set up again');
      await other.check();
      expect(multipass.scripts.last.seed, multipass.scripts.first.seed);
      await other.rate(SolvedRating.good);
      expect(halkyon.took, [const Duration(minutes: 20)]);
    });
  });

  test('its VM gone, another window goes on with a scenario that has to be '
      'launched', () async {
    await start();
    final kept = session.snapshot!;
    multipass.vms.clear();
    final other = newSession();
    addTearDown(other.close);
    await other.resume(kept);
    expect(other.state, isA<SessionAsks>());
  });

  test('a snapshot that makes no sense is none', () {
    for (final text in [null, '', 'no json', '{}', '{"studyset":"a"}']) {
      expect(SessionSnapshot.of(text), isNull, reason: '$text');
    }
  });
}
