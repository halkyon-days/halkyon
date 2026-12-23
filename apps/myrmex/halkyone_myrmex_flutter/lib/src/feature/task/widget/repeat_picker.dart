import 'package:clock/clock.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/repeat.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_texts.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/week_strip.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A recurrence chosen ([Repeat] or none, to stop it); null from
/// [pickRepeat] where the person changed their mind.
typedef RepeatChoice = ({Repeat? repeat});

/// [repeat] in words (ADR 0033, D7), for a task due on [day]: "Every 2
/// weeks on Mon, Thu, until 1 Mar".
String repeatText(BuildContext context, Repeat repeat, Day day) {
  final l10n = AppLocalizations.of(context);
  final locale = Localizations.localeOf(context).toString();
  final every = repeat.every;
  final workdays = {for (var d = 1; d <= 5; d++) d};
  var rule = switch (repeat.unit) {
    RepeatUnit.week
        when every == 1 &&
            repeat.weekdays.length == 5 &&
            repeat.weekdays.containsAll(workdays) =>
      l10n.repeatWeekdays,
    RepeatUnit.day => l10n.repeatEveryDay(every),
    RepeatUnit.week => l10n.repeatEveryWeek(every),
    RepeatUnit.month => l10n.repeatEveryMonth(every),
    RepeatUnit.year => l10n.repeatEveryYear(every),
  };
  if (!repeat.fromCompletion) {
    final on = switch (repeat.unit) {
      RepeatUnit.week when rule == l10n.repeatWeekdays => null,
      RepeatUnit.week => [
        for (final weekday
            in repeat.weekdays.isEmpty
                ? [day.weekday]
                : ([...repeat.weekdays]..sort()))
          weekdayName(locale, weekday, short: true),
      ].join(', '),
      RepeatUnit.month => monthOn(context, repeat, day),
      RepeatUnit.year => DateFormat.MMMMd(locale).format(
        Day(day.year, day.month, repeat.monthDay ?? day.day).toDate(),
      ),
      RepeatUnit.day => null,
    };
    if (on != null) {
      rule = l10n.repeatOn(rule, on);
    }
  } else {
    rule = l10n.repeatFromCompletion(rule);
  }
  if (repeat.until case final until?) {
    rule = l10n.repeatUntil(rule, dayText(context, until, Day.of(clock.now())));
  }
  if (repeat.left case final left?) {
    rule = l10n.repeatLeft(rule, left);
  }
  return rule;
}

/// Where a monthly [repeat] of a task due on [day] falls: "day 15", "the
/// last Friday".
String monthOn(BuildContext context, Repeat repeat, Day day) {
  final l10n = AppLocalizations.of(context);
  final locale = Localizations.localeOf(context).toString();
  return switch (repeat.monthWeek) {
    final nth? => l10n.repeatMonthWeek(
      nth < 0 ? 'last' : '$nth',
      weekdayName(locale, day.weekday),
    ),
    null => l10n.repeatMonthDay(repeat.monthDay ?? day.day),
  };
}

/// The name of [weekday] (`DateTime.monday` to `sunday`) in [locale].
String weekdayName(String locale, int weekday, {bool short = false}) =>
    (short ? DateFormat.E(locale) : DateFormat.EEEE(locale))
    // 5 Jan 2026 was a Monday.
    .format(DateTime(2026, 1, 4 + weekday));

/// Asks how a task due on [day] recurs (ADR 0033, D7): the rules that fit
/// its day (every day, every weekday, every week on its weekday, every
/// month on its day or its weekday, every year), a rule of the person's
/// own, or none where [current] is one.
Future<RepeatChoice?> pickRepeat(
  BuildContext context, {
  required Day day,
  Repeat? current,
}) => showAdaptiveSheet<RepeatChoice>(
  context,
  builder: (context) => _RepeatSheet(day: day, current: current),
);

