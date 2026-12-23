import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_myrmex_flutter/src/feature/calendar/model/ical.dart';

/// A calendar file holding [events], as a feed serves it.
String calendar(String events) =>
    'BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//Test//EN\r\n'
    '${events.trim().replaceAll('\n', '\r\n')}\r\nEND:VCALENDAR\r\n';

void main() {
  // November 2026, from the 1st to the 30th, as a month's view asks.
  final from = DateTime(2026, 11);
  final until = DateTime(2026, 12);

  List<IcalEvent> read(String events) =>
      readIcal(calendar(events), from: from, until: until);

  group("a calendar's events (ADR 0033, D39)", () {
    test('a timed one in UTC, on the clock here, its texts unescaped and '
        'its folded lines joined', () {
      final events = read(r'''
BEGIN:VEVENT
UID:a@test
DTSTART:20261110T090000Z
DTEND:20261110T103000Z
SUMMARY:Team meeting\, weekly
LOCATION:Room 1\, floor 2\nmain building
DESCRIPTION:Bring the
  notes
END:VEVENT
''');

      final event = events.single;
      expect(event.uid, 'a@test');
      expect(event.title, 'Team meeting, weekly');
      expect(event.location, 'Room 1, floor 2\nmain building');
      expect(event.allDay, isFalse);
      expect(event.start, DateTime.utc(2026, 11, 10, 9).toLocal());
      expect(event.end, DateTime.utc(2026, 11, 10, 10, 30).toLocal());
    });

    test('an all-day one, a day long without an end', () {
      final event = read('''
BEGIN:VEVENT
UID:b@test
DTSTART;VALUE=DATE:20261110
SUMMARY:Holiday
END:VEVENT
''').single;

      expect(event.allDay, isTrue);
      expect(event.start, DateTime(2026, 11, 10));
      expect(event.end, DateTime(2026, 11, 11));
    });

    test('in a time zone of its own, at the same moment here', () {
      // New York is five hours behind UTC in November.
      final event = read('''
BEGIN:VEVENT
UID:c@test
DTSTART;TZID=America/New_York:20261110T090000
DTEND;TZID=America/New_York:20261110T100000
SUMMARY:Call
END:VEVENT
''').single;

      expect(event.start, DateTime.utc(2026, 11, 10, 14).toLocal());
      expect(event.end, DateTime.utc(2026, 11, 10, 15).toLocal());
    });

    test("a zone it doesn't know, on the clock as written", () {
      final event = read('''
BEGIN:VEVENT
UID:d@test
DTSTART;TZID=W. Europe Standard Time:20261110T090000
SUMMARY:Outlook
END:VEVENT
''').single;

      expect(event.start, DateTime(2026, 11, 10, 9));
    });

    test('a duration in place of its end', () {
      final event = read('''
BEGIN:VEVENT
UID:e@test
DTSTART:20261110T090000
DURATION:PT1H30M
SUMMARY:Floating
END:VEVENT
''').single;

      expect(event.start, DateTime(2026, 11, 10, 9));
      expect(event.end, DateTime(2026, 11, 10, 10, 30));
    });

    test('a weekly one, its occurrences in the window, but the date it '
        'leaves out', () {
      final events = read('''
BEGIN:VEVENT
UID:f@test
DTSTART:20261102T080000
DTEND:20261102T090000
RRULE:FREQ=WEEKLY;COUNT=3
EXDATE:20261109T080000
SUMMARY:Yoga
END:VEVENT
''');

      expect(events.map((event) => event.start), [
        DateTime(2026, 11, 2, 8),
        DateTime(2026, 11, 16, 8),
      ]);
      expect(events.last.end, DateTime(2026, 11, 16, 9));
    });

    test('an occurrence changed on its own replaces the one it changes', () {
      final events = read('''
BEGIN:VEVENT
UID:g@test
DTSTART:20261102T080000
DTEND:20261102T090000
RRULE:FREQ=WEEKLY;COUNT=2
SUMMARY:Yoga
END:VEVENT
BEGIN:VEVENT
UID:g@test
RECURRENCE-ID:20261109T080000
DTSTART:20261109T180000
DTEND:20261109T190000
SUMMARY:Yoga in the evening
END:VEVENT
''');

      expect(
        events.map((event) => (event.start, event.title)),
        [
          (DateTime(2026, 11, 2, 8), 'Yoga'),
          (DateTime(2026, 11, 9, 18), 'Yoga in the evening'),
        ],
      );
    });

    test('a daily one without end, within the window alone', () {
      final events = readIcal(
        calendar('''
BEGIN:VEVENT
UID:h@test
DTSTART;VALUE=DATE:20200101
RRULE:FREQ=DAILY
SUMMARY:Every day
END:VEVENT
'''),
        from: DateTime(2026, 11, 10),
        until: DateTime(2026, 11, 13),
      );

      expect(events.map((event) => event.start), [
        DateTime(2026, 11, 10),
        DateTime(2026, 11, 11),
        DateTime(2026, 11, 12),
      ]);
    });

    test('cancelled ones and those outside the window are left out; one '
        'running into it is kept', () {
      final events = read('''
BEGIN:VEVENT
UID:i@test
DTSTART:20261110T090000
STATUS:CANCELLED
SUMMARY:Off
END:VEVENT
BEGIN:VEVENT
UID:j@test
DTSTART:20261210T090000
SUMMARY:Later
END:VEVENT
BEGIN:VEVENT
UID:k@test
DTSTART;VALUE=DATE:20261030
DTEND;VALUE=DATE:20261103
SUMMARY:Trip
END:VEVENT
''');

      expect(events.map((event) => event.title), ['Trip']);
    });

    test('a file that is no calendar holds no events', () {
      expect(
        readIcal('<html>Not found</html>', from: from, until: until),
        isEmpty,
      );
      expect(isIcal('<html>Not found</html>'), isFalse);
      expect(isIcal(calendar('')), isTrue);
    });
  });
}
