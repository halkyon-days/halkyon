import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/model/profile.dart';
import 'package:halkyone_taygete_flutter/src/feature/weight/bloc/weights_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/weight/model/weight.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/widget/workout_chart.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// [kilograms] in [unit], with one decimal where it has one, in [locale]'s
/// way.
String weightText(
  AppLocalizations l10n,
  String locale,
  double kilograms,
  WeightUnit unit,
) {
  final figure = NumberFormat(
    '0.#',
    locale,
  ).format(unit.fromKilograms(kilograms));
  return switch (unit) {
    WeightUnit.kilograms => l10n.bodyWeight(figure),
    WeightUnit.pounds => l10n.bodyWeightPounds(figure),
  };
}

/// What weights are shown in for [context]: the person's choice ([chosen]),
/// else their region's.
WeightUnit weightUnitOf(BuildContext context, WeightUnit? chosen) =>
    chosen ?? WeightUnit.ofRegion(Localizations.localeOf(context).countryCode);

/// The person's weight on Profile's Progress (ADR 0030, D64): the latest
/// and when, its line over time (held, each weight and its day), a weight
/// entered with the plus, and all of them, to delete one, behind *All*.
class const WeightCard({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final theme = Theme.of(context);
    final state = context.watch<WeightsCubit>().state;
    final unit = weightUnitOf(context, state.unit);
    final latest = state.latest;
    final day = DateFormat.yMMMd(locale);
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.weightTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              if (state.weights.isNotEmpty)
                TextButton(
                  onPressed: () => _openWeights(context),
                  child: Text(l10n.weightAll),
                ),
              IconButton(
                tooltip: l10n.weightAdd,
                icon: const Icon(LucideIcons.plus),
                onPressed: () => showWeightDialog(context),
              ),
            ],
          ),
          if (latest == null)
            Text(
              l10n.weightEmpty,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          else ...[
            Text(
              weightText(l10n, locale, latest.kilograms, unit),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            Text(
              day.format(latest.at.toLocal()),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (state.weights.length > 1) ...[
              const SizedBox(height: 12),
              WorkoutChart(
                title: l10n.weightOverTime,
                points: [
                  for (final weight in state.weights)
                    (
                      x: weight.content!.at.millisecondsSinceEpoch / 1000,
                      value: unit.fromKilograms(weight.content!.kilograms),
                    ),
                ],
                // The line's values are already in [unit].
                label: (value) =>
                    weightText(l10n, locale, unit.toKilograms(value), unit),
                xLabel: (seconds) => day.format(
                  DateTime.fromMillisecondsSinceEpoch(
                    (seconds * 1000).round(),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  void _openWeights(BuildContext context) {
    final cubit = context.read<WeightsCubit>();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) =>
            BlocProvider.value(value: cubit, child: const WeightsScreen()),
      ),
    );
  }
}

/// Every weight, the latest first, each to delete; where one came from
/// beside it.
class const WeightsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final when = DateFormat.yMMMd(locale).add_Hm();
    final state = context.watch<WeightsCubit>().state;
    final unit = weightUnitOf(context, state.unit);
    final weights = state.weights.reversed;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.weightTitle),
        actions: [
          IconButton(
            tooltip: l10n.weightAdd,
            icon: const Icon(LucideIcons.plus),
            onPressed: () => showWeightDialog(context),
          ),
        ],
      ),
      body: ListView(
        children: [
          for (final weight in weights)
            ListTile(
              title: Text(
                weightText(l10n, locale, weight.content!.kilograms, unit),
              ),
              subtitle: Text(
                [
                  when.format(weight.content!.at.toLocal()),
                  if (weight.content!.source == WeightSource.healthConnect)
                    l10n.weightFromHealth(weight.content!.app ?? ''),
                ].join(' · '),
              ),
              trailing: IconButton(
                tooltip: l10n.weightDelete,
                icon: const Icon(LucideIcons.trash2),
                onPressed: () => context.read<WeightsCubit>().delete(weight.id),
              ),
            ),
        ],
      ),
    );
  }
}

/// Asks for a weight and when it was measured (now, or a day picked), and
/// keeps it.
Future<void> showWeightDialog(BuildContext context) async {
  final cubit = context.read<WeightsCubit>();
  final unit = weightUnitOf(context, cubit.state.unit);
  final entered = await showDialog<(double, DateTime)>(
    context: context,
    builder: (context) => _WeightDialog(unit: unit),
  );
  if (entered case (final kilograms, final at)) {
    await cubit.add(kilograms, at);
  }
}

class const _WeightDialog({required final WeightUnit unit})
    extends StatefulWidget {
  @override
  State<_WeightDialog> createState() => _WeightDialogState();
}

class _WeightDialogState() extends State<_WeightDialog> {
  final _field = TextEditingController();
  late DateTime _at = clock.now();
  bool _invalid = false;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  /// The weight typed in the dialog's unit, in kilograms, a decimal comma
  /// taken as a point; null for one not a person's (20 to 400 kg).
  double? get _kilograms => switch (double.tryParse(
    _field.text.trim().replaceAll(',', '.'),
  )) {
    final typed? => switch (widget.unit.toKilograms(typed)) {
      final kg when kg >= 19.95 && kg <= 400 => kg,
      _ => null,
    },
    _ => null,
  };

  void _save() {
    final kilograms = _kilograms;
    if (kilograms == null) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.of(context).pop((kilograms, _at));
  }

  Future<void> _pickDay() async {
    final now = clock.now();
    final day = await showDatePicker(
      context: context,
      initialDate: _at,
      firstDate: DateTime(now.year - 20),
      lastDate: now,
    );
    if (day != null && mounted) {
      final isToday = DateUtils.isSameDay(day, now);
      setState(
        () => _at = isToday
            ? now
            : DateTime(day.year, day.month, day.day, _at.hour, _at.minute),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final material = MaterialLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.weightAdd),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _field,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l10n.weightField,
              suffixText: switch (widget.unit) {
                WeightUnit.kilograms => l10n.profileWeightUnit,
                WeightUnit.pounds => l10n.profileWeightUnitPounds,
              },
              errorText: _invalid
                  ? switch (widget.unit) {
                      WeightUnit.kilograms => l10n.weightInvalid,
                      WeightUnit.pounds => l10n.weightInvalidPounds,
                    }
                  : null,
            ),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(LucideIcons.calendar),
            title: Text(DateFormat.yMMMd(locale).format(_at)),
            subtitle: Text(l10n.weightWhen),
            onTap: _pickDay,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(material.cancelButtonLabel),
        ),
        FilledButton(onPressed: _save, child: Text(material.saveButtonLabel)),
      ],
    );
  }
}