class const _RepeatSheet({required final Day day, final Repeat? current})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void choose(Repeat? repeat) =>
        Navigator.of(context).pop<RepeatChoice>((repeat: repeat));
    final options = [
      const Repeat(RepeatUnit.day),
      const Repeat(
        RepeatUnit.week,
        weekdays: {
          DateTime.monday,
          DateTime.tuesday,
          DateTime.wednesday,
          DateTime.thursday,
          DateTime.friday,
        },
      ),
      Repeat(RepeatUnit.week, weekdays: {day.weekday}),
      Repeat(RepeatUnit.month, monthDay: day.day),
      Repeat(
        RepeatUnit.month,
        monthWeek: day.lastWeekOfMonth && day.weekOfMonth > 4
            ? -1
            : day.weekOfMonth,
      ),
      Repeat(RepeatUnit.year, monthDay: day.day),
    ];
    return SheetScaffold(
      title: l10n.repeatTitle,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final option in options)
            ListTile(
              leading: Icon(
                option == current ? LucideIcons.check : LucideIcons.repeat,
              ),
              title: Text(repeatText(context, option, day)),
              onTap: () => choose(option),
            ),
          ListTile(
            leading: const Icon(LucideIcons.slidersHorizontal),
            title: Text(l10n.repeatCustom),
            subtitle: current == null || options.contains(current)
                ? null
                : Text(repeatText(context, current!, day)),
            onTap: () async {
              final custom = await showAdaptiveSheet<Repeat>(
                context,
                builder: (context) => _RepeatEditor(day: day, current: current),
              );
              if (custom != null && context.mounted) {
                choose(custom);
              }
            },
          ),
          if (current != null)
            ListTile(
              leading: const Icon(LucideIcons.repeat1),
              title: Text(l10n.repeatNone),
              onTap: () => choose(null),
            ),
        ],
      ),
    );
  }
}

enum _Ends() {
  never,
  on,
  after,
}

/// A rule of the person's own: every n units, on which weekdays or which
/// day of the month, from the date or from when it is done, and when it
/// ends.
class const _RepeatEditor({required final Day day, final Repeat? current})
    extends StatefulWidget {
  @override
  State<_RepeatEditor> createState() => _RepeatEditorState();
}

class _RepeatEditorState() extends State<_RepeatEditor> {
  late RepeatUnit _unit = widget.current?.unit ?? RepeatUnit.week;
  late int _every = widget.current?.every ?? 1;
  late Set<int> _weekdays = switch (widget.current?.weekdays) {
    final days? when days.isNotEmpty => {...days},
    _ => {widget.day.weekday},
  };
  late bool _byWeekday = widget.current?.monthWeek != null;
  late bool _fromCompletion = widget.current?.fromCompletion ?? false;
  late _Ends _ends = switch (widget.current) {
    Repeat(until: _?) => _Ends.on,
    Repeat(left: _?) => _Ends.after,
    _ => _Ends.never,
  };
  late Day _until = widget.current?.until ?? widget.day.plus(30);
  late int _times = (widget.current?.left ?? 9) + 1;

