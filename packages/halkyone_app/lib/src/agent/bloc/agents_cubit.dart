import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/src/agent/data/agent_repository.dart';
import 'package:halkyone_app/src/agent/model/agent.dart';

/// The signed-in person's agents as the Profile shows them (Halkyon's ADR
/// 0044, D45): read as it opens, made, given new tokens, their tokens taken
/// back and deleted, each change read back from the instance.
class AgentsCubit(final AgentRepository _agents) extends Cubit<AgentsState> {
  this : super(const AgentsState());

  /// Reads whether the instance offers agents, and the person's.
  Future<void> load() async {
    try {
      final offered = await _agents.offered();
      final mine = await _agents.mine();
      _emit(AgentsState(offered: offered, agents: mine));
    } on AgentFailed catch (failed) {
      _emit(state.copyWith(problem: failed.problem));
    }
  }

  /// Makes an agent called [name] with [handle]; what was made, with its
  /// token, or null where it was refused, the refusal in
  /// [AgentsState.makeProblem], which the dialog making it shows.
  Future<MadeAgent?> create({required String name, required String handle}) =>
      _step(() => _agents.create(name: name, handle: handle), making: true);

  /// Gives the agent [agent] a new token; null where it was refused.
  Future<MadeAgent?> newToken(String agent) =>
      _step(() => _agents.newToken(agent));

  /// Takes the agent [agent]'s token back; whether it went.
  Future<bool> revoke(String agent) async =>
      await _step(() async {
        await _agents.revoke(agent);
        return true;
      }) ??
      false;

  /// Deletes the agent [agent]; whether it went.
  Future<bool> delete(String agent) async =>
      await _step(() async {
        await _agents.delete(agent);
        return true;
      }) ??
      false;

  /// Forgets why making an agent was refused, as its dialog closes.
  void forgetMakeProblem() => _emit(state.copyWith());

  Future<T?> _step<T>(Future<T> Function() step, {bool making = false}) async {
    _emit(state.copyWith(busy: true));
    try {
      final done = await step();
      final mine = await _agents.mine();
      _emit(AgentsState(offered: state.offered, agents: mine));
      return done;
    } on AgentFailed catch (failed) {
      _emit(
        making
            ? state.copyWith(makeProblem: failed.problem)
            : state.copyWith(problem: failed.problem),
      );
      return null;
    }
  }

  void _emit(AgentsState next) {
    if (!isClosed) {
      emit(next);
    }
  }
}

/// Whether the instance [offered] agents (null until it said), the
/// person's [agents], whether a change is under way ([busy]) and what was
/// refused last: making an agent ([makeProblem], in its dialog), or
/// anything else ([problem], on the card).
final class const AgentsState({
  final bool? offered,
  final List<Agent> agents = const [],
  final bool busy = false,
  final AgentProblem? problem,
  final AgentProblem? makeProblem,
}) with Equatable {
  /// Whether the Profile shows agents: offered, or some made before the
  /// operator switched them off.
  bool get shown => (offered ?? false) || agents.isNotEmpty;

  /// The same agents with [busy], [problem] and [makeProblem] as given: a
  /// new step forgets the refusals before.
  AgentsState copyWith({
    bool busy = false,
    AgentProblem? problem,
    AgentProblem? makeProblem,
  }) => AgentsState(
    offered: offered,
    agents: agents,
    busy: busy,
    problem: problem,
    makeProblem: makeProblem,
  );

  @override
  List<Object?> get props => [offered, agents, busy, problem, makeProblem];
}
