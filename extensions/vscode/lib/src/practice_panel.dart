import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:halkyone_practice_link/halkyone_practice_link.dart';
import 'package:halkyone_vscode/src/halkyon_client.dart';
import 'package:halkyone_vscode/src/multipass.dart';
import 'package:halkyone_vscode/src/practice_session.dart';
import 'package:halkyone_vscode/src/scenario_runner.dart';
import 'package:halkyone_vscode/src/ssh_access.dart';
import 'package:halkyone_vscode/src/texts.dart';
import 'package:halkyone_vscode/src/vm_keeper.dart';

/// The editor around the panel.
abstract interface class EditorHost() {
  /// Its name, which the pairing shows in Halkyon.
  String get name;

  /// The VM this window is open in; null for any other window.
  String? get vm;

  /// Whether an extension opening folders over SSH is installed.
  bool get opensRemotes;

  /// Opens the work folder of [vm], in this window if it is a VM's already,
  /// else in a new one.
  Future<void> openVm(String vm);

  /// Loads this window again.
  Future<void> reload();

  /// Leaves the VM this window is open in.
  Future<void> leaveVm();

  /// Brings the panel into view.
  Future<void> showPanel();

  /// Asks [title] in a dialog, [says] below; whether [button] was chosen.
  Future<bool> confirm(String title, String says, String button);

  /// Asks for a line of text; null where it was closed.
  Future<String?> ask(String prompt);

  /// Shows [items] to choose one; null for none.
  Future<int?> pick(String title, List<({String label, String detail})> items);

  /// Says [text] for a moment.
  void say(String text);

  /// Opens [url] in the browser.
  Future<void> openWeb(String url);

  /// Shows the extension that opens folders over SSH here, to install.
  Future<void> showRemoteExtension();

  /// The pairing's code, kept in the editor's secret storage.
  Future<String?> readCode();

  /// Keeps [code], or forgets it for null.
  Future<void> keepCode(String? code);
}

/// What the panel shows.
sealed class const PanelState() with Equatable {
  @override
  List<Object?> get props => const [];
}

final class const PanelLoading() extends PanelState;

/// Not paired; [ended] where it was.
final class const PanelUnpaired({final bool ended = false}) extends PanelState {
  @override
  List<Object?> get props => [ended];
}

/// The studysets with practice left today.
final class const PanelToday(final List<StudysetToday> studysets)
    extends PanelState {
  @override
  List<Object?> get props => [studysets];
}

/// A session.
final class const PanelSession(final SessionState session) extends PanelState {
  @override
  List<Object?> get props => [session];
}

/// The session goes on in the window of its VM, with [scenario].
final class const PanelElsewhere(final String scenario) extends PanelState {
  @override
  List<Object?> get props => [scenario];
}

/// The list couldn't be read.
final class const PanelTrouble(final Object error) extends PanelState {
  @override
  List<Object?> get props => [error];
}

