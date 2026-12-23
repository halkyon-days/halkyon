import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/feature/settings/model/myrmex_settings.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// The key of the editor's field of the daily goal.
const dailyGoalKey = ValueKey('goal-daily');

/// The key of the editor's field of the weekly goal.
const weeklyGoalKey = ValueKey('goal-weekly');

/// The key of the switch of vacation mode.
const vacationKey = ValueKey('goal-vacation');

/// Asks for the person's goals (ADR 0033, D36): tasks a day and a week, the
/// weekdays off and whether they're away. Null where they changed their
/// mind.
Future<GoalSettings?> editGoals(BuildContext context, GoalSettings current) =>
    showDialog<GoalSettings>(
      context: context,
      builder: (context) => _GoalEditor(current: current),
    );

class const _GoalEditor({required final GoalSettings current})
    extends StatefulWidget {
  @override
  State<_GoalEditor> createState() => _GoalEditorState();
}

class _GoalEditorState() extends State<_GoalEditor> {
  late final _daily = TextEditingController(text: '${widget.current.daily}');
  late final _weekly = TextEditingController(text: '${widget.current.weekly}');
  late final _daysOff = {...widget.current.daysOff};
  late var _vacation = widget.current.onVacation;

  @override
  void dispose() {
    _daily.dispose();
    _weekly.dispose();
    super.dispose();
  }

  int? _goal(TextEditingController field) => switch (int.tryParse(field.text)) {
    final count? when count > 0 => count,
    _ => null,
  };

  bool get _ready => _goal(_daily) != null && _goal(_weekly) != null;

  void _save() => Navigator.of(context).pop(
    widget.current
        .copyWith(
          daily: _goal(_daily),
          weekly: _goal(_weekly),
          daysOff: _daysOff,
        )
        .withVacation(on: _vacation, today: Day.of(clock.now())),
  );

  Widget _number(Key key, TextEditingController field, String label) =>
      TextField(
        key: key,
        controller: field,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(labelText: label),
        onChanged: (_) => setState(() {}),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final weekday = DateFormat.E(Localizations.localeOf(context).toString());
    // 2 Nov 2026 is a Monday.
    String name(int day) => weekday.format(DateTime(2026, 11, 1 + day));
    return AlertDialog(
      title: Text(l10n.goalsEdit),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _number(dailyGoalKey, _daily, l10n.goalsDaily),
            const SizedBox(height: 12),
            _number(weeklyGoalKey, _weekly, l10n.goalsWeekly),
            const SizedBox(height: 16),
            Text(
              l10n.goalsDaysOff,
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var day = DateTime.monday; day <= DateTime.sunday; day++)
                  FilterChip(
                    label: Text(name(day)),
                    selected: _daysOff.contains(day),
                    onSelected: (on) => setState(
                      () => on ? _daysOff.add(day) : _daysOff.remove(day),
                    ),
                  ),
              ],
            ),
            SwitchListTile(
              key: vacationKey,
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.goalsVacation),
              subtitle: Text(l10n.goalsVacationHint),
              value: _vacation,
              onChanged: (on) => setState(() => _vacation = on),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: _ready ? _save : null,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
