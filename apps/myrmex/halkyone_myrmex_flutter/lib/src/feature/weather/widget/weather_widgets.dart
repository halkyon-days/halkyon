import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/model/task_location.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/weather/bloc/forecast_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/weather/model/forecast.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The icon of [conditions], as Taygete's (ADR 0036).
IconData conditionsIcon(Conditions? conditions) => switch (conditions) {
  Conditions.clear => LucideIcons.sun,
  Conditions.partlyCloudy => LucideIcons.cloudSun,
  Conditions.cloudy || null => LucideIcons.cloud,
  Conditions.fog => LucideIcons.cloudFog,
  Conditions.drizzle => LucideIcons.cloudDrizzle,
  Conditions.rain || Conditions.freezingRain => LucideIcons.cloudRain,
  Conditions.rainShowers => LucideIcons.cloudSunRain,
  Conditions.snow || Conditions.snowShowers => LucideIcons.cloudSnow,
  Conditions.thunderstorm => LucideIcons.cloudLightning,
};

/// [celsius] in whole degrees, in the app's language.
String degrees(BuildContext context, double celsius) =>
    NumberFormat.decimalPatternDigits(
      locale: Localizations.localeOf(context).toString(),
      decimalDigits: 0,
    ).format(celsius);

/// The forecast [content] is judged by (ADR 0033, D40): the person's own
/// place's, else its first place's; none where none is held. Rebuilds
/// [context] as it changes where [listen].
List<ForecastHour>? forecastOfTask(
  BuildContext context,
  TaskContent content, {
  bool listen = true,
}) {
  final forecasts =
      (listen
              ? context.watch<ForecastCubit?>()
              : context.read<ForecastCubit?>())
          ?.state;
  if (forecasts == null) {
    return null;
  }
  final place = forecastPlaceOf(context.read<MyrmexCubit>().state, content);
  return place == null ? null : forecasts.at(place);
}

/// What of its weather [content] misses on its day (D40); none where it
/// needs none, has no date, is done, or the forecast doesn't reach it.
Set<WeatherNeed>? weatherMisses(BuildContext context, TaskContent content) {
  final needs = content.weather;
  final date = content.date;
  if (needs == null || needs.isEmpty || date == null || content.completed) {
    return null;
  }
  return switch (forecastOfTask(context, content)) {
    final forecast? => missingOn(needs, date, forecast),
    null => null,
  };
}

/// What [needs] asks for, as words: `Dry · Sunny · from 18 °C · Calm`.
String weatherNeedsText(BuildContext context, WeatherNeeds needs) {
  final l10n = AppLocalizations.of(context);
  final from = needs.from;
  final to = needs.to;
  return [
    if (needs.dry) l10n.weatherNeedDry,
    if (needs.sunny) l10n.weatherNeedSunny,
    if (from != null && to != null)
      l10n.weatherBetween(degrees(context, from), degrees(context, to))
    else if (from != null)
      l10n.weatherFrom(degrees(context, from))
    else if (to != null)
      l10n.weatherUpTo(degrees(context, to)),
    if (needs.calm) l10n.weatherNeedCalm,
  ].join(' · ');
}

/// What the forecast says against [missed]: `rain, wind`.
String weatherMissesText(BuildContext context, Set<WeatherNeed> missed) {
  final l10n = AppLocalizations.of(context);
  return l10n.weatherDoesNotFit(
    [
      for (final need in WeatherNeed.values)
        if (missed.contains(need)) l10n.weatherMiss(need.name),
    ].join(', '),
  );
}

/// The forecast of [day] for the person's own place (D40): its icon and its
/// lowest and highest temperature; nothing without that place or a
/// forecast reaching the day.
///
/// Where [compact], the icon alone, its temperatures in its tooltip.
class const DayWeatherBadge(
  final Day day, {
  final bool compact = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final forecasts = context.watch<ForecastCubit?>()?.state;
    // None outside a person's app (a grid's own tests): no forecast there.
    if (forecasts == null) {
      return const SizedBox.shrink();
    }
    final home = context.select<MyrmexCubit, TaskLocation?>(
      (cubit) => cubit.state.settings.weatherPlace,
    );
    if (home == null) {
      return const SizedBox.shrink();
    }
    final weather = switch (forecasts.at(home)) {
      final forecast? => weatherOn(day, forecast),
      null => null,
    };
    if (weather == null) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final temperatures = switch ((weather.low, weather.high)) {
      (final low?, final high?) => l10n.weatherBetween(
        degrees(context, low),
        degrees(context, high),
      ),
      _ => null,
    };
    return Tooltip(
      message: [
        if (weather.conditions case final conditions?)
          l10n.weatherConditions(conditions.name),
        ?temperatures,
      ].join(' · '),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(conditionsIcon(weather.conditions), size: 16, color: muted),
          if (temperatures != null && !compact) ...[
            const SizedBox(width: 4),
            Text(
              temperatures,
              style: theme.textTheme.bodySmall?.copyWith(color: muted),
            ),
          ],
        ],
      ),
    );
  }
}