/// Halkyon's panel in the editor (ADR 0082, D7): pairing, today's practice
/// and a session, which moves to the window of its VM once that opens.
class PracticePanel({
  required final EditorHost _host,
  required final DeviceStore _store,
  required final LinkTransport _transport,
  required final Multipass _multipass,
  required final SshAccess _ssh,
  required final VmKeeper _vms,
  required final Texts _texts,
}) {
  static const multipassPage = 'https://canonical.com/multipass/install';
  static const _kept = 'session';

  final _states = StreamController<PanelState>.broadcast();
  PanelState _state = const PanelLoading();
  HalkyonClient? _halkyon;
  PracticeSession? _session;
  StreamSubscription<SessionState>? _following;

  /// The VM whose window this session opened, or was asked to.
  String? _opened;

  /// Whether the VM was made or taken back since its window connected, which
  /// ends what the window has open there.
  bool _restarted = false;

  /// As it stands.
  PanelState get state => _state;

  /// Every change of [state].
  Stream<PanelState> get states => _states.stream;

  /// Shows what there is, going on with the session of this window's VM.
  Future<void> start() async {
    final code = await _code();
    if (code == null) {
      _emit(const PanelUnpaired());
      return;
    }
    _halkyon = HalkyonClient(_transport, code);
    final kept = SessionSnapshot.of(await _store.read(_kept));
    if (kept == null) {
      await today();
    } else if (kept.working.vm == _host.vm) {
      _opened = kept.working.vm;
      final session = _begin(kept.studysetId);
      await _host.showPanel();
      await session.resume(kept);
    } else {
      _emit(PanelElsewhere(kept.working.scenario.title));
    }
  }

  /// Does what a button of the panel's names; one it doesn't offer now does
  /// nothing.
  Future<void> act(String action, [String? argument]) async {
    final session = _session;
    switch (action) {
      case 'pair':
        await pair();
      case 'today' when session == null:
        await today();
      case 'studyset' when session == null && argument != null:
        await _start(argument);
      case 'launch':
        if (await _included()) {
          await session?.launch();
        }
      case 'hint':
        session?.hint();
      case 'check':
        await session?.check();
      case 'way' when session?.state is SessionWorking:
        if (await _host.confirm(_texts.wayAsk, _texts.wayAskSays, _texts.way)) {
          await session?.way();
        }
      case 'reset' when session?.state is SessionWorking:
        final working = session!.state as SessionWorking;
        if (await _host.confirm(
          _texts.resetAsk,
          _texts.resetAskSays(
            freshVm: working.scenario.environment.freshVm,
          ),
          _texts.reset,
        )) {
          await session.reset();
        }
      case 'reset':
        await session?.reset();
      case 'rate':
        if (SolvedRating.values.asNameMap()[argument] case final rating?) {
          await session?.rate(rating);
        }
      case 'undo':
        await session?.undo();
      case 'next':
        await session?.next();
      case 'retry':
        await session?.retry();
      case 'back':
        session?.goBack();
      case 'open':
        await _open();
      case 'stop':
        await _stop();
      case 'multipass':
        await _host.openWeb(multipassPage);
      case 'remote':
        await _host.showRemoteExtension();
      default:
    }
  }

  /// Pairs with Halkyon by the code it shows.
  Future<void> pair() async {
    final text = await _host.ask(_texts.pairPrompt);
    if (text == null) {
      return;
    }
    final code = PairingCode.tryParse(text);
    if (code == null) {
      _host.say(_texts.pairWrong);
      return;
    }
    final halkyon = HalkyonClient(_transport, code);
    try {
      await halkyon.hello(_host.name);
    } on LinkException catch (error) {
      _host.say(
        switch (error.problem) {
          LinkProblem.unpaired => _texts.pairRefused,
          LinkProblem.unreachable => _texts.unreachable,
          _ => problemText(error, _texts),
        },
      );
      return;
    }
    await _host.keepCode('$code');
    _halkyon = halkyon;
    _host.say(_texts.paired);
    if (_session == null) {
      await today();
    }
  }

  /// Reads today's practice anew.
  Future<void> today() async {
    final halkyon = _halkyon;
    if (halkyon == null) {
      _emit(const PanelUnpaired());
      return;
    }
    _emit(const PanelLoading());
    try {
      _emit(PanelToday(await halkyon.today()));
    } on LinkException catch (error) {
      _emit(
        error.problem == LinkProblem.unpaired
            ? const PanelUnpaired(ended: true)
            : PanelTrouble(error),
      );
    }
  }

  /// Lists the VMs on this device, to stop or delete one.
  Future<void> manageVms() async {
    try {
      final vms = await _vms.vms();
      if (vms.isEmpty) {
        _host.say(_texts.vmsNone);
        return;
      }
      final leftOver = await _leftOver();
      final chosen = await _host.pick(_texts.vmsPick, [
        for (final vm in vms)
          (
            label: vm.title ?? vm.name,
            detail: _texts.vmState(
              running: vm.state == VmState.running,
              leftOver: leftOver.contains(vm.name),
            ),
          ),
      ]);
      if (chosen == null) {
        return;
      }
      final vm = vms[chosen];
      final name = vm.title ?? vm.name;
      final stops = vm.state == VmState.running;
      final what = await _host.pick(name, [
        if (stops) (label: _texts.vmStop, detail: ''),
        (label: _texts.vmDelete, detail: ''),
      ]);
      if (what == null) {
        return;
      }
      if (stops && what == 0) {
        await _vms.stop(vm.name);
      } else if (await _host.confirm(
        _texts.vmDeleteAsk(name),
        _texts.vmDeleteSays,
        _texts.vmDelete,
      )) {
        await _vms.delete(vm.name);
      }
    } on MultipassException catch (error) {
      _host.say(problemText(error, _texts));
    }
  }

  /// The window closes, or loads again: the VM stops in a while unless the
  /// session is taken up before.
  Future<void> close() async {
    final vm = switch (_session?.state) {
      SessionWorking(:final vm) => vm,
      _ => _opened,
    };
    if (_session != null && vm != null) {
      await _vms.stopLater(vm);
    }
    await _following?.cancel();
    await _states.close();
  }

  Future<void> _start(String studysetId) async {
    _opened = _host.vm;
    final session = _begin(studysetId);
    try {
      await _multipass.check();
    } on MultipassException catch (error) {
      await _end();
      _emit(PanelTrouble(error));
      return;
    }
    await session.next();
  }

  PracticeSession _begin(String studysetId) {
    final session = _session = PracticeSession(
      _halkyon!,
      _vms,
      ScenarioRunner(_multipass),
      studysetId: studysetId,
    );
    _emit(PanelSession(session.state));
    _following = session.states.listen((state) async {
      _emit(PanelSession(state));
      switch (state) {
        case SessionPreparing(stage: VmStage.launching || VmStage.restoring):
          _restarted = true;
        case SessionWorking(checking: false, :final vm):
          await _store.write(_kept, session.snapshot?.toText() ?? '');
          if (vm != _opened && identical(session, _session)) {
            _opened = vm;
            await _open();
          } else if (_restarted &&
              vm == _host.vm &&
              identical(session, _session)) {
            // the editor would say it lost the connection, and wait for a click
            await _end(handsOver: true);
            _emit(const PanelLoading());
            await _host.reload();
          }
        case SessionRated() || SessionDone():
          await _store.write(_kept, '');
        default:
      }
    });
    return session;
  }

  /// Opens the VM's window, which takes the session over.
  Future<void> _open() async {
    final vm = switch ((_state, _session?.state)) {
      (_, SessionWorking(:final vm)) => vm,
      (PanelElsewhere(), _) => SessionSnapshot.of(
        await _store.read(_kept),
      )?.working.vm,
      _ => null,
    };
    if (vm == null) {
      await today();
      return;
    }
    if (vm == _host.vm) {
      return;
    }
    if (!_host.opensRemotes) {
      if (await _host.confirm(
        _texts.remoteMissing,
        '',
        _texts.remoteGet,
      )) {
        await _host.showRemoteExtension();
      }
      return;
    }
    if (!await _included()) {
      return;
    }
    final session = _session;
    if (session?.snapshot case final snapshot?) {
      await _store.write(_kept, snapshot.toText());
      await _end(handsOver: true);
      _emit(PanelElsewhere(snapshot.working.scenario.title));
    } else if (session != null) {
      // solved while it was asked: nothing to open a window for
      return;
    }
    await _host.openVm(vm);
  }

  Future<void> _stop() async {
    if (_session == null) {
      final kept = SessionSnapshot.of(await _store.read(_kept));
      await _store.write(_kept, '');
      _emit(const PanelLoading());
      if (kept != null) {
        try {
          await _vms.stop(kept.working.vm);
        } on MultipassException {
          // gone, then it doesn't run either
        }
      }
    } else {
      await _store.write(_kept, '');
      _emit(const PanelLoading());
      await _end();
    }
    await today();
    if (_host.vm != null) {
      await _host.leaveVm();
    }
  }

  Future<void> _end({bool handsOver = false}) async {
    final session = _session;
    _session = null;
    await _following?.cancel();
    _following = null;
    if (handsOver) {
      await session?.handOver();
    } else {
      try {
        await session?.close();
      } on MultipassException {
        // gone, then it doesn't run either
      }
    }
  }

  Future<bool> _included() async {
    if (await _ssh.included()) {
      return true;
    }
    if (!await _host.confirm(_texts.sshTitle, _texts.sshSays, _texts.sshAdd)) {
      return false;
    }
    await _ssh.include();
    return true;
  }

  Future<Set<String>> _leftOver() async {
    try {
      final there = await _halkyon?.environments();
      return {
        if (there != null)
          for (final vm in await _vms.leftOver(there.keys)) vm.name,
      };
    } on LinkException {
      // not known, so nothing is called left over
      return const {};
    }
  }

  Future<PairingCode?> _code() async {
    final text = await _host.readCode();
    return text == null ? null : PairingCode.tryParse(text);
  }

  void _emit(PanelState state) {
    if (!_states.isClosed) {
      _states.add(_state = state);
    }
  }
}