  Repeat get _repeat {
    final day = widget.day;
    return Repeat(
      _unit,
      every: _every,
      weekdays: _unit == RepeatUnit.week && !_fromCompletion ? _weekdays : {},
      monthDay: switch (_unit) {
        RepeatUnit.month when !_byWeekday => day.day,
        RepeatUnit.year => day.day,
        _ => null,
      },
      monthWeek: _unit == RepeatUnit.month && _byWeekday
          ? (day.lastWeekOfMonth && day.weekOfMonth > 4 ? -1 : day.weekOfMonth)
          : null,
      fromCompletion: _fromCompletion,
      until: _ends == _Ends.on ? _until : null,
      left: _ends == _Ends.after ? _times - 1 : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final firstDay = firstWeekdayOf(context);
    final day = widget.day;
    Widget stepper(int value, int min, ValueChanged<int> changed) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: const Icon(LucideIcons.minus),
          onPressed: value > min ? () => changed(value - 1) : null,
        ),
        SizedBox(
          width: 32,
          child: Text('$value', textAlign: TextAlign.center),
        ),
        IconButton(
          icon: const Icon(LucideIcons.plus),
          onPressed: value < 99 ? () => changed(value + 1) : null,
        ),
      ],
    );
    return SheetScaffold(
      title: l10n.repeatCustom,
      footer: Padding(
        padding: const EdgeInsets.all(16),
        child: Align(
          alignment: Alignment.centerRight,
          child: FilledButton(
            onPressed:
                _unit == RepeatUnit.week &&
                    !_fromCompletion &&
                    _weekdays.isEmpty
                ? null
                : () => Navigator.of(context).pop(_repeat),
            child: Text(l10n.save),
          ),
        ),
      ),
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(repeatText(context, _repeat, day)),
          ),
          ListTile(
            title: Text(l10n.repeatEvery),
            trailing: stepper(_every, 1, (v) => setState(() => _every = v)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<RepeatUnit>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: RepeatUnit.day,
                  label: Text(l10n.repeatUnitDays),
                ),
                ButtonSegment(
                  value: RepeatUnit.week,
                  label: Text(l10n.repeatUnitWeeks),
                ),
                ButtonSegment(
                  value: RepeatUnit.month,
                  label: Text(l10n.repeatUnitMonths),
                ),
                ButtonSegment(
                  value: RepeatUnit.year,
                  label: Text(l10n.repeatUnitYears),
                ),
              ],
              selected: {_unit},
              onSelectionChanged: (unit) => setState(() => _unit = unit.single),
            ),
          ),
          if (_unit == RepeatUnit.week && !_fromCompletion)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var i = 0; i < 7; i++)
                    // Material counts from 0 (Sunday), DateTime from 1
                    // (Monday) to 7 (Sunday).
                    if ((firstDay + i - 1) % 7 + 1 case final weekday)
                      FilterChip(
                        label: Text(weekdayName(locale, weekday, short: true)),
                        selected: _weekdays.contains(weekday),
                        onSelected: (on) => setState(
                          () => _weekdays = on
                              ? {..._weekdays, weekday}
                              : ({..._weekdays}..remove(weekday)),
                        ),
                      ),
                ],
              ),
            ),
          if (_unit == RepeatUnit.month && !_fromCompletion)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: false,
                    label: Text(
                      monthOn(context, const Repeat(RepeatUnit.month), day),
                    ),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text(
                      monthOn(
                        context,
                        Repeat(
                          RepeatUnit.month,
                          monthWeek: day.lastWeekOfMonth && day.weekOfMonth > 4
                              ? -1
                              : day.weekOfMonth,
                        ),
                        day,
                      ),
                    ),
                  ),
                ],
                selected: {_byWeekday},
                onSelectionChanged: (by) =>
                    setState(() => _byWeekday = by.single),
              ),
            ),
          SwitchListTile(
            title: ExplainedTitle(
              l10n.repeatCountFromCompletion,
              help: l10n.repeatCountFromCompletionHint,
            ),
            value: _fromCompletion,
            onChanged: (on) => setState(() => _fromCompletion = on),
          ),
          ListTile(title: Text(l10n.repeatEnds)),
          RadioGroup<_Ends>(
            groupValue: _ends,
            onChanged: (ends) => setState(() => _ends = ends!),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RadioListTile(
                  value: _Ends.never,
                  title: Text(l10n.repeatEndsNever),
                ),
                RadioListTile(
                  value: _Ends.on,
                  title: Text(l10n.repeatEndsOn),
                  secondary: TextButton(
                    onPressed: () async {
                      final today = Day.of(clock.now());
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _until.toDate(),
                        firstDate: today.toDate(),
                        lastDate: DateTime(today.year + 20),
                      );
                      if (picked != null) {
                        setState(() {
                          _until = Day.of(picked);
                          _ends = _Ends.on;
                        });
                      }
                    },
                    child: Text(
                      DateFormat.yMMMd(locale).format(_until.toDate()),
                    ),
                  ),
                ),
                RadioListTile(
                  value: _Ends.after,
                  title: Text(l10n.repeatEndsAfter(_times)),
                  secondary: stepper(
                    _times,
                    1,
                    (v) => setState(() {
                      _times = v;
                      _ends = _Ends.after;
                    }),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
