import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/core/work/work_progress.dart';

enum _Stage() {
  files,
  items,
  progress,
}

/// How far long work has come, and its abort (decided 9 Nov 2026).
void main() {
  test('a stage counts as its share of the whole, by weight', () {
    final stages = WorkStages(
      _Stage.values,
      weights: const {_Stage.items: 2},
    );
    expect(stages.at(_Stage.files).fraction, 0);
    expect(stages.at(_Stage.files, done: 1, total: 2).fraction, 0.125);
    final items = stages.at(_Stage.items, done: 3, total: 4);
    expect(items.step, 2);
    expect(items.steps, 3);
    expect((items.done, items.total), (3, 4));
    expect(items.fraction, 0.625);
    expect(items.percent, 62);
    expect(stages.at(_Stage.progress, done: 1, total: 1).percent, 100);
  });

  test('a stage may count one kind of item while its share of the whole '
      'comes from all it does', () {
    final stages = WorkStages(_Stage.values);
    final cards = stages.at(
      _Stage.items,
      done: 16,
      total: 8804,
      unit: WorkUnit.flashcards,
      within: 0.5,
    );
    expect(
      (cards.done, cards.total, cards.unit),
      (16, 8804, WorkUnit.flashcards),
    );
    expect(cards.within, 0.5);
    expect(cards.fraction, 0.5);
    final counted = stages.at(_Stage.items, done: 1, total: 4);
    expect(counted.unit, isNull);
    expect(counted.within, 0.25);
  });

  test('an abort is thrown at the next check, not before', () {
    final signal = AbortSignal()..check();
    expect(signal.aborted, isFalse);
    signal.abort();
    expect(signal.aborted, isTrue);
    expect(signal.check, throwsA(isA<WorkAborted>()));
  });
}
