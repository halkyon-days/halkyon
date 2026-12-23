import 'package:halkyone_practice_link/halkyone_practice_link.dart';
import 'package:halkyone_vscode/halkyone_vscode.dart';
import 'package:test/test.dart';

import 'support/fake_halkyon.dart';
import 'support/fake_host.dart';
import 'support/fake_multipass.dart';

/// Halkyon's panel (ADR 0082, D7), each window with one of its own over what
/// the device keeps.
void main() {
  late FakeHalkyon halkyon;
  late FakeMultipass multipass;
  late MemoryStore store;
  late FakeSshFolder ssh;
  final texts = Texts.of('en');
  final vm = VmKeeper.nameOf(environment('1').id);

  PracticePanel panelOn(FakeHost host) {
    final tool = Multipass(multipass);
    final access = SshAccess(ssh, ssh.keygen);
    final panel = PracticePanel(
      host: host,
      store: store,
      transport: halkyon,
      multipass: tool,
      ssh: access,
      vms: VmKeeper(tool, store, ssh: access, atMost: () => 3),
      texts: texts,
    );
    return panel;
  }

  FakeHost paired({String? vm}) => FakeHost(vm: vm)..code = '${halkyon.code}';
  String shown(PracticePanel panel) => panelHtml(panel.state, texts);

  setUp(() {
    halkyon = FakeHalkyon()..scenarios.addAll([scenario('a'), scenario('b')]);
    multipass = FakeMultipass();
    store = MemoryStore();
    ssh = FakeSshFolder();
  });

  /// A panel whose session reached the first scenario.
  Future<PracticePanel> working(FakeHost host) async {
    final panel = panelOn(host);
    await panel.start();
    await panel.act('studyset', 'git');
    await panel.act('launch');
    await pumpEventQueue();
    return panel;
  }

  test('pairs by the code Halkyon shows, kept for the next start', () async {
    final host = FakeHost();
    final panel = panelOn(host);
    await panel.start();
    expect(panel.state, const PanelUnpaired());

    host.types = 'ABC';
    await panel.act('pair');
    expect(host.said.last, texts.pairWrong);
    host.types = '${PairingCode.random()}';
    await panel.act('pair');
    expect(host.said.last, texts.pairRefused);
    expect(host.code, isNull);

    host.types = '${halkyon.code}'.toLowerCase();
    await panel.act('pair');
    expect(panel.state, isA<PanelToday>());
    expect(shown(panel), contains('data-arg="git"'));
    expect(host.code, '${halkyon.code}');
  });

  test(
    'pairing for the first time, Halkyon away, is told to start it',
    () async {
      final host = FakeHost()..types = '${halkyon.code}';
      halkyon.port = null;
      final panel = panelOn(host);
      await panel.start();
      await panel.act('pair');
      expect(host.said.last, texts.unreachable);
      expect(panel.state, const PanelUnpaired());
      expect(host.code, isNull);
    },
  );

  test('a problem not of the link offers no pairing', () async {
    multipass.installed = false;
    final panel = panelOn(paired());
    await panel.start();
    await panel.act('studyset', 'git');
    expect(panel.state, isA<PanelTrouble>());
    expect(shown(panel), isNot(contains('data-do="pair"')));
  });

  test('says when Halkyon is away, or ended the pairing', () async {
    final host = paired();
    final panel = panelOn(host);
    halkyon.port = null;
    await panel.start();
    expect(shown(panel), contains(escaped(texts.away)));
    expect(shown(panel), contains('data-do="today"'));

    // unpaired as the last editor, it finds no Halkyon listening either
    await panel.act('pair');
    expect(panel.state, isA<PanelTrouble>());
    halkyon.port = practiceLinkPorts.first;
    expect(shown(panel), contains('data-do="pair"'));
    host.types = '${halkyon.code}';
    await panel.act('pair');
    expect(panel.state, isA<PanelToday>());

    final other = panelOn(FakeHost()..code = '${PairingCode.random()}');
    halkyon.port = practiceLinkPorts.first;
    await other.start();
    expect(other.state, const PanelUnpaired(ended: true));
  });

  test('a VM taken back for the next scenario, its window loads again and goes '
      'on there, its VM running', () async {
    final admin = environment('1', freshVm: true);
    halkyon.scenarios.setAll(0, [
      scenario('a', inside: admin),
      scenario('b', inside: admin),
    ]);
    await working(paired());
    final host = paired(vm: vm);
    final there = panelOn(host);
    await there.start();
    await pumpEventQueue();
    await there.act('check');
    await there.act('rate', 'good');
    await pumpEventQueue();
    expect(host.reloads, 0);

    await there.act('next');
    await pumpEventQueue();
    expect(host.reloads, 1);
    await there.close();
    expect(multipass.vms[vm]!.stopsLater, isFalse);

    final again = paired(vm: vm);
    final after = panelOn(again);
    await after.start();
    await pumpEventQueue();
    expect(shown(after), contains('Scenario b'));
    expect(again.reloads, 0, reason: 'it goes on, nothing is taken back');
    await after.act('reset');
    await pumpEventQueue();
    expect(again.asked, [texts.resetAsk]);
    expect(again.reloads, 1);
  });

  test('a session asks, makes the VM, and goes on in its window', () async {
    final host = paired();
    final panel = panelOn(host);
    await panel.start();
    await panel.act('studyset', 'git');
    await pumpEventQueue();
    expect(shown(panel), contains('packages: [git]'));
    expect(multipass.vms, isEmpty);

    await panel.act('launch');
    await pumpEventQueue();
    expect(host.asked, [texts.sshTitle]);
    expect(ssh.files['config'], contains(SshAccess.includeLine));
    expect(host.opened, [vm]);
    expect(panel.state, const PanelElsewhere('Scenario a'));
    expect(multipass.vms[vm]!.state, 'Running');
    // the window may close now: the other has the session
    await panel.close();
    expect(multipass.vms[vm]!.stopsLater, isFalse);

    final there = panelOn(paired(vm: vm));
    await there.start();
    await pumpEventQueue();
    expect(shown(there), contains('Finish the merge.'));
    expect(shown(there), contains('data-do="open"'));
    expect(
      panelHtml(there.state, texts, vm: vm),
      isNot(contains('data-do="open"')),
    );
    expect(multipass.scripts, hasLength(1));
    await there.act('check');
    await there.act('rate', 'good');
    expect(halkyon.ratings.values, [SolvedRating.good]);

    await there.act('next');
    await pumpEventQueue();
    expect(shown(there), contains('Scenario b'));
  });

  test('refusing the line in ~/.ssh/config launches nothing', () async {
    final host = paired()..agrees = false;
    final panel = await working(host);
    expect((panel.state as PanelSession).session, isA<SessionAsks>());
    expect(multipass.vms, isEmpty);
    expect(ssh.files, isEmpty);
  });

  test('without an extension for SSH it shows which, and the session '
      'stays', () async {
    final host = paired()..opensRemotes = false;
    final panel = await working(host);
    expect(host.opened, ['remote']);
    expect((panel.state as PanelSession).session, isA<SessionWorking>());
    host.opensRemotes = true;
    await panel.act('open');
    expect(host.opened.last, vm);
  });

  test("the next scenario's VM opens in place of this one", () async {
    halkyon.scenarios[1] = scenario('b', inside: environment('2'));
    await working(paired());
    final host = paired(vm: vm);
    final there = panelOn(host);
    await there.start();
    await pumpEventQueue();
    await there.act('check');
    await there.act('rate', 'easy');
    await there.act('next');
    await there.act('launch');
    await pumpEventQueue();
    expect(host.opened, [VmKeeper.nameOf(environment('2').id)]);
    expect(there.state, const PanelElsewhere('Scenario b'));
  });

  test('a window of no VM shows where the session is, and ends it', () async {
    await working(paired());
    final host = paired();
    final panel = panelOn(host);
    await panel.start();
    expect(panel.state, const PanelElsewhere('Scenario a'));
    await panel.act('open');
    expect(host.opened, [vm]);
    await panel.act('stop');
    expect(multipass.vms[vm]!.state, 'Stopped');
    expect(panel.state, isA<PanelToday>());
    expect(host.left, 0);
  });

  test("ended in the VM's window, the VM stops and the window leaves "
      'it', () async {
    await working(paired());
    final host = paired(vm: vm);
    final there = panelOn(host);
    await there.start();
    await pumpEventQueue();
    await there.act('stop');
    expect(multipass.vms[vm]!.state, 'Stopped');
    expect(host.left, 1);
    final later = panelOn(paired());
    await later.start();
    expect(later.state, isA<PanelToday>());
  });

  test("the VM's window closed stops it in a while; loaded again, it goes "
      'on', () async {
    await working(paired());
    final there = panelOn(paired(vm: vm));
    await there.start();
    await pumpEventQueue();
    await there.close();
    expect(multipass.vms[vm]!.stopsLater, isTrue);

    final again = panelOn(paired(vm: vm));
    await again.start();
    await pumpEventQueue();
    expect(shown(again), contains('Finish the merge.'));
    expect(multipass.vms[vm]!.stopsLater, isFalse);
  });

  test('the way and starting afresh ask first', () async {
    await working(paired());
    final host = paired(vm: vm)..agrees = false;
    final there = panelOn(host);
    await there.start();
    await pumpEventQueue();
    await there.act('way');
    await there.act('reset');
    expect(host.asked, [texts.wayAsk, texts.resetAsk]);
    expect(halkyon.ratings, isEmpty);
    expect(multipass.scripts, hasLength(1));
    host.agrees = true;
    await there.act('way');
    await pumpEventQueue();
    expect(shown(there), contains('Edit the file.'));
  });

  test('without Multipass it links to its installer', () async {
    multipass.installed = false;
    final host = paired();
    final panel = panelOn(host);
    await panel.start();
    await panel.act('studyset', 'git');
    expect(shown(panel), contains('data-do="multipass"'));
    await panel.act('multipass');
    expect(host.opened, [PracticePanel.multipassPage]);
    multipass.installed = true;
    await panel.act('today');
    await panel.act('studyset', 'git');
    expect(panel.state, isA<PanelSession>());
  });

  test('an action nobody offers does nothing', () async {
    final panel = panelOn(paired());
    await panel.start();
    final before = panel.state;
    for (final action in ['check', 'rate', 'way', 'next', 'launch', 'x']) {
      await panel.act(action, 'good');
    }
    expect(panel.state, before);
    expect(multipass.commands, isEmpty);
  });

  test('VMs are listed, those of environments gone named so, and deleted '
      'once agreed to', () async {
    final panel = await working(paired());
    expect(panel.state, isA<PanelElsewhere>());
    final host = paired()
      ..picks.addAll([0, 1, 0, 1])
      ..agrees = false;
    final other = panelOn(host);
    await other.start();
    await other.manageVms();
    expect(host.listed.first.single, (
      label: 'Git on Ubuntu',
      detail: 'Running · its environment is gone',
    ));
    expect(multipass.vms, hasLength(1));
    host.agrees = true;
    await other.manageVms();
    expect(multipass.vms, isEmpty);

    halkyon.port = null;
    await other.manageVms();
    expect(host.said.last, texts.vmsNone);
  });
}
