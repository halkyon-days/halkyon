import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/model/deadline_status.dart';

/// A PDF with its reading deadline's status.
typedef PdfDeadline = ({PdfSource pdf, DeadlineStatus status});

/// The person's reading deadlines on a day: those running (overdue, due
/// today or on track), the fewest days left first, and those still to start,
/// the soonest first.
typedef ReadingDeadlines = ({
  List<PdfDeadline> current,
  List<PdfDeadline> upcoming,
});

/// The reading deadlines of [pdfs] [today], with [furthest] pages reached
/// (by PDF id); met ones and those of [resting] studysets (archived or
/// deleted, or inside one) left out.
ReadingDeadlines readingDeadlinesOf(
  List<PdfSource> pdfs, {
  required Map<String, int> furthest,
  required CalendarDay today,
  required Set<String> resting,
}) {
  final current = <PdfDeadline>[];
  final upcoming = <PdfDeadline>[];
  for (final pdf in pdfs) {
    final deadline = pdf.content.deadline;
    if (deadline == null || resting.contains(pdf.studysetId)) {
      continue;
    }
    final status = DeadlineStatus.of(
      deadline,
      furthestPage: furthest[pdf.id] ?? 0,
      today: today,
    );
    switch (status.state) {
      case DeadlineState.met:
        break;
      case DeadlineState.upcoming:
        upcoming.add((pdf: pdf, status: status));
      case DeadlineState.overdue ||
          DeadlineState.dueToday ||
          DeadlineState.onTrack:
        current.add((pdf: pdf, status: status));
    }
  }
  int daysLeft(PdfDeadline deadline) =>
      daysBetween(today, deadline.pdf.content.deadline!.due);
  current.sort((a, b) => daysLeft(a).compareTo(daysLeft(b)));
  upcoming.sort(
    (a, b) => a.status.daysUntilStart.compareTo(b.status.daysUntilStart),
  );
  return (current: current, upcoming: upcoming);
}

/// Whether the deadlines hold none.
extension ReadingDeadlinesEmpty on ReadingDeadlines {
  /// Whether there is no deadline running or to come.
  bool get isEmpty => current.isEmpty && upcoming.isEmpty;
}
