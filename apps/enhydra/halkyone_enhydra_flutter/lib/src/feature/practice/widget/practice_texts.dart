import 'package:halkyone_enhydra_flutter/l10n/app_localizations.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/model/library.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/model/library_catalogue.dart';
import 'package:halkyone_enhydra_flutter/src/feature/practice/model/practice.dart';
import 'package:halkyone_enhydra_flutter/src/feature/settings/model/enhydra_settings.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A practice's words in the app's language (ADR 0038, D4): its title, its
/// summary and its cues, in order.
typedef PracticeTexts = ({String title, String summary, List<String> cues});

/// [practice]'s words in [l10n].
PracticeTexts practiceTexts(AppLocalizations l10n, Practice practice) =>
    switch (practice.id) {
      'breath-counting' => (
        title: l10n.practiceBreathCountingTitle,
        summary: l10n.practiceBreathCountingSummary,
        cues: [
          l10n.practiceBreathCountingCue1,
          l10n.practiceBreathCountingCue2,
          l10n.practiceBreathCountingCue3,
          l10n.practiceBreathCountingCue4,
        ],
      ),
      'three-minute-pause' => (
        title: l10n.practiceThreeMinutePauseTitle,
        summary: l10n.practiceThreeMinutePauseSummary,
        cues: [
          l10n.practiceThreeMinutePauseCue1,
          l10n.practiceThreeMinutePauseCue2,
          l10n.practiceThreeMinutePauseCue3,
        ],
      ),
      'body-scan' => (
        title: l10n.practiceBodyScanTitle,
        summary: l10n.practiceBodyScanSummary,
        cues: [
          l10n.practiceBodyScanCue1,
          l10n.practiceBodyScanCue2,
          l10n.practiceBodyScanCue3,
          l10n.practiceBodyScanCue4,
          l10n.practiceBodyScanCue5,
        ],
      ),
      'open-awareness' => (
        title: l10n.practiceOpenAwarenessTitle,
        summary: l10n.practiceOpenAwarenessSummary,
        cues: [
          l10n.practiceOpenAwarenessCue1,
          l10n.practiceOpenAwarenessCue2,
          l10n.practiceOpenAwarenessCue3,
          l10n.practiceOpenAwarenessCue4,
        ],
      ),
      'loving-kindness' => (
        title: l10n.practiceLovingKindnessTitle,
        summary: l10n.practiceLovingKindnessSummary,
        cues: [
          l10n.practiceLovingKindnessCue1,
          l10n.practiceLovingKindnessCue2,
          l10n.practiceLovingKindnessCue3,
          l10n.practiceLovingKindnessCue4,
        ],
      ),
      'settling-for-sleep' => (
        title: l10n.practiceSettlingForSleepTitle,
        summary: l10n.practiceSettlingForSleepSummary,
        cues: [
          l10n.practiceSettlingForSleepCue1,
          l10n.practiceSettlingForSleepCue2,
          l10n.practiceSettlingForSleepCue3,
          l10n.practiceSettlingForSleepCue4,
        ],
      ),
      _ => (title: practice.id, summary: '', cues: const []),
    };

/// A practice's title, or the silent timer's for none, or the practice
/// this version doesn't have by its ID.
String sittingTitle(
  AppLocalizations l10n,
  String? practiceId, {
  LibraryCatalogue? library,
}) => switch (practiceId) {
  null => l10n.silentTimer,
  final id => switch ((practiceById(id), libraryItemIdOf(id))) {
    (final practice?, _) => practiceTexts(l10n, practice).title,
    // A library item's, by its title while the library has it (D16).
    (_, final item?) =>
      library?.itemById(item)?.title ?? l10n.libraryFromLibrary,
    _ => id,
  },
};

/// [kind]'s name.
String kindText(AppLocalizations l10n, PracticeKind kind) => switch (kind) {
  PracticeKind.breathing => l10n.kindBreathing,
  PracticeKind.body => l10n.kindBody,
  PracticeKind.awareness => l10n.kindAwareness,
  PracticeKind.kindness => l10n.kindKindness,
  PracticeKind.sleep => l10n.kindSleep,
  PracticeKind.pause => l10n.kindPause,
};

/// [kind]'s icon, Lucide's.
IconData kindIcon(PracticeKind kind) => switch (kind) {
  PracticeKind.breathing => LucideIcons.wind,
  PracticeKind.body => LucideIcons.personStanding,
  PracticeKind.awareness => LucideIcons.eye,
  PracticeKind.kindness => LucideIcons.heartHandshake,
  PracticeKind.sleep => LucideIcons.moon,
  PracticeKind.pause => LucideIcons.hourglass,
};

/// [goal]'s name.
String goalText(AppLocalizations l10n, Goal goal) => switch (goal) {
  Goal.calm => l10n.goalCalm,
  Goal.sleep => l10n.goalSleep,
  Goal.focus => l10n.goalFocus,
  Goal.begin => l10n.goalBegin,
};

/// [goal]'s icon, Lucide's.
IconData goalIcon(Goal goal) => switch (goal) {
  Goal.calm => LucideIcons.waves,
  Goal.sleep => LucideIcons.moonStar,
  Goal.focus => LucideIcons.target,
  Goal.begin => LucideIcons.sprout,
};

/// [bell]'s name.
String bellText(AppLocalizations l10n, Bell bell) => switch (bell) {
  Bell.bowl => l10n.bellBowl,
  Bell.smallBell => l10n.bellSmallBell,
  Bell.woodBlock => l10n.bellWoodBlock,
};
