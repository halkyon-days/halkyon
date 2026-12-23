import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:equatable/equatable.dart';
import 'package:halkyone_practice_link/halkyone_practice_link.dart';
import 'package:halkyone_vscode/src/halkyon_client.dart';
import 'package:halkyone_vscode/src/scenario_runner.dart';
import 'package:halkyone_vscode/src/vm_keeper.dart';

/// Where a session stands.
sealed class const SessionState() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// The next scenario is fetched, or its VM looked at.
final class const SessionLoading() extends SessionState;

/// [scenario] needs a VM launched, which the learner agrees to first
/// ([PracticeSession.launch]).
final class const SessionAsks(final LinkScenario scenario, final VmLaunch plan)
    extends SessionState {
  @override
  List<Object?> get props => [scenario, plan];
}

/// [scenario] is made ready; [stage] is null while its own setup runs.
final class const SessionPreparing(
  final LinkScenario scenario,
  final VmStage? stage,
) extends SessionState {
  @override
  List<Object?> get props => [scenario, stage];
}

/// The learner works on [scenario] in [vm].
final class const SessionWorking({
  required final LinkScenario scenario,
  required final String vm,
  required final int left,

  /// How many hints show.
  final int hints = 0,
  final bool checking = false,

  /// The last check, not passed.
  final ScriptRun? lastCheck,
}) extends SessionState {
  @override
  List<Object?> get props => [scenario, vm, left, hints, checking, lastCheck];
}

/// The check passed: the learner rates it ([PracticeSession.rate]).
final class const SessionSolved(
  final LinkScenario scenario,
  final ScriptRun check,
) extends SessionState {
  @override
  List<Object?> get props => [scenario, check];
}

/// Rated; [way] is what was asked for where [rating] is null, rated Again.
final class const SessionRated(
  final LinkScenario scenario, {
  final SolvedRating? rating,
  final String? way,
}) extends SessionState {
  @override
  List<Object?> get props => [scenario, rating, way];
}

/// Nothing is left today.
final class const SessionDone() extends SessionState;

/// The setup of [scenario] failed, its author's to mend; it may be skipped.
final class const SessionSetupFailed(
  final LinkScenario scenario,
  final ScriptRun run,
) extends SessionState {
  @override
  List<Object?> get props => [scenario, run];
}

/// Something failed ([error]): [PracticeSession.retry] does it again, and
/// [PracticeSession.goBack] leaves it for [back], where there was something
/// to go back to.
final class const SessionTrouble(
  final Object error, {
  final SessionState? back,
}) extends SessionState {
  @override
  List<Object?> get props => [error, back];
}

/// A scenario being worked on, as it is kept on the device, so that the
/// VM's window goes on with it (ADR 0082, D7).
final class const SessionSnapshot({
  required final String studysetId,
  required final Set<String> done,
  required final SessionWorking working,
  required final int seed,
  required final DateTime startedAt,
}) with Equatable {
  /// What [text] holds; null for what can't be read.
  static SessionSnapshot? of(String? text) {
    final Object? json;
    try {
      json = text == null ? null : jsonDecode(text);
    } on FormatException {
      return null;
    }
    if (json case {
      'studyset': final String studysetId,
      'done': final List<Object?> done,
      'scenario': final Object kept,
      'vm': final String vm,
      'left': final int left,
      'hints': final int hints,
      'seed': final int seed,
      'startedAt': final int startedAt,
    }) {
      final scenario = LinkScenario.of(kept);
      return scenario == null
          ? null
          : SessionSnapshot(
              studysetId: studysetId,
              done: {...done.whereType<String>()},
              working: SessionWorking(
                scenario: scenario,
                vm: vm,
                left: left,
                hints: hints.clamp(0, scenario.hints.length),
              ),
              seed: seed,
              startedAt: DateTime.fromMillisecondsSinceEpoch(
                startedAt,
                isUtc: true,
              ),
            );
    }
    return null;
  }

  /// This as it is kept.
  String toText() => jsonEncode({
    'studyset': studysetId,
    'done': [...done],
    'scenario': working.scenario.toJson(),
    'vm': working.vm,
    'left': working.left,
    'hints': working.hints,
    'seed': seed,
    'startedAt': startedAt.millisecondsSinceEpoch,
  });

  @override
  List<Object?> get props => [studysetId, done, working, seed, startedAt];
}

