import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_enhydra_flutter/src/feature/practice/model/practice.dart';

/// Halkyon's own practices (ADR 0038, D4, D9, D10): cues spread over the
/// length chosen, one practice a day, search without case or accents.
void main() {
  test('every practice has an ID of its own, lengths and cues', () {
    expect(
      practices.map((practice) => practice.id).toSet(),
      hasLength(
        practices.length,
      ),
    );
    for (final practice in practices) {
      expect(practice.lengths, isNotEmpty, reason: practice.id);
      expect(practice.cues, greaterThan(1), reason: practice.id);
      expect(practiceById(practice.id), practice);
    }
    expect(practiceById('gone'), isNull);
  });

  test('the cues come one after the other over the length, the first at '
      'the start and the last until the end', () {
    final scan = practiceById('body-scan')!;
    expect(scan.cues, 5);
    expect(scan.cueAt(0), 0);
    expect(scan.cueAt(0.19), 0);
    expect(scan.cueAt(0.2), 1);
    expect(scan.cueAt(0.99), 4);
    expect(scan.cueAt(1), 4);
  });

  test('the practice of the day is the same all day and another the next', () {
    final today = practiceOfDay(DateTime.utc(2026, 11, 3));
    expect(practiceOfDay(DateTime.utc(2026, 11, 3)), today);
    expect(practiceOfDay(DateTime.utc(2026, 11, 4)), isNot(today));
  });

  test('every goal leads to some practice', () {
    for (final goal in Goal.values) {
      expect(
        practices.where((practice) => practice.goals.contains(goal)),
        isNotEmpty,
        reason: goal.name,
      );
    }
  });

  test('search folds case and accents away', () {
    expect(foldForSearch('Körper-Scan'), 'korper-scan');
    expect(foldForSearch('ÉTÉ Ñ'), 'ete n');
    expect(matchesSearch('Liebende Güte', 'gute'), isTrue);
    expect(matchesSearch('Liebende Güte', 'GÜTE lie'), isTrue);
    expect(matchesSearch('Liebende Güte', 'schlaf'), isFalse);
  });
}
