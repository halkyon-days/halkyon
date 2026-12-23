import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A daily limit, such as of new cards: a switch saying whether there is one
/// ([title]), and while it is on, its number in steps of [step] up to [max],
/// which can also be typed (decided 2026-10-11: that 0 meant no limit had to
/// be guessed, and a goal has no such thing). Switched off and on again, it
/// comes back as it was; the first time, at [initial].
class const DailyLimit({
  /// What switches the limit on: "Limit new cards per day".
  required final String title,

  /// The limit; [unlimited] for none.
  required final int value,

  /// The value standing for no limit.
  required final int unlimited,

  /// How far a step moves it.
  required final int step,

  /// The highest it goes.
  required final int max,

  /// What it starts at, switched on for the first time.
  required final int initial,

  /// The limit changed.
  required final ValueChanged<int> onChanged,

  /// What the limit does, under the switch.
  final String? hint,
  super.key,
}) extends StatefulWidget {
  @override
  State<DailyLimit> createState() => _DailyLimitState();
}

class _DailyLimitState() extends State<DailyLimit> {
  /// The limit before it was switched off.
  late var _last = widget.value == widget.unlimited
      ? widget.initial
      : widget.value;

  @override
  void didUpdateWidget(DailyLimit oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != widget.unlimited) {
      _last = widget.value;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final DailyLimit(:value, :step, :max, :onChanged) = widget;
    final limited = value != widget.unlimited;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(widget.title, style: theme.textTheme.titleSmall),
          subtitle: limited ? null : Text(l10n.studySettingsUnlimited),
          value: limited,
          onChanged: (on) => onChanged(on ? _last : widget.unlimited),
        ),
        if (widget.hint case final hint?)
          Text(
            hint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        if (limited) ...[
          const SizedBox(height: 4),
          CountStepper(
            value: '$value',
            number: value,
            suffix: l10n.studySettingsPerDay,
            onFewer: canStepDown(value, step)
                ? () => onChanged(stepDown(value, step))
                : null,
            onMore: value < max
                ? () => onChanged(stepUp(value, step, max: max))
                : null,
            onTyped: (typed) => onChanged(typed.clamp(1, max)),
          ),
        ],
      ],
    );
  }
}