/// What [error] means for the learner.
String problemText(Object error, Texts texts) => switch (error) {
  LinkException(:final problem) => switch (problem) {
    // Halkyon listens for no editor once its last one is unpaired
    LinkProblem.unreachable => texts.away,
    LinkProblem.unpaired => texts.unpaired,
    LinkProblem.gone => texts.gone,
    LinkProblem.unknown => texts.update,
    LinkProblem.failed => texts.failed,
  },
  MultipassException(:final problem) => switch (problem) {
    MultipassProblem.missing => texts.multipassMissing,
    MultipassProblem.tooOld => texts.multipassTooOld,
    MultipassProblem.launchTimedOut => texts.launchTimedOut,
    MultipassProblem.unreachable => texts.vmUnreachable,
    MultipassProblem.failed => texts.multipassFailed,
  },
  SetUpFailed() => texts.toolsFailed,
  SshKeyFailed() => texts.keyFailed,
  _ => texts.failed,
};

/// What a program wrote about [error], to show beside [problemText].
String problemDetail(Object error) => switch (error) {
  MultipassException(problem: MultipassProblem.missing) => '',
  MultipassException(:final detail) => detail,
  SetUpFailed(:final log) => log,
  SshKeyFailed(:final detail) => detail,
  LinkException() => '',
  _ => '$error',
};