/// A session through a studyset's practice today (ADR 0082, D6, D7), one
/// scenario after another, each once. One thing at a time: what is asked of
/// it while it is busy, or in a state that doesn't offer it, does nothing.
class PracticeSession(
  final HalkyonClient _halkyon,
  final VmKeeper _vms,
  final ScenarioRunner _runner, {
  required final String studysetId,
  final Random? _random,
}) {
  final _states = StreamController<SessionState>.broadcast();
  final _done = <String>{};
  SessionState _state = const SessionLoading();
  var _busy = false;
  Future<void> Function()? _again;

  /// The VM of the scenario under way, and the environment it is of.
  ({String vm, String environmentId})? _in;
  var _left = 0;
  var _seed = 0;
  DateTime? _startedAt;

  /// When the rating was made: kept for one sent again, so that it counts
  /// once, and for taking it back.
  DateTime? _ratedAt;
  SolvedRating? _tried;
  SessionSolved? _solved;

  /// As it stands.
  SessionState get state => _state;

  /// Every change of [state].
  Stream<SessionState> get states => _states.stream;

  /// What to go on with in another window; null where nothing is worked on.
  SessionSnapshot? get snapshot => switch ((_state, _startedAt)) {
    (final SessionWorking working, final startedAt?) => SessionSnapshot(
      studysetId: studysetId,
      done: {..._done},
      working: working,
      seed: _seed,
      startedAt: startedAt,
    ),
    _ => null,
  };

  /// Goes on with [kept], its VM started if it was stopped; with the next
  /// scenario where the VM is gone.
  Future<void> resume(SessionSnapshot kept) async {
    if (_state is SessionLoading) {
      await _do(() async {
        final SessionWorking(:scenario, :vm, :left) = kept.working;
        _done.addAll(kept.done);
        final plan = await _vms.plan(scenario.environment);
        if (plan is! VmThere) {
          await _next();
          return;
        }
        await _vms.prepare(scenario.environment, plan);
        _in = (vm: vm, environmentId: scenario.environment.id);
        _left = left;
        _seed = kept.seed;
        _startedAt = kept.startedAt;
        _emit(kept.working);
      });
    }
  }

  /// Lets go of the session, its VM running on: another window has it.
  Future<void> handOver() => _states.close();

  /// Takes the next scenario: at the start, after a rating, or past one
  /// whose setup failed.
  Future<void> next() async {
    switch (_state) {
      case SessionLoading() || SessionRated():
        await _do(_next);
      case SessionSetupFailed(:final scenario):
        _done.add(scenario.id);
        await _do(_next);
      default:
    }
  }

  /// Launches the VM asked about.
  Future<void> launch() async {
    if (_state case SessionAsks(:final scenario, :final plan)) {
      await _do(() => _prepare(scenario, plan));
    }
  }

  /// Sets the scenario up anew, with another seed.
  Future<void> reset() async {
    final scenario = switch (_state) {
      SessionWorking(:final scenario, checking: false) => scenario,
      SessionSetupFailed(:final scenario) => scenario,
      _ => null,
    };
    if (scenario != null) {
      await _do(
        () => scenario.environment.freshVm
            ? _prepare(scenario, const VmThere())
            : _setUp(scenario),
      );
    }
  }

  /// Shows one more hint.
  void hint() {
    if (_state case final SessionWorking state
        when !_busy && state.hints < state.scenario.hints.length) {
      _emit(_working(state, hints: state.hints + 1));
    }
  }

  /// Runs the check.
  Future<void> check() async {
    if (_state case final SessionWorking working when !_busy) {
      await _do(() async {
        _emit(_working(working, checking: true));
        // a VM stopped meanwhile is started before checking again
        _again = () async {
          _emit(_working(working, checking: true));
          await _vms.prepare(working.scenario.environment, const VmThere());
          await _checked(working);
        };
        await _checked(working);
      });
    }
  }

  Future<void> _checked(SessionWorking working) async {
    final run = await _runner.check(working.vm, working.scenario, _seed);
    if (run.outcome == ScriptOutcome.passed) {
      _ratedAt = null;
      _emit(_solved = SessionSolved(working.scenario, run));
    } else {
      _emit(_working(working, lastCheck: run));
    }
  }

  /// Rates the scenario solved.
  Future<void> rate(SolvedRating rating) async {
    if (_state case SessionSolved(:final scenario)) {
      final tried = _tried;
      await _do(() async {
        // one sent before may have arrived though its answer didn't
        if ((_ratedAt, tried) case (final at?, final before?)
            when before != rating) {
          await _halkyon.undo(scenario.id, at: at);
          _ratedAt = null;
        }
        final at = _ratedAt ??= clock.now().toUtc();
        _tried = rating;
        await _halkyon.rate(scenario.id, rating, at: at, took: _took(at));
        _done.add(scenario.id);
        _emit(SessionRated(scenario, rating: rating));
      });
    }
  }

  /// Takes the rating back, to rate it again.
  Future<void> undo() async {
    if ((_state, _solved, _ratedAt) case (
      SessionRated(:final scenario, rating: _?),
      final solved?,
      final at?,
    )) {
      await _do(() async {
        await _halkyon.undo(scenario.id, at: at);
        _done.remove(scenario.id);
        _ratedAt = null;
        _emit(solved);
      });
    }
  }

  /// Shows the way to solve it, which rates it Again.
  Future<void> way() async {
    if (_state case SessionWorking(:final scenario, checking: false)) {
      final at = _ratedAt ??= clock.now().toUtc();
      await _do(() async {
        final way = await _halkyon.way(scenario.id, at: at, took: _took(at));
        _done.add(scenario.id);
        _emit(SessionRated(scenario, way: way));
      });
    }
  }

  /// Does again what failed.
  Future<void> retry() async {
    if ((_state, _again) case (SessionTrouble(), final again?)) {
      await _do(again);
    }
  }

  /// Leaves what failed, back to what came before it.
  void goBack() {
    if (_state case SessionTrouble(:final back?) when !_busy) {
      _emit(back);
    }
  }

  /// Ends the session and stops its VM; what is under way there ends with
  /// it.
  Future<void> close() async {
    if (_states.isClosed) {
      return;
    }
    await _states.close();
    if (_in case (:final vm, environmentId: _)) {
      await _vms.stop(vm);
    }
  }

  Future<void> _next() async {
    _emit(const SessionLoading());
    final next = await _halkyon.next(
      studysetId,
      done: {..._done},
      environmentId: _in?.environmentId,
    );
    final scenario = next.scenario;
    _left = next.left;
    if (scenario == null) {
      _emit(const SessionDone());
      return;
    }
    final plan = await _vms.plan(scenario.environment);
    if (plan is VmLaunch) {
      _emit(SessionAsks(scenario, plan));
    } else {
      await _prepare(scenario, plan);
    }
  }

  Future<void> _prepare(LinkScenario scenario, VmPlan plan) async {
    _emit(SessionPreparing(scenario, null));
    // planned anew when done again: a launch that failed half-way left
    // something else to do
    _again = _next;
    final vm = await _vms.prepare(
      scenario.environment,
      plan,
      forScenario: true,
      onStage: (stage) => _emit(SessionPreparing(scenario, stage)),
    );
    _in = (vm: vm, environmentId: scenario.environment.id);
    if (_states.isClosed) {
      // closed meanwhile, when there was no VM to stop yet
      await _vms.stop(vm);
      return;
    }
    await _setUp(scenario);
  }

  Future<void> _setUp(LinkScenario scenario) async {
    _emit(SessionPreparing(scenario, null));
    _again = () => _setUp(scenario);
    _seed = (_random ?? Random()).nextInt(1 << 31);
    _ratedAt = null;
    final vm = _in!.vm;
    final run = await _runner.setUp(vm, scenario, _seed);
    if (run.outcome != ScriptOutcome.passed) {
      _emit(SessionSetupFailed(scenario, run));
      return;
    }
    _startedAt = clock.now();
    _emit(SessionWorking(scenario: scenario, vm: vm, left: _left));
  }

  SessionWorking _working(
    SessionWorking state, {
    int? hints,
    bool checking = false,
    ScriptRun? lastCheck,
  }) => SessionWorking(
    scenario: state.scenario,
    vm: state.vm,
    left: state.left,
    hints: hints ?? state.hints,
    checking: checking,
    lastCheck: lastCheck ?? state.lastCheck,
  );

  Duration _took(DateTime at) {
    final took = at.difference(_startedAt ?? at);
    return took.isNegative ? Duration.zero : took;
  }

  Future<void> _do(Future<void> Function() work) async {
    if (_busy || _states.isClosed) {
      return;
    }
    _busy = true;
    final back = switch (_state) {
      final SessionWorking state => state,
      final SessionSolved state => state,
      final SessionRated state => state,
      SessionTrouble(:final back) => back,
      _ => null,
    };
    _again = work;
    try {
      await work();
      // whatever failed is told, to be done again
    } on Object catch (error) {
      _emit(SessionTrouble(error, back: back));
    } finally {
      _busy = false;
    }
  }

  void _emit(SessionState state) {
    if (!_states.isClosed) {
      _states.add(_state = state);
    }
  }
}
