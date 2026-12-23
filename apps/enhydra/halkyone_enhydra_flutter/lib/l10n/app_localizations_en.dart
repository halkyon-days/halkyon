// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Enhydra';

  @override
  String get launchProduct => 'Enhydra';

  @override
  String get instanceFirstStartSubtitle =>
      'Choose the instance to keep your practice on. Someone runs each one; you can add others later.';

  @override
  String get accountTitle => 'Account';

  @override
  String get accountDeleteMessage =>
      'Your account is deleted on the server and on all your devices, with every sitting and dream kept. This can\'t be undone.';

  @override
  String get aboutTitle => 'About Enhydra';

  @override
  String get settingsTitle => 'Settings';

  @override
  String settingsVersion(String version, String build) {
    return 'Version $version (build $build)';
  }

  @override
  String get keysMissing =>
      'This device can\'t save: it doesn\'t hold your account\'s keys. Sign in with your password or recovery phrase to add them.';

  @override
  String get shellTabToday => 'Today';

  @override
  String get shellTabExplore => 'Explore';

  @override
  String get shellTabProfile => 'Profile';

  @override
  String get greetingMorning => 'Good morning';

  @override
  String get greetingAfternoon => 'Good afternoon';

  @override
  String get greetingEvening => 'Good evening';

  @override
  String get greetingNight => 'A quiet night';

  @override
  String get minutesUnit => 'min';

  @override
  String minutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get todaySitNow => 'Sit now';

  @override
  String get todaySitNowHint =>
      'A silent sitting with bells, as long as you choose.';

  @override
  String get todayPracticeOfDay => 'Practice of the day';

  @override
  String get todayThisWeek => 'This week';

  @override
  String streakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days in a row',
      one: '1 day in a row',
      zero: 'No days in a row yet',
    );
    return '$_temp0';
  }

  @override
  String get favouritesTitle => 'Favourites';

  @override
  String get favouritesNone =>
      'No favourites yet. Mark a practice with its heart in Explore.';

  @override
  String get recentTitle => 'Recently sat';

  @override
  String get recentNone => 'Nothing sat yet.';

  @override
  String get silentTimer => 'Silent timer';

  @override
  String sittingRow(String date, int minutes) {
    return '$date · $minutes min';
  }

  @override
  String get exploreSearch => 'Search practices';

  @override
  String get exploreGoals => 'What brings you here?';

  @override
  String get exploreAll => 'All';

  @override
  String get exploreNoMatch => 'No practice matches.';

  @override
  String get goalCalm => 'Calm down';

  @override
  String get goalSleep => 'Sleep';

  @override
  String get goalFocus => 'Focus';

  @override
  String get goalBegin => 'Begin';

  @override
  String get kindBreathing => 'Breathing';

  @override
  String get kindBody => 'Body';

  @override
  String get kindAwareness => 'Awareness';

  @override
  String get kindKindness => 'Kindness';

  @override
  String get kindSleep => 'Sleep';

  @override
  String get kindPause => 'Pause';

  @override
  String get practiceStart => 'Start';

  @override
  String get practiceLength => 'Length';

  @override
  String get practiceHowItGoes => 'How it goes';

  @override
  String get practiceFavourite => 'Add to favourites';

  @override
  String get practiceUnfavourite => 'Remove from favourites';

  @override
  String get practiceGone => 'This practice isn\'t in this version of the app.';

  @override
  String get practiceBreathCountingTitle => 'Counting breaths';

  @override
  String get practiceBreathCountingSummary =>
      'Count each out-breath from one to ten, then begin again.';

  @override
  String get practiceBreathCountingCue1 =>
      'Sit comfortably. Let the breath come and go by itself.';

  @override
  String get practiceBreathCountingCue2 =>
      'With each out-breath, count: one, two, and on up to ten.';

  @override
  String get practiceBreathCountingCue3 =>
      'Lost count? Notice it kindly and begin again at one.';

  @override
  String get practiceBreathCountingCue4 =>
      'Let the counting go. Rest with the breath as it is.';

  @override
  String get practiceThreeMinutePauseTitle => 'Three-minute pause';

  @override
  String get practiceThreeMinutePauseSummary =>
      'A short stop in the day: notice, gather, widen.';

  @override
  String get practiceThreeMinutePauseCue1 =>
      'What is here right now? Thoughts, feelings, sensations.';

  @override
  String get practiceThreeMinutePauseCue2 =>
      'Gather your attention on the breath, low in the belly.';

  @override
  String get practiceThreeMinutePauseCue3 =>
      'Widen it to the whole body, and to the room around you.';

  @override
  String get practiceBodyScanTitle => 'Body scan';

  @override
  String get practiceBodyScanSummary =>
      'Move your attention slowly through the body, from the feet up.';

  @override
  String get practiceBodyScanCue1 =>
      'Lie or sit comfortably. Feel where the body meets the ground.';

  @override
  String get practiceBodyScanCue2 =>
      'Bring your attention to your feet and legs. Just notice.';

  @override
  String get practiceBodyScanCue3 =>
      'Move up through the belly, the back and the chest.';

  @override
  String get practiceBodyScanCue4 =>
      'Notice the hands, the arms, the shoulders and the neck.';

  @override
  String get practiceBodyScanCue5 =>
      'The face and the head. Then feel the whole body at once.';

  @override
  String get practiceOpenAwarenessTitle => 'Open awareness';

  @override
  String get practiceOpenAwarenessSummary =>
      'Rest your attention on nothing in particular, and let whatever comes pass.';

  @override
  String get practiceOpenAwarenessCue1 =>
      'Begin with a few breaths, settling in.';

  @override
  String get practiceOpenAwarenessCue2 =>
      'Let the breath go. Notice sounds as they come and go.';

  @override
  String get practiceOpenAwarenessCue3 =>
      'Thoughts may come too. See them arrive, and leave.';

  @override
  String get practiceOpenAwarenessCue4 =>
      'Simply be aware, with nothing to do.';

  @override
  String get practiceLovingKindnessTitle => 'Kind wishes';

  @override
  String get practiceLovingKindnessSummary =>
      'Wish yourself and others well, one circle after the other.';

  @override
  String get practiceLovingKindnessCue1 =>
      'Think of yourself: may I be safe, may I be at ease.';

  @override
  String get practiceLovingKindnessCue2 =>
      'Think of someone dear to you: may you be safe, may you be at ease.';

  @override
  String get practiceLovingKindnessCue3 =>
      'Think of someone you hardly know, and wish them the same.';

  @override
  String get practiceLovingKindnessCue4 =>
      'Let the wishes spread to everyone, everywhere.';

  @override
  String get practiceSettlingForSleepTitle => 'Settling for sleep';

  @override
  String get practiceSettlingForSleepSummary =>
      'Slow the breath and let the day go before you sleep.';

  @override
  String get practiceSettlingForSleepCue1 =>
      'Lie down. Let the bed carry your weight.';

  @override
  String get practiceSettlingForSleepCue2 =>
      'Breathe out a little longer than you breathe in.';

  @override
  String get practiceSettlingForSleepCue3 =>
      'Let the day\'s thoughts drift past like clouds.';

  @override
  String get practiceSettlingForSleepCue4 =>
      'Nothing more to do. Let sleep come when it comes.';

  @override
  String get timerCue => 'Sit in silence. The bell tells you when it is over.';

  @override
  String get sittingPause => 'Pause';

  @override
  String get sittingResume => 'Resume';

  @override
  String get sittingEnd => 'End';

  @override
  String get sittingPaused => 'Paused';

  @override
  String get sittingDoneTitle => 'Well sat';

  @override
  String sittingDoneMessage(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes sat.',
      one: '1 minute sat.',
    );
    return '$_temp0';
  }

  @override
  String get sittingDone => 'Done';

  @override
  String get sittingEndTitle => 'End the sitting?';

  @override
  String sittingEndMessage(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes sat so far. Keep them among your sittings?',
      one: '1 minute sat so far. Keep it among your sittings?',
    );
    return '$_temp0';
  }

  @override
  String get sittingKeep => 'Keep';

  @override
  String get sittingDiscard => 'Discard';

  @override
  String get sittingSitOn => 'Sit on';

  @override
  String get profileTabPractice => 'Practice';

  @override
  String get figuresMinutes => 'Minutes';

  @override
  String get figuresSittings => 'Sittings';

  @override
  String get figuresDays => 'Days';

  @override
  String get historyTitle => 'Your sittings';

  @override
  String get sittingDelete => 'Delete';

  @override
  String get sittingDeleteTitle => 'Delete this sitting?';

  @override
  String get sittingDeleteMessage =>
      'It goes from your figures on all your devices.';

  @override
  String get settingsSitting => 'Sitting';

  @override
  String get bellTitle => 'Bell';

  @override
  String get bellBowl => 'Singing bowl';

  @override
  String get bellSmallBell => 'Small bell';

  @override
  String get bellWoodBlock => 'Wooden block';

  @override
  String get startBellTitle => 'Bell at the start';

  @override
  String get intervalTitle => 'Bells between';

  @override
  String get intervalNone => 'None';

  @override
  String intervalEvery(int minutes) {
    return 'Every $minutes min';
  }

  @override
  String get keepScreenOnTitle => 'Keep the screen on';

  @override
  String get keepScreenOnHint => 'While a sitting runs';

  @override
  String get timerLengthTitle => 'Silent timer\'s length';

  @override
  String get settingsPractice => 'Practice';

  @override
  String get showStreakTitle => 'Show the days in a row';

  @override
  String get showStreakHint => 'On Today and in your Profile';

  @override
  String get shellTabJournal => 'Journal';

  @override
  String get journalSearch => 'Search dreams';

  @override
  String get journalEmptyTitle => 'Your dream journal';

  @override
  String get journalEmpty =>
      'Write down a dream as soon as you wake, before it fades. Every entry is sealed on this device before it syncs: nobody else can read it, not even the instance.';

  @override
  String get journalNoMatch => 'No dream matches.';

  @override
  String get journalAdd => 'Write down a dream';

  @override
  String get journalFiguresTitle => 'Dream journal';

  @override
  String get figuresDreamsThisMonth => 'This month';

  @override
  String get figuresLucid => 'Lucid';

  @override
  String get markLucid => 'Lucid';

  @override
  String get markNightmare => 'Nightmare';

  @override
  String get markRecurring => 'Recurring';

  @override
  String get moodGlad => 'Glad';

  @override
  String get moodCalm => 'Calm';

  @override
  String get moodPuzzled => 'Puzzled';

  @override
  String get moodSad => 'Sad';

  @override
  String get moodUneasy => 'Uneasy';

  @override
  String get dreamNew => 'New dream';

  @override
  String get dreamLastNight => 'Last night';

  @override
  String dreamNight(String date) {
    return 'Night before $date';
  }

  @override
  String get dreamTextHint => 'What did you dream?';

  @override
  String get dreamTitleLabel => 'Title (optional)';

  @override
  String get dreamMore => 'Night, title, marks and more';

  @override
  String get dreamNightLabel => 'Night';

  @override
  String get dreamMarksLabel => 'Marks';

  @override
  String get dreamClarityLabel => 'Clarity';

  @override
  String get dreamClarityHint => 'How clearly you remember it, 1 to 5';

  @override
  String dreamClarityValue(int clarity) {
    return 'Clarity $clarity/5';
  }

  @override
  String get dreamMoodLabel => 'Mood on waking';

  @override
  String get dreamLabelsLabel => 'Labels';

  @override
  String get dreamLabelsHint => 'People, places, themes';

  @override
  String get dreamLabelAdd => 'Add label';

  @override
  String get dreamSave => 'Save';

  @override
  String get dreamEdit => 'Edit';

  @override
  String get dreamDelete => 'Delete';

  @override
  String get dreamDeleteTitle => 'Delete this dream?';

  @override
  String get dreamDeleteMessage =>
      'It goes from your journal on all your devices.';

  @override
  String get dreamDiscardTitle => 'Discard this dream?';

  @override
  String get dreamDiscardMessage => 'What you wrote isn\'t saved.';

  @override
  String get dreamDiscard => 'Discard';

  @override
  String dreamWritten(String date) {
    return 'Written $date';
  }

  @override
  String get todayDreamPrompt => 'Write down last night\'s dream';

  @override
  String get todayDreamPromptHint => 'Before it fades. Sealed on this device.';

  @override
  String get settingsJournal => 'Journal';

  @override
  String get dreamPromptTitle => 'Ask for last night\'s dream';

  @override
  String get dreamPromptHint =>
      'On Today, from 4 to 12 o\'clock, until you write one';

  @override
  String get dreamDictate => 'Dictate';

  @override
  String get dreamStopDictating => 'Stop dictating';

  @override
  String get dreamListening => 'Listening…';

  @override
  String get dreamSpeechUnavailable =>
      'This device can\'t listen now. Does the app have the microphone\'s permission?';

  @override
  String get todayDreamSpeak => 'Speak it';

  @override
  String exploreLibrary(String server) {
    return 'From $server';
  }

  @override
  String get libraryCourses => 'Courses';

  @override
  String get libraryCourse => 'Course';

  @override
  String get libraryCategoryMeditation => 'Meditation';

  @override
  String get libraryCategorySleepStory => 'Sleep stories';

  @override
  String get libraryCategorySound => 'Sounds';

  @override
  String get libraryCategoryMovement => 'Movement';

  @override
  String get libraryCategoryAutogenicTraining => 'Autogenic training';

  @override
  String get libraryCategoryProgressiveMuscleRelaxation =>
      'Progressive muscle relaxation';

  @override
  String get libraryCategoryRoutine => 'Routines';

  @override
  String get libraryCategoryDreamJourney => 'Dream journeys';

  @override
  String get libraryCategoryKnowledge => 'Knowledge';

  @override
  String get libraryCategoryMorningStory => 'Morning stories';

  @override
  String get libraryCategoryOther => 'Other';

  @override
  String libraryLessons(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lessons',
      one: '1 lesson',
    );
    return '$_temp0';
  }

  @override
  String libraryLessonsDone(int done, int count) {
    return '$done of $count done';
  }

  @override
  String get libraryLessonDone => 'Done';

  @override
  String libraryWith(String speaker) {
    return 'With $speaker';
  }

  @override
  String get libraryPlay => 'Play';

  @override
  String get libraryPause => 'Pause';

  @override
  String get libraryResume => 'Resume';

  @override
  String get libraryStop => 'Stop';

  @override
  String get libraryRecording => 'Recording';

  @override
  String get libraryKeep => 'Keep on this device';

  @override
  String get libraryKeeping => 'Fetching…';

  @override
  String get libraryKept => 'On this device';

  @override
  String get libraryRemove => 'Remove from this device';

  @override
  String get libraryKeepFailed =>
      'It couldn\'t be fetched. Try again when you\'re online.';

  @override
  String get libraryPlayFailed => 'It can\'t be played now. Are you online?';

  @override
  String get librarySitWithSound => 'Sit in silence with this sound';

  @override
  String get libraryCredit => 'Credit';

  @override
  String get libraryLicence => 'Licence';

  @override
  String get libraryCredits => 'Library credits';

  @override
  String libraryCreditsIntro(String server) {
    return 'What the library of $server offers, whom each is credited to and under which licence.';
  }

  @override
  String get libraryGone => 'This isn\'t in the library any more.';

  @override
  String get libraryFromLibrary => 'From the library';

  @override
  String get exploreSpokenLanguage => 'Spoken language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageGerman => 'German';

  @override
  String librarySpokenIn(String language) {
    return 'Spoken in $language';
  }

  @override
  String get archiveExport => 'Export everything';

  @override
  String get archiveExportHint =>
      'Your settings, sittings, dreams and lessons done in one file, to import again: a backup, or a move to another account';

  @override
  String get archiveImport => 'Import';

  @override
  String get archiveImportHint =>
      'From a file exported in Enhydra: what you don\'t have yet, beside what you have';

  @override
  String get archiveFileType => 'Enhydra export';

  @override
  String get archiveExporting => 'Exporting…';

  @override
  String get archiveImporting => 'Importing…';

  @override
  String get archiveExported => 'Everything exported.';

  @override
  String archiveExportLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count entries were left out, as they can\'t be read on this device.',
      one: '1 entry was left out, as it can\'t be read on this device.',
    );
    return '$_temp0';
  }

  @override
  String get archiveExportFailed => 'Your data couldn\'t be exported.';

  @override
  String archiveImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count entries imported.',
      one: '1 entry imported.',
      zero: 'Nothing new: everything in this file is here already.',
    );
    return '$_temp0';
  }

  @override
  String get archiveImportNotAnArchive =>
      'This file isn\'t an export from Enhydra.';

  @override
  String get archiveImportUnreadable =>
      'This file was exported by a newer version of Enhydra, or it is damaged. Nothing was imported.';

  @override
  String get archiveImportFailed =>
      'The file couldn\'t be imported whole. Import it again to take the rest.';
}

/// The translations for English, as used in the United Kingdom (`en_GB`).
class AppLocalizationsEnGb extends AppLocalizationsEn {
  AppLocalizationsEnGb() : super('en_GB');
}

/// The translations for English, as used in the United States (`en_US`).
class AppLocalizationsEnUs extends AppLocalizationsEn {
  AppLocalizationsEnUs() : super('en_US');
}
