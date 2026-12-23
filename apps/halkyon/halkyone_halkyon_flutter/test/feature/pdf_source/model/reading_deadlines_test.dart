import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/model/deadline_status.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/model/reading_deadlines.dart';

void main() {
  const today = (year: 2026, month: 10, day: 3);

  PdfSource pdf(
    String id, {
    String studysetId = 'japanese',
    int target = 100,
    CalendarDay due = (year: 2026, month: 10, day: 20),
    CalendarDay? start,
    bool deadline = true,
  }) => PdfSource(
    id: id,
    studysetId: studysetId,
    content: PdfSourceContent(
      title: id,
      fileName: '$id.pdf',
      assetId: 'a-$id',
      pageCount: 200,
      deadline: deadline
          ? ReadingDeadline(targetPage: target, due: due, start: start)
          : null,
    ),
  );

  test('lists running deadlines, the fewest days left first, and upcoming '
      'ones, the soonest start first; met ones and archived studysets '
      'left out', () {
    final deadlines = readingDeadlinesOf(
      [
        pdf('later'),
        pdf('soon', due: (year: 2026, month: 10, day: 5)),
        pdf('met', target: 10),
        pdf('none', deadline: false),
        pdf('archived', studysetId: 'old'),
        pdf(
          'next month',
          start: (year: 2026, month: 11, day: 1),
          due: (year: 2026, month: 11, day: 30),
        ),
        pdf(
          'next week',
          start: (year: 2026, month: 10, day: 10),
          due: (year: 2026, month: 11, day: 30),
        ),
      ],
      furthest: {'met': 10, 'soon': 50},
      today: today,
      resting: {'old'},
    );

    expect(
      [for (final (:pdf, status: _) in deadlines.current) pdf.id],
      [
        'soon',
        'later',
      ],
    );
    expect(deadlines.current.first.status.state, DeadlineState.onTrack);
    expect(
      [for (final (:pdf, status: _) in deadlines.upcoming) pdf.id],
      [
        'next week',
        'next month',
      ],
    );
    expect(deadlines.isEmpty, isFalse);
  });

  test('is empty without any running or upcoming deadline', () {
    expect(
      readingDeadlinesOf(
        [pdf('met', target: 1)],
        furthest: {'met': 1},
        today: today,
        resting: const {},
      ).isEmpty,
      isTrue,
    );
  });
}
