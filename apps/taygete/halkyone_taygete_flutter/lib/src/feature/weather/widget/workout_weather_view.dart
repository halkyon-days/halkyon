import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/weather/model/workout_weather.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Below this, in m/s, the wind is hardly any.
const _calm = 1.0;

/// The icon of [conditions].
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

/// One of eight directions for [degrees] from north: `n`, `ne`, … `nw`.
String compassPoint(int degrees) => const [
  'n',
  'ne',
  'e',
  'se',
  's',
  'sw',
  'w',
  'nw',
][((degrees % 360) / 45).round() % 8];

/// A workout's weather on its page (ADR 0036, D3): the sky, the temperature
/// and how it felt, the wind, what fell, and the link to Open-Meteo its
/// licence asks for next to its data.
class const WorkoutWeatherView(final WorkoutWeather weather, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final theme = Theme.of(context);
    final whole = NumberFormat.decimalPatternDigits(
      locale: locale,
      decimalDigits: 0,
    );
    final tenths = NumberFormat.decimalPatternDigits(
      locale: locale,
      decimalDigits: 1,
    );
    String kmh(double metresPerSecond) => whole.format(metresPerSecond * 3.6);
    final conditions = weather.conditions;
    final temperature = switch (weather.temperatures) {
      (final low, final high) when (high - low) >= 1 =>
        l10n.weatherTemperatureRange(whole.format(low), whole.format(high)),
      (final low, _) => l10n.weatherTemperature(whole.format(low)),
      null => null,
    };
    final wind = switch (weather.wind) {
      null => null,
      (:final wind, from: _, gusts: _) when wind < _calm => l10n.weatherCalm,
      (:final wind, :final from, :final gusts) => [
        if (from == null)
          l10n.weatherWindNoDirection(kmh(wind))
        else
          l10n.weatherWind(
            kmh(wind),
            l10n.weatherDirection(compassPoint(from)),
          ),
        if (gusts != null && gusts > wind) l10n.weatherGusts(kmh(gusts)),
      ].join(', '),
    };
    final fell = switch (weather.precipitation) {
      null => null,
      final amount when amount < 0.05 => l10n.weatherDry,
      final amount => l10n.weatherPrecipitation(tenths.format(amount)),
    };
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    Widget line(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
        ],
      ),
    );
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(conditionsIcon(conditions), size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      [
                        if (conditions != null)
                          l10n.weatherConditions(conditions.name),
                        ?temperature,
                      ].join(' · '),
                      style: theme.textTheme.titleMedium,
                    ),
                    if (weather.feelsLike case final feelsLike?)
                      Text(
                        l10n.weatherFeelsLike(whole.format(feelsLike)),
                        style: muted,
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (wind != null) line(LucideIcons.wind, wind),
          if (fell != null) line(LucideIcons.droplets, fell),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              icon: const Icon(LucideIcons.externalLink, size: 16),
              label: Text(l10n.weatherBy),
              onPressed: () => launchUrl(
                Uri.https('open-meteo.com'),
                mode: LaunchMode.externalApplication,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