/// Asks what weather a task needs (D40): dry, sunny, calm, and a
/// temperature range (none, not freezing, warm, or from and to as typed);
/// null where the person changed their mind, needs that are empty to tie
/// it to none.
Future<WeatherNeeds?> pickWeatherNeeds(
  BuildContext context,
  WeatherNeeds? current,
) => showAdaptiveSheet<WeatherNeeds>(
  context,
  builder: (context) => _NeedsSheet(current ?? const WeatherNeeds()),
);

class const _NeedsSheet(final WeatherNeeds current) extends StatefulWidget {
  @override
  State<_NeedsSheet> createState() => _NeedsSheetState();
}

/// The temperatures offered.
enum _Range() {
  any,
  notFreezing,
  warm,
  own,
}

class _NeedsSheetState() extends State<_NeedsSheet> {
  late var _needs = widget.current;
  late final _from = TextEditingController(text: _typed(widget.current.from));
  late final _to = TextEditingController(text: _typed(widget.current.to));

  String _typed(double? celsius) => switch (celsius) {
    final value? => value.round().toString(),
    null => '',
  };

  _Range get _range => switch ((_needs.from, _needs.to)) {
    (null, null) => _Range.any,
    (WeatherNeeds.notFreezing, null) => _Range.notFreezing,
    (WeatherNeeds.warm, null) => _Range.warm,
    _ => _Range.own,
  };

  late var _own = _range == _Range.own;

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  void _setRange(_Range range) => setState(() {
    _own = range == _Range.own;
    _needs = switch (range) {
      _Range.any => _needs.copyWith(from: () => null, to: () => null),
      _Range.notFreezing => _needs.copyWith(
        from: () => WeatherNeeds.notFreezing,
        to: () => null,
      ),
      _Range.warm => _needs.copyWith(
        from: () => WeatherNeeds.warm,
        to: () => null,
      ),
      _Range.own => _needs.copyWith(
        from: () => double.tryParse(_from.text),
        to: () => double.tryParse(_to.text),
      ),
    };
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final range = _own ? _Range.own : _range;
    Widget need(
      IconData icon,
      String label,
      bool on,
      WeatherNeeds Function(bool) set,
    ) => SwitchListTile(
      secondary: Icon(icon),
      title: Text(label),
      value: on,
      onChanged: (on) => setState(() => _needs = set(on)),
    );
    Widget degreesField(TextEditingController controller, String label) =>
        Expanded(
          child: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(signed: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^-?\d{0,2}')),
            ],
            decoration: InputDecoration(labelText: label, suffixText: '°C'),
            onChanged: (_) => _setRange(_Range.own),
          ),
        );
    return SheetScaffold(
      title: l10n.weatherTitle,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          need(
            LucideIcons.umbrellaOff,
            l10n.weatherNeedDry,
            _needs.dry,
            (on) => _needs.copyWith(dry: on),
          ),
          need(
            LucideIcons.sun,
            l10n.weatherNeedSunny,
            _needs.sunny,
            (on) => _needs.copyWith(sunny: on),
          ),
          need(
            LucideIcons.wind,
            l10n.weatherNeedCalm,
            _needs.calm,
            (on) => _needs.copyWith(calm: on),
          ),
          ListTile(
            leading: const Icon(LucideIcons.thermometer),
            title: Text(l10n.weatherTemperature),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (choice, label) in [
                  (_Range.any, l10n.weatherAnyTemperature),
                  (_Range.notFreezing, l10n.weatherNotFreezing),
                  (_Range.warm, l10n.weatherWarm),
                  (_Range.own, l10n.weatherOwnRange),
                ])
                  ChoiceChip(
                    label: Text(label),
                    selected: range == choice,
                    onSelected: (_) => _setRange(choice),
                  ),
              ],
            ),
          ),
          if (range == _Range.own)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                spacing: 12,
                children: [
                  degreesField(_from, l10n.weatherFromLabel),
                  degreesField(_to, l10n.weatherToLabel),
                ],
              ),
            ),
        ],
      ),
      footer: Padding(
        padding: const EdgeInsets.all(16),
        child: FilledButton(
          onPressed: () => Navigator.of(context).pop(_needs),
          child: Text(l10n.weatherDone),
        ),
      ),
    );
  }
}
