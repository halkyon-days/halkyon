import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:halkyone_enhydra_flutter/l10n/app_localizations.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/model/dream.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/model/journal.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// A mark's name.
String markText(AppLocalizations l10n, DreamMark mark) => switch (mark) {
  DreamMark.lucid => l10n.markLucid,
  DreamMark.nightmare => l10n.markNightmare,
  DreamMark.recurring => l10n.markRecurring,
};

/// A mark's icon.
IconData markIcon(DreamMark mark) => switch (mark) {
  DreamMark.lucid => LucideIcons.sparkles,
  DreamMark.nightmare => LucideIcons.cloudLightning,
  DreamMark.recurring => LucideIcons.repeat,
};

/// A mood's name.
String moodText(AppLocalizations l10n, WakingMood mood) => switch (mood) {
  WakingMood.glad => l10n.moodGlad,
  WakingMood.calm => l10n.moodCalm,
  WakingMood.puzzled => l10n.moodPuzzled,
  WakingMood.sad => l10n.moodSad,
  WakingMood.uneasy => l10n.moodUneasy,
};

/// The [night] a dream belongs to, as the person reads it: *Last night*
/// for today's, else the night before its morning's date.
String nightText(BuildContext context, DateTime night) {
  final l10n = AppLocalizations.of(context);
  if (night == defaultNight(clock.now())) {
    return l10n.dreamLastNight;
  }
  final locale = Localizations.localeOf(context).toString();
  final now = clock.now();
  final date = night.year == now.year
      ? DateFormat.MMMMd(locale).format(night)
      : DateFormat.yMMMMd(locale).format(night);
  return l10n.dreamNight(date);
}

/// What a dream is called in a list: its title, else its text's first
/// line.
String dreamHeading(Dream dream) =>
    dream.title.isNotEmpty ? dream.title : dream.text.trim().split('\n').first;
