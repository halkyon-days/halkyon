import 'package:halkyone_myrmex_flutter/src/feature/task/model/quick_add_parser.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/quick_add_words.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/repeat.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:test/test.dart';

/// Typed tokens in quick add (ADR 0033, D15).
void main() {
  // Sunday, 1 Nov 2026, 10:15.
  final now = DateTime(2026, 11, 1, 10, 15);
  final today = Day.of(now);
  const projects = [
    (id: 'inbox', name: 'Inbox'),
    (id: 'shop', name: 'Shopping'),
    (id: 'halkyon', name: 'Halkyon Project'),
  ];
  const labels = [(id: 'l1', name: 'HalkyonToDo'), (id: 'l2', name: 'errand')];

  const locations = [
    (id: 'edeka', name: 'EDEKA'),
    (id: 'koros', name: 'EDEKA Koros'),
  ];

  ParsedTask parse(
    String text, {
    List<QuickAddWords> words = const [QuickAddWords.en],
    List<QuickAddRange> ignored = const [],
  }) => parseQuickAdd(
    text,
    now: now,
    words: words,
    projects: projects,
    labels: labels,
    locations: locations,
    ignored: ignored,
  );

  group('+location (D32)', () {
    test('a place named before, the longest name, the case aside', () {
      final added = parse('Shop +edeka koros tomorrow');
      expect(added.title, 'Shop');
      expect(added.locationIds, ['koros']);
      expect(added.tokens.first.kind, QuickAddKind.location);
    });

    test('several, each once', () {
      expect(parse('Shop +EDEKA +edeka +EDEKA Koros').locationIds, [
        'edeka',
        'koros',
      ]);
    });

    test("one not named before stays text: there's nothing to take", () {
      final added = parse('Shop +Rewe');
      expect(added.title, 'Shop +Rewe');
      expect(added.locationIds, isEmpty);
    });

    test('a + inside a word is none', () {
      expect(parse('a+EDEKA').locationIds, isEmpty);
    });

    test('kept as text where the person said so (D29), there alone', () {
      final added = parse(
        'Shop +EDEKA and +EDEKA',
        ignored: const [(start: 5, end: 11)],
      );
      expect(added.title, 'Shop +EDEKA and');
      expect(added.locationIds, ['edeka']);
    });
  });

  group('symbols, in every language', () {
    test('#project, the longest name matching, the case aside', () {
      final added = parse('Clean Gutters #inbox');
      expect(added.title, 'Clean Gutters');
      expect(added.projectId, 'inbox');
      expect(parse('Plan #Halkyon Project now').projectId, 'halkyon');
      expect(parse('Plan #Halkyon Project now').title, 'Plan now');
    });

    test('a # naming no project stays text', () {
      final added = parse('Fix bug #42');
      expect(added.projectId, isNull);
      expect(added.title, 'Fix bug #42');
      expect(added.tokens, isEmpty);
    });

    test('@label, known ones by ID, unknown ones to be made', () {
      final added = parse('Change Icon Color @halkyontodo @Garden');
      expect(added.title, 'Change Icon Color');
      expect(added.labelIds, ['l1']);
      expect(added.newLabels, ['Garden']);
    });

    test('{deadline}', () {
      final added = parse('Finish HalkyonToDo {Nov 7, 2026}');
      expect(added.title, 'Finish HalkyonToDo');
      expect(added.deadline, const Day(2026, 11, 7));
      expect(added.date, isNull);
    });

    test('a {} holding no date stays text', () {
      expect(parse('Write {draft}').deadline, isNull);
      expect(parse('Write {draft}').title, 'Write {draft}');
    });

    test('!!1 to !!4 and p1 to p4', () {
      expect(parse('Clean Cat Litter !!1').priority, Priority.p1);
      expect(parse('Clean Cat Litter !!1').title, 'Clean Cat Litter');
      expect(parse('Call p2').priority, Priority.p2);
      expect(parse('Call P3').priority, Priority.p3);
      expect(parse('Call p4').priority, Priority.none);
      expect(parse('Call p4').tokens, hasLength(1));
      expect(parse('Visit p5').priority, isNull, reason: 'no such one');
      expect(parse('Read p1x').priority, isNull, reason: 'a word of its own');
    });

    test('!30m: due that long from now, reminded then', () {
      final added = parse('Hanging Up Laundry !30m');
      expect(added.title, 'Hanging Up Laundry');
      expect(added.date, TaskDate(today, time: 10 * 60 + 45));
      expect(added.reminders, [0]);
      expect(parse('Leave !2h').date, TaskDate(today, time: 12 * 60 + 15));
    });

    test('!30m with a time: reminded that long before it', () {
      final added = parse('Meeting 3pm !30m');
      expect(added.date, TaskDate(today, time: 15 * 60));
      expect(added.reminders, [30]);
    });
  });

  group('dates and times, in English', () {
    test('today, tomorrow and their short forms', () {
      expect(parse('Pay today').date, TaskDate(today));
      expect(parse('Pay tod').date, TaskDate(today));
      expect(parse('Pay tomorrow').date, TaskDate(today.plus(1)));
      expect(parse('Pay tom').date, TaskDate(today.plus(1)));
      expect(parse('Pay tomorrow').title, 'Pay');
    });

    test('a weekday is the coming one, today too; next is after today', () {
      expect(parse('Gym mon').date?.day, const Day(2026, 11, 2));
      expect(parse('Gym Friday').date?.day, const Day(2026, 11, 6));
      expect(parse('Gym sunday').date?.day, today);
      expect(parse('Gym next sunday').date?.day, const Day(2026, 11, 8));
      expect(parse('Plan next week').date?.day, const Day(2026, 11, 2));
    });

    test('in so many days, weeks, months', () {
      expect(parse('Call in 3 days').date?.day, const Day(2026, 11, 4));
      expect(parse('Call in 2 weeks').date?.day, const Day(2026, 11, 15));
      expect(parse('Call in 1 month').date?.day, const Day(2026, 12, 1));
    });

    test('a day of a month, with its year or the next one to come', () {
      expect(parse('Trip Nov 7').date?.day, const Day(2026, 11, 7));
      expect(parse('Trip 7 Nov').date?.day, const Day(2026, 11, 7));
      expect(parse('Trip 7th November').date?.day, const Day(2026, 11, 7));
      expect(parse('Trip Jan 3').date?.day, const Day(2027, 1, 3));
      expect(parse('Trip Mar 3 2028').date?.day, const Day(2028, 3, 3));
      expect(parse('Trip 2026-12-24').date?.day, const Day(2026, 12, 24));
      expect(parse('Trip 24.12.').date?.day, const Day(2026, 12, 24));
      expect(parse('Trip 24.12.2027').date?.day, const Day(2027, 12, 24));
      expect(parse('Trip Nov 7').title, 'Trip');
    });

    test('a month alone, or a number alone, is no date', () {
      expect(parse('May I go').date, isNull);
      expect(parse('Buy 7 eggs').date, isNull);
    });

    test('times: 9am, 9:30 pm, 18:00, at 7pm; alone, the next one to come', () {
      expect(parse('Call 9pm').date, TaskDate(today, time: 21 * 60));
      expect(parse('Call 9:30 pm').date, TaskDate(today, time: 21 * 60 + 30));
      expect(parse('Call 18:00').date, TaskDate(today, time: 18 * 60));
      expect(parse('Call at 7pm').date, TaskDate(today, time: 19 * 60));
      expect(parse('Call at 7pm').title, 'Call');
      expect(parse('Call 12am').date?.time, 0);
      expect(parse('Call 12pm').date?.time, 12 * 60);
      expect(
        parse('Call 9am').date,
        TaskDate(today.plus(1), time: 9 * 60),
        reason: 'past already today',
      );
    });

    test('a dot between hours and minutes, as German and British people '
        "write them: 8.00, 20.30, 9.30pm (the developer's review, 20 Nov "
        '2026)', () {
      expect(parse('Walk the dog today 8.00').date?.time, 8 * 60);
      expect(parse('Walk the dog today 8.00').title, 'Walk the dog');
      expect(parse('Call 20.30').date, TaskDate(today, time: 20 * 60 + 30));
      expect(parse('Call 9.30pm').date?.time, 21 * 60 + 30);
      expect(
        parse(
          'Essen um 18.30 Uhr',
          words: [QuickAddWords.de, QuickAddWords.en],
        ).date?.time,
        18 * 60 + 30,
      );
    });

    test('a dot keeps dates ending in one, and makes no time of what is '
        "no hour's minutes", () {
      expect(parse('Trip 24.12.').date?.time, isNull);
      expect(parse('Trip 24.12.').date?.day, const Day(2026, 12, 24));
      expect(parse('Pay 1.5').date, isNull);
      expect(parse('Pay 8.75').date, isNull);
      expect(parse('Pay 25.00').date, isNull);
    });

    test('a day and a time together', () {
      expect(
        parse('Dinner Mon 18:00').date,
        const TaskDate(Day(2026, 11, 2), time: 18 * 60),
      );
      expect(
        parse('Dinner tomorrow at 9am').date,
        TaskDate(today.plus(1), time: 9 * 60),
      );
    });
  });

  group('recurrences, in English', () {
    test(
      'every day, daily, every 2 days, every second day, every other day',
      () {
        expect(
          parse('Walk every day').date,
          TaskDate(
            today,
            repeat: const Repeat(RepeatUnit.day),
          ),
        );
        expect(parse('Walk daily').date?.repeat, const Repeat(RepeatUnit.day));
        for (final text in [
          'Walk every 2 days',
          'Walk every second day',
          'Walk every other day',
        ]) {
          expect(
            parse(text).date?.repeat,
            const Repeat(RepeatUnit.day, every: 2),
            reason: text,
          );
          expect(parse(text).title, 'Walk', reason: text);
        }
      },
    );

    test('every week, every 3 months, yearly', () {
      expect(
        parse('Clean every week').date?.repeat,
        const Repeat(RepeatUnit.week),
      );
      expect(
        parse('Bill every 3 months').date?.repeat,
        const Repeat(RepeatUnit.month, every: 3),
      );
      expect(parse('Tax yearly').date?.repeat, const Repeat(RepeatUnit.year));
    });

    test('ev Tue 7pm: weekly on Tuesdays at 19:00, from the coming one', () {
      final added = parse('Choir ev Tue 7pm');
      expect(added.title, 'Choir');
      expect(
        added.date,
        const TaskDate(
          Day(2026, 11, 3),
          time: 19 * 60,
          repeat: Repeat(RepeatUnit.week, weekdays: {DateTime.tuesday}),
        ),
      );
    });

    test('every mon, wed and fri; every weekday', () {
      expect(
        parse('Run every mon, wed and fri').date?.repeat,
        const Repeat(
          RepeatUnit.week,
          weekdays: {DateTime.monday, DateTime.wednesday, DateTime.friday},
        ),
      );
      final weekdays = parse('Stand-up every weekday 9am').date;
      expect(weekdays?.repeat?.weekdays, {1, 2, 3, 4, 5});
      expect(
        weekdays?.day,
        const Day(2026, 11, 2),
        reason: 'Monday, the first',
      );
    });

    test('every! counts from when it was done', () {
      expect(
        parse('Water plants every! 3 days').date?.repeat,
        const Repeat(RepeatUnit.day, every: 3, fromCompletion: true),
      );
    });
  });

  group('German, with English beside it', () {
    const de = [QuickAddWords.de, QuickAddWords.en];

    test('heute, morgen, übermorgen, a weekday, in 3 Tagen', () {
      expect(parse('Zahlen heute', words: de).date?.day, today);
      expect(parse('Zahlen morgen', words: de).date?.day, today.plus(1));
      expect(parse('Zahlen übermorgen', words: de).date?.day, today.plus(2));
      expect(
        parse('Sport Montag', words: de).date?.day,
        const Day(2026, 11, 2),
      );
      expect(parse('Anrufen in 3 Tagen', words: de).date?.day, today.plus(3));
      expect(parse('Zahlen morgen', words: de).title, 'Zahlen');
    });

    test('18 Uhr, um 18:30 Uhr, 7. November', () {
      expect(parse('Essen 18 Uhr', words: de).date?.time, 18 * 60);
      expect(
        parse(
          'Essen um 18.30 Uhr',
          words: [QuickAddWords.de, QuickAddWords.en],
        ).date?.time,
        18 * 60 + 30,
      );
      expect(
        parse(
          'Essen um 18.30 Uhr',
          words: [QuickAddWords.de, QuickAddWords.en],
        ).title,
        'Essen',
      );
      expect(
        parse('Reise 7. November', words: de).date?.day,
        const Day(2026, 11, 7),
      );
    });

    test('jeden Tag, alle 2 Tage, jeden zweiten Tag, jeden Dienstag, '
        'wöchentlich', () {
      expect(
        parse('Gehen jeden Tag', words: de).date?.repeat,
        const Repeat(RepeatUnit.day),
      );
      expect(
        parse('Gehen alle 2 Tage', words: de).date?.repeat,
        const Repeat(RepeatUnit.day, every: 2),
      );
      expect(
        parse('Gehen jeden zweiten Tag', words: de).date?.repeat,
        const Repeat(RepeatUnit.day, every: 2),
      );
      expect(
        parse('Chor jeden Dienstag', words: de).date?.repeat,
        const Repeat(RepeatUnit.week, weekdays: {DateTime.tuesday}),
      );
      expect(
        parse('Putzen wöchentlich', words: de).date?.repeat,
        const Repeat(RepeatUnit.week),
      );
    });

    test('English words still hold beside German', () {
      expect(parse('Zahlen tomorrow', words: de).date?.day, today.plus(1));
    });

    test("German's words don't hold where the app speaks English alone", () {
      expect(parse('Zahlen morgen').date, isNull);
    });
  });

  group('on before a day, durations, reminders (D18)', () {
    const de = [QuickAddWords.de, QuickAddWords.en];

    test(
      'on before a day is taken with it; on before nothing it reads stays',
      () {
        final added = parse('Pay rent on Friday');
        expect(added.title, 'Pay rent');
        expect(added.date?.day, const Day(2026, 11, 6));
        expect(parse('Trip on 7 Nov').date?.day, const Day(2026, 11, 7));
        expect(parse('Trip on 7 Nov').title, 'Trip');
        expect(parse('Work on report').title, 'Work on report');
        expect(parse('Work on report').date, isNull);
        expect(parse('Move on').title, 'Move on');
      },
    );

    test('am before a day and um before a time, in German; am after a '
        'number still the morning', () {
      final added = parse('Zahnarzt am Montag um 9 Uhr', words: de);
      expect(added.title, 'Zahnarzt');
      expect(added.date, const TaskDate(Day(2026, 11, 2), time: 9 * 60));
      expect(
        parse('Feier am 24.12.', words: de).date?.day,
        const Day(2026, 12, 24),
      );
      expect(parse('Feier am 24.12.', words: de).title, 'Feier');
      expect(parse('Steuer jedes Jahr am 1. März', words: de).title, 'Steuer');
      expect(
        parse('Anrufen morgen um 9 Uhr', words: de).date,
        TaskDate(today.plus(1), time: 9 * 60),
      );
      expect(parse('Anrufen morgen um 9 Uhr', words: de).title, 'Anrufen');
      expect(parse('Call 9 am', words: de).date?.time, 9 * 60);
      expect(
        parse('Treffen am Bahnhof', words: de).title,
        'Treffen am Bahnhof',
      );
    });

    test('for and a duration, with a time', () {
      Duration? lasts(String text, [List<QuickAddWords>? words]) =>
          parse(text, words: words ?? const [QuickAddWords.en]).date?.duration;
      expect(lasts('Meet at 3pm for 2h'), const Duration(hours: 2));
      expect(lasts('Meet at 3pm for 30m'), const Duration(minutes: 30));
      expect(lasts('Meet at 3pm for 1h30m'), const Duration(minutes: 90));
      expect(lasts('Meet at 3pm for 1h 30m'), const Duration(minutes: 90));
      expect(lasts('Meet at 3pm for 90 min'), const Duration(minutes: 90));
      expect(lasts('Meet at 3pm for 2 hours'), const Duration(hours: 2));
      expect(lasts('Meet at 3pm for 1.5 hours'), const Duration(minutes: 90));
      expect(
        lasts('Treffen um 15 Uhr für 2 Std', de),
        const Duration(hours: 2),
      );
      expect(
        lasts('Treffen um 15 Uhr für 30 Min', de),
        const Duration(minutes: 30),
      );
      expect(
        lasts('Treffen um 15 Uhr für 1,5 Std', de),
        const Duration(minutes: 90),
      );
      expect(
        lasts('Treffen um 15 Uhr für 1,5 Std.', de),
        const Duration(minutes: 90),
      );
      expect(parse('Meet for 2h at 3pm').title, 'Meet');
      expect(
        parse('Treffen um 15 Uhr für 1,5 Std.', words: de).title,
        'Treffen',
      );
    });

    test('a duration without a time stays text, as one that is none', () {
      expect(parse('Read for 2h').title, 'Read for 2h');
      expect(parse('Read for 2h').tokens, isEmpty);
      final day = parse('Read tomorrow for 2h');
      expect(day.title, 'Read for 2h');
      expect(day.date, TaskDate(today.plus(1)));
      expect(parse('Cook for 4 people at 6pm').date?.duration, isNull);
      expect(parse('Cook for 4 people at 6pm').title, 'Cook for 4 people');
      expect(
        parse('Sleep at 10pm for 30h').date?.duration,
        isNull,
        reason: 'longer than a day',
      );
    });

    test('every !30m counts, each once, the nearest to the time last', () {
      const text = 'Meeting 3pm !30m !1h !30m';
      final added = parse(text);
      expect(added.title, 'Meeting');
      expect(added.reminders, [30, 60]);
      expect(
        [
          for (final token in added.tokens)
            if (token.kind == QuickAddKind.reminder)
              text.substring(token.start, token.end),
        ],
        ['!30m', '!1h', '!30m'],
      );
    });

    test('several !30m without a date: due at the latest, each reminding '
        'that long from now', () {
      final added = parse('Leave !30m !1h');
      expect(added.date, TaskDate(today, time: 11 * 60 + 15));
      expect(added.reminders, [0, 30]);
      expect(parse('Pay tomorrow !30m !1h').title, 'Pay !30m !1h');
    });

    test('! before a time: a reminder at it, on the task’s day, else the '
        'next to come', () {
      final at = parse('Call !1pm');
      expect(at.title, 'Call');
      expect(at.date, isNull);
      expect(at.reminderTimes, [ReminderTime(today, 13 * 60)]);
      expect(parse('Call !13:00').reminderTimes, [
        ReminderTime(today, 13 * 60),
      ]);
      expect(
        parse('Call !9am').reminderTimes,
        [ReminderTime(today.plus(1), 9 * 60)],
        reason: 'past already today',
      );
      expect(parse('Call Friday !9am').reminderTimes, [
        const ReminderTime(Day(2026, 11, 6), 9 * 60),
      ]);
      final both = parse('Dentist Friday 3pm !1pm !30m');
      expect(both.date, const TaskDate(Day(2026, 11, 6), time: 15 * 60));
      expect(both.reminders, [30]);
      expect(both.reminderTimes, [
        const ReminderTime(Day(2026, 11, 6), 13 * 60),
      ]);
      expect(both.title, 'Dentist');
      expect(
        parse('Standup every weekday 9am !8:30').reminderTimes,
        [const ReminderTime(Day(2026, 11, 2), 8 * 60 + 30)],
        reason: "on the recurrence's first day",
      );
    });

    test('! before a day and a time: a reminder then', () {
      const text = 'Pay !tomorrow 9am';
      final added = parse(text);
      expect(added.title, 'Pay');
      expect(added.date, isNull);
      expect(added.reminderTimes, [ReminderTime(today.plus(1), 9 * 60)]);
      expect(
        [
          for (final token in added.tokens)
            (token.kind, text.substring(token.start, token.end)),
        ],
        [(QuickAddKind.reminderTime, '!tomorrow 9am')],
      );
      expect(parse('Pay !Monday 8:30').reminderTimes, [
        const ReminderTime(Day(2026, 11, 2), 8 * 60 + 30),
      ]);
      expect(parse('Zahlen !morgen um 9 Uhr', words: de).reminderTimes, [
        ReminderTime(today.plus(1), 9 * 60),
      ]);
    });

    test('a ! before no time, or tapped off, stays text', () {
      expect(parse('Pay !tomorrow').title, 'Pay !tomorrow');
      expect(parse('Pay !tomorrow').date, isNull);
      expect(parse('Wow !9').title, 'Wow !9');
      expect(parse('Wow !soon').reminderTimes, isEmpty);
      final kept = parse(
        'Call !1pm !2pm',
        ignored: const [(start: 5, end: 9)],
      );
      expect(kept.title, 'Call !1pm');
      expect(kept.reminderTimes, [ReminderTime(today, 14 * 60)]);
    });

    group("Todoist's newsletter's four", () {
      test('Check work emails every weekday at 9am !30m', () {
        final added = parse('Check work emails every weekday at 9am !30m');
        expect(added.title, 'Check work emails');
        expect(
          added.date,
          const TaskDate(
            Day(2026, 11, 2),
            time: 9 * 60,
            repeat: Repeat(RepeatUnit.week, weekdays: {1, 2, 3, 4, 5}),
          ),
        );
        expect(added.reminders, [30]);
      });

      test('Prepare document on Monday at 10am for 2h', () {
        final added = parse('Prepare document on Monday at 10am for 2h');
        expect(added.title, 'Prepare document');
        expect(
          added.date,
          const TaskDate(
            Day(2026, 11, 2),
            time: 10 * 60,
            duration: Duration(hours: 2),
          ),
        );
      });

      test('Stop watching that viral cat video !1pm !2pm !3pm !4pm', () {
        final added = parse(
          'Stop watching that viral cat video !1pm !2pm !3pm !4pm',
        );
        expect(added.title, 'Stop watching that viral cat video');
        expect(added.date, isNull);
        expect(added.reminderTimes, [
          for (final hour in [13, 14, 15, 16]) ReminderTime(today, hour * 60),
        ]);
      });

      test('File my tax return every year on 1st March', () {
        final added = parse('File my tax return every year on 1st March');
        expect(added.title, 'File my tax return');
        expect(
          added.date,
          const TaskDate(Day(2027, 3, 1), repeat: Repeat(RepeatUnit.year)),
        );
      });
    });
  });

  group('tokens', () {
    test('each says where it is in the text and what it is', () {
      const text = 'Call #Shopping tomorrow p1 @errand';
      final added = parse(text);
      expect(
        [
          for (final token in added.tokens)
            (token.kind, text.substring(token.start, token.end)),
        ],
        [
          (QuickAddKind.project, '#Shopping'),
          (QuickAddKind.date, 'tomorrow'),
          (QuickAddKind.priority, 'p1'),
          (QuickAddKind.label, '@errand'),
        ],
        reason: 'in the order of the text',
      );
      expect(added.title, 'Call');
    });

    test('a token tapped off stays text, by where it is', () {
      final added = parse(
        'Watch Friday the 13th',
        ignored: const [(start: 6, end: 12)],
      );
      expect(added.date, isNull);
      expect(added.title, 'Watch Friday the 13th');
    });

    test('a word kept as text keeps only that occurrence: the same word '
        "elsewhere still counts (the developer's, 4 Nov 2026)", () {
      const text = 'Watch The Daily Show Daily';
      final first = text.indexOf('Daily');
      final added = parse(
        text,
        ignored: [(start: first, end: first + 5)],
      );
      expect(added.date?.repeat, const Repeat(RepeatUnit.day));
      expect(added.title, 'Watch The Daily Show');
    });

    test('a range kept keeps every token overlapping it as text', () {
      final added = parse(
        'Meet next monday',
        ignored: const [(start: 5, end: 16)],
      );
      expect(added.date, isNull, reason: 'monday alone overlaps it too');
      expect(added.title, 'Meet next monday');
    });

    test('only the first of a kind counts', () {
      final added = parse('Move tomorrow to friday');
      expect(added.date?.day, today.plus(1));
      expect(added.title, 'Move to friday');
    });

    test('a token inside a word is none', () {
      expect(parse('Tomorrowland tickets').date, isNull);
      expect(parse('Monday.com login').date, isNull);
    });
  });

  group('kept ranges follow edits', () {
    const kept = [(start: 6, end: 11)];
    const text = 'Watch today ok';

    test('text inserted before one shifts it', () {
      expect(shiftKept(kept, text, 'Do: Watch today ok'), const [
        (start: 10, end: 15),
      ]);
      expect(shiftKept(kept, text, 'Watch  today ok'), const [
        (start: 7, end: 12),
      ], reason: 'inserted right at its start');
    });

    test('text deleted before one shifts it back', () {
      expect(shiftKept(kept, text, 'Wat today ok'), const [
        (start: 4, end: 9),
      ]);
    });

    test('an edit after one leaves it, typing right after it too', () {
      expect(shiftKept(kept, text, 'Watch today okay'), kept);
      expect(shiftKept(kept, text, 'Watch today, ok'), kept);
    });

    test('an edit inside one, or over it, drops it', () {
      expect(shiftKept(kept, text, 'Watch toay ok'), isEmpty);
      expect(shiftKept(kept, text, 'Watch todday ok'), isEmpty);
      expect(shiftKept(kept, text, 'Watch ok'), isEmpty);
    });

    test('the text unchanged keeps them', () {
      expect(shiftKept(kept, text, text), kept);
    });
  });
}
