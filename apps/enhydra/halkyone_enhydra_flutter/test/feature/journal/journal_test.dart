import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/model/dream.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/model/journal.dart';

/// The journal's reading of the dreams (ADR 0038, D14): the night a new one
/// belongs to, Today's morning card, the search and the marks' filters, the
/// months, the figures and the labels offered.
void main() {
  Dream dream(
    DateTime night, {
    String title = '',
    String text = 'A house by the sea.',
    Set<DreamMark> marks = const {},
    List<String> labels = const [],
    DateTime? writtenAt,
  }) => Dream(
    night: night,
    title: title,
    text: text,
    marks: marks,
    labels: labels,
    writtenAt: writtenAt ?? night.add(const Duration(hours: 7)),
  );

  StoredDream stored(String id, Dream dream) => (id: id, dream: dream);

  group('a new dream', () {
    test("belongs to last night: the morning's date, at any hour", () {
      expect(
        defaultNight(DateTime(2026, 11, 3, 6, 30)),
        DateTime.utc(2026, 11, 3),
      );
      expect(
        defaultNight(DateTime(2026, 11, 3, 23)),
        DateTime.utc(2026, 11, 3),
      );
      expect(
        defaultNight(DateTime(2026, 11, 3, 0, 15)),
        DateTime.utc(2026, 11, 3),
      );
    });
  });

  group("Today's morning card", () {
    final night = DateTime.utc(2026, 11, 3);

    test("shows from 4 to 12 o'clock while last night has no dream", () {
      for (final hour in [4, 8, 11]) {
        expect(
          dreamPromptDue(
            now: DateTime(2026, 11, 3, hour),
            on: true,
            dreams: [],
          ),
          isTrue,
          reason: "$hour o'clock",
        );
      }
    });

    test('shows neither before 4 nor from 12 on', () {
      for (final hour in [0, 3, 12, 18]) {
        expect(
          dreamPromptDue(
            now: DateTime(2026, 11, 3, hour),
            on: true,
            dreams: [],
          ),
          isFalse,
          reason: "$hour o'clock",
        );
      }
    });

    test(
      "goes once last night has a dream; an older night's doesn't count",
      () {
        final now = DateTime(2026, 11, 3, 8);
        expect(
          dreamPromptDue(now: now, on: true, dreams: [dream(night)]),
          isFalse,
        );
        expect(
          dreamPromptDue(
            now: now,
            on: true,
            dreams: [dream(DateTime.utc(2026, 11, 2))],
          ),
          isTrue,
        );
      },
    );

    test('never shows where it was switched off in Settings', () {
      expect(
        dreamPromptDue(now: DateTime(2026, 11, 3, 8), on: false, dreams: []),
        isFalse,
      );
    });
  });

  group('the search and the filters', () {
    final sea = stored(
      'a',
      dream(
        DateTime.utc(2026, 11, 3),
        title: 'The lighthouse',
        text: 'I flew over the sea.',
        marks: {DreamMark.lucid},
        labels: ['Grandmother', 'Sea'],
      ),
    );
    final school = stored(
      'b',
      dream(
        DateTime.utc(2026, 11),
        title: 'Exams again',
        text: 'Late for an exam at my old school.',
        marks: {DreamMark.nightmare, DreamMark.recurring},
        labels: ['School'],
      ),
    );
    final all = [sea, school];

    test('searches the title, the text and the labels, without case or '
        'accents', () {
      expect(findDreams(all, query: 'LIGHTHOUSE'), [sea]);
      expect(findDreams(all, query: 'exam school'), [school]);
      expect(findDreams(all, query: 'grandmother'), [sea]);
      expect(findDreams(all, query: 'séa'), [sea]);
      expect(findDreams(all, query: 'mountain'), isEmpty);
      expect(findDreams(all), all);
    });

    test(
      'a dream shows under the marks chosen only where it has every one',
      () {
        expect(findDreams(all, marks: {DreamMark.lucid}), [sea]);
        expect(findDreams(all, marks: {DreamMark.recurring}), [school]);
        expect(
          findDreams(all, marks: {DreamMark.lucid, DreamMark.nightmare}),
          isEmpty,
        );
      },
    );
  });

  test('the months, newest first, each with its dreams newest first', () {
    final early = stored('a', dream(DateTime.utc(2026, 10, 2)));
    final late = stored('b', dream(DateTime.utc(2026, 10, 28)));
    final now = stored('c', dream(DateTime.utc(2026, 11, 3)));
    final months = dreamsByMonth([now, late, early]);
    expect(
      [for (final month in months) month.month],
      [
        DateTime.utc(2026, 11),
        DateTime.utc(2026, 10),
      ],
    );
    expect(months.last.dreams, [late, early]);
  });

  test("the figures: this month's dreams and the lucid ones of all", () {
    final dreams = [
      dream(DateTime.utc(2026, 11, 3), marks: {DreamMark.lucid}),
      dream(DateTime.utc(2026, 11)),
      dream(DateTime.utc(2026, 10, 30), marks: {DreamMark.lucid}),
    ];
    expect(
      journalFigures(dreams, today: DateTime.utc(2026, 11, 3)),
      (thisMonth: 2, lucid: 2),
    );
  });

  test('the labels offered: those used, the most used first, each once '
      'whatever its case', () {
    final dreams = [
      dream(DateTime.utc(2026, 11, 3), labels: ['Sea', 'Grandmother']),
      dream(DateTime.utc(2026, 11, 2), labels: ['sea']),
      dream(DateTime.utc(2026, 11), labels: ['School']),
    ];
    expect(labelsUsed(dreams), ['Sea', 'Grandmother', 'School']);
  });

  test('a label is added trimmed, once whatever its case, never empty', () {
    expect(withLabel(['Sea'], '  school '), ['Sea', 'school']);
    expect(withLabel(['Sea'], 'SEA'), ['Sea']);
    expect(withLabel(['Sea'], '   '), ['Sea']);
  });
}
