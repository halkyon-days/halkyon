// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Enhydra';

  @override
  String get launchProduct => 'Enhydra';

  @override
  String get instanceFirstStartSubtitle =>
      'Wähle die Instanz, auf der deine Praxis liegen soll. Jede betreibt jemand; weitere kannst du später hinzufügen.';

  @override
  String get accountTitle => 'Konto';

  @override
  String get accountDeleteMessage =>
      'Dein Konto wird auf dem Server und auf all deinen Geräten gelöscht, mit jeder gespeicherten Sitzung und jedem Traum. Dies kann nicht rückgängig gemacht werden.';

  @override
  String get aboutTitle => 'Über Enhydra';

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String settingsVersion(String version, String build) {
    return 'Version $version (Build $build)';
  }

  @override
  String get keysMissing =>
      'Dieses Gerät kann nichts speichern: Es hat die Schlüssel deines Kontos nicht. Melde dich mit deinem Passwort oder deiner Wiederherstellungsphrase an, um sie hinzuzufügen.';

  @override
  String get shellTabToday => 'Heute';

  @override
  String get shellTabExplore => 'Entdecken';

  @override
  String get shellTabProfile => 'Profil';

  @override
  String get greetingMorning => 'Guten Morgen';

  @override
  String get greetingAfternoon => 'Guten Tag';

  @override
  String get greetingEvening => 'Guten Abend';

  @override
  String get greetingNight => 'Eine stille Nacht';

  @override
  String get minutesUnit => 'Min.';

  @override
  String minutes(int minutes) {
    return '$minutes Min.';
  }

  @override
  String get todaySitNow => 'Jetzt sitzen';

  @override
  String get todaySitNowHint =>
      'Eine stille Sitzung mit Klängen, so lange du willst.';

  @override
  String get todayPracticeOfDay => 'Übung des Tages';

  @override
  String get todayThisWeek => 'Diese Woche';

  @override
  String streakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tage in Folge',
      one: '1 Tag in Folge',
      zero: 'Noch keine Tage in Folge',
    );
    return '$_temp0';
  }

  @override
  String get favouritesTitle => 'Favoriten';

  @override
  String get favouritesNone =>
      'Noch keine Favoriten. Markiere eine Übung unter Entdecken mit ihrem Herz.';

  @override
  String get recentTitle => 'Zuletzt gesessen';

  @override
  String get recentNone => 'Noch nichts gesessen.';

  @override
  String get silentTimer => 'Stiller Timer';

  @override
  String sittingRow(String date, int minutes) {
    return '$date · $minutes Min.';
  }

  @override
  String get exploreSearch => 'Übungen suchen';

  @override
  String get exploreGoals => 'Was führt dich her?';

  @override
  String get exploreAll => 'Alle';

  @override
  String get exploreNoMatch => 'Keine Übung passt.';

  @override
  String get goalCalm => 'Zur Ruhe kommen';

  @override
  String get goalSleep => 'Schlafen';

  @override
  String get goalFocus => 'Fokus';

  @override
  String get goalBegin => 'Anfangen';

  @override
  String get kindBreathing => 'Atem';

  @override
  String get kindBody => 'Körper';

  @override
  String get kindAwareness => 'Gewahrsein';

  @override
  String get kindKindness => 'Güte';

  @override
  String get kindSleep => 'Schlaf';

  @override
  String get kindPause => 'Pause';

  @override
  String get practiceStart => 'Starten';

  @override
  String get practiceLength => 'Dauer';

  @override
  String get practiceHowItGoes => 'So geht es';

  @override
  String get practiceFavourite => 'Zu den Favoriten';

  @override
  String get practiceUnfavourite => 'Aus den Favoriten entfernen';

  @override
  String get practiceGone =>
      'Diese Übung gibt es in dieser Version der App nicht.';

  @override
  String get practiceBreathCountingTitle => 'Atemzüge zählen';

  @override
  String get practiceBreathCountingSummary =>
      'Zähle jedes Ausatmen von eins bis zehn, dann fang wieder an.';

  @override
  String get practiceBreathCountingCue1 =>
      'Setz dich bequem hin. Lass den Atem von selbst kommen und gehen.';

  @override
  String get practiceBreathCountingCue2 =>
      'Zähle mit jedem Ausatmen: eins, zwei und weiter bis zehn.';

  @override
  String get practiceBreathCountingCue3 =>
      'Verzählt? Bemerke es freundlich und fang wieder bei eins an.';

  @override
  String get practiceBreathCountingCue4 =>
      'Lass das Zählen los. Ruh beim Atem, wie er ist.';

  @override
  String get practiceThreeMinutePauseTitle => 'Drei-Minuten-Pause';

  @override
  String get practiceThreeMinutePauseSummary =>
      'Ein kurzer Halt im Tag: wahrnehmen, sammeln, weiten.';

  @override
  String get practiceThreeMinutePauseCue1 =>
      'Was ist gerade da? Gedanken, Gefühle, Empfindungen.';

  @override
  String get practiceThreeMinutePauseCue2 =>
      'Sammle deine Aufmerksamkeit beim Atem, tief im Bauch.';

  @override
  String get practiceThreeMinutePauseCue3 =>
      'Weite sie auf den ganzen Körper und den Raum um dich.';

  @override
  String get practiceBodyScanTitle => 'Körperreise';

  @override
  String get practiceBodyScanSummary =>
      'Wandere mit der Aufmerksamkeit langsam durch den Körper, von den Füßen aufwärts.';

  @override
  String get practiceBodyScanCue1 =>
      'Leg oder setz dich bequem hin. Spür, wo der Körper den Boden berührt.';

  @override
  String get practiceBodyScanCue2 =>
      'Bring deine Aufmerksamkeit zu den Füßen und Beinen. Nimm einfach wahr.';

  @override
  String get practiceBodyScanCue3 =>
      'Wandere hinauf durch Bauch, Rücken und Brust.';

  @override
  String get practiceBodyScanCue4 =>
      'Spür die Hände, die Arme, die Schultern und den Nacken.';

  @override
  String get practiceBodyScanCue5 =>
      'Das Gesicht und den Kopf. Dann den ganzen Körper auf einmal.';

  @override
  String get practiceOpenAwarenessTitle => 'Offenes Gewahrsein';

  @override
  String get practiceOpenAwarenessSummary =>
      'Lass die Aufmerksamkeit auf nichts Bestimmtem ruhen und alles vorüberziehen.';

  @override
  String get practiceOpenAwarenessCue1 =>
      'Beginne mit ein paar Atemzügen und komm an.';

  @override
  String get practiceOpenAwarenessCue2 =>
      'Lass den Atem los. Nimm Geräusche wahr, wie sie kommen und gehen.';

  @override
  String get practiceOpenAwarenessCue3 =>
      'Auch Gedanken dürfen kommen. Sieh sie auftauchen und gehen.';

  @override
  String get practiceOpenAwarenessCue4 =>
      'Sei einfach gewahr, ohne etwas zu tun.';

  @override
  String get practiceLovingKindnessTitle => 'Gute Wünsche';

  @override
  String get practiceLovingKindnessSummary =>
      'Wünsch dir und anderen Gutes, Kreis um Kreis.';

  @override
  String get practiceLovingKindnessCue1 =>
      'Denk an dich: Möge ich sicher sein, möge es mir leicht sein.';

  @override
  String get practiceLovingKindnessCue2 =>
      'Denk an jemanden, der dir lieb ist: Mögest du sicher sein, möge es dir leicht sein.';

  @override
  String get practiceLovingKindnessCue3 =>
      'Denk an jemanden, den du kaum kennst, und wünsch ihm dasselbe.';

  @override
  String get practiceLovingKindnessCue4 =>
      'Lass die Wünsche zu allen reichen, überall.';

  @override
  String get practiceSettlingForSleepTitle => 'Zur Nacht ankommen';

  @override
  String get practiceSettlingForSleepSummary =>
      'Verlangsame den Atem und lass den Tag los, bevor du schläfst.';

  @override
  String get practiceSettlingForSleepCue1 =>
      'Leg dich hin. Lass dich vom Bett tragen.';

  @override
  String get practiceSettlingForSleepCue2 =>
      'Atme etwas länger aus, als du einatmest.';

  @override
  String get practiceSettlingForSleepCue3 =>
      'Lass die Gedanken des Tages wie Wolken vorüberziehen.';

  @override
  String get practiceSettlingForSleepCue4 =>
      'Es gibt nichts mehr zu tun. Lass den Schlaf kommen, wenn er kommt.';

  @override
  String get timerCue =>
      'Sitz in Stille. Der Klang sagt dir, wann es vorbei ist.';

  @override
  String get sittingPause => 'Pause';

  @override
  String get sittingResume => 'Weiter';

  @override
  String get sittingEnd => 'Beenden';

  @override
  String get sittingPaused => 'Pausiert';

  @override
  String get sittingDoneTitle => 'Gut gesessen';

  @override
  String sittingDoneMessage(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes Minuten gesessen.',
      one: '1 Minute gesessen.',
    );
    return '$_temp0';
  }

  @override
  String get sittingDone => 'Fertig';

  @override
  String get sittingEndTitle => 'Sitzung beenden?';

  @override
  String sittingEndMessage(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Bisher $minutes Minuten gesessen. Bei deinen Sitzungen behalten?',
      one: 'Bisher 1 Minute gesessen. Bei deinen Sitzungen behalten?',
    );
    return '$_temp0';
  }

  @override
  String get sittingKeep => 'Behalten';

  @override
  String get sittingDiscard => 'Verwerfen';

  @override
  String get sittingSitOn => 'Weitersitzen';

  @override
  String get profileTabPractice => 'Praxis';

  @override
  String get figuresMinutes => 'Minuten';

  @override
  String get figuresSittings => 'Sitzungen';

  @override
  String get figuresDays => 'Tage';

  @override
  String get historyTitle => 'Deine Sitzungen';

  @override
  String get sittingDelete => 'Löschen';

  @override
  String get sittingDeleteTitle => 'Diese Sitzung löschen?';

  @override
  String get sittingDeleteMessage =>
      'Sie verschwindet aus deinen Zahlen, auf all deinen Geräten.';

  @override
  String get settingsSitting => 'Sitzen';

  @override
  String get bellTitle => 'Klang';

  @override
  String get bellBowl => 'Klangschale';

  @override
  String get bellSmallBell => 'Kleine Glocke';

  @override
  String get bellWoodBlock => 'Holzblock';

  @override
  String get startBellTitle => 'Klang zu Beginn';

  @override
  String get intervalTitle => 'Klänge dazwischen';

  @override
  String get intervalNone => 'Keine';

  @override
  String intervalEvery(int minutes) {
    return 'Alle $minutes Min.';
  }

  @override
  String get keepScreenOnTitle => 'Bildschirm anlassen';

  @override
  String get keepScreenOnHint => 'Solange eine Sitzung läuft';

  @override
  String get timerLengthTitle => 'Dauer des stillen Timers';

  @override
  String get settingsPractice => 'Praxis';

  @override
  String get showStreakTitle => 'Tage in Folge zeigen';

  @override
  String get showStreakHint => 'Unter Heute und in deinem Profil';

  @override
  String get shellTabJournal => 'Journal';

  @override
  String get journalSearch => 'Träume durchsuchen';

  @override
  String get journalEmptyTitle => 'Dein Traumtagebuch';

  @override
  String get journalEmpty =>
      'Schreib einen Traum gleich nach dem Aufwachen auf, bevor er verblasst. Jeder Eintrag wird auf diesem Gerät versiegelt, bevor er synchronisiert wird: Niemand sonst kann ihn lesen, auch die Instanz nicht.';

  @override
  String get journalNoMatch => 'Kein Traum passt.';

  @override
  String get journalAdd => 'Traum aufschreiben';

  @override
  String get journalFiguresTitle => 'Traumtagebuch';

  @override
  String get figuresDreamsThisMonth => 'Diesen Monat';

  @override
  String get figuresLucid => 'Luzid';

  @override
  String get markLucid => 'Luzid';

  @override
  String get markNightmare => 'Albtraum';

  @override
  String get markRecurring => 'Wiederkehrend';

  @override
  String get moodGlad => 'Froh';

  @override
  String get moodCalm => 'Ruhig';

  @override
  String get moodPuzzled => 'Verwundert';

  @override
  String get moodSad => 'Traurig';

  @override
  String get moodUneasy => 'Unruhig';

  @override
  String get dreamNew => 'Neuer Traum';

  @override
  String get dreamLastNight => 'Letzte Nacht';

  @override
  String dreamNight(String date) {
    return 'Nacht vor dem $date';
  }

  @override
  String get dreamTextHint => 'Was hast du geträumt?';

  @override
  String get dreamTitleLabel => 'Titel (optional)';

  @override
  String get dreamMore => 'Nacht, Titel, Merkmale und mehr';

  @override
  String get dreamNightLabel => 'Nacht';

  @override
  String get dreamMarksLabel => 'Merkmale';

  @override
  String get dreamClarityLabel => 'Klarheit';

  @override
  String get dreamClarityHint => 'Wie klar du dich erinnerst, 1 bis 5';

  @override
  String dreamClarityValue(int clarity) {
    return 'Klarheit $clarity/5';
  }

  @override
  String get dreamMoodLabel => 'Stimmung beim Aufwachen';

  @override
  String get dreamLabelsLabel => 'Schlagwörter';

  @override
  String get dreamLabelsHint => 'Menschen, Orte, Themen';

  @override
  String get dreamLabelAdd => 'Schlagwort hinzufügen';

  @override
  String get dreamSave => 'Speichern';

  @override
  String get dreamEdit => 'Bearbeiten';

  @override
  String get dreamDelete => 'Löschen';

  @override
  String get dreamDeleteTitle => 'Diesen Traum löschen?';

  @override
  String get dreamDeleteMessage =>
      'Er verschwindet auf all deinen Geräten aus deinem Journal.';

  @override
  String get dreamDiscardTitle => 'Diesen Traum verwerfen?';

  @override
  String get dreamDiscardMessage =>
      'Was du geschrieben hast, wird nicht gespeichert.';

  @override
  String get dreamDiscard => 'Verwerfen';

  @override
  String dreamWritten(String date) {
    return 'Geschrieben am $date';
  }

  @override
  String get todayDreamPrompt => 'Schreib den Traum der letzten Nacht auf';

  @override
  String get todayDreamPromptHint =>
      'Bevor er verblasst. Versiegelt auf diesem Gerät.';

  @override
  String get settingsJournal => 'Journal';

  @override
  String get dreamPromptTitle => 'Nach dem Traum der letzten Nacht fragen';

  @override
  String get dreamPromptHint =>
      'Unter Heute, von 4 bis 12 Uhr, bis du einen aufschreibst';

  @override
  String get dreamDictate => 'Diktieren';

  @override
  String get dreamStopDictating => 'Diktat beenden';

  @override
  String get dreamListening => 'Ich höre zu …';

  @override
  String get dreamSpeechUnavailable =>
      'Dieses Gerät kann gerade nicht zuhören. Darf die App das Mikrofon nutzen?';

  @override
  String get todayDreamSpeak => 'Erzählen';

  @override
  String exploreLibrary(String server) {
    return 'Von $server';
  }

  @override
  String get libraryCourses => 'Kurse';

  @override
  String get libraryCourse => 'Kurs';

  @override
  String get libraryCategoryMeditation => 'Meditation';

  @override
  String get libraryCategorySleepStory => 'Einschlafgeschichten';

  @override
  String get libraryCategorySound => 'Klänge';

  @override
  String get libraryCategoryMovement => 'Bewegung';

  @override
  String get libraryCategoryAutogenicTraining => 'Autogenes Training';

  @override
  String get libraryCategoryProgressiveMuscleRelaxation =>
      'Progressive Muskelentspannung';

  @override
  String get libraryCategoryRoutine => 'Routinen';

  @override
  String get libraryCategoryDreamJourney => 'Traumreisen';

  @override
  String get libraryCategoryKnowledge => 'Wissen';

  @override
  String get libraryCategoryMorningStory => 'Morgengeschichten';

  @override
  String get libraryCategoryOther => 'Anderes';

  @override
  String libraryLessons(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Lektionen',
      one: '1 Lektion',
    );
    return '$_temp0';
  }

  @override
  String libraryLessonsDone(int done, int count) {
    return '$done von $count erledigt';
  }

  @override
  String get libraryLessonDone => 'Erledigt';

  @override
  String libraryWith(String speaker) {
    return 'Mit $speaker';
  }

  @override
  String get libraryPlay => 'Abspielen';

  @override
  String get libraryPause => 'Pause';

  @override
  String get libraryResume => 'Weiter';

  @override
  String get libraryStop => 'Beenden';

  @override
  String get libraryRecording => 'Aufnahme';

  @override
  String get libraryKeep => 'Auf dem Gerät behalten';

  @override
  String get libraryKeeping => 'Wird geladen …';

  @override
  String get libraryKept => 'Auf dem Gerät';

  @override
  String get libraryRemove => 'Vom Gerät entfernen';

  @override
  String get libraryKeepFailed =>
      'Das ließ sich nicht laden. Versuch es wieder, wenn du online bist.';

  @override
  String get libraryPlayFailed =>
      'Das lässt sich gerade nicht abspielen. Bist du online?';

  @override
  String get librarySitWithSound => 'Mit diesem Klang still sitzen';

  @override
  String get libraryCredit => 'Nachweis';

  @override
  String get libraryLicence => 'Lizenz';

  @override
  String get libraryCredits => 'Nachweise der Bibliothek';

  @override
  String libraryCreditsIntro(String server) {
    return 'Was die Bibliothek von $server bietet, wem es jeweils zu verdanken ist und unter welcher Lizenz.';
  }

  @override
  String get libraryGone => 'Das ist nicht mehr in der Bibliothek.';

  @override
  String get libraryFromLibrary => 'Aus der Bibliothek';

  @override
  String get exploreSpokenLanguage => 'Gesprochene Sprache';

  @override
  String get languageEnglish => 'Englisch';

  @override
  String get languageGerman => 'Deutsch';

  @override
  String librarySpokenIn(String language) {
    return 'Gesprochen auf $language';
  }

  @override
  String get archiveExport => 'Alles exportieren';

  @override
  String get archiveExportHint =>
      'Deine Einstellungen, Sitzungen, Träume und erledigten Lektionen in einer Datei, um sie wieder zu importieren: eine Sicherung oder ein Umzug zu einem anderen Konto';

  @override
  String get archiveImport => 'Importieren';

  @override
  String get archiveImportHint =>
      'Aus einer in Enhydra exportierten Datei: was du noch nicht hast, neben dem, was du hast';

  @override
  String get archiveFileType => 'Enhydra-Export';

  @override
  String get archiveExporting => 'Wird exportiert …';

  @override
  String get archiveImporting => 'Wird importiert …';

  @override
  String get archiveExported => 'Alles exportiert.';

  @override
  String archiveExportLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Einträge wurden ausgelassen, da sie sich auf diesem Gerät nicht lesen lassen.',
      one: '1 Eintrag wurde ausgelassen, da er sich auf diesem Gerät nicht lesen lässt.',
    );
    return '$_temp0';
  }

  @override
  String get archiveExportFailed =>
      'Deine Daten konnten nicht exportiert werden.';

  @override
  String archiveImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einträge importiert.',
      one: '1 Eintrag importiert.',
      zero: 'Nichts Neues: Alles aus dieser Datei ist schon hier.',
    );
    return '$_temp0';
  }

  @override
  String get archiveImportNotAnArchive =>
      'Diese Datei ist kein Export aus Enhydra.';

  @override
  String get archiveImportUnreadable =>
      'Diese Datei wurde von einer neueren Enhydra-Version exportiert oder ist beschädigt. Nichts wurde importiert.';

  @override
  String get archiveImportFailed =>
      'Die Datei konnte nicht ganz importiert werden. Importiere sie noch einmal, um den Rest zu übernehmen.';
}
