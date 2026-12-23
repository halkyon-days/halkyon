import 'dart:convert';

import 'package:halkyone_practice_link/halkyone_practice_link.dart';
import 'package:test/test.dart';

/// The messages between the extension and Halkyon (Halkyon's ADR 0082, D7).
void main() {
  final at = DateTime.utc(2026, 12, 20, 12, 0, 0, 5);
  const took = Duration(minutes: 12);

  Map<String, Object?> sent(Map<String, Object?> json) =>
      (jsonDecode(jsonEncode(json)) as Map).cast<String, Object?>();

  test('every ask reads as it was sent', () {
    for (final ask in [
      const AskHello('VSCodium'),
      const AskToday(),
      const AskNext('git'),
      const AskNext('git', done: {'a', 'b'}, environmentId: 'env'),
      AskWay('merge', at: at, took: took),
      for (final rating in SolvedRating.values)
        AskRate('merge', rating, at: at, took: took),
      AskUndo('merge', at: at),
      const AskEnvironments(),
    ]) {
      expect(PracticeAsk.of(sent(ask.toJson())), ask);
    }
  });

  test("an ask that isn't known or whole is none: never half read", () {
    final rate = AskRate('merge', SolvedRating.good, at: at, took: took);
    for (final json in <Map<String, Object?>>[
      {},
      {'ask': 'delete'},
      {'ask': 'next'},
      {...rate.toJson(), 'rating': 'again'},
      {...rate.toJson(), 'duration': -1},
      {...rate.toJson()}..remove('at'),
    ]) {
      expect(PracticeAsk.of(json), isNull, reason: '$json');
    }
  });

  test('every answer reads as it was sent, a field from later passed '
      'over', () {
    const environment = LinkEnvironment(
      id: 'env',
      title: 'Git on Ubuntu',
      release: '24.04',
      cpus: 2,
      memoryMb: 2048,
      diskGb: 10,
      cloudInit: '#cloud-config\n',
      freshVm: true,
    );
    const scenario = LinkScenario(
      id: 'merge',
      title: 'A botched merge',
      task: 'Finish the **merge**.',
      setup: 'git init',
      check: 'true',
      hints: ['Look.', 'Look again.'],
      hasWay: true,
      environment: environment,
    );
    Map<String, Object?> later(PracticeAnswer answer) =>
        sent({...answer.toJson(), 'later': 1});

    const hello = HelloAnswer(app: '0.42.0', messages: messagesVersion);
    expect(HelloAnswer.of(later(hello)), hello);
    const today = TodayAnswer([
      StudysetToday(id: 'git', title: 'Git', count: 2),
    ]);
    expect(TodayAnswer.of(later(today)), today);
    const next = NextAnswer(scenario: scenario, left: 2);
    expect(NextAnswer.of(later(next)), next);
    const over = NextAnswer(scenario: null, left: 0);
    expect(NextAnswer.of(later(over)), over);
    for (final way in [const WayAnswer('Edit it.'), const WayAnswer(null)]) {
      expect(WayAnswer.of(later(way)), way);
    }
    const environments = EnvironmentsAnswer({'env': 'Git on Ubuntu'});
    expect(EnvironmentsAnswer.of(later(environments)), environments);
    expect(DoneAnswer.of(later(const DoneAnswer())), const DoneAnswer());
  });

  test('an environment from before fresh VMs has none', () {
    const plain = LinkEnvironment(
      id: 'env',
      title: 'Git',
      release: '24.04',
      cpus: 2,
      memoryMb: 2048,
      diskGb: 10,
      cloudInit: '',
    );
    expect(LinkEnvironment.of(plain.toJson()..remove('freshVm')), plain);
  });

  test('a refusal is told from an answer, one not known yet read as '
      'failed', () {
    for (final reason in LinkRefusal.values) {
      expect(
        RefusedAnswer.of(sent(RefusedAnswer(reason).toJson()))?.reason,
        reason,
      );
    }
    expect(
      RefusedAnswer.of({'refused': 'tired'})?.reason,
      LinkRefusal.failed,
    );
    expect(RefusedAnswer.of(const DoneAnswer().toJson()), isNull);
    expect(DoneAnswer.of(const RefusedAnswer(.gone).toJson()), isNull);
    expect(WayAnswer.of(const RefusedAnswer(.gone).toJson()), isNull);
    expect(NextAnswer.of(const RefusedAnswer(.gone).toJson()), isNull);
  });
}
