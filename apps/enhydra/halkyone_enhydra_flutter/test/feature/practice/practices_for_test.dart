import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_enhydra_flutter/src/feature/practice/model/practice.dart';

void main() {
  test('every goal starts with what is made for it, so that choosing one '
      "shows (the developer's review, 5 Nov 2026)", () {
    final firsts = [for (final goal in Goal.values) practicesFor(goal).first];
    expect(firsts.toSet().length, greaterThan(1));
    expect(
      practicesFor(Goal.calm).first,
      isNot(practicesFor(Goal.focus).first),
    );
    expect(practicesFor(Goal.focus).first.goals, {Goal.focus});
  });

  test('a goal keeps every practice serving it; none chosen, all as they '
      'are', () {
    for (final goal in Goal.values) {
      expect(
        practicesFor(goal).toSet(),
        practices.where((practice) => practice.goals.contains(goal)).toSet(),
      );
    }
    expect(practicesFor(null), practices);
  });
}
