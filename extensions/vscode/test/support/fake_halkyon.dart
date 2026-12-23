import 'dart:typed_data';

import 'package:halkyone_practice_link/halkyone_practice_link.dart';
import 'package:halkyone_vscode/halkyone_vscode.dart';

/// The environment of the id ending in [end], as its author wrote it.
LinkEnvironment environment(
  String end, {
  String cloudInit = 'packages: [git]',
  String title = 'Git on Ubuntu',
  bool freshVm = false,
}) => LinkEnvironment(
  id: '0198c1a2-0000-7000-8000-${end.padLeft(12, '0')}',
  title: title,
  release: '24.04',
  cpus: 2,
  memoryMb: 2048,
  diskGb: 10,
  cloudInit: cloudInit,
  freshVm: freshVm,
);

/// A scenario in [inside].
LinkScenario scenario(String id, {LinkEnvironment? inside}) => LinkScenario(
  id: id,
  title: 'Scenario $id',
  task: 'Finish the merge.',
  setup: 'setup $id',
  check: 'check $id',
  hints: const ['Look at git status.', 'Then at git log.'],
  hasWay: true,
  environment: inside ?? environment('1'),
);

/// Halkyon as the extension reaches it, listening on [port], paired by
/// [code]; its scenarios are done once they are rated.
class FakeHalkyon() implements LinkTransport {
  final code = PairingCode.random();
  int? port = practiceLinkPorts.first;

  /// Ports where something else answers so.
  final others = <int, PortAnswer>{};
  final posted = <int>[];
  final scenarios = <LinkScenario>[];
  final asks = <PracticeAsk>[];

  /// The environments it has.
  final environments = [environment('a')];

  /// The ratings kept, by scenario and moment; null is Again.
  final ratings = <(String, DateTime), SolvedRating?>{};
  final took = <Duration>[];

  /// Refuses the next asks so.
  LinkRefusal? refusal;

  /// Loses the next answer, what was asked being done.
  bool losesAnswer = false;

  @override
  Future<PortAnswer?> post(int port, Uint8List body) async {
    posted.add(port);
    if (port != this.port) {
      return others[port];
    }
    final request = await RequestSeal.open(body, key: code.key);
    if (request == null) {
      return (bytes: null, refused: true);
    }
    final answer = _answer(PracticeAsk.of(request.message)!);
    if (losesAnswer) {
      losesAnswer = false;
      return null;
    }
    return (
      bytes: await AnswerSeal.seal(
        answer.toJson(),
        key: code.key,
        request: request.nonce,
      ),
      refused: false,
    );
  }

  PracticeAnswer _answer(PracticeAsk ask) {
    asks.add(ask);
    if (refusal case final reason?) {
      return RefusedAnswer(reason);
    }
    switch (ask) {
      case AskHello():
        return const HelloAnswer(app: '0.42.0', messages: messagesVersion);
      case AskToday():
        return TodayAnswer([
          StudysetToday(id: 'git', title: 'Git', count: scenarios.length),
        ]);
      case AskNext(:final done):
        final left = [
          for (final scenario in scenarios)
            if (!done.contains(scenario.id)) scenario,
        ];
        return NextAnswer(scenario: left.firstOrNull, left: left.length);
      case AskWay(:final scenarioId, :final at, took: final t):
        ratings.putIfAbsent((scenarioId, at), () => null);
        took.add(t);
        return const WayAnswer('Edit the file.');
      case AskRate(:final scenarioId, :final at, :final rating, took: final t):
        ratings.putIfAbsent((scenarioId, at), () => rating);
        took.add(t);
        return const DoneAnswer();
      case AskUndo(:final scenarioId, :final at):
        ratings.remove((scenarioId, at));
        return const DoneAnswer();
      case AskEnvironments():
        return EnvironmentsAnswer({environments.single.id: 'Git'});
    }
  }
}
