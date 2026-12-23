// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Halkyon';

  @override
  String get launchProduct => 'Halkyon';

  @override
  String get shellTabHome => 'Startseite';

  @override
  String get shellTabLibrary => 'Bibliothek';

  @override
  String get shellTabExplore => 'Entdecken';

  @override
  String get shellTabProfile => 'Profil';

  @override
  String get homeTitle => 'Startseite';

  @override
  String get libraryTitle => 'Bibliothek';

  @override
  String get libraryCreate => 'Erstellen';

  @override
  String get libraryCreateStudysetTile => 'Lernset';

  @override
  String get libraryCreateCourseTile => 'Kurs';

  @override
  String get libraryEmpty => 'Noch keine Lernsets';

  @override
  String libraryOnItsWay(String instance) {
    return 'Deine Bibliothek wird von $instance geladen …';
  }

  @override
  String get libraryUnreadable =>
      'Deine Lernsets konnten nicht gelesen werden.';

  @override
  String get libraryArchivedSection => 'Archiviert';

  @override
  String get librarySearchTooltip => 'Suchen';

  @override
  String get librarySearchHint => 'Lernsets durchsuchen';

  @override
  String get libraryToStudy => 'Zu lernen';

  @override
  String get libraryToStudyClear => 'Alles zeigen';

  @override
  String get libraryToStudyNone => 'Gerade gibt es nichts zu lernen';

  @override
  String get libraryPullToStudy => 'Ziehen für das, was zu lernen ist';

  @override
  String get libraryReleaseToStudy => 'Loslassen für das, was zu lernen ist';

  @override
  String get libraryPullForEverything => 'Ziehen, um alles zu zeigen';

  @override
  String get libraryReleaseForEverything => 'Loslassen, um alles zu zeigen';

  @override
  String get librarySearchNoMatches =>
      'Keine Lernsets für deine Suche gefunden';

  @override
  String get libraryStudysetArchived => 'Lernset archiviert';

  @override
  String get libraryStudysetUnarchived => 'Lernset aus dem Archiv geholt';

  @override
  String get libraryStudysetDeleted => 'In „Zuletzt gelöscht“ verschoben';

  @override
  String get libraryDeletedSection => 'Zuletzt gelöscht';

  @override
  String get libraryDeletedNote =>
      'Gelöschte Lernsets werden samt allem, was darin ist, 14 Tage aufbewahrt. Danach werden sie endgültig gelöscht.';

  @override
  String libraryDeletedDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Noch $days Tage',
      one: 'Noch 1 Tag',
      zero: 'Bald endgültig gelöscht',
    );
    return '$_temp0';
  }

  @override
  String get libraryRestore => 'Wiederherstellen';

  @override
  String get libraryDeleteNow => 'Jetzt löschen';

  @override
  String get libraryStudysetRestored => 'Lernset wiederhergestellt';

  @override
  String get libraryDeleteForGoodTitle => 'Endgültig löschen?';

  @override
  String libraryDeleteForGoodMessage(String title) {
    return '„$title“ wird samt allem, was darin ist, und allen zugehörigen Karten auf all deinen Geräten gelöscht. Das lässt sich nicht rückgängig machen.';
  }

  @override
  String get libraryDeleteForGoodConfirm => 'Endgültig löschen';

  @override
  String libraryDeleteForGoodFailed(String title) {
    return '„$title“ ließ sich nicht löschen. Es ist wieder unter „Zuletzt gelöscht“.';
  }

  @override
  String get studysetSheetCreateTitle => 'Lernset erstellen';

  @override
  String get studysetSheetEditTitle => 'Lernset bearbeiten';

  @override
  String get studysetSheetCreate => 'Erstellen';

  @override
  String get studysetSheetSave => 'Speichern';

  @override
  String get studysetSheetTitleLabel => 'Titel';

  @override
  String get studysetSheetSecondaryLabel => 'Zweittitel';

  @override
  String get studysetSheetSecondaryHelper =>
      'Wird als kleines Label über dem Titel auf Karten und im Kopf des Lernsets angezeigt. Pfade nutzen es, um Stufen zu kennzeichnen (Challenge, Meilenstein, Lektion).';

  @override
  String get studysetSheetColor => 'Farbe';

  @override
  String get studysetSheetDiscardTitle => 'Änderungen verwerfen?';

  @override
  String get studysetSheetDiscardMessage =>
      'Du hast ungespeicherte Änderungen an diesem Lernset. Verwerfen und das Formular schließen?';

  @override
  String get studysetSheetDiscardConfirm => 'Verwerfen';

  @override
  String studysetCountFlashcards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karteikarten',
      one: '1 Karteikarte',
    );
    return '$_temp0';
  }

  @override
  String studysetCountNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Notizen',
      one: '1 Notiz',
    );
    return '$_temp0';
  }

  @override
  String studysetCountFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien',
      one: '1 Datei',
    );
    return '$_temp0';
  }

  @override
  String get libraryRefresh => 'Aktualisieren';

  @override
  String get libraryOptions => 'Optionen der Bibliothek';

  @override
  String get librarySelect => 'Lernsets auswählen';

  @override
  String librarySelected(int count) {
    return '$count ausgewählt';
  }

  @override
  String get librarySelectAll => 'Alle angezeigten auswählen';

  @override
  String get librarySelectEnd => 'Auswahl beenden';

  @override
  String get librarySelectDelete => 'Ausgewählte löschen';

  @override
  String libraryDeleteSeveralTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Lernsets löschen?',
      one: '1 Lernset löschen?',
    );
    return '$_temp0';
  }

  @override
  String get libraryDeleteSeveralNone => 'Nichts zu löschen';

  @override
  String libraryDeleteSeveralNotEmpty(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count davon sind nicht leer. Sie stehen in ihrer Liste zuerst, mit ihrem Inhalt.',
      one: '1 davon ist nicht leer. Es steht in seiner Liste zuerst, mit seinem Inhalt.',
    );
    return '$_temp0';
  }

  @override
  String libraryDeleteSeveralForEveryone(int count) {
    return 'Für alle endgültig gelöscht ($count)';
  }

  @override
  String get libraryDeleteSeveralForEveryoneNote =>
      'Diese teilst du, mit Menschen oder mit einem Agenten. Sie verschwinden sofort aus der Bibliothek jedes Mitglieds, mit allem darin und dem Fortschritt aller. Das lässt sich nicht rückgängig machen.';

  @override
  String libraryDeleteSeveralRecoverable(int count) {
    return 'In „Zuletzt gelöscht“ verschoben ($count)';
  }

  @override
  String libraryDeleteSeveralNotYours(int count) {
    return 'Nicht deine ($count)';
  }

  @override
  String get libraryDeleteSeveralNotYoursNote =>
      'Diese gehören jemand anderem und bleiben deshalb. Verlassen kannst du sie einzeln über „Teilen“.';

  @override
  String libraryDeleteSeveralTopics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Themen',
      one: '1 Thema',
    );
    return '$_temp0';
  }

  @override
  String libraryDeleteSeveralPractice(int count) {
    return '$count zum Üben';
  }

  @override
  String get libraryDeleteSeveralCancel => 'Abbrechen';

  @override
  String get libraryDeleteSeveralUnread =>
      'Der Inhalt der Lernsets ließ sich nicht prüfen, deshalb wurde nichts gelöscht. Versuch es noch einmal.';

  @override
  String libraryDeletedSeveral(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Lernsets in „Zuletzt gelöscht“ verschoben',
      one: '1 Lernset in „Zuletzt gelöscht“ verschoben',
    );
    return '$_temp0';
  }

  @override
  String libraryDeletedSeveralForEveryone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Lernsets gelöscht',
      one: '1 Lernset gelöscht',
    );
    return '$_temp0';
  }

  @override
  String libraryDeleteSeveralFailed(int count, String titles) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Lernsets ließen sich nicht löschen: $titles',
      one: '1 Lernset ließ sich nicht löschen: $titles',
    );
    return '$_temp0';
  }

  @override
  String get libraryAbout => 'Über die Bibliothek';

  @override
  String get libraryAbout1Title => 'Lernsets';

  @override
  String get libraryAbout1 =>
      'Alles, was du lernst, steckt in Lernsets: Lernpfade, Karteikarten, Notizen und Dateien. Ein Lernset kann Themen enthalten, eigene Lernsets darin, so tief du willst, und lernst du es, lernst du alles darin mit.';

  @override
  String get libraryAbout2Title => 'Regale';

  @override
  String get libraryAbout2 =>
      'Deine Favoriten kommen zuerst, dann, was du in der letzten Woche, im letzten Monat und davor gelernt oder geändert hast. Kurse stehen zwischen deinen Lernsets. Grenze die Regale auf Lernsets oder Kurse ein, auf ein Fach oder darauf, wessen Lernsets es sind, oder zieh von oben herunter, um nur zu sehen, was gerade zu lernen ist.';

  @override
  String get libraryAbout3Title => 'Privat';

  @override
  String get libraryAbout3 =>
      'Jedes Lernset ist privat: auf deinen Geräten verschlüsselt und nur von dir gelesen, bis du es mit anderen teilst. Archivierte Lernsets warten am Ende, gelöschte 14 Tage lang unter Zuletzt gelöscht.';

  @override
  String get libraryImport => 'Importieren';

  @override
  String get libraryMissingFiles => 'Fehlende Dateien ergänzen';

  @override
  String get libraryMissingFilesHint =>
      'Die Dateien, die diesem Gerät fehlen, aus einem Halkyon-Archiv';

  @override
  String libraryMissingFilesAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fehlende Dateien ergänzt.',
      one: '1 fehlende Datei ergänzt.',
      zero: 'Das Archiv enthält keine der hier fehlenden Dateien.',
    );
    return '$_temp0';
  }

  @override
  String get libraryImportAnkiHint =>
      'Wird ein eigenes Lernset, aus einer .apkg- oder .colpkg-Datei';

  @override
  String get libraryImportArchive => 'Halkyon-Archiv';

  @override
  String get libraryImportArchiveHint =>
      'Ein Lernset mit allem darin und seinem Fortschritt, aus einer .zip-Datei';

  @override
  String get archiveFileType => 'Halkyon-Archiv';

  @override
  String get archiveImportTitle => 'Archiv importieren';

  @override
  String get archiveImportReading => 'Das Archiv wird gelesen …';

  @override
  String archiveImportHolds(String title) {
    return '„$title“ enthält:';
  }

  @override
  String archiveCountStudysets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Lernsets',
      one: '1 Lernset',
    );
    return '$_temp0';
  }

  @override
  String archiveCountReviews(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Wiederholungen',
      one: '1 Wiederholung',
    );
    return '$_temp0';
  }

  @override
  String get archiveImportConfirm => 'Importieren';

  @override
  String archiveImported(String cards, String reviews) {
    return 'Importiert: $cards und $reviews.';
  }

  @override
  String archiveImportMissingEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Wörter fehlen',
      one: '1 Wort fehlt',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'blieben',
      one: 'blieb',
    );
    return '$_temp0 im Wörterbuch dieser Instanz und $_temp1 draußen.';
  }

  @override
  String archiveImportCardsThere(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karteikarten waren',
      one: '1 Karteikarte war',
    );
    String _temp1 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'blieben, wie sie sind',
      one: 'blieb, wie sie ist',
    );
    return '$_temp0 schon da und $_temp1.';
  }

  @override
  String get archiveNotAnArchive => 'Diese Datei ist kein Halkyon-Archiv.';

  @override
  String get archiveNewerFormat =>
      'Dieses Archiv stammt aus einer neueren Version der App. Aktualisiere die App, um es zu importieren.';

  @override
  String get archiveUnreadable => 'Dieses Archiv lässt sich nicht lesen.';

  @override
  String get archiveImportBrokeOff =>
      'Der Import brach ab. Prüfe die Verbindung und versuche es noch einmal.';

  @override
  String archiveImportLibraryHolds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Lernsets',
      one: '1 Lernset',
    );
    return 'Eine Bibliothek mit $_temp0, darin:';
  }

  @override
  String archiveImportLibraryAt(int at, int total, String title) {
    return 'Lernset $at von $total: $title';
  }

  @override
  String archiveImportedLibrary(
    String studysets,
    String cards,
    String reviews,
  ) {
    return 'Importiert: $studysets mit $cards und $reviews.';
  }

  @override
  String archiveImportKeptBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zuvor importierte Lernsets bleiben.',
      one: '1 zuvor importiertes Lernset bleibt.',
    );
    return '$_temp0';
  }

  @override
  String importAbortedKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zuvor importierte Lernsets bleiben.',
      one: '1 zuvor importiertes Lernset bleibt.',
    );
    return 'Import abgebrochen: $_temp0';
  }

  @override
  String get settingsBackup => 'Sicherung';

  @override
  String get libraryExportTitle => 'Bibliothek exportieren';

  @override
  String get settingsExportLibrarySubtitle =>
      'Alle Lernsets als ein Archiv, um sie wieder zu importieren: eine Sicherung oder ein Umzug zu einem anderen Konto oder einer anderen Instanz.';

  @override
  String get libraryExportExplained =>
      'Jedes Lernset deiner Bibliothek, auch archivierte, kommt in ein Archiv. Importieren › Halkyon-Archiv in der Bibliothek holt es zurück.';

  @override
  String libraryExported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Lernsets',
      one: '1 Lernset',
    );
    return '$_temp0 als ein Archiv exportiert (.zip).';
  }

  @override
  String libraryExportLeftOut(int count, String titles) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Lernsets wurden ausgelassen, da Dateien, die sie brauchen, nicht auf diesem Gerät sind:',
      one: '1 Lernset wurde ausgelassen, da Dateien, die es braucht, nicht auf diesem Gerät sind:',
    );
    return '$_temp0 $titles. Verbinde dich mit dem Internet und exportiere jedes einzeln.';
  }

  @override
  String get libraryRetry => 'Erneut versuchen';

  @override
  String get studysetNoContent => 'Noch kein Inhalt';

  @override
  String get studysetEmpty => 'Leer';

  @override
  String get studysetActionReview => 'Wiederholen';

  @override
  String get studysetActionStudy => 'Lernen';

  @override
  String get studysetActionAdd => 'Inhalt hinzufügen';

  @override
  String get studysetArchived => 'Archiviert';

  @override
  String get studysetFavorite => 'Zu Favoriten hinzufügen';

  @override
  String get studysetUnfavorite => 'Aus Favoriten entfernen';

  @override
  String get hintReadingsMenu => 'Lesungen zu Hinweisen hinzufügen';

  @override
  String get hintReadingsTitle => 'Lesungen zu Hinweisen hinzufügen';

  @override
  String get hintReadingsExplanation =>
      'Hinweise ohne Lesungen bekommen sie über ihr Japanisch oder Chinesisch: Furigana oder Pinyin. Ein Satz aus Tatoeba bekommt die Lesungen, die Tatoeba umschrieben hat; jeder andere die Lesungen der Wörter aus dem Wörterbuch, die falsch sein können, darum werden alle als nicht geprüft markiert. Sätze werden im Wörterbuch auf diesem Gerät nachgeschlagen, sodass ihr Text es nie verlässt. Hinweise mit Lesungen bleiben, wie sie sind.';

  @override
  String get hintReadingsTopicsToo =>
      'Die Hinweise seiner Themen bekommen sie auch.';

  @override
  String hintReadingsOnlyShown(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nur die $count gezeigten Karten bekommen sie.',
      one: 'Nur die gezeigte Karte bekommt sie.',
    );
    return '$_temp0';
  }

  @override
  String get hintReadingsOffer =>
      'Manche Hinweise dieses Lernsets haben noch keine Lesungen.';

  @override
  String get hintReadingsLater => 'Nicht jetzt';

  @override
  String get hintReadingsStart => 'Lesungen hinzufügen';

  @override
  String hintReadingsProgress(int done, int total) {
    return '$done von $total Hinweisen';
  }

  @override
  String hintReadingsAdded(int count, int tatoeba, int automatic) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Lesungen zu $count Hinweisen hinzugefügt: $tatoeba aus Tatoeba, $automatic automatisch.',
      one:
          'Lesungen zu 1 Hinweis hinzugefügt: $tatoeba aus Tatoeba, $automatic automatisch.',
    );
    return '$_temp0';
  }

  @override
  String hintReadingsNone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hatten keine hinzuzufügen.',
      one: '1 hatte keine hinzuzufügen.',
    );
    return '$_temp0';
  }

  @override
  String get hintReadingsNothing =>
      'Kein Hinweis brauchte Lesungen: Sie haben schon welche oder enthalten kein Japanisch oder Chinesisch, das das Wörterbuch kennt.';

  @override
  String get hintReadingsFailed =>
      'Die Lesungen konnten nicht hinzugefügt werden. Die bisher hinzugefügten bleiben; versuche es erneut.';

  @override
  String get studysetByYou => 'Von dir';

  @override
  String studysetByAuthor(String author) {
    return 'Von $author';
  }

  @override
  String get studysetByOthers => 'Eine Kopie';

  @override
  String get studysetVisibilityPrivate => 'Privat';

  @override
  String get studysetVisibilityPublic => 'Öffentlich';

  @override
  String get studysetOptions => 'Optionen';

  @override
  String get studysetBibliography => 'Literaturverzeichnis';

  @override
  String get studysetMenuEdit => 'Bearbeiten';

  @override
  String get studysetMenuArchive => 'Archivieren';

  @override
  String get studysetMenuUnarchive => 'Aus Archiv holen';

  @override
  String get studysetMenuDelete => 'Löschen';

  @override
  String get studysetMenuMove => 'Verschieben nach…';

  @override
  String get studysetTabFlashcards => 'Karteikarten';

  @override
  String get studysetTabNotes => 'Notizen';

  @override
  String get studysetTabPaths => 'Pfade';

  @override
  String get studysetCreatePath => 'Pfad erstellen';

  @override
  String get pathImportMenu => 'Pfad importieren (JSON)';

  @override
  String get pathImportFileType => 'Lernpfad (JSON)';

  @override
  String pathImported(String title, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '„$title“ mit $count Schritten importiert.',
      one: '„$title“ mit 1 Schritt importiert.',
    );
    return '$_temp0';
  }

  @override
  String pathImportSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Blöcke wurden ausgelassen: Bilder und Animationen werden nicht importiert.',
      one: '1 Block wurde ausgelassen: Bilder und Animationen werden nicht importiert.',
    );
    return '$_temp0';
  }

  @override
  String pathImportFailed(String reason) {
    return 'Diese Datei konnte nicht importiert werden. $reason';
  }

  @override
  String pathImportFileFailed(String file, String reason) {
    return '$file konnte nicht importiert werden. $reason';
  }

  @override
  String pathImportReading(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien werden gelesen …',
      one: 'Datei wird gelesen …',
    );
    return '$_temp0';
  }

  @override
  String pathImportStoring(int index, int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pfad $index von $count wird importiert: „$title“ …',
      one: '„$title“ wird importiert …',
    );
    return '$_temp0';
  }

  @override
  String pathsImported(int count, int steps) {
    String _temp0 = intl.Intl.pluralLogic(
      steps,
      locale: localeName,
      other: '$count Pfade mit $steps Schritten importiert.',
      one: '$count Pfade mit 1 Schritt importiert.',
      zero: '$count Pfade ohne Schritte importiert.',
    );
    return '$_temp0';
  }

  @override
  String get pathImportUnreadable => 'Der Inhalt ist kein Text in UTF-8.';

  @override
  String get pathsEmpty => 'Noch keine Pfade';

  @override
  String get pathsEmptyHint =>
      'Ein Pfad führt Schritt für Schritt durch eine Lektion. Nutze „Material hinzufügen → Pfad erstellen“, um einen zu schreiben, oder „⋮ → Inhalt importieren“, um einen zu importieren.';

  @override
  String get pathOptions => 'Pfadoptionen';

  @override
  String get pathEdit => 'Bearbeiten';

  @override
  String get pathResetProgress => 'Fortschritt zurücksetzen';

  @override
  String get pathProgressReset => 'Fortschritt zurückgesetzt';

  @override
  String get pathResetTitle => 'Fortschritt zurücksetzen?';

  @override
  String get pathResetMessage =>
      'Dein gesamter Fortschritt in diesem Pfad wird gelöscht. Du kannst das einige Sekunden lang rückgängig machen.';

  @override
  String get pathResetConfirm => 'Zurücksetzen';

  @override
  String get pathDelete => 'Löschen';

  @override
  String get pathDeleteTitle => 'Pfad löschen?';

  @override
  String get pathDeleteMessage =>
      'Dieser Pfad und seine Schritte werden aus dem Lernset entfernt. Du kannst dies für einige Sekunden rückgängig machen.';

  @override
  String get pathDeleteConfirm => 'Löschen';

  @override
  String get pathDeleted => 'Pfad gelöscht';

  @override
  String get pathCreateTitle => 'Neuer Pfad';

  @override
  String get pathCreate => 'Erstellen';

  @override
  String get pathTitleLabel => 'Titel';

  @override
  String get pathSecondaryTitleLabel => 'Zweittitel';

  @override
  String get pathSecondaryTitleHint =>
      'Z. B. der Titel in der Sprache, die du lernst';

  @override
  String get pathEditTitle => 'Pfad bearbeiten';

  @override
  String get pathDescription => 'Beschreibung';

  @override
  String get pathAddDescription => 'Beschreibung hinzufügen';

  @override
  String get pathDescriptionEditTitle => 'Pfadbeschreibung';

  @override
  String get pathAddTags => 'Tags hinzufügen';

  @override
  String get pathTags => 'Tags';

  @override
  String get pathEditTags => 'Tags bearbeiten';

  @override
  String get pathSteps => 'Schritte';

  @override
  String get pathStepsEmpty => 'Noch keine Schritte';

  @override
  String get pathStepsEmptyHint =>
      'Wähle einen Schritt-Typ, um mit dem Schreiben der Lektion zu beginnen.';

  @override
  String get pathAddStep => 'Schritt hinzufügen';

  @override
  String get pathReorder => 'Umsortieren';

  @override
  String get pathReorderDone => 'Fertig';

  @override
  String get pathStepDelete => 'Schritt löschen';

  @override
  String get pathStepDeleted => 'Schritt gelöscht';

  @override
  String get stepUntitled => 'Unbenannter Schritt';

  @override
  String get stepKindInfo => 'Info';

  @override
  String get stepKindSingleChoice => 'Einzelauswahl';

  @override
  String get stepKindMultipleChoice => 'Mehrfachauswahl';

  @override
  String get stepKindDragAndDrop => 'Ziehen und Ablegen';

  @override
  String get stepKindFillInTheBlank => 'Lückentext';

  @override
  String get stepEditTitle => 'Schritt bearbeiten';

  @override
  String get stepTitleHint => 'Titel';

  @override
  String get stepOptions => 'Optionen';

  @override
  String stepOptionHint(int number) {
    return 'Option $number';
  }

  @override
  String get stepAddOption => 'Option hinzufügen';

  @override
  String get stepRemoveOption => 'Option entfernen';

  @override
  String get stepCorrectOption => 'Richtige Option';

  @override
  String get stepCorrectOptions => 'Richtige Optionen';

  @override
  String get stepCategories => 'Kategorien';

  @override
  String stepCategoryHint(int number) {
    return 'Kategorie $number';
  }

  @override
  String get stepAddCategory => 'Kategorie hinzufügen';

  @override
  String get stepRemoveCategory => 'Kategorie entfernen';

  @override
  String get stepItems => 'Elemente';

  @override
  String stepItemHint(int number) {
    return 'Element $number';
  }

  @override
  String get stepAddItem => 'Element hinzufügen';

  @override
  String get stepRemoveItem => 'Element entfernen';

  @override
  String get stepItemCategory => 'Gehört zu';

  @override
  String get stepPassage => 'Textpassage';

  @override
  String get stepPassageHint =>
      'Gib ___ (drei Unterstriche) überall dort ein, wo ein Wort eingesetzt werden soll.';

  @override
  String stepBlankHint(int number) {
    return 'Wort für Lücke $number';
  }

  @override
  String get stepIncomplete =>
      'Noch nicht beantwortbar: Fülle jedes Feld aus und wähle, was richtig ist.';

  @override
  String get stepFeedbackRight => 'Feedback nach einer richtigen Antwort';

  @override
  String get stepFeedbackWrong => 'Feedback nach einer falschen Antwort';

  @override
  String get stepFeedbackNone => 'Keines';

  @override
  String get sources => 'Quellen';

  @override
  String sourcesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Quellen',
      one: '1 Quelle',
    );
    return '$_temp0';
  }

  @override
  String get sourcesNone => 'Noch keine Quellen angegeben.';

  @override
  String get sourcesEdit => 'Quellen bearbeiten';

  @override
  String get sourcesEditDone => 'Bearbeiten beenden';

  @override
  String get sourceAdd => 'Quelle hinzufügen';

  @override
  String get sourceEdit => 'Quelle bearbeiten';

  @override
  String get sourceRemove => 'Quelle entfernen';

  @override
  String get sourceRemoved => 'Quelle entfernt';

  @override
  String get sourceSheetAdd => 'Hinzufügen';

  @override
  String get sourceAuthors => 'Autoren';

  @override
  String get sourceAuthorsHint =>
      'Vollständige Namen, einer pro Zeile, z. B. Mark A. McDaniel';

  @override
  String get sourceYear => 'Jahr';

  @override
  String get sourceYearHint => 'z. B. 2014';

  @override
  String get sourceTitle => 'Titel';

  @override
  String get sourceTitleHint => 'Titel des Werks';

  @override
  String get sourceContainer => 'Erschienen in';

  @override
  String get sourceContainerHint =>
      'Zeitschrift, Buch oder Website, mit Seiten';

  @override
  String get sourceContainerHelper =>
      'Leer lassen bei einem eigenständigen Werk wie einem Buch.';

  @override
  String get sourcePublisher => 'Verlag';

  @override
  String get sourcePublisherHint => 'z. B. Belknap Press';

  @override
  String get sourceIsbn => 'ISBN';

  @override
  String get sourceIsbnHint => 'z. B. 978-0-674-72901-8';

  @override
  String get sourceUrl => 'Link';

  @override
  String get sourceUrlHint => 'https://…';

  @override
  String sourceImportedAs(String citation) {
    return 'Importiert als: $citation';
  }

  @override
  String sourceIsbnLine(String isbn) {
    return 'ISBN: $isbn';
  }

  @override
  String get sourceAvailableAt => 'Verfügbar unter:';

  @override
  String get sourceEmpty => 'Leere Quellenangabe';

  @override
  String get sourceDiscardTitle => 'Änderungen verwerfen?';

  @override
  String get sourceDiscardMessage =>
      'Was du für diese Quelle eingegeben hast, geht verloren.';

  @override
  String get sourceDiscardConfirm => 'Verwerfen';

  @override
  String get sourceKind => 'Art der Quelle';

  @override
  String get sourceKindWork => 'Buch oder Artikel';

  @override
  String get sourceKindWebsite => 'Website';

  @override
  String get sourceKindVideo => 'YouTube-Video';

  @override
  String get sourceWebsiteName => 'Website';

  @override
  String get sourceWebsiteNameHint => 'Ihr Name, z. B. Wikipedia';

  @override
  String get sourcePageTitleHint => 'Titel der Seite';

  @override
  String get sourceChannel => 'Kanal';

  @override
  String get sourceChannelHint => 'Wer es auf YouTube veröffentlicht hat';

  @override
  String get sourceVideoTitleHint => 'Titel des Videos';

  @override
  String get sourceVideoLink => 'Link zum Video';

  @override
  String get sourceVideoLinkInvalid => 'Kein Link zu einem YouTube-Video';

  @override
  String get sourcePlay => 'Video abspielen';

  @override
  String get stepConflict =>
      'Dieser Schritt wurde auf einem anderen Gerät anders geändert. Behalte eine Version, um weiterzuschreiben.';

  @override
  String get stepFieldTitle => 'Titel';

  @override
  String get stepFieldBody => 'Text';

  @override
  String get stepFieldExercise => 'Aufgabe';

  @override
  String get stepFieldRightFeedback => 'Feedback nach einer richtigen Antwort';

  @override
  String get stepFieldWrongFeedback => 'Feedback nach einer falschen Antwort';

  @override
  String get stepFieldSources => 'Quellen';

  @override
  String get runnerClose => 'Schließen';

  @override
  String get runnerEditStep => 'Schritt bearbeiten';

  @override
  String get runnerBack => 'Zurück';

  @override
  String get runnerCheck => 'Antworten prüfen';

  @override
  String get runnerContinue => 'Weiter';

  @override
  String get runnerFinish => 'Abschließen';

  @override
  String get runnerRight => 'Richtig!';

  @override
  String get runnerWrong => 'Nicht ganz';

  @override
  String get runnerAlreadyRight => 'Du hast das schon richtig beantwortet.';

  @override
  String get runnerSelectAll => 'Wähle alle zutreffenden aus.';

  @override
  String get runnerDragHint =>
      'Ziehe jedes Element in die Kategorie, zu der es gehört, oder tippe es an und dann die Kategorie. Tippe ein platziertes Element an, um es zurückzunehmen.';

  @override
  String get runnerBlankHint =>
      'Ziehe ein Wort in jede Lücke oder tippe es an und dann die Lücke. Tippe ein platziertes Wort an, um es zurückzunehmen.';

  @override
  String get runnerEmpty => 'Dieser Pfad hat noch keine Schritte.';

  @override
  String get runnerFinished => 'Du hast diesen Pfad abgeschlossen';

  @override
  String runnerFinishedSteps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Schritte abgeschlossen.',
      one: '1 Schritt abgeschlossen.',
    );
    return '$_temp0';
  }

  @override
  String get runnerNextPath => 'Weiter zum nächsten Pfad';

  @override
  String get runnerBackToStudyset => 'Zurück zum Lernset';

  @override
  String studysetCountPaths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Pfade',
      one: '1 Pfad',
    );
    return '$_temp0';
  }

  @override
  String get studysetCreateNote => 'Notiz erstellen';

  @override
  String get notesEmpty => 'Noch keine Notizen';

  @override
  String get notesEmptyHint =>
      'Nutze „Material hinzufügen → Notiz erstellen“, um eine zu schreiben.';

  @override
  String get noteUntitled => 'Unbenannte Notiz';

  @override
  String noteEdited(String when) {
    return 'Bearbeitet $when';
  }

  @override
  String get timeJustNow => 'gerade eben';

  @override
  String timeMinutesAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'vor $count Minuten',
      one: 'vor 1 Minute',
    );
    return '$_temp0';
  }

  @override
  String timeHoursAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'vor $count Stunden',
      one: 'vor 1 Stunde',
    );
    return '$_temp0';
  }

  @override
  String timeDaysAgo(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'vor $count Tagen',
      one: 'gestern',
    );
    return '$_temp0';
  }

  @override
  String get noteOptions => 'Notizoptionen';

  @override
  String get noteEdit => 'Bearbeiten';

  @override
  String get noteDelete => 'Löschen';

  @override
  String get noteDeleteTitle => 'Notiz löschen?';

  @override
  String get noteDeleteMessage =>
      'Diese Notiz wird aus dem Lernset entfernt. Du kannst dies für einige Sekunden rückgängig machen.';

  @override
  String get noteDeleteConfirm => 'Löschen';

  @override
  String get noteDeleted => 'Notiz gelöscht';

  @override
  String get noteTitleHint => 'Titel';

  @override
  String get noteEditing => 'Wird bearbeitet…';

  @override
  String get noteSaving => 'Wird gespeichert…';

  @override
  String get noteSaved => 'Gespeichert';

  @override
  String get noteSaveFailed => 'Speichern fehlgeschlagen';

  @override
  String get noteConflict =>
      'Diese Notiz wurde auf einem anderen Gerät anders geändert. Behalte eine Version, um weiterzuschreiben.';

  @override
  String get noteFieldTitle => 'Titel';

  @override
  String get noteFieldBody => 'Text';

  @override
  String get noteKeepThis => 'Diese behalten';

  @override
  String get noteAddTags => 'Tags hinzufügen';

  @override
  String get noteEditTags => 'Tags bearbeiten';

  @override
  String get studysetFlashcardsEmpty => 'Noch keine Karteikarten';

  @override
  String get studysetFlashcardsEmptyHint =>
      'Nutze „Material hinzufügen → Karteikarten erstellen“, um welche zu schreiben, oder „⋮ → Inhalt importieren“ für ein Anki-Deck oder eine Liste.';

  @override
  String get studysetAddMaterial => 'Material hinzufügen';

  @override
  String get studysetPathsInTopics => 'Die Pfade sind in seinen Themen';

  @override
  String get studysetPathsInTopicsHint =>
      'Oder schreib hier einen: „Material hinzufügen → Pfad erstellen“.';

  @override
  String get studysetFlashcardsInTopics =>
      'Die Karteikarten sind in seinen Themen';

  @override
  String get studysetFlashcardsInTopicsHint =>
      'Oder füg hier welche hinzu: „Material hinzufügen → Karteikarten erstellen“.';

  @override
  String get studysetNotesInTopics => 'Die Notizen sind in seinen Themen';

  @override
  String get studysetNotesInTopicsHint =>
      'Oder schreib hier eine: „Material hinzufügen → Notiz erstellen“.';

  @override
  String get studysetFilesInTopics => 'Die Dateien sind in seinen Themen';

  @override
  String get studysetFilesInTopicsHint =>
      'Oder füg hier eine hinzu: „Material hinzufügen → Datei hochladen“.';

  @override
  String studysetBrowseAllFlashcards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alle $count ansehen',
      one: 'Ansehen',
    );
    return '$_temp0';
  }

  @override
  String get studysetCreateFlashcards => 'Karteikarten erstellen';

  @override
  String get studysetStudy => 'Lernen';

  @override
  String get studysetKeepGoing => 'Weitermachen';

  @override
  String studysetLearnCount(int count) {
    return '$count lernen';
  }

  @override
  String studysetLearnFlashcards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karteikarten lernen',
      one: '1 Karteikarte lernen',
    );
    return '$_temp0';
  }

  @override
  String get studysetNothingToStudy => 'Noch nichts zu lernen';

  @override
  String get studysetStudyMode => 'Lernmodus';

  @override
  String studysetStartPath(String title) {
    return 'Starten: $title';
  }

  @override
  String studysetContinuePath(String title) {
    return 'Fortsetzen: $title';
  }

  @override
  String get studysetStartPathHint =>
      'Beginne mit dem ersten Schritt dieses Pfads.';

  @override
  String get studysetContinuePathHint =>
      'Mach beim nächsten Pfadschritt weiter, wo du aufgehört hast.';

  @override
  String get studysetSpacedRepetition => 'Verteilte Wiederholung';

  @override
  String get studysetSpacedRepetitionHint =>
      'Wiederhole die fälligen Karten, geplant durch FSRS.';

  @override
  String get studysetImportContent => 'Inhalt importieren';

  @override
  String get studysetMenuExport => 'Inhalt exportieren';

  @override
  String get exportedMarkdown => 'Als Markdown exportiert.';

  @override
  String exportedZip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Als Markdown mit $count Dateien exportiert (.zip).',
      one: 'Als Markdown mit 1 Datei exportiert (.zip).',
    );
    return '$_temp0';
  }

  @override
  String exportMissingFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Dateien waren nicht auf diesem Gerät und fehlen.',
      one: '1 Datei war nicht auf diesem Gerät und fehlt.',
    );
    return '$_temp0';
  }

  @override
  String get exportFailed => 'Das Lernset konnte nicht exportiert werden.';

  @override
  String get exportTitle => 'Exportieren';

  @override
  String get exportArchive => 'Archiv';

  @override
  String get exportArchiveSubtitle =>
      'Ein .zip, das sich wieder importieren lässt: eine Sicherung oder ein Umzug auf eine andere Instanz.';

  @override
  String get exportMarkdown => 'Markdown';

  @override
  String get exportMarkdownSubtitle =>
      'Zum Lesen anderswo. Es lässt sich nicht wieder importieren.';

  @override
  String get exportWithProgress => 'Mit meinem Fortschritt';

  @override
  String get exportWithProgressSubtitle =>
      'Wiederholungen, Antworten, gelesene Seiten, die Prüfung, auf die du dich vorbereitest, deine Meldungen und Lesefristen';

  @override
  String get exportConfirm => 'Exportieren';

  @override
  String get exportedArchive => 'Als Archiv exportiert (.zip).';

  @override
  String exportArchiveFilesMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Dateien sind nicht auf diesem Gerät und ließen sich nicht herunterladen.',
      one: '1 Datei ist nicht auf diesem Gerät und ließ sich nicht herunterladen.',
    );
    return '$_temp0 Verbinde dich mit dem Internet und versuche es noch einmal.';
  }

  @override
  String get exportQuestion => 'F';

  @override
  String get exportAnswer => 'A';

  @override
  String get exportHint => 'Hinweis';

  @override
  String get exportIfRight => 'Wenn richtig';

  @override
  String get exportIfWrong => 'Wenn falsch';

  @override
  String get exportSound => 'Ton';

  @override
  String get exportVideo => 'YouTube-Video';

  @override
  String get exportSpoiler => 'Spoiler';

  @override
  String get exportUnavailable => 'nicht auf diesem Gerät verfügbar';

  @override
  String get studysetImportPath => 'Lernpfade';

  @override
  String get studysetImportPathHint =>
      'Aus Halkyon-Pfad-JSON-Dateien, ein Pfad je Datei';

  @override
  String get studysetImportAnki => 'Anki-Deck';

  @override
  String get studysetImportAnkiHint => 'Aus einer .apkg- oder .colpkg-Datei';

  @override
  String get studysetImportCards => 'Karteikarten';

  @override
  String get studysetImportCardsHint =>
      'Eingefügt oder aus einer CSV- oder TSV-Datei';

  @override
  String get cardTextImportTitle => 'Karteikarten importieren';

  @override
  String get cardTextImportDescription =>
      'Eine Karte pro Zeile: ihre Vorderseite, ein Trennzeichen, dann ihre Rückseite. Jede Zeile wird an ihrem ersten Trennzeichen geteilt; Zeilen ohne eines werden ausgelassen. Ein Feld in doppelten Anführungszeichen, wie Tabellenprogramme sie schreiben, darf Trennzeichen und Zeilenumbrüche enthalten.';

  @override
  String get cardTextImportHint => 'Füge die Karten hier ein';

  @override
  String get cardTextImportLoadFile => 'CSV- oder TSV-Datei laden';

  @override
  String get cardTextImportFileType => 'CSV- oder TSV-Dateien';

  @override
  String get cardTextImportUnreadable => 'Diese Datei enthält keinen Text.';

  @override
  String get cardTextImportSeparator => 'Trennzeichen';

  @override
  String get cardTextSeparatorTab => 'Tab';

  @override
  String get cardTextSeparatorComma => 'Komma';

  @override
  String get cardTextSeparatorSemicolon => 'Semikolon';

  @override
  String get cardTextImportNone => 'Noch keine Karten erkannt.';

  @override
  String cardTextImportReady(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karten bereit zum Importieren.',
      one: '1 Karte bereit zum Importieren.',
    );
    return '$_temp0';
  }

  @override
  String get cardTextImportSubmit => 'Importieren';

  @override
  String cardTextImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karteikarten importiert.',
      one: '1 Karteikarte importiert.',
    );
    return '$_temp0';
  }

  @override
  String get studysetReorder => 'Umsortieren';

  @override
  String get studysetReorderPaths => 'Pfade umsortieren';

  @override
  String get studysetReorderNotes => 'Notizen umsortieren';

  @override
  String get studysetReorderFiles => 'Dateien umsortieren';

  @override
  String get studysetReorderDone => 'Fertig';

  @override
  String get studysetOpenTopics => 'Themen anzeigen';

  @override
  String studysetTopicCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Themen',
      one: '1 Thema',
    );
    return '$_temp0';
  }

  @override
  String get studysetShowInnerTopics => 'Themen darin anzeigen';

  @override
  String get studysetHideInnerTopics => 'Themen darin ausblenden';

  @override
  String get studysetTopics => 'Themen';

  @override
  String get studysetAllTopics => 'Alle Themen';

  @override
  String get studysetNewSubStudyset => 'Neues Unter-Lernset';

  @override
  String get studysetSubStudysetsEmpty => 'Noch keine Unter-Lernsets.';

  @override
  String get studysetSubStudysetsEmptyHint =>
      'Teile dieses Lernset in Meilensteine oder Lektionen auf.';

  @override
  String get studysetDragToReorder => 'Zum Umsortieren ziehen';

  @override
  String get studysetMoveTitle => 'Lernset verschieben nach';

  @override
  String get studysetMoveTopLevel => 'Oberste Ebene';

  @override
  String get studysetMoveCurrent => '(aktuell)';

  @override
  String get studysetMoveTopLevelRow => 'Oberste Ebene (in keinem Lernset)';

  @override
  String get studysetMoveArchived => 'Archiviert';

  @override
  String get studysetMoveNew => 'Neues Lernset';

  @override
  String get studysetMoveSelectDestination => 'Wähle ein Ziel';

  @override
  String studysetMoveDestination(String name) {
    return 'Ziel: $name';
  }

  @override
  String get studysetMoveConfirm => 'Verschieben';

  @override
  String get studysetPickerSearch => 'Lernsets durchsuchen';

  @override
  String get studysetPickerNoMatches => 'Kein Lernset passt zu deiner Suche';

  @override
  String get studysetMoveShowInside => 'Unter-Lernsets anzeigen';

  @override
  String get studysetMoveHideInside => 'Unter-Lernsets ausblenden';

  @override
  String studysetMoved(String title, String destination) {
    return '„$title“ nach $destination verschoben.';
  }

  @override
  String get studysetReadMore => 'Mehr anzeigen';

  @override
  String get studysetDescriptionTitle => 'Beschreibung';

  @override
  String get studysetDescriptionEditTitle => 'Beschreibung bearbeiten';

  @override
  String get richTextSave => 'Speichern';

  @override
  String get studysetSheetDescription => 'Beschreibung';

  @override
  String get studysetSheetDescriptionAdd =>
      'Tippen, um eine Beschreibung hinzuzufügen';

  @override
  String get studysetSheetDescriptionAdded =>
      'Beschreibung hinzugefügt — zum Bearbeiten tippen';

  @override
  String get studysetSheetInheritColor => 'Erben';

  @override
  String get studysetSheetLanguages => 'Sprachen';

  @override
  String get studysetSheetSetLanguages => 'Sprachen festlegen';

  @override
  String get studysetSheetLanguagesHelper =>
      'In welcher Sprache die Seiten der Karten sind. Chinesisch, Japanisch und Koreanisch erscheinen dann in ihren eigenen Schriftzeichen.';

  @override
  String get studysetSheetLanguagesInherited =>
      'Ausgeschaltet oder ohne festgelegte Seite übernimmt es die Sprachen des Lernsets, in dem es liegt.';

  @override
  String get studysetSheetFrontLanguage => 'Sprache der Vorderseite';

  @override
  String get studysetSheetBackLanguage => 'Sprache der Rückseite';

  @override
  String get studysetSheetLanguageNotSet => 'Nicht festgelegt';

  @override
  String get studysetSheetLicense => 'Lizenz';

  @override
  String get studysetSheetLicenseHelp => 'Hilf mir bei der Wahl';

  @override
  String get studysetSheetLicenseLabel => 'Lizenz';

  @override
  String get studysetSheetLicenseHelper =>
      'Unter welchen Bedingungen andere den Inhalt nutzen dürfen, unter dem Lernset mit einem Link darauf angezeigt. Beispiele: CC-BY-4.0, CC-BY-SA-4.0, MIT, All Rights Reserved.';

  @override
  String get studysetSheetLicenseYear => 'Jahr';

  @override
  String get studysetSheetLicenseYearHelper =>
      'Das Jahr des Urheberrechts, angezeigt als „© 2019 Name“. Optional.';

  @override
  String studysetSheetLicenseYearInvalid(int min, int max) {
    return 'Gib ein Jahr zwischen $min und $max ein.';
  }

  @override
  String get studysetSheetLicenseHolder => 'Rechteinhaber';

  @override
  String get studysetSheetLicenseHolderHelper =>
      'Wer genannt wird: ein Name oder eine Organisation.';

  @override
  String studysetSheetLicenseNewer(String license, String current) {
    return '$license ist eine ältere Creative-Commons-Lizenz. Ihre aktuelle Version, $current, passt vielleicht besser.';
  }

  @override
  String get licenseChooserTitle => 'Lizenz wählen';

  @override
  String get licenseChooserSubtitle =>
      'Ein paar Fragen, um die Creative-Commons-Lizenz zu finden, die dazu passt, wie du dein Werk teilen möchtest.';

  @override
  String get licenseChooserIntroPrompt =>
      'Möchtest du Rechte an deinem Werk behalten?';

  @override
  String get licenseChooserIntroYes => 'Ja, unter einer Lizenz teilen';

  @override
  String get licenseChooserIntroYesDetail =>
      'Andere müssen die Bedingungen einhalten, die du als Nächstes wählst.';

  @override
  String get licenseChooserIntroNo => 'Nein, als Gemeingut freigeben';

  @override
  String get licenseChooserIntroNoDetail =>
      'CC0: Jeder darf es für alles nutzen, ohne Bedingungen.';

  @override
  String get licenseChooserCommercialPrompt =>
      'Dürfen andere dein Werk kommerziell nutzen?';

  @override
  String get licenseChooserYes => 'Ja';

  @override
  String get licenseChooserCommercialYesDetail => 'Auch mit Gewinnabsicht.';

  @override
  String get licenseChooserNo => 'Nein';

  @override
  String get licenseChooserCommercialNoDetail =>
      'Nur nicht-kommerzielle Nutzung (NC).';

  @override
  String get licenseChooserAdaptationsPrompt =>
      'Dürfen andere dein Werk bearbeiten oder darauf aufbauen?';

  @override
  String get licenseChooserAdaptationsYesDetail =>
      'Bearbeitungen und Remixe sind erlaubt.';

  @override
  String get licenseChooserAdaptationsShareAlike =>
      'Ja, unter gleichen Bedingungen';

  @override
  String get licenseChooserAdaptationsShareAlikeDetail =>
      'Bearbeitungen stehen unter derselben Lizenz (SA).';

  @override
  String get licenseChooserAdaptationsNoDetail =>
      'Nur Weitergabe, keine Bearbeitungen (ND).';

  @override
  String get licenseChooserBack => 'Zurück';

  @override
  String get licenseChooserRecommended => 'Empfohlene Lizenz';

  @override
  String get licenseChooserUse => 'Diese Lizenz verwenden';

  @override
  String get licenseSummaryCc0 =>
      'Jeder darf es für alles nutzen, ohne Bedingungen und ohne Nennung.';

  @override
  String get licenseSummaryBy =>
      'Andere dürfen es teilen und bearbeiten, auch kommerziell, solange sie dich nennen.';

  @override
  String get licenseSummaryBySa =>
      'Andere dürfen es teilen und bearbeiten, auch kommerziell, wenn sie dich nennen und ihre Bearbeitungen genauso lizenzieren.';

  @override
  String get licenseSummaryByNc =>
      'Andere dürfen es für nicht-kommerzielle Zwecke teilen und bearbeiten, mit Nennung.';

  @override
  String get licenseSummaryByNcSa =>
      'Andere dürfen es nicht-kommerziell teilen und bearbeiten, mit Nennung und derselben Lizenz für Bearbeitungen.';

  @override
  String get licenseSummaryByNd =>
      'Andere dürfen es teilen, auch kommerziell, mit Nennung, aber keine Bearbeitungen weitergeben.';

  @override
  String get licenseSummaryByNcNd =>
      'Andere dürfen es nicht-kommerziell teilen, mit Nennung, aber nicht bearbeiten: die strengste Creative-Commons-Lizenz.';

  @override
  String get languageArabic => 'Arabisch';

  @override
  String get languageGerman => 'Deutsch';

  @override
  String get languageGreek => 'Griechisch';

  @override
  String get languageEnglish => 'Englisch';

  @override
  String get languageSpanish => 'Spanisch';

  @override
  String get languageFrench => 'Französisch';

  @override
  String get languageHebrew => 'Hebräisch';

  @override
  String get languageHindi => 'Hindi';

  @override
  String get languageItalian => 'Italienisch';

  @override
  String get languageJapanese => 'Japanisch';

  @override
  String get languageKorean => 'Koreanisch';

  @override
  String get languageDutch => 'Niederländisch';

  @override
  String get languagePolish => 'Polnisch';

  @override
  String get languagePortuguese => 'Portugiesisch';

  @override
  String get languageRussian => 'Russisch';

  @override
  String get languageSwedish => 'Schwedisch';

  @override
  String get languageThai => 'Thailändisch';

  @override
  String get languageTurkish => 'Türkisch';

  @override
  String get languageUkrainian => 'Ukrainisch';

  @override
  String get languageVietnamese => 'Vietnamesisch';

  @override
  String get languageChineseSimplified => 'Chinesisch (vereinfacht)';

  @override
  String get languageChineseTraditional => 'Chinesisch (traditionell)';

  @override
  String get fieldRequired => 'Pflichtfeld';

  @override
  String get exploreTitle => 'Entdecken';

  @override
  String get exploreEmpty => 'Lernsets, die andere teilen, erscheinen hier.';

  @override
  String get profileTabStatistics => 'Mein Fortschritt';

  @override
  String get statisticsTotal => 'Insgesamt';

  @override
  String get statisticsPerDay => 'Pro Tag';

  @override
  String get statisticsRecord => 'Tagesrekord';

  @override
  String get statisticsStudyTime => 'Lernzeit';

  @override
  String get statisticsMinutesInfo =>
      'In Minuten, jede Karte höchstens eine Minute gezählt';

  @override
  String get statisticsHoursInfo =>
      'In Stunden, jede Karte höchstens eine Minute gezählt';

  @override
  String get statisticsRatings => 'Bewertungen';

  @override
  String get statisticsRatingsInfo =>
      'Wie du die gelernten Karteikarten bewertet hast';

  @override
  String statisticsRated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karten bewertet',
      one: '1 Karte bewertet',
      zero: 'Keine Karte bewertet',
    );
    return '$_temp0';
  }

  @override
  String get statisticsNothingYet =>
      'Noch nichts gelernt. Deine Lernzeit und Bewertungen erscheinen hier, sobald du Karteikarten lernst.';

  @override
  String get myProgressWeek => 'Woche';

  @override
  String get myProgressMonth => 'Monat';

  @override
  String get myProgressYear => 'Jahr';

  @override
  String get myProgressEarlier => 'Früher';

  @override
  String get myProgressLater => 'Später';

  @override
  String get myProgressAllStudysets => 'Alle Lernsets';

  @override
  String get myProgressStudyset => 'Lernset';

  @override
  String myProgressVs(String change, String range) {
    String _temp0 = intl.Intl.selectLogic(
      range,
      {
        'week': 'der Woche davor',
        'month': 'dem Monat davor',
        'other': 'dem Jahr davor',
      },
    );
    return '$change gegenüber $_temp0';
  }

  @override
  String myProgressBefore(String range) {
    String _temp0 = intl.Intl.selectLogic(
      range,
      {
        'week': 'Die Woche davor',
        'month': 'Der Monat davor',
        'other': 'Das Jahr davor',
      },
    );
    return '$_temp0';
  }

  @override
  String get myProgressBars => 'Balken';

  @override
  String get myProgressLine => 'Linie';

  @override
  String get myProgressCardsLearned => 'Gelernte Karteikarten';

  @override
  String get myProgressLearningDays => 'Lerntage';

  @override
  String myProgressDaysOf(int count, int total) {
    return '$count von $total';
  }

  @override
  String get myProgressByStudyset => 'Nach Lernset';

  @override
  String get myProgressAllTime => 'Insgesamt';

  @override
  String profileStudyTimeMore(String time) {
    return '$time mehr als letzte Woche';
  }

  @override
  String profileStudyTimeLess(String time) {
    return '$time weniger als letzte Woche';
  }

  @override
  String get profileStudyTimeThisWeek => 'Diese Woche';

  @override
  String get profileSeeTrends => 'Trends ansehen';

  @override
  String get profileSheetTitle => 'Profil';

  @override
  String get profileSheetNotFound =>
      'Niemand auf dieser Instanz hat diesen Handle.';

  @override
  String get profileSheetUnreachable =>
      'Das Profil konnte nicht geladen werden. Prüfe deine Verbindung.';

  @override
  String get companionChooseStudyset => 'Wähle das Lernset, für das du liest.';

  @override
  String get companionSendHint =>
      'Markiere Text auf einer Seite, klicke ihn mit rechts an und sende ihn an eine Frage, eine Antwort oder eine Notiz.';

  @override
  String get companionWebSource => 'Webquelle';

  @override
  String get companionNewWebSource => 'Neue Webquelle';

  @override
  String get companionModeCard => 'Karteikarte';

  @override
  String get companionModeNote => 'Notiz';

  @override
  String get companionNoteTitle => 'Titel';

  @override
  String get companionNoteBody => 'Notiz';

  @override
  String get companionSaveNote => 'Notiz speichern';

  @override
  String get companionNoteSaved => 'Notiz gespeichert';

  @override
  String get companionChangeStudyset => 'Lernset wechseln';

  @override
  String get companionSearch => 'Lernsets durchsuchen';

  @override
  String get companionStillArriving =>
      'Deine Lernsets kommen noch an; weitere können erscheinen.';

  @override
  String get companionOpenInWebApp => 'In der Web-App öffnen';

  @override
  String get companionNoStudysets =>
      'Noch keine Lernsets. Erstelle eins in der Halkyon-App.';

  @override
  String get companionNoMatches => 'Kein Lernset passt.';

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get settingsAccount => 'Konto';

  @override
  String get instanceWelcome => 'Willkommen bei Halkyon';

  @override
  String get startSignedOut => 'Abgemeldet';

  @override
  String startOn(String instance) {
    return 'Starte auf $instance:';
  }

  @override
  String get startOtherInstance => 'Andere Instanz verwenden';

  @override
  String get instanceFirstStartSubtitle =>
      'Wähle die Instanz, auf der deine Lernsets liegen sollen. Jede betreibt jemand; weitere kannst du später hinzufügen.';

  @override
  String get instanceAddress => 'Adresse der Instanz';

  @override
  String instanceUseBuiltIn(String name) {
    return '$name verwenden';
  }

  @override
  String get instanceBuiltInTagline => 'In der App voreingestellt';

  @override
  String get instanceAnother => 'Andere Instanz';

  @override
  String get instanceAnotherTagline => 'Gib ihre Adresse ein';

  @override
  String instanceDataAndBackupsIn(String place) {
    return 'Daten und Sicherungen: $place';
  }

  @override
  String instanceDataIn(String place) {
    return 'Daten: $place';
  }

  @override
  String instanceBackupsIn(String place) {
    return 'Sicherungen: $place';
  }

  @override
  String get instanceNoBackups => 'Keine Sicherungen';

  @override
  String get instanceEuropeanUnion => 'Europäische Union';

  @override
  String get instanceContinue => 'Weiter';

  @override
  String get instanceAddressRequired => 'Gib die Adresse einer Instanz ein.';

  @override
  String get instanceAddressInvalid => 'Das ist keine Adresse.';

  @override
  String instanceUnreachable(String name) {
    return 'Unter $name antwortet keine Instanz von Halkyon.';
  }

  @override
  String instanceOpenFailed(String name) {
    return 'Die App auf $name konnte nicht geöffnet werden.';
  }

  @override
  String get accountSignedIn => 'Angemeldet';

  @override
  String get accountsTitle => 'Konten';

  @override
  String get accountAdd => 'Konto hinzufügen';

  @override
  String get accountAddSubtitle =>
      'Wähle die Instanz für das Konto, das du hinzufügst.';

  @override
  String get accountRemoveTooltip => 'Konto entfernen';

  @override
  String get accountRemoveTitle => 'Konto entfernen?';

  @override
  String accountRemoveMessage(String name) {
    return 'Entfernt das Konto auf $name von diesem Gerät, mit allem, was das Gerät davon hat. Was es synchronisiert hat, bleibt auf $name: Melde dich dort wieder an, um es wiederzuhaben. In ein anonymes Konto kann man sich nicht wieder anmelden.';
  }

  @override
  String get accountRemoveConfirm => 'Entfernen';

  @override
  String get settingsDeleteMessage =>
      'Alles, was du hast, also deine Lernsets, Karten und Wiederholungen, wird auf dem Server und auf all deinen Geräten gelöscht. Dies kann nicht rückgängig gemacht werden.';

  @override
  String get settingsAbout => 'Über Halkyon';

  @override
  String get aboutLegalese =>
      'Freie Software: Die App steht unter der GNU Affero General Public License, Version 3 oder jeder späteren Version, der Server unter der Server Side Public License, Version 1.';

  @override
  String get settingsCitations => 'Quellenangaben';

  @override
  String get settingsCitationsDescription =>
      'Wie Quellen und die Literaturverzeichnisse von Lernsets auf diesem Gerät zitiert werden. Gib die vollständigen Namen der Autoren ein: Jeder Stil kürzt und ordnet sie selbst.';

  @override
  String get settingsCitationStyle => 'Stil';

  @override
  String get settingsCitationStyleApa => 'APA (7. Auflage)';

  @override
  String get settingsCitationStyleMla => 'MLA (9. Auflage)';

  @override
  String get settingsCitationStyleChicago => 'Chicago (18. Auflage)';

  @override
  String get settingsCitationPreview => 'Vorschau';

  @override
  String get settingsCitationGuide => 'Offizieller Leitfaden';

  @override
  String get settingsStudy => 'Lernen';

  @override
  String get settingsStudyPomodoroTitle =>
      'Pomodoro-Timer beim Lernen anzeigen';

  @override
  String get settingsStudyPomodoroSubtitle =>
      'Zeige den Fokus-/Pausen-Countdown in der Lernsitzung, damit du die verbleibende Zeit siehst, ohne die Benachrichtigung zu öffnen.';

  @override
  String get settingsWriting => 'Schreiben';

  @override
  String get settingsGrammarTitle => 'Grammatik beim Schreiben prüfen';

  @override
  String get settingsGrammarSubtitle =>
      'Unterstreiche mögliche Rechtschreib- und Grammatikfehler in Karteikarten und Notizen, mit Korrekturen per Fingertipp. Die Prüfung läuft, wenn du pausierst, in den Sprachen des Lernsets.';

  @override
  String get settingsGrammarUnavailable =>
      'Diese Instanz hat noch keine Rechtschreib- und Grammatikprüfung eingerichtet, daher wird nichts unterstrichen. Bleibt es an, beginnt die Prüfung, sobald sie eine hat.';

  @override
  String settingsVersion(String version, String build) {
    return 'Version $version (Build $build)';
  }

  @override
  String get syncTitle => 'Synchronisierung';

  @override
  String get syncStateSyncing => 'Wird synchronisiert…';

  @override
  String get syncStateSynced => 'Alles synchronisiert';

  @override
  String get syncStateNotYet => 'Noch nicht synchronisiert';

  @override
  String get syncStateFailing => 'Synchronisierung schlägt fehl';

  @override
  String syncStateMismatch(String server) {
    return 'Diese App kann nicht mit $server synchronisieren';
  }

  @override
  String get syncMismatchDetail =>
      'Aktualisiere die App. Ist sie schon aktuell, muss der Server aktualisiert werden. Was du bis dahin tust, bleibt auf diesem Gerät und wird danach synchronisiert.';

  @override
  String syncLastCompleted(String time) {
    return 'Zuletzt abgeschlossen um $time';
  }

  @override
  String get syncNoRunYet =>
      'Seit dem Start der App wurde noch keine Synchronisierung abgeschlossen';

  @override
  String syncLastFailed(String time) {
    return 'Letzter Versuch fehlgeschlagen um $time';
  }

  @override
  String get syncNow => 'Jetzt synchronisieren';

  @override
  String syncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Änderungen warten auf die Synchronisierung',
      one: '1 Änderung wartet auf die Synchronisierung',
    );
    return '$_temp0';
  }

  @override
  String get syncTroubleLabel => 'Synchronisierung benötigt Aufmerksamkeit';

  @override
  String syncMismatchBanner(String server) {
    return 'Diese App kann nicht mehr mit $server synchronisieren. Aktualisiere sie, um weiter zu synchronisieren.';
  }

  @override
  String get syncMismatchMore => 'Mehr';

  @override
  String get tagsReadFailed => 'Die Tags konnten nicht gelesen werden.';

  @override
  String get notesReadFailed => 'Die Notizen konnten nicht gelesen werden.';

  @override
  String get pathsReadFailed => 'Die Lernpfade konnten nicht gelesen werden.';

  @override
  String get filesReadFailed => 'Die Dateien konnten nicht gelesen werden.';

  @override
  String get tagPickerTitle => 'Tags';

  @override
  String get tagPickerManage => 'Tags verwalten';

  @override
  String get tagPickerSearchLabel => 'Tag suchen oder erstellen';

  @override
  String tagPickerCreate(String name) {
    return '„$name“ erstellen';
  }

  @override
  String get tagSheetCreateTitle => 'Tag erstellen';

  @override
  String get tagSheetEditTitle => 'Tag bearbeiten';

  @override
  String get tagSheetNameLabel => 'Name';

  @override
  String get tagSheetNameHelper =>
      'Groß- und Kleinschreibung ergibt keinen neuen Tag: „Nomen“ und „nomen“ sind einer.';

  @override
  String tagSheetNameExists(String name) {
    return 'Den Tag „$name“ gibt es bereits.';
  }

  @override
  String tagSheetNameMerges(String name) {
    return 'Es gibt bereits einen Tag „$name“: Beim Speichern wird dieser mit ihm zusammengeführt.';
  }

  @override
  String get tagSheetColor => 'Farbe';

  @override
  String get tagSheetCreate => 'Erstellen';

  @override
  String get tagSheetSave => 'Speichern';

  @override
  String get tagManageTitle => 'Tags verwalten';

  @override
  String get tagManageEmpty => 'Noch keine Tags. Füge unten einen hinzu.';

  @override
  String get tagManageAdd => 'Tag hinzufügen';

  @override
  String tagManageRow(String name, int count) {
    return '$name ($count)';
  }

  @override
  String get tagManageEdit => 'Tag bearbeiten';

  @override
  String get tagManageHideJellyfin =>
      'Tags aus Jellyfin beim Lernen ausblenden';

  @override
  String get tagManageHideJellyfinHint =>
      'Die Serien, Folgen, Künstler und Songs, in denen Wörter vorkamen. Sie bleiben an den Karten, zum Filtern und Lernen.';

  @override
  String get tagManageDelete => 'Tag löschen';

  @override
  String tagDeleteTitle(String name) {
    return 'Tag „$name“ löschen?';
  }

  @override
  String tagDeleteMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Er wird auf all deinen Geräten von $count Karteikarten entfernt.',
      one: 'Er wird auf all deinen Geräten von 1 Karteikarte entfernt.',
      zero: 'Er ist an keiner Karteikarte.',
    );
    return '$_temp0';
  }

  @override
  String get tagDeleteConfirm => 'Löschen';

  @override
  String tagDeleted(String name) {
    return 'Tag „$name“ gelöscht';
  }

  @override
  String get studyQuiet => 'Ruhe beim Lernen';

  @override
  String get studyQuietHint =>
      'Benachrichtigungen bleiben still, solange eine Lernsitzung offen ist, und sind danach wieder wie vorher. Auf diesem Gerät.';

  @override
  String get studyQuietElsewhere =>
      'Apps können „Nicht stören“ oder Fokus hier nicht einschalten: Schalte es selbst ein, bevor du anfängst.';

  @override
  String get studySettingsTitle => 'Sitzungseinstellungen';

  @override
  String get studySettingsFilterByTags => 'Nach Tags filtern';

  @override
  String get studySettingsNoTags =>
      'Noch keine Inhalts-Tags. Füge deinen Karten Tags hinzu, um sie hier zu filtern.';

  @override
  String get studySettingsReset => 'Zurücksetzen';

  @override
  String get studySettingsSave => 'Speichern';

  @override
  String get studySettingsHeadsUpTitle => 'Achtung!';

  @override
  String get studySettingsHeadsUpBody =>
      'Die vorgenommenen Änderungen laden die Sitzung neu und dein aktueller Fortschritt geht verloren.';

  @override
  String get studySettingsApplyChanges => 'Änderungen übernehmen';

  @override
  String get studySettingsPerDay => ' / Tag';

  @override
  String studySettingsMoreTags(int count) {
    return '+$count weitere';
  }

  @override
  String get cardTagsLabel => 'Tags';

  @override
  String get cardTagsAdd => 'Tags hinzufügen';

  @override
  String get cardTagsEdit => 'Tags bearbeiten';

  @override
  String tagChipsOverflow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tags',
      one: '1 Tag',
    );
    return '+$_temp0';
  }

  @override
  String get cardHints => 'Hinweise';

  @override
  String cardHint(int number) {
    return 'Hinweis $number';
  }

  @override
  String get cardAddHint => 'Hinweis hinzufügen';

  @override
  String get cardRemoveHint => 'Hinweis entfernen';

  @override
  String get cardExplanation => 'Erklärung';

  @override
  String get cardAddExplanation => 'Erklärung hinzufügen';

  @override
  String get cardRemoveExplanation => 'Erklärung entfernen';

  @override
  String cardHintsSheetTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Hinweise',
      one: 'Hinweis',
    );
    return '$_temp0';
  }

  @override
  String get cardPreviousHint => 'Vorheriger Hinweis';

  @override
  String get cardNextHint => 'Nächster Hinweis';

  @override
  String get cardReport => 'Meldung';

  @override
  String get cardSenses => 'Wortbedeutungen';

  @override
  String get cardDictionaryEntry => 'Wörterbucheintrag';

  @override
  String get cardDictionaryVersion => 'Wörterbuchversion';

  @override
  String get dictionaryTitle => 'Wörterbuch';

  @override
  String dictionaryNamed(String words, String meanings) {
    return 'Wörterbuch $words–$meanings';
  }

  @override
  String studysetFromDictionaryNamed(String words, String meanings) {
    return 'Aus dem Wörterbuch $words–$meanings';
  }

  @override
  String languageName(String language) {
    String _temp0 = intl.Intl.selectLogic(
      language,
      {
        'de': 'Deutsch',
        'el': 'Griechisch',
        'en': 'Englisch',
        'ja': 'Japanisch',
        'ko': 'Koreanisch',
        'zh': 'Chinesisch',
        'other': '$language',
      },
    );
    return '$_temp0';
  }

  @override
  String get dictionarySearchHint =>
      'Ein Wort in Kanji, Kana oder Romaji, oder eine Bedeutung';

  @override
  String get dictionarySearchHintWords =>
      'Ein Wort, in jeder Form, oder eine Bedeutung';

  @override
  String dictionaryNothingFound(String query) {
    return 'Nichts gefunden für „$query“.';
  }

  @override
  String get dictionaryUnreachable =>
      'Das Wörterbuch ist gerade nicht erreichbar.';

  @override
  String get dictionaryRetry => 'Erneut versuchen';

  @override
  String get dictionaryAddFailed =>
      'Die Wörter konnten nicht hinzugefügt werden. Versuche es erneut.';

  @override
  String addDestination(String studyset) {
    return 'Ziel: $studyset';
  }

  @override
  String get addDestinationHint =>
      'Wohin neue Karteikarten kommen: in dieses Lernset oder eines seiner Themen';

  @override
  String get dictionaryMakingCards => 'Die Karteikarten werden erstellt…';

  @override
  String get dictionaryNone =>
      'Für die Sprache dieses Lernsets gibt es auf dieser Instanz kein Wörterbuch.';

  @override
  String get dictionaryAdd => 'Hinzufügen';

  @override
  String get dictionaryInStudyset => 'In diesem Lernset';

  @override
  String dictionaryAdded(String word) {
    return '„$word“ hinzugefügt.';
  }

  @override
  String get dictionaryLevels => 'Eine ganze Stufe hinzufügen';

  @override
  String get dictionaryLevelsHint =>
      'Jedes Wort einer Stufe wird eine Karteikarte, in der Reihenfolge ihrer Liste, mit Stufe und Wortart als Tags. Wörter, die schon in diesem Lernset sind, werden ausgelassen.';

  @override
  String get dictionaryLabelCommon => 'Häufig';

  @override
  String dictionaryAddLevel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Wörter hinzufügen',
      one: '1 Wort hinzufügen',
    );
    return '$_temp0';
  }

  @override
  String dictionaryAddingLevel(int done, int count) {
    return 'Wird hinzugefügt… $done von $count';
  }

  @override
  String dictionaryWordsAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Wörter hinzugefügt.',
      one: '1 Wort hinzugefügt.',
      zero: 'Keine neuen Wörter.',
    );
    return '$_temp0';
  }

  @override
  String dictionaryWordsSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count waren schon in diesem Lernset.',
      one: '1 war schon in diesem Lernset.',
    );
    return '$_temp0';
  }

  @override
  String dictionaryConfirmTitle(int count) {
    return '$count Wörter hinzufügen?';
  }

  @override
  String get dictionaryConfirmMessage =>
      'Jedes wird eine Karteikarte in diesem Lernset.';

  @override
  String get dictionaryConfirmAdd => 'Hinzufügen';

  @override
  String dictionaryCredits(String sources) {
    return 'Wörter aus $sources.';
  }

  @override
  String get dictionarySourcesTitle => 'Quellen';

  @override
  String get dictionaryLookUp => 'Im Wörterbuch nachschlagen';

  @override
  String get dictionaryCharacterSearchHint =>
      'Ein Kanji oder Kana, eine Lesung in Kana oder Romaji, oder eine Bedeutung';

  @override
  String get dictionaryTabWords => 'Wörter';

  @override
  String get dictionaryTabCharacters => 'Kanji & Kana';

  @override
  String get dictionaryTabCharactersChinese => 'Hanzi';

  @override
  String get dictionaryTabCharactersKorean => 'Hangul & Hanja';

  @override
  String get dictionaryTabCharactersGreek => 'Alphabet';

  @override
  String get dictionaryCharacterSearchHintChinese =>
      'Ein Schriftzeichen, sein Pinyin oder eine Bedeutung';

  @override
  String get dictionaryCharacterSearchHintKorean =>
      'Ein Hanja oder Hangul-Buchstabe, sein Laut oder eine Bedeutung';

  @override
  String get dictionaryCharacterSearchHintGreek =>
      'Ein Buchstabe oder sein Name';

  @override
  String get dictionaryGroupHsk => 'HSK-Stufen';

  @override
  String get dictionaryGroupCommonCharacters => 'Häufig gebraucht';

  @override
  String get dictionaryGroupHongKongGrades => 'Schuljahre in Hongkong';

  @override
  String get dictionaryGroupHangul => 'Hangul';

  @override
  String get dictionaryGroupEducationHanja => 'In Schulen gelehrte Hanja';

  @override
  String get dictionaryGroupGreek => 'Buchstaben';

  @override
  String get dictionaryLabelHangul => 'Hangul-Buchstaben';

  @override
  String get dictionaryLabelEducationHanja => '1.800 Grund-Hanja';

  @override
  String get dictionaryLabelGreek => 'Griechisches Alphabet';

  @override
  String get dictionaryLabelCommonCharacters => '3.500 häufige Schriftzeichen';

  @override
  String get dictionaryLabelHiragana => 'Hiragana';

  @override
  String get dictionaryLabelKatakana => 'Katakana';

  @override
  String dictionaryGrade(int grade) {
    return 'Klasse $grade';
  }

  @override
  String get dictionaryLabelSecondary => 'Weiterführende Schule';

  @override
  String get dictionaryGroupKana => 'Kana';

  @override
  String get dictionaryGroupJlpt => 'JLPT-Stufen';

  @override
  String get dictionaryGroupGrades => 'Schuljahre';

  @override
  String dictionaryStrokes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Striche',
      one: '1 Strich',
    );
    return '$_temp0';
  }

  @override
  String get dictionaryTabRadicals => 'Radikale';

  @override
  String get dictionaryRadicalsHint =>
      'Die 214 Radikale, nach denen Wörterbücher Kanji ordnen, nach ihrer Strichzahl gruppiert. Wähle eins für die Kanji, die damit geschrieben werden.';

  @override
  String get dictionaryAllRadicals => 'Alle Radikale';

  @override
  String dictionaryRadicalNumber(int number) {
    return 'Radikal $number';
  }

  @override
  String dictionaryRadicalKanjiCount(int count) {
    return '$count Kanji';
  }

  @override
  String get dictionaryRadicalNone =>
      'Das Wörterbuch der Instanz hat unter diesem Radikal noch keine Kanji.';

  @override
  String get dictionaryCharacterLevelsHint =>
      'Jedes Schriftzeichen einer Stufe wird eine Karteikarte, in der Reihenfolge ihrer Liste, mit Stufe, Schuljahr oder Schrift als Tags. Schriftzeichen, die schon in diesem Lernset sind, werden ausgelassen.';

  @override
  String dictionaryAddCharacters(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Schriftzeichen hinzufügen',
      one: '1 Schriftzeichen hinzufügen',
    );
    return '$_temp0';
  }

  @override
  String dictionaryCharactersAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Schriftzeichen hinzugefügt.',
      one: '1 Schriftzeichen hinzugefügt.',
      zero: 'Keine neuen Schriftzeichen.',
    );
    return '$_temp0';
  }

  @override
  String dictionaryConfirmCharactersTitle(int count) {
    return '$count Schriftzeichen hinzufügen?';
  }

  @override
  String dictionaryCharacterCredits(String sources) {
    return 'Schriftzeichen aus $sources.';
  }

  @override
  String dictionaryUpdatesBehind(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Karteikarten sind hinter dem Wörterbuch zurück: Ihre Einträge wurden seitdem korrigiert.',
      one: '1 Karteikarte ist hinter dem Wörterbuch zurück: Ihr Eintrag wurde seitdem korrigiert.',
    );
    return '$_temp0';
  }

  @override
  String get dictionaryUpdatesTake => 'Korrekturen übernehmen';

  @override
  String dictionaryUpdatesTaken(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karteikarten aktualisiert.',
      one: '1 Karteikarte aktualisiert.',
    );
    return '$_temp0';
  }

  @override
  String dictionaryUpdatesToSettle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count haben dort auch eine Änderung von dir: Öffne sie, um zu wählen.',
      one: 'Eine hat dort auch eine Änderung von dir: Öffne sie, um zu wählen.',
    );
    return '$_temp0';
  }

  @override
  String get dictionaryUpdatesFailed =>
      'Die Korrekturen konnten nicht übernommen werden. Versuche es erneut.';

  @override
  String get kanjiStrokeOrder => 'Strichfolge';

  @override
  String get kanjiPlayAgain => 'Noch einmal abspielen';

  @override
  String get kanjiNoStrokes =>
      'Für dieses Schriftzeichen gibt es keine Strichfolge.';

  @override
  String get kanjiComponents => 'Bestandteile';

  @override
  String get studySettingsCharacters => 'Schriftzeichen';

  @override
  String get studySettingsWriteByHand => 'Von Hand schreiben';

  @override
  String get studySettingsWriteByHandDescription =>
      'Kanji, Hanzi, Hanja, Kana, Hangul und Wörter in ihnen schreibst du Strich für Strich, jeder Strich wird gleich geprüft, nach einem eigenen Plan (ein koreanisches Wort Buchstabe für Buchstabe). Geschriebene Wörter werden weder abgefragt noch getippt.';

  @override
  String get writingHint => 'Tipp';

  @override
  String get writingShow => 'Zeigen';

  @override
  String writingMistakes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fehler',
      one: '1 Fehler',
      zero: 'Keine Fehler',
    );
    return '$_temp0';
  }

  @override
  String get writingWrongOrder => 'Noch nicht: Dieser Strich kommt später.';

  @override
  String get writingWrong => 'Das ist nicht der nächste Strich.';

  @override
  String writingSuggested(String rating) {
    return '$rating vorgeschlagen';
  }

  @override
  String get writingNoStrokes =>
      'Für diese Schriftzeichen gibt es keine Strichfolge: Bewerte, wie gut du sie wusstest.';

  @override
  String get aboutDictionaries => 'Wörterbücher dieser Instanz';

  @override
  String get aboutAppData => 'Daten in der App';

  @override
  String get cardReportTitle => 'Fehler melden';

  @override
  String get cardReportSubtitle =>
      'Markiere diese Karte, um sie später zu finden und zu korrigieren.';

  @override
  String get cardReportTypo => 'Tippfehler';

  @override
  String get cardReportGrammar => 'Grammatik';

  @override
  String get cardReportContent => 'Inhalt';

  @override
  String get cardReportOther => 'Sonstiges';

  @override
  String get cardReportNote => 'Notiz';

  @override
  String get cardReportNoteHint => 'Was muss korrigiert werden?';

  @override
  String get cardReportSubmit => 'Melden';

  @override
  String get cardReported => 'Zur Korrektur markiert';

  @override
  String get cardResolveReport => 'Meldung erledigen';

  @override
  String get cardReportResolved => 'Meldung erledigt';

  @override
  String get cardBuriedBadge => 'Zurückgestellt';

  @override
  String get cardMadeByAssistant =>
      'Von einem Assistenten erstellt. Die Markierung verschwindet, sobald die Karte bearbeitet wird.';

  @override
  String get cardUnbury => 'Zurückstellung aufheben';

  @override
  String get cardTileBuried => 'Karteikarte bis morgen zurückgestellt';

  @override
  String get cardTileUnburied => 'Karteikarte nicht mehr zurückgestellt';

  @override
  String get cardDeleteTitle => 'Karteikarte löschen?';

  @override
  String get cardDeleteMessage =>
      'Diese Karteikarte wird aus dem Lernset entfernt. Du kannst dies für einige Sekunden rückgängig machen.';

  @override
  String get cardDeleted => 'Karteikarte gelöscht';

  @override
  String get cardFilter => 'Filtern';

  @override
  String get cardFilterAllTags => 'Alle Tags';

  @override
  String get cardFilterOff => 'Filter entfernen';

  @override
  String get cardFiltersClear => 'Filter zurücksetzen';

  @override
  String get cardFilterNothing => 'Keine Karteikarte passt zu den Filtern.';

  @override
  String get cardListFailed => 'Die Karten konnten nicht gelesen werden.';

  @override
  String get cardListMore => 'Mehr';

  @override
  String get cardListManageTags => 'Tags verwalten';

  @override
  String get composerTitle => 'Karteikarten erstellen';

  @override
  String composerTitleFor(String title) {
    return 'Karteikarten erstellen für „$title“';
  }

  @override
  String get composerEditTitle => 'Karteikarten bearbeiten';

  @override
  String composerEditTitleFor(String title) {
    return 'Karteikarten bearbeiten in „$title“';
  }

  @override
  String get composerSaving => 'Wird gespeichert…';

  @override
  String get composerSaveFailed =>
      'Speichern fehlgeschlagen – erneut versuchen';

  @override
  String get composerAllSaved => 'Alle Änderungen gespeichert';

  @override
  String get composerNewFlashcard => 'Neue Karteikarte';

  @override
  String get composerCollapseStack => 'Stapel einklappen';

  @override
  String get composerExpandStack => 'Stapel ausklappen';

  @override
  String get composerStatusSaving => 'Wird gespeichert';

  @override
  String get composerStatusSaved => 'Gespeichert';

  @override
  String get composerStatusFailed => 'Speichern fehlgeschlagen';

  @override
  String get composerStatusUnfinished => 'Nicht fertig';

  @override
  String composerUnfinished(String reason) {
    return 'Nicht fertig, daher nur auf diesem Gerät aufbewahrt und noch nicht gelernt. $reason';
  }

  @override
  String composerGapField(String field) {
    return 'Fülle „$field“ aus.';
  }

  @override
  String get composerGapAnswers => 'Füge mindestens zwei Antworten hinzu.';

  @override
  String get composerGapEmptyAnswer => 'Fülle jede Antwort aus.';

  @override
  String get composerGapRightAnswer =>
      'Markiere mindestens eine Antwort als richtig.';

  @override
  String get composerGapRegion => 'Wähle die Region auf der Karte.';

  @override
  String get composerGapMeaning => 'Füge eine Bedeutung hinzu.';

  @override
  String get composerGapMatching =>
      'Füge mindestens zwei Kategorien und zwei Elemente hinzu und ordne jedes Element einer Kategorie zu, sodass keine leer bleibt.';

  @override
  String get composerGapRecall => 'Füge eine Bedeutung oder eine Lesung hinzu.';

  @override
  String get composerGapConflict =>
      'Wähle unten für jeden Teil die Version, die du behalten möchtest.';

  @override
  String get composerKeepWritten => 'Mein Geschriebenes behalten';

  @override
  String composerWritten(String field) {
    return '$field: dein Geschriebenes';
  }

  @override
  String get composerSaveFailedInline => 'Speichern fehlgeschlagen.';

  @override
  String get composerRetry => 'Erneut versuchen';

  @override
  String get composerEmptyPane => 'Füge eine Karteikarte hinzu, um loszulegen.';

  @override
  String get composerKindFlashcard => 'Karteikarte';

  @override
  String get composerKindVocabulary => 'Vokabel';

  @override
  String get composerKindMatching => 'Zuordnung';

  @override
  String get composerKindMap => 'Landkarte';

  @override
  String get composerKindCharacter => 'Schriftzeichen';

  @override
  String get composerLabelFront => 'Vorderseite';

  @override
  String get composerLabelQuestion => 'Frage';

  @override
  String get composerLabelExpression => 'Ausdruck';

  @override
  String get composerLabelPrompt => 'Aufgabe';

  @override
  String get composerLabelCharacter => 'Schriftzeichen';

  @override
  String get composerLabelBack => 'Rückseite';

  @override
  String get composerLabelAnswers => 'Antworten';

  @override
  String get composerLabelAnswer => 'Antwort';

  @override
  String get composerPlaceholderFront => 'Frage hinzufügen';

  @override
  String get composerPlaceholderExpression => 'Ausdruck hinzufügen';

  @override
  String get composerPlaceholderPrompt => 'Aufgabe hinzufügen';

  @override
  String get composerPlaceholderCharacter => 'Kanji oder Kana hinzufügen';

  @override
  String get composerAddAnswer => 'Antwort hinzufügen';

  @override
  String get composerCorrectAnswer => 'Richtige Antwort';

  @override
  String get composerWrongAnswer => 'Falsche Antwort';

  @override
  String get composerOneAnswerRight =>
      'Mindestens eine Antwort muss richtig sein.';

  @override
  String get composerRemoveAnswer => 'Antwort entfernen';

  @override
  String composerPin(String field) {
    return '$field anheften: für die nächste Karte behalten';
  }

  @override
  String composerUnpin(String field) {
    return '$field nicht mehr anheften: für die nächste Karte leeren';
  }

  @override
  String get composerTags => 'Tags';

  @override
  String get composerAddTags => 'Tags hinzufügen';

  @override
  String get composerMoreActions => 'Weitere Aktionen';

  @override
  String get composerDuplicate => 'Duplizieren';

  @override
  String get composerClearFields => 'Felder leeren';

  @override
  String get composerDelete => 'Löschen';

  @override
  String get composerDeleteTitle => 'Diese Karteikarte löschen?';

  @override
  String get composerDeleteDraftMessage =>
      'Der Entwurf wird aus dieser Sitzung entfernt. Er wurde noch nicht gespeichert.';

  @override
  String get composerDeleteSavedMessage =>
      'Die Karteikarte wird auf all deinen Geräten aus dem Lernset entfernt.';

  @override
  String composerDiscardTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nicht gespeicherte Karteikarten verwerfen?',
      one: 'Nicht gespeicherte Karteikarte verwerfen?',
    );
    return '$_temp0';
  }

  @override
  String composerDiscardMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Karteikarten wurden noch nicht gespeichert. Wenn du jetzt gehst, werden sie verworfen.',
      one: '1 Karteikarte wurde noch nicht gespeichert. Wenn du jetzt gehst, wird sie verworfen.',
    );
    return '$_temp0';
  }

  @override
  String get composerDiscardConfirm => 'Verwerfen';

  @override
  String get composerStillSavingTitle => 'Wird noch gespeichert';

  @override
  String get composerStillSavingMessage =>
      'Deine Änderung wird noch gespeichert. Das dauert gerade länger als sonst, etwa während einer großen Synchronisierung. Du kannst gehen: Sie bleibt auf diesem Gerät aufbewahrt und wird spätestens gespeichert, wenn du diese Karteikarten wieder öffnest.';

  @override
  String get composerStillSavingLeave => 'Verlassen';

  @override
  String get composerStillSavingStay => 'Bleiben';

  @override
  String get composerConflict =>
      'Diese Karteikarte wurde auf zwei Arten zugleich geändert: auf zwei deiner Geräte oder von dir und durch eine Korrektur im Wörterbuch oder eine neue Veröffentlichung dessen, wovon es kopiert ist. Wähle unten für jeden Teil die Version, die du behalten möchtest.';

  @override
  String get composerKeepThis => 'Diese behalten';

  @override
  String get formatRuby => 'Text darüber (Aussprache, Übersetzung)';

  @override
  String get formatRubyFurigana => 'Furigana (eine Lesung über dem Text)';

  @override
  String get formatRubyPinyin => 'Pinyin (über den Schriftzeichen)';

  @override
  String get formatRubyZhuyin => 'Zhuyin (über den Schriftzeichen)';

  @override
  String get formatRubyHangul => 'Hangul (eine Lesung über den Hanja)';

  @override
  String get rubyTitle => 'Text darüber';

  @override
  String get rubyTitleFurigana => 'Furigana';

  @override
  String get rubyTitlePinyin => 'Pinyin';

  @override
  String get rubyTitleZhuyin => 'Zhuyin';

  @override
  String get rubyTitleHangul => 'Hangul-Lesung';

  @override
  String get rubyText => 'Text';

  @override
  String get rubyHint => 'z. B. eine Aussprache oder eine Übersetzung';

  @override
  String get rubyReading => 'Lesung';

  @override
  String get rubyReadingHint => 'In Kana, z. B. かんじ';

  @override
  String get rubyHintPinyin => 'Mit Tonzeichen, z. B. hànzì';

  @override
  String get rubyHintZhuyin => 'Mit Tonzeichen, z. B. ㄏㄢˋ ㄗˋ';

  @override
  String get rubyHintHangul => 'In Hangul, z. B. 한자';

  @override
  String get rubySave => 'Speichern';

  @override
  String get rubyRemove => 'Entfernen';

  @override
  String get vocabularyReading => 'Lesung';

  @override
  String get vocabularyReadingHint => 'Kana-Lesung';

  @override
  String get vocabularyMeanings => 'Bedeutungen';

  @override
  String get vocabularyPrimaryMeaningHint => 'Hauptbedeutung';

  @override
  String get vocabularyMeaningHint => 'Bedeutung';

  @override
  String get vocabularyAddMeaning => 'Bedeutung hinzufügen';

  @override
  String get vocabularyRemoveMeaning => 'Bedeutung entfernen';

  @override
  String get vocabularyGlossHint => 'Übersetzung';

  @override
  String get vocabularyAddGloss => 'Übersetzung hinzufügen';

  @override
  String get vocabularyRemoveGloss => 'Übersetzung entfernen';

  @override
  String get vocabularyAddSense => 'Wortbedeutung hinzufügen';

  @override
  String get vocabularyRemoveSense => 'Wortbedeutung entfernen';

  @override
  String get characterPrimaryMeaningHint =>
      'Hauptbedeutung, bei Kana die Umschrift';

  @override
  String get characterOnReadings => 'On-Lesungen';

  @override
  String get characterOnReadingsHint =>
      'Aus dem Chinesischen, in Katakana: ショク、ジキ';

  @override
  String get characterKunReadings => 'Kun-Lesungen';

  @override
  String get characterKunReadingsHint =>
      'Japanisch, in Hiragana, Okurigana nach einem Punkt: た.べる';

  @override
  String get characterOn => 'On';

  @override
  String get characterKun => 'Kun';

  @override
  String get characterPinyin => 'Pinyin';

  @override
  String get characterEum => 'Eum';

  @override
  String get characterHun => 'Hun';

  @override
  String get characterPinyinReadings => 'Pinyin';

  @override
  String get characterPinyinReadingsHint =>
      'Mit Tonzeichen oder Ziffern: shuǐ, shui3';

  @override
  String get characterEumReadings => 'Laute (Eum)';

  @override
  String get characterEumReadingsHint => 'Sinokoreanisch, in Hangul: 수';

  @override
  String get characterHunReadings => 'Koreanische Bedeutungen (Hun)';

  @override
  String get characterHunReadingsHint =>
      'Koreanische Wörter für seine Bedeutung, in Hangul: 물';

  @override
  String get characterPrimaryMeaningHintLetter =>
      'Hauptbedeutung, bei Buchstaben der Laut';

  @override
  String get composerPlaceholderCharacterChinese => 'Schriftzeichen hinzufügen';

  @override
  String get composerPlaceholderCharacterKorean =>
      'Hanja oder Hangul-Buchstaben hinzufügen';

  @override
  String get composerPlaceholderCharacterGreek => 'Buchstaben hinzufügen';

  @override
  String get vocabularyReadingHintPinyin =>
      'Pinyin, mit Tonzeichen oder Ziffern';

  @override
  String get vocabularyReadingHintPronunciation =>
      'Aussprache, wo sie von der Schreibung abweicht';

  @override
  String get matchingCategories => 'Kategorien';

  @override
  String get matchingCategoriesHint =>
      'Die Ablagekarten, auf die Lernende Elemente ziehen. Jede Kategorie braucht mindestens ein Element, daher kann eine Karte nicht mehr Kategorien als Elemente haben.';

  @override
  String matchingCategory(int number) {
    return 'Kategorie $number';
  }

  @override
  String get matchingAddCategory => 'Kategorie hinzufügen';

  @override
  String get matchingAddCategoryBlocked =>
      'Füge zuerst ein Element hinzu: Eine Karte kann nicht mehr Kategorien als Elemente haben';

  @override
  String get matchingRemoveCategory => 'Kategorie entfernen';

  @override
  String get matchingMinCategories => 'Mindestens zwei Kategorien erforderlich';

  @override
  String get matchingItems => 'Elemente';

  @override
  String get matchingItemsHint =>
      'Die ziehbaren Elemente. Ordne jedes Element seiner richtigen Kategorie zu: Ein nicht zugeordnetes Element kann nie richtig platziert werden.';

  @override
  String matchingItem(int number) {
    return 'Element $number';
  }

  @override
  String get matchingAddItem => 'Element hinzufügen';

  @override
  String get matchingUnassigned => 'Nicht zugeordnet';

  @override
  String get matchingRemoveItem => 'Element entfernen';

  @override
  String get matchingMinItems => 'Mindestens zwei Elemente erforderlich';

  @override
  String get cardTileOptions => 'Optionen';

  @override
  String get cardTileEdit => 'Bearbeiten';

  @override
  String get cardTileDelete => 'Löschen';

  @override
  String get cardTileUntitled => 'Unbenannt';

  @override
  String get cardTileConflict => 'Auf zwei Geräten geändert';

  @override
  String get studyClose => 'Sitzung schließen';

  @override
  String get studyReviewsDueTitle => 'Fällige Wiederholungen';

  @override
  String studyReviewsDueBody(int reviews, int news) {
    String _temp0 = intl.Intl.pluralLogic(
      reviews,
      locale: localeName,
      other: '$reviews Karten sind',
      one: '1 Karte ist',
    );
    String _temp1 = intl.Intl.pluralLogic(
      news,
      locale: localeName,
      other: 'Wenn du jetzt $news neue Karten lernst',
      one: 'Wenn du jetzt 1 neue Karte lernst',
    );
    return '$_temp0 zur Wiederholung fällig. $_temp1, erhöht das deine Wiederholungslast.';
  }

  @override
  String get studyReviewsDueAllTagsNote =>
      '„Zuerst wiederholen“ arbeitet den gesamten Rückstand über alle Tags hinweg ab – dein Tag-Filter greift erst wieder, wenn er abgebaut ist.';

  @override
  String get studyReviewFirst => 'Zuerst wiederholen';

  @override
  String get studyLearnAnyway => 'Trotzdem lernen';

  @override
  String get studySettingsTagFilterPausedForBacklog =>
      'Diese Sitzung arbeitet deinen Wiederholungsrückstand über alle Tags hinweg ab, deshalb schränken diese Tags sie nicht ein. Ab der nächsten Sitzung greifen sie wieder.';

  @override
  String get studyBuryCard => 'Bis morgen zurückstellen';

  @override
  String get studyCardBuried => 'Karte bis morgen zurückgestellt';

  @override
  String get studyUndo => 'Rückgängig machen';

  @override
  String get studyLockScreen => 'Bildschirm sperren';

  @override
  String get studyUnlock => 'Entsperren';

  @override
  String get studyTapToUnlock => 'Zum Entsperren tippen';

  @override
  String get studyLoadFailed => 'Diese Sitzung konnte nicht gelesen werden.';

  @override
  String get studyRatingFailed =>
      'Deine Bewertung konnte nicht gespeichert werden. Bewerte die Karte noch einmal.';

  @override
  String get studyRetry => 'Erneut versuchen';

  @override
  String get studyScopeTitle => 'Lernumfang';

  @override
  String get studyScopeDescription =>
      'Dieses Lernset hat Unter-Lernsets. Wähle, welche Karten wiederholt werden sollen.';

  @override
  String get studyScopeEverythingTitle => 'Alles';

  @override
  String get studyScopeEverythingSubtitle =>
      'Dieses Lernset und alle Unter-Lernsets';

  @override
  String get studyScopeSelfTitle => 'Nur dieses Lernset';

  @override
  String get studyScopeSelfSubtitle => 'Karten in Unter-Lernsets überspringen';

  @override
  String get studyBackFirstOn =>
      'Rückseite der Karten wird zuerst gezeigt: tippe zum Zurückschalten';

  @override
  String get studyBackFirstOff => 'Rückseite der Karten zuerst zeigen';

  @override
  String studyShortcut(String key) {
    return 'Tastenkürzel: [$key]';
  }

  @override
  String get studyKeySpace => 'Leertaste';

  @override
  String get studyShowAnswer => 'Antwort anzeigen';

  @override
  String get studyCheck => 'Prüfen';

  @override
  String studyComesBackIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'nach $count Karten',
      one: 'nach 1 Karte',
    );
    return '$_temp0';
  }

  @override
  String get studyComesBackAtEnd => 'am Ende';

  @override
  String get studyComesBackNow => 'sofort';

  @override
  String get studySelectAll => 'Wähle alle zutreffenden aus';

  @override
  String get studySelectOne => 'Wähle die richtige Antwort';

  @override
  String get studyMatchingInstructions => 'AUF DIE KARTEN OBEN ZIEHEN';

  @override
  String get studyMatchingAllPlaced => 'Alle platziert';

  @override
  String get studyMatchingDropHere => 'Hier ablegen';

  @override
  String get studyMapTapPrompt => 'Tippe auf eine Region, um zu antworten';

  @override
  String studyMapSelected(String label) {
    return 'Ausgewählt: $label';
  }

  @override
  String get studyCorrect => 'Richtig';

  @override
  String studyCorrectLabel(String label) {
    return 'Richtig — $label';
  }

  @override
  String studyMapAnswer(String answer) {
    return 'Antwort: $answer';
  }

  @override
  String studyMapPickedAnswer(String picked, String answer) {
    return 'Du hast $picked gewählt · Antwort: $answer';
  }

  @override
  String get studyRatingBad => 'Schlecht';

  @override
  String get studyRatingOk => 'OK';

  @override
  String get studyRatingGood => 'Gut';

  @override
  String get studyRatingPerfect => 'Perfekt';

  @override
  String get studyPastLimits => 'Das war das Tageslimit. Weitermachen?';

  @override
  String studyMoreNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Noch eine Runde: $count neue Karteikarten',
      one: 'Noch eine Runde: 1 neue Karteikarte',
    );
    return '$_temp0';
  }

  @override
  String studyReviewAhead(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karten vorzeitig wiederholen',
      one: '1 Karte vorzeitig wiederholen',
    );
    return '$_temp0';
  }

  @override
  String get studyNothingTitle => 'Gerade nichts zu lernen';

  @override
  String get studyNothingBody =>
      'Komm später wieder, wenn mehr Karten fällig sind.';

  @override
  String studyNextDue(String interval) {
    return 'Bis zur nächsten fälligen Karte: $interval.';
  }

  @override
  String get studyDone => 'Fertig';

  @override
  String get studySessionComplete => 'Sitzung abgeschlossen';

  @override
  String studyProgressReviewed(int reviewed, int total) {
    return '$reviewed / $total wiederholt';
  }

  @override
  String studyReviewedCount(int reviewed) {
    return '$reviewed wiederholt';
  }

  @override
  String get studyStatCards => 'Karten';

  @override
  String get studyStatAccuracy => 'Genauigkeit';

  @override
  String get studyStatTime => 'Zeit';

  @override
  String studyDurationSec(int sec) {
    return '$sec Sek.';
  }

  @override
  String studyDurationMin(int min) {
    return '$min Min.';
  }

  @override
  String studyDurationMinSec(int min, int sec) {
    return '$min Min. $sec Sek.';
  }

  @override
  String get studyLeaveTitle => 'Diese Lernsitzung verlassen?';

  @override
  String studyLeaveRated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Deine bisherigen Bewertungen sind gespeichert, aber die $count noch verbleibenden Karten in dieser Runde werden verworfen, wenn du jetzt gehst.',
      one: 'Deine bisherigen Bewertungen sind gespeichert, aber die letzte Karte in dieser Runde wird verworfen, wenn du jetzt gehst.',
    );
    return '$_temp0';
  }

  @override
  String studyLeaveUnrated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Du hast noch keine der $count Karten in dieser Runde bewertet — beim Verlassen endet die Sitzung, ohne Fortschritt dafür zu speichern.',
      one: 'Du hast diese Karte noch nicht bewertet — beim Verlassen endet die Sitzung, ohne Fortschritt für diese Runde zu speichern.',
    );
    return '$_temp0';
  }

  @override
  String get studyLeaveConfirm => 'Verlassen';

  @override
  String get studyKeepStudying => 'Weiter lernen';

  @override
  String studyInMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count Min.',
      one: 'in 1 Min.',
    );
    return '$_temp0';
  }

  @override
  String studyInHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count Stunden',
      one: 'in 1 Stunde',
    );
    return '$_temp0';
  }

  @override
  String studyInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count Tagen',
      one: 'in 1 Tag',
    );
    return '$_temp0';
  }

  @override
  String studyInMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count Monaten',
      one: 'in 1 Monat',
    );
    return '$_temp0';
  }

  @override
  String studyInYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count Jahren',
      one: 'in 1 Jahr',
    );
    return '$_temp0';
  }

  @override
  String get studyContinue => 'Weiterlernen';

  @override
  String get studyPrevious => 'Vorherige Karte';

  @override
  String get studySkipCard => 'Karte überspringen';

  @override
  String studyMinutes(int count) {
    return '$count Min.';
  }

  @override
  String studyHours(int count) {
    return '$count Std.';
  }

  @override
  String studyDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tage',
      one: '1 Tag',
    );
    return '$_temp0';
  }

  @override
  String studyMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Monate',
      one: '1 Monat',
    );
    return '$_temp0';
  }

  @override
  String studyYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Jahre',
      one: '1 Jahr',
    );
    return '$_temp0';
  }

  @override
  String studyFilteredBy(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Eingegrenzt durch $count Tag-Filter',
      one: 'Eingegrenzt durch 1 Tag-Filter',
    );
    return '$_temp0';
  }

  @override
  String get studySettingsCardsPerRound => 'Karten pro Runde';

  @override
  String get studySettingsNewPerDay => 'Neue Karten pro Tag';

  @override
  String get studyOptionsTitle => 'Lernoptionen';

  @override
  String get studyOptionsDescription =>
      'Wie viele Karten dieses Lernset pro Tag bringt und welche zuerst kommen, auf all deinen Geräten. Die Lernsets darin behalten ihre eigenen.';

  @override
  String get studyOptionsReviewsPerDay => 'Wiederholungen pro Tag';

  @override
  String get studyOptionsOrder => 'Reihenfolge';

  @override
  String get studyOptionsReviewsFirst => 'Wiederholungen zuerst';

  @override
  String get studyOptionsMixed => 'Gemischt';

  @override
  String get studyOptionsNewFirst => 'Neue zuerst';

  @override
  String get studyOptionsReset => 'Standard wiederherstellen';

  @override
  String get studySettingsUnlimited => 'Unbegrenzt';

  @override
  String get studySettingsSortBy => 'Sortieren nach';

  @override
  String get studySettingsLearnMode => 'Lernmodus';

  @override
  String get studyModeSpaced => 'Verteilte Wiederholung';

  @override
  String get studyModeSpacedHint =>
      'Fällige Karten nach ihrem Zeitplan; Bewertungen verschieben sie.';

  @override
  String get studyModeCram => 'Pauken';

  @override
  String get studyModeCramHint =>
      'Geh jede Karte durch, ohne die Zeitpläne zu ändern.';

  @override
  String get studySettingsVocabulary => 'Vokabeln';

  @override
  String get studySettingsMultipleChoice => 'Multiple Choice';

  @override
  String get studySettingsQuizMcDescription =>
      'Zeige Vokabelkarten als Multiple-Choice-Frage, mit falschen Antworten aus anderen Vokabeln in diesem Set.';

  @override
  String get studySettingsTypeReading => 'Lesung eintippen';

  @override
  String get studySettingsTypeReadingDescription =>
      'Wörter mit Kanji fragen nach ihrer Lesung, in Kana getippt (Romaji werden beim Tippen zu Kana); chinesische Wörter nach ihrem Pinyin (Tonziffern werden zu Tonzeichen: aus ni3 wird nǐ).';

  @override
  String get studyTypedHint => 'Die Lesung, in Kana oder Romaji';

  @override
  String get studyTypedHintPinyin =>
      'Das Pinyin, mit Tonziffern oder Tonzeichen';

  @override
  String get studyTypedRight => 'Richtig';

  @override
  String studyTypedWrong(String answer) {
    return 'Du hast $answer getippt';
  }

  @override
  String get studyAspectMeaning => 'Bedeutung';

  @override
  String get studyAspectReading => 'Lesung';

  @override
  String get studyAspectExpression => 'Ausdruck';

  @override
  String get studyAspectMixed => 'Gemischt';

  @override
  String get studySettingsAspectDescription =>
      'Was abgefragt wird — die Bedeutung, die Lesung (Kana, Pinyin) oder der Ausdruck selbst (bei angezeigter Bedeutung). „Gemischt“ variiert Bedeutung und Lesung pro Karte; Karten, die nicht abgefragt werden können, bleiben ein normales Umdrehen.';

  @override
  String get studySortOldestFirst => 'Älteste zuerst';

  @override
  String get studySortRandom => 'Zufällig';

  @override
  String get studySortNewestFirst => 'Neueste zuerst';

  @override
  String get studyLimitNewPerDay => 'Neue Karten pro Tag begrenzen';

  @override
  String get studyLimitReviewsPerDay => 'Wiederholungen pro Tag begrenzen';

  @override
  String get studysetMenuReset => 'Fortschritt zurücksetzen';

  @override
  String get studysetResetTitle => 'Fortschritt zurücksetzen?';

  @override
  String get studysetResetMessage =>
      'Was du auswählst, beginnt darin und in den enthaltenen Lernsets auf all deinen Geräten von vorn. Dein Lernverlauf bleibt erhalten. Du kannst dies für einige Sekunden rückgängig machen.';

  @override
  String get studysetResetCards => 'Karteikarten';

  @override
  String studysetResetCardsDetail(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karteikarten beginnen wieder als neu',
      one: '1 Karteikarte beginnt wieder als neu',
    );
    return '$_temp0';
  }

  @override
  String get studysetResetPdfs => 'Lesefortschritt der PDFs';

  @override
  String studysetResetPdfsDetail(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count PDFs werden wieder ab der ersten Seite gelesen',
      one: '1 PDF wird wieder ab der ersten Seite gelesen',
    );
    return '$_temp0';
  }

  @override
  String get studysetResetPaths => 'Lernpfade';

  @override
  String studysetResetPathsDetail(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Lernpfade beginnen wieder beim ersten Schritt',
      one: '1 Lernpfad beginnt wieder beim ersten Schritt',
    );
    return '$_temp0';
  }

  @override
  String get studysetResetNothing => 'Darin gibt es noch keinen Fortschritt.';

  @override
  String get studysetResetConfirm => 'Zurücksetzen';

  @override
  String get studysetResetDone => 'Fortschritt zurückgesetzt';

  @override
  String get mapUnknown =>
      'Diese Landkarte braucht eine neuere Version der App.';

  @override
  String get mapPickRegion =>
      'Wähle einen Teil der Karte, dann tippe auf die Region, die die Frage beantwortet. Winzige Orte haben einen Ring; wo Ringe dicht liegen, zoome hinein.';

  @override
  String get mapNonePicked => 'Noch keine Region gewählt';

  @override
  String get mapPickTitle => 'Region wählen';

  @override
  String get mapNameJapan => 'Japan';

  @override
  String get mapNameWorld => 'Welt';

  @override
  String get mapPrefectures => 'Präfekturen';

  @override
  String get mapZoomNote => 'Strg + Scrollen zum Zoomen';

  @override
  String get mapZoomNoteMac => '⌘ + Scrollen zum Zoomen';

  @override
  String get mapGroupHokkaido => 'Hokkaidō';

  @override
  String get mapGroupTohoku => 'Tōhoku';

  @override
  String get mapGroupKanto => 'Kantō';

  @override
  String get mapGroupChubu => 'Chūbu';

  @override
  String get mapGroupKansai => 'Kansai';

  @override
  String get mapGroupChugoku => 'Chūgoku';

  @override
  String get mapGroupShikoku => 'Shikoku';

  @override
  String get mapGroupKyushu => 'Kyūshū';

  @override
  String get mapGroupOkinawa => 'Okinawa';

  @override
  String get mapGroupEurope => 'Europa';

  @override
  String get mapGroupAfrica => 'Afrika';

  @override
  String get mapGroupWestAsia => 'Westasien';

  @override
  String get mapGroupSouthAsia => 'Zentral- und Südasien';

  @override
  String get mapGroupEastAsia => 'Ostasien';

  @override
  String get mapGroupSoutheastAsia => 'Südostasien';

  @override
  String get mapGroupNorthAmerica => 'Nordamerika';

  @override
  String get mapGroupCentralAmerica => 'Mittelamerika und Karibik';

  @override
  String get mapGroupSouthAmerica => 'Südamerika';

  @override
  String get mapGroupOceania => 'Ozeanien';

  @override
  String get composerPlaceholderQuestion => 'Frage hinzufügen';

  @override
  String get composerLabelRegion => 'Antwort';

  @override
  String get composerRegionPick =>
      'Tippen, um die Region auf der Karte zu wählen';

  @override
  String get homeStreakTooltip => 'Lernserie';

  @override
  String get homeEditTitle => 'Startseite bearbeiten';

  @override
  String get homeArrange => 'Widgets anordnen';

  @override
  String get homeDone => 'Fertig';

  @override
  String get homeDragToReorder => 'Zum Umsortieren ziehen';

  @override
  String homeShowWidget(String label) {
    return '$label anzeigen';
  }

  @override
  String homeHideWidget(String label) {
    return '$label ausblenden';
  }

  @override
  String get homeAllHidden => 'Alle Widgets sind ausgeblendet';

  @override
  String get homeAllHiddenBody =>
      'Blende einige wieder ein, um dein Dashboard zu füllen.';

  @override
  String get homeCustomise => 'Anpassen';

  @override
  String get homeWidgetGoal => 'Tagesziel';

  @override
  String get homeWidgetWeek => 'Wochenübersicht';

  @override
  String get homeWidgetActivity => 'Aktivitäts-Heatmap';

  @override
  String get homeActivityTitle => 'Deine Aktivität';

  @override
  String streakDays(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tage in Folge',
      one: '1 Tag in Folge',
    );
    return '$_temp0';
  }

  @override
  String get streakStart => 'Lerne heute, um deine Lernserie zu starten.';

  @override
  String get streakGrow =>
      'Bleib dran: Lerne mindestens einmal am Tag, um deine Lernserie auszubauen.';

  @override
  String get streakFirstDay =>
      'Wiederhole heute ein paar Karten, um den ersten Tag zu entfachen.';

  @override
  String get streakComeBack =>
      'Komm morgen wieder, um deine Lernserie zu halten.';

  @override
  String get streakKeepAlive =>
      'Lerne heute, um deine Lernserie am Leben zu halten.';

  @override
  String get goalEditTitle => 'Lernziel bearbeiten';

  @override
  String get goalSetTitle => 'Lernziel festlegen';

  @override
  String get goalDescriptionDaily =>
      'Wiederhole jeden Tag eine bestimmte Anzahl Karteikarten. Jede Karte, die du bewertest, zählt.';

  @override
  String get goalDescriptionWeekly =>
      'Wiederhole jede Woche ab Montag eine bestimmte Anzahl Karteikarten. Jede Karte, die du bewertest, zählt.';

  @override
  String get goalPeriod => 'Zeitraum';

  @override
  String get goalPerDay => 'Pro Tag';

  @override
  String get goalPerWeek => 'Pro Woche';

  @override
  String get goalCardsPerDay => 'Karten pro Tag';

  @override
  String get goalCardsPerWeek => 'Karten pro Woche';

  @override
  String get goalSave => 'Ziel speichern';

  @override
  String get goalRemove => 'Ziel entfernen';

  @override
  String get goalEmptySubtitle =>
      'Wiederhole jeden Tag oder jede Woche eine feste Anzahl Karten.';

  @override
  String get goalDailyHeadline => 'Tagesziel';

  @override
  String get goalWeeklyHeadline => 'Wochenziel';

  @override
  String goalProgressToday(int reviewed, int target) {
    return '$reviewed von $target Karten heute';
  }

  @override
  String goalProgressThisWeek(int reviewed, int target) {
    return '$reviewed von $target Karten diese Woche';
  }

  @override
  String get goalMet => 'Ziel erreicht: gut gemacht!';

  @override
  String goalRemaining(int count) {
    return 'Noch $count';
  }

  @override
  String get weekToday => 'Heute';

  @override
  String get weekPreviousDay => 'Vorheriger Tag';

  @override
  String get weekNextDay => 'Nächster Tag';

  @override
  String get weekRestDay => 'Ruhetag';

  @override
  String get heatmapLess => 'Weniger';

  @override
  String get heatmapMore => 'Mehr';

  @override
  String heatmapTotal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Aktivitäten im letzten Jahr',
      one: '1 Aktivität im letzten Jahr',
    );
    return '$_temp0';
  }

  @override
  String heatmapDay(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Aktivitäten',
      one: '1 Aktivität',
    );
    return '$_temp0 · $date';
  }

  @override
  String get commonCancel => 'Abbrechen';

  @override
  String get commonSave => 'Speichern';

  @override
  String get commonClose => 'Schließen';

  @override
  String get moreInfo => 'Weitere Informationen';

  @override
  String get moreInfoCreated => 'Erstellt';

  @override
  String get moreInfoModified => 'Zuletzt geändert';

  @override
  String get moreInfoItemId => 'Element-ID';

  @override
  String get moreInfoStudysetId => 'Lernset-ID';

  @override
  String get moreInfoPdfId => 'PDF-Quellen-ID';

  @override
  String get moreInfoParentId => 'Übergeordnete ID';

  @override
  String get moreInfoFile => 'Datei';

  @override
  String get moreInfoReviews => 'Wiederholungen';

  @override
  String get moreInfoReviewCount => 'Anzahl Wiederholungen';

  @override
  String get moreInfoLastReviewed => 'Zuletzt wiederholt';

  @override
  String get commonTryAgain => 'Erneut versuchen';

  @override
  String get personDataFailed =>
      'Die Daten dieses Geräts konnten nicht geöffnet werden.';

  @override
  String get sessionUnreachable => 'Der Server war nicht erreichbar.';

  @override
  String get notFoundGone =>
      'Das gibt es nicht mehr. Vielleicht wurde es auf einem anderen Gerät gelöscht.';

  @override
  String get studysetBackToLibrary => 'Zurück zur Bibliothek';

  @override
  String get fileImage => 'Bild';

  @override
  String get fileSound => 'Audio';

  @override
  String get fileImageUnavailable =>
      'Dieses Bild ist noch nicht auf diesem Gerät. Es erscheint, sobald es hochgeladen ist und du online bist.';

  @override
  String get fileImageUnreadable =>
      'Dieses Bild kann nicht angezeigt werden. Die Datei ist vielleicht beschädigt oder in einem Format, das dieses Gerät nicht lesen kann.';

  @override
  String get fileFromElsewhere => 'Dateien aus dem Web werden nicht angezeigt.';

  @override
  String get filePlaySound => 'Audio abspielen';

  @override
  String get fileStopSound => 'Audio stoppen';

  @override
  String get fileSoundUnavailable =>
      'Diese Audiodatei ist noch nicht auf diesem Gerät. Du kannst sie abspielen, sobald sie hochgeladen ist und du online bist.';

  @override
  String get fileSoundUnplayable =>
      'Diese Audiodatei kann nicht abgespielt werden. Die Datei ist vielleicht beschädigt oder in einem Format, das dieses Gerät nicht abspielen kann.';

  @override
  String get fileImages => 'Bilder';

  @override
  String get fileSounds => 'Audiodateien';

  @override
  String get fileNotAnImage =>
      'Diese Datei ist kein Bild, das die App anzeigen kann.';

  @override
  String get fileNotASound =>
      'Diese Datei ist keine Audiodatei, die die App abspielen kann.';

  @override
  String fileTooLarge(int megabytes) {
    return 'Diese Datei ist größer als $megabytes MB.';
  }

  @override
  String get fileAfterCreate =>
      'Bilder und Töne lassen sich hinzufügen, sobald das Lernset erstellt ist.';

  @override
  String get fileNotKept =>
      'Die Datei konnte nicht auf diesem Gerät gespeichert werden.';

  @override
  String get fileRemoveImage => 'Bild entfernen';

  @override
  String get fileRemoveSound => 'Audio entfernen';

  @override
  String get blockCallout => 'Hinweisbox';

  @override
  String get blockSpoiler => 'Spoiler';

  @override
  String get calloutNote => 'Notiz';

  @override
  String get calloutInfo => 'Info';

  @override
  String get calloutTip => 'Tipp';

  @override
  String get calloutSuccess => 'Erfolg';

  @override
  String get calloutQuestion => 'Frage';

  @override
  String get calloutWarning => 'Warnung';

  @override
  String get calloutDanger => 'Gefahr';

  @override
  String get calloutQuote => 'Zitat';

  @override
  String get calloutOptions => 'Hinweisbox-Optionen';

  @override
  String get calloutEditTitle => 'Titel bearbeiten…';

  @override
  String get calloutFoldedAtFirst => 'Anfangs eingeklappt';

  @override
  String get calloutRemove => 'Hinweisbox entfernen';

  @override
  String get calloutShow => 'Einblenden';

  @override
  String get calloutHide => 'Ausblenden';

  @override
  String get calloutWriteInside => 'Hineinschreiben';

  @override
  String get calloutTitleDialog => 'Titel der Hinweisbox';

  @override
  String get calloutTitleLabel => 'Titel';

  @override
  String get calloutTitleHelper =>
      'Lass ihn leer, um den Namen des Typs anzuzeigen.';

  @override
  String get spoilerReveal => 'Aufdecken';

  @override
  String get spoilerPlaceholder => 'Versteckter Text, per Tippen aufgedeckt';

  @override
  String get blockFormula => 'Formel';

  @override
  String get formatInlineMath => 'Formel in der Zeile';

  @override
  String get formulaTitle => 'Formel';

  @override
  String get formulaInLineTitle => 'Formel in der Zeile';

  @override
  String get formulaPreview => 'Vorschau';

  @override
  String get formulaPreviewEmpty => 'Hier erscheint die Formel';

  @override
  String get formulaLatex => 'LaTeX';

  @override
  String get formulaLatexHelper =>
      '\\\\ beginnt eine neue Zeile in aligned, cases oder einer Matrix.';

  @override
  String get formulaEmpty => 'Eine leere Formel. Tippe, um sie zu schreiben.';

  @override
  String get formulaEdit => 'Formel bearbeiten';

  @override
  String get formulaRemove => 'Formel entfernen';

  @override
  String get blockYoutube => 'YouTube-Video';

  @override
  String get youtubeLink => 'YouTube-Link';

  @override
  String get youtubeLinkHelper => 'Füge einen Link von YouTube ein.';

  @override
  String get youtubeNotFound => 'In diesem Link ist kein YouTube-Video.';

  @override
  String get youtubeFound => 'Video gefunden.';

  @override
  String youtubeFoundFrom(String time) {
    return 'Video gefunden, Start bei $time.';
  }

  @override
  String get youtubeCaption => 'Beschriftung';

  @override
  String get youtubeCaptionHelper =>
      'Wird anstelle des Videos angezeigt, bis es abgespielt wird.';

  @override
  String get youtubeVideo => 'YouTube-Video';

  @override
  String get youtubeSource => 'YouTube';

  @override
  String youtubeFrom(String time) {
    return 'YouTube · ab $time';
  }

  @override
  String get youtubeEdit => 'Video bearbeiten';

  @override
  String get youtubePlay => 'Video abspielen';

  @override
  String get youtubeOpen => 'Auf YouTube öffnen';

  @override
  String get youtubeRemove => 'Video entfernen';

  @override
  String get youtubeBroken =>
      'Der Link dieses Videos kann nicht gelesen werden.';

  @override
  String get youtubeNotOpened => 'YouTube konnte nicht geöffnet werden.';

  @override
  String get blockStudyButton => 'Lernbutton';

  @override
  String get studyButtonDefaultLabel => 'Lernen';

  @override
  String get studyButtonStudyset => 'Lernset';

  @override
  String get studyButtonTag => 'Karten';

  @override
  String get studyButtonAllCards => 'Alle Karten';

  @override
  String get studyButtonLabel => 'Beschriftung';

  @override
  String get studyButtonTopics => 'Mit seinen Themen';

  @override
  String get studyButtonBackFirst => 'Rückseite zuerst';

  @override
  String get studyButtonBackFirstHelper =>
      'Karten mit Vorder- und Rückseite sowie Vokabelkarten fragen ihre Rückseite ab.';

  @override
  String studyButtonWithTag(String tag) {
    return 'Mit Tag $tag';
  }

  @override
  String get studyButtonAlone => 'Ohne seine Themen';

  @override
  String get studyButtonEdit => 'Lernbutton bearbeiten';

  @override
  String get studyButtonRemove => 'Lernbutton entfernen';

  @override
  String get studyButtonBroken =>
      'Dieser Lernbutton gibt nicht an, was gelernt werden soll.';

  @override
  String get studyButtonGone => 'Dieses Lernset gibt es nicht mehr.';

  @override
  String get pdfPageField => 'PDF-Seite';

  @override
  String get webPassageField => 'Stelle im Web';

  @override
  String get webSourceAddress => 'Adresse';

  @override
  String get studysetTabFiles => 'Dateien';

  @override
  String get pdfUploadMenu => 'Datei hochladen';

  @override
  String get pdfFileType => 'PDFs und Markdown';

  @override
  String pdfAdded(String title) {
    return '„$title“ hinzugefügt.';
  }

  @override
  String get pdfNotPdf => 'Diese Datei ist kein PDF.';

  @override
  String pdfTooLarge(int megabytes) {
    return 'Dieses PDF ist größer als $megabytes MB.';
  }

  @override
  String get pdfDuplicateTitle => 'PDF schon vorhanden';

  @override
  String pdfDuplicateMessage(String title) {
    return 'Diese Datei ist „$title“ und liegt schon in diesem Lernset. Als Kopie hinzufügen oder das vorhandene behalten?';
  }

  @override
  String get pdfDuplicateKeep => 'Vorhandenes behalten';

  @override
  String get pdfDuplicateAdd => 'Kopie hinzufügen';

  @override
  String get filesEmpty => 'Noch keine Dateien';

  @override
  String get filesEmptyHint =>
      'Nutze „Material hinzufügen → Datei hochladen“, um eines hinzuzufügen.';

  @override
  String get filesSort => 'Sortieren';

  @override
  String get filesSortCustom => 'Eigene Reihenfolge';

  @override
  String get filesSortName => 'Name (A–Z)';

  @override
  String get filesSortNewest => 'Neueste zuerst';

  @override
  String get filesSortOldest => 'Älteste zuerst';

  @override
  String get filesSortLargest => 'Größte zuerst';

  @override
  String pdfPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Seiten',
      one: '1 Seite',
    );
    return '$_temp0';
  }

  @override
  String pdfPercentRead(int percent) {
    return '$percent % gelesen';
  }

  @override
  String get pdfDeadlineMet => 'Lesefrist eingehalten';

  @override
  String pdfDeadlineUpcoming(int days, int pages) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days Tagen',
      one: '1 Tag',
    );
    return 'Beginnt in $_temp0 – $pages/Tag geplant';
  }

  @override
  String pdfDeadlinePassed(int pages) {
    String _temp0 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: '$pages Seiten',
      one: '1 Seite',
    );
    return 'Frist abgelaufen – noch $_temp0';
  }

  @override
  String pdfDeadlineToday(int pages) {
    String _temp0 = intl.Intl.pluralLogic(
      pages,
      locale: localeName,
      other: '$pages Seiten',
      one: '1 Seite',
    );
    return 'Heute fällig – noch $_temp0';
  }

  @override
  String pdfDeadlinePace(int pages, int target, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days Tagen',
      one: '1 Tag',
    );
    return '$pages/Tag, um in $_temp0 Seite $target zu erreichen';
  }

  @override
  String get pdfOptions => 'Aktionen';

  @override
  String get pdfRename => 'Umbenennen';

  @override
  String get pdfRenameTitle => 'PDF umbenennen';

  @override
  String get pdfRenameLabel => 'Titel';

  @override
  String get pdfSetDeadline => 'Lesefrist festlegen';

  @override
  String get pdfEditDeadline => 'Lesefrist bearbeiten';

  @override
  String get pdfMarkFinished => 'Als abgeschlossen markieren';

  @override
  String get pdfResetReading => 'Lesefortschritt zurücksetzen';

  @override
  String get pdfResetTitle => 'Lesefortschritt zurücksetzen?';

  @override
  String pdfResetMessage(String title) {
    return 'Wie weit du „$title“ gelesen hast, wird vergessen. Das PDF, seine Karteikarten und Notizen bleiben.';
  }

  @override
  String get pdfResetConfirm => 'Zurücksetzen';

  @override
  String get pdfMoreInfo => 'Weitere Infos';

  @override
  String get pdfInfoFileName => 'Dateiname';

  @override
  String get pdfInfoSize => 'Größe';

  @override
  String get pdfInfoPages => 'Seiten';

  @override
  String get pdfInfoUnknown => 'Bekannt, sobald es geöffnet wurde';

  @override
  String get pdfDelete => 'Löschen';

  @override
  String get pdfDeleteTitle => 'PDF löschen?';

  @override
  String pdfDeleteMessage(String title) {
    return '„$title“ wird samt Lesefortschritt aus diesem Lernset entfernt. Karteikarten und Notizen, die daraus entstanden sind, bleiben.';
  }

  @override
  String get pdfDeleteConfirm => 'Löschen';

  @override
  String get pdfDeleted => 'PDF gelöscht';

  @override
  String get deadlineSheetSet => 'Lesefrist festlegen';

  @override
  String get deadlineSheetEdit => 'Lesefrist bearbeiten';

  @override
  String get deadlineSheetHelp =>
      'Erreiche bis zu einem Tag eine bestimmte Seite. Der Fortschritt folgt der weitesten Seite, die du beim Lesen erreichst.';

  @override
  String deadlineReachPageOf(int count) {
    return 'Seite erreichen (von $count)';
  }

  @override
  String get deadlineReachPage => 'Seite erreichen';

  @override
  String get deadlineDecrease => 'Verringern';

  @override
  String get deadlineIncrease => 'Erhöhen';

  @override
  String get deadlineChapter => 'Oder ein Kapitel abschließen';

  @override
  String deadlineChapterEntry(String title, int page) {
    return '$title  ·  bis S. $page';
  }

  @override
  String get deadlineBy => 'Bis';

  @override
  String get deadlineStart => 'Beginn am';

  @override
  String get deadlineStartToday => 'Heute';

  @override
  String get deadlineStartReset => 'Heute beginnen';

  @override
  String get deadlineStartHelp =>
      'Das Tagespensum zählt ab diesem Tag. Bis dahin wartet das PDF unter „Demnächst“.';

  @override
  String get deadlineSave => 'Frist speichern';

  @override
  String get deadlineRemove => 'Frist entfernen';

  @override
  String get readerMissing =>
      'Dieses PDF ist noch nicht auf diesem Gerät. Es wartet noch darauf, vom Gerät hochgeladen zu werden, das es hinzugefügt hat; es öffnet sich, sobald das geschehen ist und du online bist.';

  @override
  String get bookNotFetched =>
      'Dieses Buch ist noch nicht auf diesem Gerät. Versuch es noch einmal, um es von deinem Jellyfin herunterzuladen.';

  @override
  String get readerFoundOnJellyfin => 'Auf deinem Jellyfin gefunden';

  @override
  String get readerTakeFromJellyfin => 'Von dort herunterladen';

  @override
  String get readerJellyfinOther =>
      'Die Datei auf deinem Jellyfin ist nicht dieses PDF: Ihr Inhalt unterscheidet sich von der hinzugefügten.';

  @override
  String get booksSuggested => 'Vorschläge von deinem Jellyfin';

  @override
  String get booksSuggestedAdd => 'Hinzufügen';

  @override
  String get booksSuggestedBrowse => 'In Jellyfin stöbern';

  @override
  String get booksSuggestedDismiss => 'Ausblenden';

  @override
  String get readerUnreadable =>
      'Diese Datei kann nicht als PDF gelesen werden.';

  @override
  String get readerBack => 'Zurück zum Lernset';

  @override
  String get readerSearch => 'PDF durchsuchen';

  @override
  String get readerFitWidth => 'An Breite anpassen';

  @override
  String get readerFitHeight => 'An Höhe anpassen';

  @override
  String get readerZoomIn => 'Vergrößern';

  @override
  String get readerZoomOut => 'Verkleinern';

  @override
  String get readerSetZoom => 'Zoom festlegen';

  @override
  String get readerZoomTitle => 'Zoom';

  @override
  String get readerZoomApply => 'Anwenden';

  @override
  String get readerFullscreen => 'Vollbild';

  @override
  String get readerExitFullscreen => 'Vollbild verlassen';

  @override
  String get readerPreviousPage => 'Vorherige Seite';

  @override
  String get readerNextPage => 'Nächste Seite';

  @override
  String readerPageOf(int count) {
    return '/ $count';
  }

  @override
  String get readerFindHint => 'Im PDF suchen';

  @override
  String readerMatchOf(int current, int total) {
    return '$current von $total';
  }

  @override
  String get readerPreviousMatch => 'Vorheriger Treffer';

  @override
  String get readerNextMatch => 'Nächster Treffer';

  @override
  String get readerCloseSearch => 'Suche schließen';

  @override
  String get readerExpand => 'Ausklappen';

  @override
  String get readerCollapse => 'Einklappen';

  @override
  String get readerTabFlashcards => 'Karteikarten';

  @override
  String get readerTabNotes => 'Notizen';

  @override
  String get readerCardCreated => 'Karteikarte erstellt';

  @override
  String get readerCardDeleteTitle => 'Karteikarte löschen?';

  @override
  String get readerCardDeleteMessage =>
      'Die Karteikarte wird samt ihrem Lernverlauf gelöscht.';

  @override
  String get readerCardDeleteConfirm => 'Löschen';

  @override
  String get readerFrontMatter => 'Vorspann';

  @override
  String readerPage(int page) {
    return 'Seite $page';
  }

  @override
  String get readerByPage => 'Seite';

  @override
  String get readerByChapter => 'Kapitel';

  @override
  String get readerCardsEmpty =>
      'Wähle Text aus, um im Nu Karteikarten zu erstellen';

  @override
  String get readerCardsEmptyHint =>
      'Wähle die wichtigen Zeilen aus und schicke sie in eine Frage oder eine Antwort, oder nutze „Karteikarte erstellen“.';

  @override
  String get readerCreateCard => 'Karteikarte erstellen';

  @override
  String get readerEditCard => 'Karteikarte bearbeiten';

  @override
  String get readerBackToCards => 'Zurück zu den Karteikarten';

  @override
  String readerReferencedPage(int page) {
    return 'Referenzierte Seite: $page';
  }

  @override
  String readerUseCurrentPage(int page) {
    return 'Aktuelle verwenden ($page)';
  }

  @override
  String get readerQuestion => 'Frage';

  @override
  String get readerAnswer => 'Antwort';

  @override
  String get readerKeepOpen => 'Erstellungsmodus geöffnet lassen';

  @override
  String get readerClear => 'Leeren';

  @override
  String get readerCreate => 'Erstellen';

  @override
  String get readerUntitledCard => 'Unbenannte Karteikarte';

  @override
  String get readerCardOptions => 'Kartenoptionen';

  @override
  String get readerNoteSaved => 'Gespeichert';

  @override
  String get readerNoteEditing => 'Wird bearbeitet…';

  @override
  String get readerNoteSaving => 'Wird gespeichert…';

  @override
  String get readerNoteFailed => 'Speichern fehlgeschlagen';

  @override
  String get readerToQuestion => 'Frage';

  @override
  String get readerToAnswer => 'Antwort';

  @override
  String get readerToNote => 'Notizen';

  @override
  String get readerLineBreaksJoined =>
      'Zeilenumbrüche zusammengeführt (tippen zum Beibehalten)';

  @override
  String get readerLineBreaksKept =>
      'Zeilenumbrüche beibehalten (tippen zum Zusammenführen)';

  @override
  String get blockScreenshot => 'Bildschirmfoto der Seite';

  @override
  String get readerCaptureCancel => 'Bildschirmfoto abbrechen';

  @override
  String get readerCaptureHint =>
      'Ziehe über den Teil der Seite, den du behalten willst';

  @override
  String get readerCaptureFailed =>
      'Die Seite konnte nicht dargestellt werden. Versuche es erneut, sobald sie geladen ist.';

  @override
  String get readerScreenshotSaved => 'Bildschirmfoto gespeichert';

  @override
  String get imageOpenPdfPage => 'PDF auf dieser Seite öffnen';

  @override
  String get homeWidgetPickUp => 'Weiterlernen';

  @override
  String get homePickUpPlaceholder =>
      'Die Lernsets, die du lernst, das zuletzt gelernte zuerst';

  @override
  String homePickUpStudied(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Vor $days Tagen gelernt',
      one: 'Gestern gelernt',
      zero: 'Heute gelernt',
    );
    return '$_temp0';
  }

  @override
  String homePickUpLearned(int percent) {
    return '$percent % gelernt';
  }

  @override
  String homePickUpReview(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karten wiederholen',
      one: '1 Karte wiederholen',
    );
    return '$_temp0';
  }

  @override
  String homePickUpLearn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count neue Karten lernen',
      one: '1 neue Karte lernen',
    );
    return '$_temp0';
  }

  @override
  String homePickUpReviewAndLearn(int reviews, int fresh) {
    return '$reviews wiederholen, $fresh neue lernen';
  }

  @override
  String get homePickUpDone => 'Fertig für heute';

  @override
  String get homePickUpKeepGoing => 'Weitermachen';

  @override
  String homePickUpMore(int count) {
    return '$count weitere zeigen';
  }

  @override
  String get homePickUpFewer => 'Weniger zeigen';

  @override
  String get homeWidgetDeadlines => 'PDF-Lesefristen';

  @override
  String get deadlinesTitle => 'Lesefristen';

  @override
  String get deadlinesCurrent => 'Aktuell';

  @override
  String get deadlinesUpcoming => 'Demnächst';

  @override
  String deadlinesProgress(int furthest, int target, String when) {
    return 'S. $furthest/$target · $when';
  }

  @override
  String get deadlinePassedShort => 'Frist abgelaufen';

  @override
  String get deadlineDueTodayShort => 'heute fällig';

  @override
  String deadlineDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'noch $days Tage',
      one: 'noch 1 Tag',
    );
    return '$_temp0';
  }

  @override
  String deadlineToPageToday(int page) {
    return 'heute bis S. $page';
  }

  @override
  String deadlineStartsIn(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days Tagen',
      one: '1 Tag',
    );
    return 'Beginnt in $_temp0';
  }

  @override
  String get deadlinesPlaceholder => 'Erscheint, sobald du Lesefristen hast';

  @override
  String get deadlinesOpenTimeline => 'Zeitleiste öffnen';

  @override
  String get timelineTitle => 'Lesefristen-Zeitleiste';

  @override
  String get timelineEmpty => 'Noch keine Lesefristen';

  @override
  String get timelineEmptyHint =>
      'Lege für ein PDF eine Lesefrist fest, um sie hier zu sehen.';

  @override
  String get timelineToday => 'Heute';

  @override
  String timelinePages(int furthest, int target) {
    return 'S. $furthest/$target';
  }

  @override
  String chapterFinished(String chapter, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karten',
      one: 'Karte',
    );
    return '„$chapter“ fertig gelesen – die $_temp0 lernen, die du erstellt hast?';
  }

  @override
  String get chapterStudyNow => 'Jetzt lernen';

  @override
  String get chapterDismiss => 'Schließen';

  @override
  String get deadlineChapterLoading => 'Kapitel werden geladen…';

  @override
  String fileSizeKb(int size) {
    return '$size KB';
  }

  @override
  String fileSizeMb(String size) {
    return '$size MB';
  }

  @override
  String pdfPageShort(int page) {
    return 'S. $page';
  }

  @override
  String get ankiImportMenu => 'Aus Anki importieren';

  @override
  String get ankiImportFileType => 'Anki-Stapel';

  @override
  String get ankiImportTitle => 'Anki-Stapel importieren';

  @override
  String get ankiImportOptionsTitle =>
      'Wie sollen Unterstapel importiert werden?';

  @override
  String get ankiImportReading => 'Stapel wird gelesen…';

  @override
  String ankiImportSummary(int cards) {
    String _temp0 = intl.Intl.pluralLogic(
      cards,
      locale: localeName,
      other: '$cards Karten.',
      one: '1 Karte.',
    );
    return '$_temp0';
  }

  @override
  String ankiImportSummaryDecks(int cards, int decks) {
    String _temp0 = intl.Intl.pluralLogic(
      cards,
      locale: localeName,
      other: '$cards Karten',
      one: '1 Karte',
    );
    return '$_temp0 in $decks Unterstapeln.';
  }

  @override
  String get ankiImportModeFlatten => 'In dieses Lernset zusammenführen';

  @override
  String get ankiImportModeFlattenSubtitle =>
      'Alle Karten hierher importieren und die Unterstapel ignorieren.';

  @override
  String get ankiImportModeSubStudysets => 'Als Unter-Lernsets nachbilden';

  @override
  String get ankiImportModeSubStudysetsSubtitle =>
      'Die Unterstapel nachbilden: Jeder Unterstapel wird ein verschachteltes Lernset.';

  @override
  String get ankiImportModeTag => 'Karten nach Unterstapel taggen';

  @override
  String get ankiImportModeTagSubtitle =>
      'Alle Karten hier behalten, getaggt mit jedem Unterstapel, aus dem sie stammen.';

  @override
  String get ankiImportProgress => 'Lernfortschritt importieren';

  @override
  String get ankiImportProgressSubtitle =>
      'Den Wiederholungsverlauf aus Anki übernehmen: Karten machen dort weiter, wo sie aufgehört haben. Neue Karten bleiben neu.';

  @override
  String ankiImportMedia(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Medien übernehmen ($count Dateien)',
      one: 'Medien übernehmen (1 Datei)',
    );
    return '$_temp0';
  }

  @override
  String get ankiImportMediaSubtitle =>
      'Bilder und Töne des Stapels auf den Karten behalten.';

  @override
  String ankiImportMediaMayNotFit(String size, String left) {
    return 'Die Dateien belegen $size MB, mehr als die $left MB, die dir noch bleiben: Was nicht hineinpasst, bleibt auf diesem Gerät, und deine anderen Geräte zeigen es nicht an.';
  }

  @override
  String get ankiImportConfirm => 'Importieren';

  @override
  String get ankiImportNotAPackage =>
      'Das ist kein Anki-Stapel. Exportiere in Anki einen Stapel als .apkg-Datei und importiere diese.';

  @override
  String get ankiImportNewerFormat =>
      'Dieser Stapel stammt aus einer neueren Anki-Version, die diese App noch nicht kennt. Exportiere ihn erneut mit „Ältere Anki-Versionen unterstützen“.';

  @override
  String get ankiImportUnreadable =>
      'Dieser Stapel ist beschädigt und kann nicht gelesen werden.';

  @override
  String get ankiImportNeedsWebAssembly =>
      'Dieser Browser führt Halkyon ohne WebAssembly aus, das zum Lesen eines Anki-Stapels nötig ist. Importiere ihn in einem aktuellen Firefox, Chrome oder Safari oder in der App auf einem Gerät.';

  @override
  String get ankiImportBrokeOff =>
      'Der Import wurde abgebrochen. Die bis dahin importierten Karten bleiben erhalten.';

  @override
  String ankiImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karteikarten aus Anki importiert.',
      one: '1 Karteikarte aus Anki importiert.',
    );
    return '$_temp0';
  }

  @override
  String ankiImportedSubStudysets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karten in Unter-Lernsets importiert.',
      one: '1 Karte in Unter-Lernsets importiert.',
    );
    return '$_temp0';
  }

  @override
  String ankiImportedTagged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karten importiert und nach Unterstapel getaggt.',
      one: '1 Karte importiert und nach Unterstapel getaggt.',
    );
    return '$_temp0';
  }

  @override
  String ankiImportFilesSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Mediendateien konnten nicht importiert werden.',
      one: '1 Mediendatei konnte nicht importiert werden.',
    );
    return '$_temp0';
  }

  @override
  String get pomodoroTitle => 'Pomodoro';

  @override
  String get pomodoroFocus => 'Fokus';

  @override
  String get pomodoroShortBreak => 'Kurze Pause';

  @override
  String get pomodoroLongBreak => 'Lange Pause';

  @override
  String pomodoroFocusOf(int done, int total) {
    return 'Fokus $done von $total';
  }

  @override
  String get pomodoroStart => 'Starten';

  @override
  String get pomodoroPause => 'Pausieren';

  @override
  String get pomodoroResume => 'Fortsetzen';

  @override
  String get pomodoroSkip => 'Überspringen';

  @override
  String get pomodoroStop => 'Beenden';

  @override
  String get pomodoroPaused => 'Pausiert';

  @override
  String pomodoroPausedProfile(String profile) {
    return 'Pausiert · $profile';
  }

  @override
  String get pomodoroClassic => 'Klassisch';

  @override
  String get pomodoroUnnamed => 'Profil ohne Namen';

  @override
  String get pomodoroProfiles => 'Pomodoro-Profile';

  @override
  String get pomodoroChooseProfile => 'Profil wählen';

  @override
  String get pomodoroAddProfile => 'Profil hinzufügen';

  @override
  String get pomodoroEditProfile => 'Profil bearbeiten';

  @override
  String get pomodoroName => 'Name';

  @override
  String get pomodoroFocusLength => 'Fokus';

  @override
  String get pomodoroShortBreakLength => 'Kurze Pause';

  @override
  String get pomodoroLongBreakLength => 'Lange Pause';

  @override
  String pomodoroMinutes(int count) {
    return '$count Min.';
  }

  @override
  String get pomodoroNoLongBreak => 'Keine';

  @override
  String get pomodoroLongBreakAfter => 'Fokusphasen vor einer langen Pause';

  @override
  String get pomodoroAutoStartBreaks => 'Pausen von selbst starten';

  @override
  String get pomodoroAutoStartFocus =>
      'Fokus nach einer Pause von selbst starten';

  @override
  String get pomodoroDoNotDisturb => 'Nicht stören während des Fokus';

  @override
  String get pomodoroDoNotDisturbHint =>
      'Das Gerät bleibt still, während du dich konzentrierst; die Meldung am Ende des Fokus ist trotzdem zu hören.';

  @override
  String get pomodoroDoNotDisturbDenied =>
      'Die App darf dieses Gerät nicht stummschalten. Erlaube es in den Systemeinstellungen.';

  @override
  String get pomodoroDeleteProfile => 'Profil löschen';

  @override
  String pomodoroSummary(int focus, int shortBreak) {
    return '$focus Min. Fokus, $shortBreak Min. Pause';
  }

  @override
  String pomodoroSummaryLong(
    int focus,
    int shortBreak,
    int longBreak,
    int after,
  ) {
    return '$focus Min. Fokus, $shortBreak Min. Pause, $longBreak Min. nach $after';
  }

  @override
  String get pomodoroAlertFocusDone => 'Zeit für eine Pause';

  @override
  String get pomodoroAlertBreakDone => 'Zurück zum Fokus';

  @override
  String pomodoroAlertStarts(String phase) {
    return '$phase hat begonnen.';
  }

  @override
  String pomodoroAlertWaits(String phase) {
    return '$phase wartet auf dich.';
  }

  @override
  String get homeWidgetPomodoro => 'Pomodoro-Timer';

  @override
  String get pomodoroAlerts => 'Pomodoro-Meldungen';

  @override
  String pomodoroUntil(String time) {
    return 'Bis $time';
  }

  @override
  String pomodoroLeft(String left) {
    return 'Noch $left';
  }

  @override
  String pathImportAtStep(int step, String problem) {
    return 'Schritt $step: $problem';
  }

  @override
  String pathImportNotJson(String detail) {
    return 'Das ist kein JSON: $detail';
  }

  @override
  String get pathImportNoPath => 'ein „path“-Objekt fehlt.';

  @override
  String get pathImportNoTitle => 'der Pfad hat keinen „title“.';

  @override
  String get pathImportDescriptionNotText =>
      '„description“ des Pfads ist kein Text.';

  @override
  String get pathImportNotAnObject => 'kein Objekt.';

  @override
  String pathImportUnknownStepType(String detail) {
    return 'unbekannter „type“: $detail.';
  }

  @override
  String pathImportRightOptionMissing(String detail) {
    return 'die richtige Option $detail fehlt unter den Optionen.';
  }

  @override
  String get pathImportRightOptionsMissing =>
      'eine genannte richtige Option fehlt unter den Optionen.';

  @override
  String get pathImportNoPairing => 'kein „correct_pairing“.';

  @override
  String pathImportPairingTargetMissing(String detail) {
    return 'Elemente werden einem fehlenden Ziel zugeordnet: $detail.';
  }

  @override
  String get pathImportPairingIncomplete =>
      'jedes Element braucht genau ein Ziel.';

  @override
  String get pathImportNoPassage => 'keine „passage“.';

  @override
  String get pathImportBlanksMismatch =>
      'für jedes ___ in der Passage braucht es ein Wort in „blanks“.';

  @override
  String get pathImportBlockWithoutType => 'ein Block ohne „type“.';

  @override
  String get pathImportMalformedLevel =>
      'eine Überschrift mit fehlerhafter Ebene.';

  @override
  String get pathImportMalformedListItem => 'ein fehlerhafter Listenpunkt.';

  @override
  String get pathImportMalformedMath => 'ein fehlerhafter Formelblock.';

  @override
  String get pathImportMalformedCode => 'ein fehlerhafter Codeblock.';

  @override
  String pathImportUnknownBlock(String detail) {
    return 'ein unbekannter Block: $detail.';
  }

  @override
  String pathImportTextlessBlock(String detail) {
    return 'ein „$detail“ ohne „text“ oder „runs“.';
  }

  @override
  String get pathImportMalformedRun => 'ein fehlerhafter Textabschnitt.';

  @override
  String get pathImportListExpected => 'eine Liste wurde erwartet.';

  @override
  String pathImportNotText(String detail) {
    return '„$detail“ muss Text sein.';
  }

  @override
  String pathImportTooFew(String detail) {
    return 'es braucht mindestens zwei „$detail“.';
  }

  @override
  String get pathImportMalformedNumber => 'eine fehlerhafte Zahl.';

  @override
  String get pathImportTitleNotText => 'ein Titel muss Text sein.';

  @override
  String get pathImportMalformedSource =>
      'eine Quelle muss ein Objekt oder Text sein und ihre Teile Text.';

  @override
  String get pathImportMalformedTable =>
      'eine Tabelle braucht „rows“ aus Zellen, jede so lang wie die erste.';

  @override
  String pathImportMalformedCallout(String detail) {
    return 'eine Hinweisbox mit fehlerhaftem „$detail“.';
  }

  @override
  String pathImportNotInCallout(String detail) {
    return 'ein „$detail“ kann nicht in einer Hinweisbox stehen.';
  }

  @override
  String get pomodoroTopBarHint =>
      'Der Timer kann in der oberen Leiste von GNOME herunterzählen, mit seinen Knöpfen, sobald die Erweiterung „AppIndicator“ an ist.';

  @override
  String get pomodoroTopBarSetUp => 'Einrichten';

  @override
  String get pomodoroTopBarDismiss => 'Nicht mehr vorschlagen';

  @override
  String get cardBrowserTitle => 'Karteikarten';

  @override
  String cardBrowserTitleWithName(String title) {
    return '$title – Karteikarten';
  }

  @override
  String get cardBrowserWithSubstudysets => 'Mit seinen Unter-Lernsets';

  @override
  String get cardBrowserBrowse => 'Durchsuchen';

  @override
  String get cardBrowserBrowseTooltip => 'Karteikarten durchsuchen';

  @override
  String get cardBrowserStudy => 'Lernen';

  @override
  String get cardBrowserEditor => 'Editor';

  @override
  String get cardBrowserMore => 'Mehr';

  @override
  String get cardBrowserImport => 'Karteikarten importieren';

  @override
  String get cardBrowserList => 'Liste';

  @override
  String get cardBrowserGrid => 'Raster';

  @override
  String get cardBrowserDetail => 'Detail';

  @override
  String get cardBrowserSearch => 'Suchen';

  @override
  String get cardBrowserSort => 'Sortieren';

  @override
  String get cardBrowserSelect => 'Auswählen';

  @override
  String get cardBrowserSortManual => 'Eigene Reihenfolge';

  @override
  String get cardBrowserSortNewest => 'Neueste zuerst';

  @override
  String get cardBrowserSortOldest => 'Älteste zuerst';

  @override
  String get cardBrowserSortAlphabetical => 'A–Z (Vorderseite)';

  @override
  String get cardBrowserSortDue => 'Fällige zuerst';

  @override
  String get cardBrowserSearchHint => 'Karteikarten durchsuchen';

  @override
  String get cardBrowserFilterType => 'Art';

  @override
  String get cardBrowserTypeAll => 'Alle Karten';

  @override
  String get cardBrowserTypeFrontBack => 'Nur Frage und Antwort';

  @override
  String get cardBrowserTypeMultipleChoice => 'Nur Multiple Choice';

  @override
  String get cardBrowserTypeVocabulary => 'Nur Wörter';

  @override
  String get cardBrowserTypeMatching => 'Nur Zuordnungen';

  @override
  String get cardBrowserTypeMap => 'Nur Karten';

  @override
  String get cardBrowserTypeCharacter => 'Nur Schriftzeichen';

  @override
  String get cardBrowserFilterTag => 'Tag';

  @override
  String get cardBrowserFilterStatus => 'Stand';

  @override
  String get cardBrowserStatusNew => 'Neu';

  @override
  String get cardBrowserStatusLearning => 'Im Lernen';

  @override
  String get cardBrowserStatusDue => 'Fällig';

  @override
  String get cardBrowserStatusBuried => 'Zurückgestellt';

  @override
  String get cardBrowserStatusReported => 'Gemeldet';

  @override
  String get cardBrowserEmptyTitle => 'Noch keine Karteikarten';

  @override
  String get cardBrowserEmptyHint =>
      'Erstelle welche, um sie hier zu durchsuchen.';

  @override
  String get cardBrowserCreate => 'Karteikarten erstellen';

  @override
  String get cardBrowserNoMatches => 'Keine Karteikarte passt';

  @override
  String get cardBrowserNoMatchesHint =>
      'Versuche eine andere Suche oder einen anderen Filter.';

  @override
  String get cardBrowserClearFilters => 'Suche und Filter zurücksetzen';

  @override
  String get cardBrowserRetry => 'Erneut versuchen';

  @override
  String get cardBrowserPrevious => 'Vorige';

  @override
  String get cardBrowserNext => 'Nächste';

  @override
  String get cardBrowserBuried => 'Zurückgestellt';

  @override
  String get cardBrowserSelectAll => 'Alle auswählen';

  @override
  String get cardBrowserDeselectAll => 'Auswahl aufheben';

  @override
  String cardBrowserSelected(int count) {
    return '$count ausgewählt';
  }

  @override
  String get cardBrowserMove => 'Verschieben';

  @override
  String get cardBrowserEditTags => 'Tags bearbeiten';

  @override
  String cardBrowserEditTagsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tags von $count Karteikarten',
      one: 'Tags von 1 Karteikarte',
    );
    return '$_temp0';
  }

  @override
  String get cardBrowserEditTagsSome =>
      'Ein Strich: nur manche von ihnen haben ihn.';

  @override
  String get cardBrowserEditTagsApply => 'Übernehmen';

  @override
  String cardBrowserTagsEdited(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tags von $count Karteikarten geändert',
      one: 'Tags von 1 Karteikarte geändert',
    );
    return '$_temp0';
  }

  @override
  String get cardBrowserResetProgress => 'Fortschritt zurücksetzen';

  @override
  String get cardBrowserDelete => 'Löschen';

  @override
  String get cardBrowserMoreActions => 'Weitere Aktionen';

  @override
  String get cardBrowserDone => 'Fertig';

  @override
  String cardBrowserDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karteikarten gelöscht',
      one: '1 Karteikarte gelöscht',
    );
    return '$_temp0';
  }

  @override
  String cardBrowserMoveTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karteikarten verschieben nach',
      one: '1 Karteikarte verschieben nach',
    );
    return '$_temp0';
  }

  @override
  String cardBrowserMoved(int count, String title) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karteikarten nach „$title“ verschoben',
      one: '1 Karteikarte nach „$title“ verschoben',
    );
    return '$_temp0';
  }

  @override
  String get cardBrowserMoveFailed =>
      'Die Karteikarten ließen sich nicht verschieben und sind wieder, wo sie waren.';

  @override
  String get cardBrowserNoTags =>
      'Noch keine Tags. Erstelle Tags im Editor einer Karteikarte und weise sie dann hier zu.';

  @override
  String cardBrowserResetTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karteikarten neu beginnen?',
      one: '1 Karteikarte neu beginnen?',
    );
    return '$_temp0';
  }

  @override
  String get cardBrowserResetMessage =>
      'Sie gelten wieder als neu. Ihre Wiederholungen bleiben in deinem Verlauf und deinen Serien.';

  @override
  String get cardBrowserResetConfirm => 'Zurücksetzen';

  @override
  String cardBrowserReset(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karteikarten beginnen neu',
      one: '1 Karteikarte beginnt neu',
    );
    return '$_temp0';
  }

  @override
  String get studysetShare => 'Teilen';

  @override
  String get studysetSharePrivate => 'Teilen: privat';

  @override
  String get studysetSharePublished => 'Teilen: veröffentlicht';

  @override
  String get publishTitle => 'Veröffentlichen';

  @override
  String get publishPrivate =>
      'Nicht veröffentlicht · nur du siehst es in Halkyon';

  @override
  String publishPublished(int version, String date) {
    return 'Veröffentlicht · v$version · $date';
  }

  @override
  String get publishIntro =>
      'Eine Veröffentlichung ist dieses Lernset mit allem darin, so wie es jetzt ist. Andere können es finden, damit lernen und es kopieren. Jede Veröffentlichung bleibt, wie sie war; spätere Änderungen kommen in die nächste.';

  @override
  String get publishName => 'Name';

  @override
  String get publishNameHint => 'japanisch';

  @override
  String publishLocation(String location) {
    return 'Zu finden unter $location';
  }

  @override
  String get publishNameFixed =>
      'Fest, seit du zuerst veröffentlicht hast: andere verweisen darauf.';

  @override
  String get publishLicence => 'Lizenz';

  @override
  String get publishLicenceNone => 'Keine';

  @override
  String get publishLicenceOpen => 'Erlaubt das Veröffentlichen.';

  @override
  String get publishLicenceNoDerivatives =>
      'Erlaubt das Veröffentlichen, wie es ist: Lernende behalten ihre Änderungen für sich.';

  @override
  String get publishLicenceClosed =>
      'Erlaubt keine Weitergabe. Wähle unter Bearbeiten eine andere.';

  @override
  String publishLicenceNotOpen(String titles) {
    return 'Die Lizenzen dieser Lernsets erlauben keine Weitergabe: $titles';
  }

  @override
  String get publishNotes => 'Was sich geändert hat';

  @override
  String get publishNotesHint => 'Neu in dieser Veröffentlichung …';

  @override
  String get publishTags => 'Tags';

  @override
  String get publishTagsHint => 'Stabil, Serverpod 3 – Industrial';

  @override
  String get publishTagsInvalid => 'Höchstens 5 Tags mit je bis zu 60 Zeichen';

  @override
  String publishReleaseTagsOf(int version) {
    return 'Tags von v$version';
  }

  @override
  String get publishTagsMove =>
      'Ein Tag benennt eine Veröffentlichung: hier vergeben, verlässt es die, an der es war.';

  @override
  String get publishDescription => 'Beschreibung auf Entdecken';

  @override
  String get publishDescriptionAdd => 'Beschreibung hinzufügen';

  @override
  String get publishDescriptionHelp =>
      'Was andere auf Entdecken sehen, bevor sie es hinzufügen. Sie beginnt mit der des Lernsets; das Lernset behält seine eigene, wie sie ist.';

  @override
  String get publishReleases => 'Veröffentlichungen';

  @override
  String publishRelease(int version, String date) {
    return 'v$version · $date';
  }

  @override
  String publishButton(int version) {
    return 'v$version veröffentlichen';
  }

  @override
  String get publishNoProfile =>
      'Eine Veröffentlichung nennt dich mit deinem öffentlichen Profil. Lege zuerst eines an.';

  @override
  String get publishMakeProfile => 'Öffentliches Profil anlegen';

  @override
  String get publishConflicts =>
      'Diese wurden auf zwei Geräten verschieden geändert. Kläre sie zuerst:';

  @override
  String get publishConflictsElsewhere =>
      'Einige Karteikarten, Notizen oder Schritte wurden auf zwei Geräten verschieden geändert. Synchronisiere, dann versuche es noch einmal.';

  @override
  String get publishUntitled => 'Ohne Titel';

  @override
  String get publishFilesMissing =>
      'Einige Dateien sind noch nicht auf deiner Instanz angekommen. Versuche es gleich noch einmal.';

  @override
  String get publishNothingChanged =>
      'Seit der letzten Veröffentlichung hat sich nichts geändert.';

  @override
  String get publishBusy =>
      'Dieses Lernset wird schon veröffentlicht. Versuche es gleich noch einmal.';

  @override
  String get publishSlugInvalid =>
      'Kleinbuchstaben, Ziffern und Bindestriche, am Anfang ein Buchstabe oder eine Ziffer.';

  @override
  String get publishSlugTaken =>
      'Ein anderes deiner Lernsets hat diesen Namen.';

  @override
  String get publishNotesTooLong => 'Höchstens 5.000 Zeichen.';

  @override
  String publishDone(int version) {
    return 'v$version veröffentlicht.';
  }

  @override
  String get publishFailed =>
      'Deine Instanz war nicht erreichbar. Nichts wurde veröffentlicht.';

  @override
  String get publishUnreachable =>
      'Das Veröffentlichen ist gerade nicht erreichbar.';

  @override
  String get publishRetry => 'Erneut versuchen';

  @override
  String get publishCopyLocation => 'Adresse kopieren';

  @override
  String get publishLocationCopied => 'Adresse kopiert.';

  @override
  String get publishedField => 'Veröffentlichung';

  @override
  String publishedVersion(int version) {
    return 'v$version';
  }

  @override
  String get exploreSearch => 'Titel und Namen durchsuchen';

  @override
  String get exploreLanguages => 'Sprachen';

  @override
  String get exploreAnyLanguage => 'Alle';

  @override
  String exploreLanguagePair(String front, String back) {
    return '$front → $back';
  }

  @override
  String get exploreKinds => 'Inhalt';

  @override
  String exploreKindsChosen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Arten Inhalt',
      one: '1 Art Inhalt',
    );
    return '$_temp0';
  }

  @override
  String get exploreKindCards => 'Karteikarten';

  @override
  String get exploreKindNotes => 'Notizen';

  @override
  String get exploreKindPaths => 'Lernpfade';

  @override
  String get exploreKindPdfs => 'PDFs';

  @override
  String get exploreKindsIntro => 'Nur Lernsets, die all das enthalten.';

  @override
  String get exploreLicense => 'Lizenz';

  @override
  String exploreLicenseChosen(int count) {
    return 'Lizenz: $count';
  }

  @override
  String get exploreLicenseIntro =>
      'Nur Lernsets, deren Lizenz dir jedes davon erlaubt. Alles hier darf kopiert und weitergegeben werden.';

  @override
  String get exploreLicenseAdapt => 'Bearbeiten';

  @override
  String get exploreLicenseAdaptDetail =>
      'Verändern und das Ergebnis weitergeben: keine Lizenzen mit NoDerivatives.';

  @override
  String get exploreLicenseCommercial => 'Kommerziell nutzen';

  @override
  String get exploreLicenseCommercialDetail =>
      'Für bezahlte Arbeit oder Unterricht nutzen: keine Lizenzen mit NonCommercial.';

  @override
  String get exploreLicenseOne => 'Nur diese Lizenz';

  @override
  String get exploreLicenseAny => 'Jede Lizenz';

  @override
  String get exploreClearFilters => 'Filter zurücksetzen';

  @override
  String get exploreNothingMatches => 'Nichts Veröffentlichtes passt dazu.';

  @override
  String exploreBy(String author) {
    return 'von $author';
  }

  @override
  String exploreRelease(int version, String date) {
    return 'v$version · $date';
  }

  @override
  String get exploreMaterial => 'Material';

  @override
  String exploreLatestRelease(int version, String date) {
    return 'Neueste Veröffentlichung: v$version · $date';
  }

  @override
  String get exploreVersion => 'Version';

  @override
  String exploreVersionLatest(int version) {
    return 'v$version (neueste)';
  }

  @override
  String exploreVersionOf(int version) {
    return 'v$version';
  }

  @override
  String get exploreAddToLibrary => 'Zur Bibliothek hinzufügen';

  @override
  String get exploreAdd => 'Hinzufügen';

  @override
  String get exploreInLibraryShort => 'In Bibliothek';

  @override
  String get exploreInLibrary => 'In deiner Bibliothek';

  @override
  String get exploreYours => 'Deins';

  @override
  String get exploreAddCopyAnyway => 'Trotzdem eine Kopie hinzufügen';

  @override
  String explorePercent(int percent) {
    return '$percent %';
  }

  @override
  String get exploreAdded => 'Zu deiner Bibliothek hinzugefügt.';

  @override
  String get exploreOpen => 'Öffnen';

  @override
  String get exploreNeedsNewerApp =>
      'Dieses Lernset braucht eine neuere Version der App.';

  @override
  String get exploreFailed =>
      'Deine Instanz war nicht erreichbar. Versuche es noch einmal.';

  @override
  String get exploreNotGivenOut =>
      'Deine Instanz konnte dieses Lernset nicht herausgeben. Versuche es später noch einmal.';

  @override
  String get exploreNotWritten =>
      'Es konnte auf diesem Gerät nicht zu deiner Bibliothek hinzugefügt werden.';

  @override
  String get exploreUnreachable => 'Entdecken ist gerade nicht erreichbar.';

  @override
  String get exploreRetry => 'Erneut versuchen';

  @override
  String get exploreMore => 'Mehr anzeigen';

  @override
  String get exploreNoDescription => 'Keine Beschreibung.';

  @override
  String get exploreReadLicence => 'Lizenz lesen';

  @override
  String get publishWithdraw => 'Aus Entdecken nehmen';

  @override
  String get publishWithdrawTitle => 'Aus Entdecken nehmen?';

  @override
  String get publishWithdrawMessage =>
      'Niemand kann es dann noch hinzufügen, und Kopien bekommen keine Aktualisierungen. Seine Veröffentlichungen bleiben, wie sie sind; veröffentlichst du es wieder, ist es zurück.';

  @override
  String get publishWithdrawn =>
      'Zurückgezogen · Kopien bekommen keine Aktualisierungen';

  @override
  String get publishWithdrawnDone => 'Aus Entdecken genommen.';

  @override
  String copyUpdateOut(int version, String summary) {
    return 'v$version ist da: $summary.';
  }

  @override
  String copyUpdateChanged(int count) {
    return '$count geändert';
  }

  @override
  String copyUpdateAdded(int count) {
    return '$count neu';
  }

  @override
  String copyUpdateWithdrawn(int count) {
    return '$count zurückgezogen';
  }

  @override
  String get copyUpdateNothing => 'an deiner Kopie ändert sich nichts';

  @override
  String get copyUpdate => 'Aktualisieren';

  @override
  String copyUpdated(int version) {
    return 'Auf v$version aktualisiert.';
  }

  @override
  String copyUpdatedToSettle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Bei $count hast du dort auch etwas geändert: öffne sie, um zu wählen.',
      one:
          'Bei einem hast du dort auch etwas geändert: öffne es, um zu wählen.',
    );
    return '$_temp0';
  }

  @override
  String get copyUpdateFailed =>
      'Deine Instanz war nicht erreichbar. Versuche es noch einmal.';

  @override
  String get cardBrowserStatusWithdrawn => 'Im Original zurückgezogen';

  @override
  String get settingsPrivacy => 'Privatsphäre';

  @override
  String get settingsCountLearning => 'Mein Lernen in Entdecken mitzählen';

  @override
  String get settingsCountLearningSubtitle =>
      'Entdecken zeigt, wie viele auf dieser Instanz ein veröffentlichtes Lernset lernen: Personen, die das gewählt und es in den letzten 30 Tagen an 3 oder mehr Tagen gelernt haben, gerundet, ab 5. Nichts über dich wird gezeigt, und nichts verlässt die Instanz.';

  @override
  String exploreLearners(int count) {
    return '$count+ lernen das hier';
  }

  @override
  String get publishLearnersFew =>
      'Weniger als 5 lernen es hier, von denen, die mitgezählt werden möchten.';

  @override
  String get publishForkForbidden =>
      'Sein Original verbietet, Bearbeitungen weiterzugeben: nur wer es verfasst hat, veröffentlicht es.';

  @override
  String publishLicenseMustStay(String license) {
    return 'Sein Original verlangt, dass Bearbeitungen unter $license bleiben: wähle sie unter Bearbeiten, für jedes Lernset darin.';
  }

  @override
  String exploreBasedOn(String location) {
    return 'nach $location';
  }

  @override
  String get feedbackReport => 'Meldung';

  @override
  String get feedbackSuggestion => 'Vorschlag';

  @override
  String get feedbackOnStudyset => 'Zum Lernset';

  @override
  String get feedbackOnCard => 'Zu einer Karteikarte';

  @override
  String get feedbackOnNote => 'Zu einer Notiz';

  @override
  String get feedbackOnStep => 'Zu einem Schritt';

  @override
  String feedbackByOn(String name, String date) {
    return '$name · $date';
  }

  @override
  String get feedbackStatusClosed => 'Geschlossen';

  @override
  String get feedbackStatusAccepted => 'Angenommen';

  @override
  String get feedbackStatusDeclined => 'Abgelehnt';

  @override
  String get feedbackStatusHidden => 'Verborgen';

  @override
  String get feedbackReplyHint => 'Schreib eine Antwort …';

  @override
  String get feedbackSend => 'Senden';

  @override
  String get feedbackAccept => 'Annehmen';

  @override
  String get feedbackDecline => 'Ablehnen';

  @override
  String get feedbackClose => 'Schließen';

  @override
  String get feedbackReopen => 'Wieder öffnen';

  @override
  String get feedbackHide => 'Verbergen';

  @override
  String get feedbackShow => 'Zeigen';

  @override
  String feedbackBlock(String name) {
    return '$name blockieren';
  }

  @override
  String feedbackBlockTitle(String name) {
    return '$name blockieren?';
  }

  @override
  String get feedbackBlockMessage =>
      'Was zu deinen Lernsets von dort kam und kommt, sieht dann niemand außer der Person selbst.';

  @override
  String get feedbackProposed => 'Vorgeschlagen';

  @override
  String get feedbackYours => 'Jetzt bei dir';

  @override
  String get feedbackAuthor => 'Original';

  @override
  String get feedbackAccepted =>
      'In dein Lernset übernommen. Die nächste Veröffentlichung nennt, wer es vorgeschlagen hat.';

  @override
  String get feedbackDecided => 'Erledigt.';

  @override
  String get feedbackReplied => 'Antwort gesendet.';

  @override
  String get feedbackBlocked => 'Blockiert.';

  @override
  String get feedbackNotTaken =>
      'Das lässt sich nicht übernehmen: worum es geht, ist nicht mehr in deinem Lernset.';

  @override
  String get feedbackFailed =>
      'Deine Instanz war nicht erreichbar. Versuche es noch einmal.';

  @override
  String get feedbackUnreachable =>
      'Meldungen und Vorschläge sind gerade nicht erreichbar.';

  @override
  String get feedbackRetry => 'Erneut versuchen';

  @override
  String get inboxTitle => 'Posteingang';

  @override
  String get inboxIntro =>
      'Fragen und Antworten, Meldungen und Vorschläge zu deinen veröffentlichten Lernsets und die, in denen du geschrieben hast.';

  @override
  String get inboxEmpty => 'Noch nichts.';

  @override
  String get studysetFeedback => 'Meldungen und Vorschläge';

  @override
  String get studysetFeedbackEmpty =>
      'Noch hat niemand etwas gemeldet oder vorgeschlagen.';

  @override
  String get reportToAuthor => 'Fehler im Original melden';

  @override
  String get discussionsTitle => 'Diskussionen';

  @override
  String get discussionsSearch => 'Fragen durchsuchen';

  @override
  String get discussionsAsk => 'Frage stellen';

  @override
  String get discussionsEmpty => 'Noch keine Fragen';

  @override
  String get discussionsEmptyHint =>
      'Stell die erste: zum Lernset, zu einem Thema oder zu einer seiner Karteikarten.';

  @override
  String get discussionsNoMatch => 'Kein Fragentitel sagt das.';

  @override
  String get discussionsMore => 'Mehr zeigen';

  @override
  String get discussionsUnreachable =>
      'Die Diskussionen sind gerade nicht erreichbar.';

  @override
  String discussionsAnswers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Antworten',
      one: '1 Antwort',
      zero: 'Keine Antworten',
    );
    return '$_temp0';
  }

  @override
  String discussionsBy(String name, String date) {
    return '$name · $date';
  }

  @override
  String get discussionsSomeone => 'Jemand';

  @override
  String get discussionsDeletedQuestion => 'Gelöschte Frage';

  @override
  String get discussionsHidden => 'Ausgeblendet';

  @override
  String get discussionsAboutCard => 'Zu einer Karteikarte';

  @override
  String get discussionsAboutNote => 'Zu einer Notiz';

  @override
  String get discussionsAboutStep => 'Zu einem Schritt';

  @override
  String get discussionsAccepted => 'Angenommen';

  @override
  String discussionsOn(String title) {
    return 'Zu $title';
  }

  @override
  String get discussionRefusalNoIdentity =>
      'Um zu fragen und zu antworten, melde dich im Profil mit einer Identität an: Beiträge zeigen, wer sie geschrieben hat.';

  @override
  String get discussionRefusalNoProfile =>
      'Um zu fragen und zu antworten, leg im Profil ein öffentliches Profil an: Beiträge zeigen, wer sie geschrieben hat.';

  @override
  String get discussionRefusalBlocked =>
      'Wer dieses Lernset veröffentlicht hat, lässt dich zu seinen Lernsets nichts schreiben.';

  @override
  String get discussionRefusalWithdrawn =>
      'Dieses Lernset wurde aus Entdecken genommen: Was hier steht, bleibt, aber Neues wird nicht gefragt.';

  @override
  String get discussionRefusalNotInRelease =>
      'Das ist nicht mehr in der Veröffentlichung des Lernsets.';

  @override
  String get discussionRefusalEmpty => 'Schreib zuerst etwas.';

  @override
  String get discussionRefusalTooLong => 'Das ist länger als erlaubt.';

  @override
  String get discussionRefusalTooMany =>
      'Du hast in der letzten Stunde viel geschrieben. Versuch es etwas später noch einmal.';

  @override
  String get discussionRefusalWithFiles =>
      'Bilder und Töne lassen sich nicht posten: Deine Dateien gehören dir allein, also sähe sie niemand sonst.';

  @override
  String get discussionFailed =>
      'Die Instanz ist nicht erreichbar. Versuch es noch einmal, sobald du online bist.';

  @override
  String get discussionTitle => 'Frage';

  @override
  String get discussionMissing => 'Diese Frage gibt es nicht mehr.';

  @override
  String get discussionDeleted => 'Das wurde gelöscht.';

  @override
  String get discussionEdited => 'bearbeitet';

  @override
  String get discussionWriteAnswer => 'Antwort schreiben';

  @override
  String get discussionYourAnswer => 'Deine Antwort';

  @override
  String get discussionEditHeading => 'Bearbeiten';

  @override
  String get discussionTitleField => 'Titel';

  @override
  String get discussionTitleHint => 'Was möchtest du wissen?';

  @override
  String get discussionPost => 'Posten';

  @override
  String get discussionComment => 'Kommentar hinzufügen';

  @override
  String get discussionCommentHint => 'Eine kurze Bemerkung';

  @override
  String get discussionAccept => 'Annehmen';

  @override
  String get discussionUnaccept => 'Zurücknehmen';

  @override
  String get discussionMenu => 'Mehr';

  @override
  String get discussionMenuEdit => 'Bearbeiten';

  @override
  String get discussionMenuDelete => 'Löschen';

  @override
  String get discussionMenuHide => 'Ausblenden';

  @override
  String get discussionMenuShow => 'Wieder zeigen';

  @override
  String discussionMenuBlock(String name) {
    return '$name blockieren';
  }

  @override
  String get discussionDeleteTitle => 'Das löschen?';

  @override
  String get discussionDeleteBody =>
      'Was andere darunter geantwortet haben, bleibt, ohne deinen Text und Namen.';

  @override
  String get discussionAnswered => 'Antwort gepostet.';

  @override
  String get discussionCommented => 'Kommentar gepostet.';

  @override
  String get discussionSaved => 'Gespeichert.';

  @override
  String get discussionDeletedDone => 'Gelöscht.';

  @override
  String get discussionAcceptedDone => 'Antwort angenommen.';

  @override
  String get discussionUnacceptedDone => 'Jetzt ist keine Antwort angenommen.';

  @override
  String get discussionHiddenDone =>
      'Ausgeblendet: Nur wer es geschrieben hat und du sehen es.';

  @override
  String get discussionShownDone => 'Wieder sichtbar.';

  @override
  String get discussionBlockedDone =>
      'Blockiert: Was diese Person zu deinen Lernsets schreibt, sieht nur sie selbst.';

  @override
  String get discussionAskAbout => 'Dazu fragen';

  @override
  String get inboxDiscussions => 'Diskussionen';

  @override
  String get inboxFeedback => 'Meldungen und Vorschläge';

  @override
  String get inboxDiscussionsEmpty => 'Noch keine Diskussionen.';

  @override
  String get cardReportToAuthor => 'Auch im Original melden';

  @override
  String get cardReportToAuthorHint =>
      'Öffentlich: alle, die es lernen, lesen es, mit deinem öffentlichen Profil.';

  @override
  String get feedbackReportSent => 'Im Original gemeldet.';

  @override
  String get suggestToAuthor => 'Dem Original vorschlagen';

  @override
  String get suggestHint => 'Was es ändert, und warum';

  @override
  String get suggestIntro =>
      'Im Original sieht man es so, wie du es jetzt hast, neben der eigenen Fassung. Öffentlich: alle, die es lernen, lesen es, mit deinem öffentlichen Profil.';

  @override
  String get suggestSent => 'Vorschlag gesendet.';

  @override
  String get suggestNoDerivatives =>
      'Seine Lizenz verbietet Bearbeitungen: keine Vorschläge.';

  @override
  String get kanjiExampleWords => 'Wörter damit';

  @override
  String get settingsAssistant => 'Websuche';

  @override
  String get settingsAskAssistant => 'Aus der App im Web suchen';

  @override
  String get settingsAskAssistantSubtitle =>
      'Aus, bis du es einschaltest. Fügt ein Feld auf der Startseite und einen Knopf in der Bibliothek, bei einem Lernset und beim Lernen hinzu. Eine Frage öffnet sich als Websuche, nur mit den Teilen einer Karteikarte, die du wählst; von hier aus wird nichts gesendet.';

  @override
  String get assistantOpen => 'Im Web suchen';

  @override
  String get assistantClose => 'Schließen';

  @override
  String get assistantBackToConversation => 'Zurück zur Unterhaltung';

  @override
  String get assistantPaneTitle => 'Assistent';

  @override
  String get assistantPaneClose => 'Assistenten schließen';

  @override
  String get assistantPaneHint =>
      'Frag nach dem, was du daneben siehst: Deine Fragen beziehen sich darauf.';

  @override
  String assistantLineFront(String text) {
    return 'Vorderseite: $text';
  }

  @override
  String assistantLineBack(String text) {
    return 'Rückseite: $text';
  }

  @override
  String assistantLineHint(int number, String text) {
    return 'Hinweis $number: $text';
  }

  @override
  String assistantLineExplanation(String text) {
    return 'Erklärung: $text';
  }

  @override
  String assistantLineDescription(String text) {
    return 'Beschreibung: $text';
  }

  @override
  String assistantChipStudyset(String title) {
    return 'Lernset: $title';
  }

  @override
  String assistantChipImage(int number) {
    return 'Bild $number';
  }

  @override
  String get assistantHintWeb => 'Im Web suchen…';

  @override
  String get assistantSendWeb => 'Suchen';

  @override
  String get assistantSearchFailed => 'Die Suche ließ sich nicht öffnen.';

  @override
  String get assistantChoose => 'Wer antwortet';

  @override
  String get assistantWebSearch => 'Websuche';

  @override
  String get assistantChooseAgree => 'Erst lesen und zustimmen';

  @override
  String get assistantChooseOwn => 'Mit deinem Schlüssel';

  @override
  String assistantHintAsk(String name) {
    return '$name fragen…';
  }

  @override
  String get assistantSendAsk => 'Fragen';

  @override
  String get assistantScope => 'Was er nachschlagen darf';

  @override
  String get assistantEffortExplanation =>
      'Wie viel er nachdenkt, bevor er antwortet';

  @override
  String assistantEffortDefault(String effort) {
    return '$effort (Standard)';
  }

  @override
  String assistantEffortMenu(String effort) {
    return 'Denkaufwand: $effort';
  }

  @override
  String get assistantContext => 'Was mitgeht';

  @override
  String get assistantContextReach => 'Wie weit er schaut';

  @override
  String get assistantContextParts => 'Mitschicken';

  @override
  String assistantContextChosen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Teile',
      one: '1 Teil',
    );
    return '$_temp0';
  }

  @override
  String get assistantContextDone => 'Fertig';

  @override
  String get assistantAttach => 'Foto oder Datei anhängen';

  @override
  String get assistantAttachFile => 'Datei anhängen';

  @override
  String get assistantAttachFiles => 'Bilder, PDFs und Textdateien';

  @override
  String assistantAttachNotRead(String name) {
    return '$name kann nicht mit: nur Bilder, PDFs und Textdateien können es.';
  }

  @override
  String assistantAttachTooLarge(String name) {
    return '$name ist größer als 5 MB, mehr als Assistenten annehmen.';
  }

  @override
  String assistantAttachNoImages(String name, String assistant) {
    return '$name ist ein Bild, und $assistant liest keine.';
  }

  @override
  String get assistantAttachRemove => 'Entfernen';

  @override
  String get assistantSpeak => 'Frage sprechen';

  @override
  String get assistantStopListening => 'Zuhören beenden';

  @override
  String get assistantSpeechUnavailable =>
      'Dieses Gerät kann gerade nicht zuhören. Prüfe, ob die App das Mikrofon nutzen darf und die Spracherkennung an ist.';

  @override
  String get assistantScopeTicked => 'Nur was ich auswähle';

  @override
  String get assistantScopeStudyset => 'Dieses Lernset';

  @override
  String get assistantScopeTree => 'Ganzer Baum';

  @override
  String get assistantScopeLibrary => 'Bibliothek';

  @override
  String get assistantScopeTickedLong => 'Nur was ich mitschicke';

  @override
  String get assistantScopeStudysetLong => 'Dieses Lernset mit seinen Themen';

  @override
  String get assistantScopeTreeLong => 'Sein ganzer Baum, von oben';

  @override
  String get assistantScopeLibraryLong => 'Meine ganze Bibliothek';

  @override
  String get assistantScopePrivate => 'Private Lernsets einbeziehen';

  @override
  String assistantScopeWithPrivate(String scope) {
    return '$scope, auch private';
  }

  @override
  String get assistantHistory => 'Unterhaltungen';

  @override
  String get assistantHistoryEmpty => 'Noch keine Unterhaltungen';

  @override
  String get assistantHistoryEmptyHint =>
      'Frag einen Assistenten im Feld unten.';

  @override
  String get assistantHistoryExplained => 'Karte erklärt';

  @override
  String get assistantHistoryChecked => 'Auf Fehler geprüft';

  @override
  String get assistantHistoryDelete => 'Unterhaltung löschen';

  @override
  String get assistantHistoryDeleted => 'Unterhaltung gelöscht';

  @override
  String get assistantGone => 'Ein nicht mehr angebotener Assistent';

  @override
  String get assistantGoneNote =>
      'Dieser Assistent wird dir hier nicht mehr angeboten, also lässt sich die Unterhaltung nicht fortsetzen.';

  @override
  String get assistantNotKept =>
      'Nicht gespeichert: Dieses Gerät kann Unterhaltungen nicht verschlüsseln, also ist diese weg, sobald du sie schließt.';

  @override
  String get assistantFollowUp => 'Weiter fragen…';

  @override
  String get assistantStop => 'Anhalten';

  @override
  String get assistantAnswering => 'Antwortet…';

  @override
  String get assistantStopped => 'Vor der Antwort angehalten.';

  @override
  String get assistantStoppedEarly =>
      'Er hat zu oft nachgeschlagen und ohne Antwort aufgehört.';

  @override
  String get assistantNoAnswer => 'Keine Antwort.';

  @override
  String get assistantCopyAnswer => 'Antwort kopieren';

  @override
  String get assistantCopied => 'Antwort kopiert';

  @override
  String assistantLookedUpStudysets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Lernsets',
      one: '1 Lernset',
      zero: 'Keine Lernsets',
    );
    return '$_temp0 aufgelistet';
  }

  @override
  String assistantLookedUpCards(String query, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gefunden',
      one: '1 gefunden',
      zero: 'keine gefunden',
    );
    return 'Karten nach „$query“ durchsucht: $_temp0';
  }

  @override
  String assistantLookedUpNotes(String query, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gefunden',
      one: '1 gefunden',
      zero: 'keine gefunden',
    );
    return 'Notizen nach „$query“ durchsucht: $_temp0';
  }

  @override
  String get assistantLookedUpNote => 'Eine Notiz gelesen';

  @override
  String get assistantLookedUpNoNote => 'Eine Notiz gesucht, keine gefunden';

  @override
  String assistantListedPdfs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count PDFs',
      one: '1 PDF',
      zero: 'Keine PDFs',
    );
    return '$_temp0 aufgelistet';
  }

  @override
  String assistantLookedUpPdfs(String query, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gefunden',
      one: '1 gefunden',
      zero: 'keine gefunden',
    );
    return 'PDFs nach „$query“ durchsucht: $_temp0';
  }

  @override
  String get assistantLookedUpPage => 'Eine Seite einer PDF gelesen';

  @override
  String get assistantLookedUpNoPage =>
      'Eine Seite einer PDF gesucht, nicht lesbar';

  @override
  String get assistantShownImage =>
      'Hat ein Bild gesehen, das du freigegeben hast';

  @override
  String get assistantNotShownImage => 'Hat ein Bild nicht gesehen';

  @override
  String get assistantShownPage =>
      'Hat eine Seite gesehen, die du freigegeben hast';

  @override
  String get assistantNotShownPage => 'Hat eine Seite nicht gesehen';

  @override
  String assistantImageAskCard(String name, int number, String title) {
    return '$name möchte Bild $number der Karte „$title“ sehen.';
  }

  @override
  String assistantImageAskPage(String name, int page, String title) {
    return '$name möchte Seite $page von „$title“ als Bild sehen.';
  }

  @override
  String get assistantImageShow => 'Zeigen';

  @override
  String get assistantImageDontShow => 'Nicht zeigen';

  @override
  String assistantPrivateTitle(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Private Lernsets an $name senden?',
      one: 'Ein privates Lernset an $name senden?',
    );
    return '$_temp0';
  }

  @override
  String assistantPrivateGranted(
    int count,
    String name,
    String instance,
    String host,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Sie sind Ende-zu-Ende-verschlüsselt, sodass nicht einmal $instance sie lesen kann. Was $name darin nachschlägt oder was du daraus auswählst, geht durch $instance, das nichts davon aufbewahrt, an $host, wo es nach den Bedingungen des Anbieters gelesen wird.',
      one:
          'Es ist Ende-zu-Ende-verschlüsselt, sodass nicht einmal $instance es lesen kann. Was $name darin nachschlägt oder was du daraus auswählst, geht durch $instance, das nichts davon aufbewahrt, an $host, wo es nach den Bedingungen des Anbieters gelesen wird.',
    );
    return '$_temp0';
  }

  @override
  String assistantPrivateOwn(int count, String name, String host) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Sie sind Ende-zu-Ende-verschlüsselt, sodass nicht einmal die Instanz sie lesen kann. Was $name darin nachschlägt oder was du daraus auswählst, geht direkt an $host, wo es nach den Bedingungen des Anbieters gelesen wird.',
      one:
          'Es ist Ende-zu-Ende-verschlüsselt, sodass nicht einmal die Instanz es lesen kann. Was $name darin nachschlägt oder was du daraus auswählst, geht direkt an $host, wo es nach den Bedingungen des Anbieters gelesen wird.',
    );
    return '$_temp0';
  }

  @override
  String get assistantPrivateOnce =>
      'Das wird einmal je Lernset und Assistent gefragt. Zurücknehmen kannst du es über das Schloss beim Lernset.';

  @override
  String get assistantPrivateTerms => 'Bedingungen des Anbieters';

  @override
  String get assistantPrivateSend => 'Senden';

  @override
  String assistantPrivateMark(String name) {
    return '$name darf dieses private Lernset bekommen';
  }

  @override
  String get studysetPrivacyAssistants => 'Assistenten, an die es gehen darf';

  @override
  String get studysetPrivacyTakeBack => 'Zurücknehmen';

  @override
  String get studysetPrivacyGrammar => 'Rechtschreibung und Grammatik';

  @override
  String studysetPrivacyGrammarChecked(String instance) {
    return 'Beim Schreiben von $instance geprüft';
  }

  @override
  String get studysetPrivacyGrammarNotChecked => 'Beim Schreiben nicht geprüft';

  @override
  String get assistantExplain => 'Erklären';

  @override
  String get assistantExplainQuestion => 'Warum ist das die Antwort?';

  @override
  String get studyTypedWhy => 'Warum?';

  @override
  String assistantWhyTyped(String typed) {
    return 'Ich habe „$typed“ getippt. Warum stimmt das nicht?';
  }

  @override
  String get grammarNoSuggestions => 'Keine Vorschläge';

  @override
  String get grammarNothingFound =>
      'Keine Rechtschreib- oder Grammatikfehler gefunden';

  @override
  String grammarPrivateAsk(String instance) {
    return 'Rechtschreibung und Grammatik in diesem privaten Lernset prüfen? Während geprüft wird, geht, was du hier schreibst, lesbar an $instance, ein Absatz nach dem anderen; weder die Instanz noch ihr LanguageTool behält etwas davon. Gefragt wird einmal für dieses Lernset und seine Themen.';
  }

  @override
  String get grammarPrivateNotHere => 'Hier nicht';

  @override
  String get grammarPrivateCheckHere => 'Hier prüfen';

  @override
  String proposalsTitle(String name) {
    return 'Karteikarten von $name';
  }

  @override
  String proposalsWriting(String name) {
    return '$name schreibt Karteikarten …';
  }

  @override
  String proposalsNone(String name) {
    return '$name hat keine Karteikarten vorgeschlagen.';
  }

  @override
  String get proposalsCheck =>
      'Prüf jede Karte, bevor du sie hinzufügst: Ein Assistent kann sich irren.';

  @override
  String get proposalsEdit => 'Karteikarte bearbeiten';

  @override
  String proposalsAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karteikarten hinzufügen',
      one: '1 Karteikarte hinzufügen',
      zero: 'Karteikarten hinzufügen',
    );
    return '$_temp0';
  }

  @override
  String proposalsAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karteikarten hinzugefügt',
      one: '1 Karteikarte hinzugefügt',
    );
    return '$_temp0';
  }

  @override
  String get proposalsFromNote => 'Karteikarten aus dieser Notiz';

  @override
  String get proposalsFromPage => 'Aus dieser Seite';

  @override
  String get proposalsFromSelection => 'Aus der Auswahl';

  @override
  String get settingsSearchEngine => 'Suchmaschine';

  @override
  String get searchEngineDevice => 'Suche des Geräts';

  @override
  String get searchEngineCustom => 'Eigene Adresse';

  @override
  String get searchEngineCustomHint => 'https://example.org/search?q=%s';

  @override
  String get searchEngineCustomInvalid =>
      'Eine http- oder https-Adresse mit %s, wo die Frage hingehört.';

  @override
  String get searchEngineCustomSave => 'Verwenden';

  @override
  String get studysetPartMaterial => 'Material';

  @override
  String get studysetPartProgress => 'Fortschritt';

  @override
  String get studysetPartPlan => 'Lernplan';

  @override
  String get progressLearned => 'Gelernt';

  @override
  String get progressLearnedInfo =>
      'Karten, die du drei Wochen oder länger behältst.';

  @override
  String get progressOfStudyset => 'dieses Lernsets';

  @override
  String progressCardsLearned(int learned, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$learned von $count Karten',
      one: '$learned von 1 Karte',
    );
    return '$_temp0';
  }

  @override
  String get progressToReview => 'Zu wiederholen';

  @override
  String get progressToReviewInfo =>
      'Schon gelernte Karten, die heute wieder fällig sind.';

  @override
  String progressDueToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Karten heute fällig',
      one: 'Karte heute fällig',
    );
    return '$_temp0';
  }

  @override
  String get progressExamTitle => 'Bereitest du dich auf eine Prüfung vor?';

  @override
  String get progressExamHint =>
      'Wähle sie und ihr Datum, um zu sehen, wie bereit du bist.';

  @override
  String get progressExamChoose => 'Prüfung wählen';

  @override
  String get progressStudyTime => 'Lernzeit';

  @override
  String get progressStudyTimeInfo =>
      'Wie lange du die Karteikarten dieses Lernsets in den letzten sieben Tagen gelernt hast, jede Karte höchstens eine Minute gezählt.';

  @override
  String get progressThisWeek => 'diese Woche';

  @override
  String progressMinutes(int minutes) {
    return '$minutes Min.';
  }

  @override
  String progressHoursMinutes(int hours, int minutes) {
    return '$hours Std. $minutes Min.';
  }

  @override
  String get progressPathsInfo =>
      'Die Schritte der Lernpfade dieses Lernsets und seiner Themen, die du erledigt hast.';

  @override
  String progressStepsDone(int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'von $total Schritten erledigt',
      one: 'von 1 Schritt erledigt',
    );
    return '$_temp0';
  }

  @override
  String get progressReading => 'Lesen';

  @override
  String get progressReadingInfo =>
      'Die PDFs dieses Lernsets und seiner Themen, die du noch nicht bis zur letzten Seite gelesen hast. Tippe eins an, um weiterzulesen.';

  @override
  String progressPdfPage(int page, int count) {
    return 'Seite $page von $count';
  }

  @override
  String get progressPdfNotBegun => 'Noch nicht begonnen';

  @override
  String progressPdfsAllRead(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alle $count PDFs sind zu Ende gelesen.',
      one: 'Das PDF ist zu Ende gelesen.',
    );
    return '$_temp0';
  }

  @override
  String progressShowAllPdfs(int count) {
    return 'Alle $count zeigen';
  }

  @override
  String get progressShowFewerPdfs => 'Weniger zeigen';

  @override
  String planPathsDone(int done, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$done von $count Pfaden abgeschlossen',
      one: '$done von 1 Pfad abgeschlossen',
    );
    return '$_temp0';
  }

  @override
  String get planNoPaths => 'Noch keine Lernpfade';

  @override
  String get planNextUp => 'Als Nächstes';

  @override
  String planReview(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karteikarten lernen',
      one: '1 Karteikarte lernen',
    );
    return '$_temp0';
  }

  @override
  String planPractise(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Szenarien üben',
      one: '1 Szenario üben',
    );
    return '$_temp0';
  }

  @override
  String planStudyForExam(int count, String exam) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karteikarten für $exam lernen',
      one: '1 Karteikarte für $exam lernen',
    );
    return '$_temp0';
  }

  @override
  String planContinue(String title) {
    return '„$title“ fortsetzen';
  }

  @override
  String planStart(String title) {
    return '„$title“ beginnen';
  }

  @override
  String planStepOf(int number, int total) {
    return 'Schritt $number von $total';
  }

  @override
  String planStepOfTitled(int number, int total, String title) {
    return 'Schritt $number von $total: $title';
  }

  @override
  String planStepsDone(int done, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$done von $total Schritten',
      one: '$done von 1 Schritt',
    );
    return '$_temp0';
  }

  @override
  String get planNothing => 'Gerade steht nichts an.';

  @override
  String get planLearningPaths => 'Lernpfade';

  @override
  String get examPrepare => 'Auf eine Prüfung vorbereiten';

  @override
  String get examPrepareHint =>
      'Wähle, was sie abdeckt und wann sie ist, und bekomme ein Tempo, das dich hinbringt.';

  @override
  String get examChange => 'Prüfung ändern';

  @override
  String examDaysLeft(int count, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In $count Tagen, $date',
      one: 'Morgen, $date',
      zero: 'Heute, $date',
    );
    return '$_temp0';
  }

  @override
  String examPast(String date) {
    return 'Sie war am $date';
  }

  @override
  String get examPlanGone => 'Diesen Prüfungsplan gibt es nicht mehr';

  @override
  String examCardsStarted(int started, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$started von $total Karteikarten begonnen',
      one: '$started von 1 Karteikarte begonnen',
    );
    return '$_temp0';
  }

  @override
  String examPagesRead(int read, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$read von $total Seiten gelesen',
      one: '$read von 1 Seite gelesen',
    );
    return '$_temp0';
  }

  @override
  String get examPaceTitle => 'Dein Tempo';

  @override
  String examPaceNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count neue Karteikarten am Tag',
      one: '1 neue Karteikarte am Tag',
    );
    return '$_temp0';
  }

  @override
  String examPaceSteps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Schritte pro Woche',
      one: '1 Schritt pro Woche',
    );
    return '$_temp0';
  }

  @override
  String examPacePages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Seiten am Tag',
      one: '1 Seite am Tag',
    );
    return '$_temp0';
  }

  @override
  String get examPaceDone =>
      'Alles Neue ist gelernt: bis zur Prüfung wiederholen.';

  @override
  String get examStudy => 'Für die Prüfung lernen';

  @override
  String get examSheetHelp =>
      'Wähle, was die Prüfung abdeckt und wann sie ist. Alles Neue wird dann so verteilt, dass es eine Woche vor der Prüfung gelernt ist, oder auf halbem Weg dorthin, wenn sie näher ist, und der Rest zum Wiederholen bleibt. Das Datum siehst nur du.';

  @override
  String get examDate => 'Prüfungsdatum';

  @override
  String get examSheetPlans => 'Prüfungspläne dieses Lernsets';

  @override
  String get examSheetFromTags => 'Aus den Stufen-Tags';

  @override
  String get examSheetNoPlans =>
      'Noch keine Prüfungspläne. Erstelle einen aus den Themen und Tags dieses Lernsets.';

  @override
  String get examRemove => 'Nicht mehr vorbereiten';

  @override
  String examPlanTopicCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Themen',
      one: '1 Thema',
    );
    return '$_temp0';
  }

  @override
  String get examPlanNew => 'Neuer Prüfungsplan';

  @override
  String get examPlanEdit => 'Prüfungsplan bearbeiten';

  @override
  String get examPlanHelp =>
      'Ein Prüfungsplan nennt, was eine Prüfung abdeckt: ganze Themen mit ihren Karteikarten, Lernpfaden und PDFs, und Karteikarten mit bestimmten Tags. Er wird mit dem Lernset veröffentlicht.';

  @override
  String get examPlanName => 'Name';

  @override
  String get examPlanNameHint => 'z. B. Abschlussprüfung';

  @override
  String get examPlanTopics => 'Themen, die sie ganz abdeckt';

  @override
  String get examPlanTags => 'Karteikarten mit diesen Tags';

  @override
  String get examPlanEmpty =>
      'Dieses Lernset hat noch keine Themen oder Karteikarten mit Tags zur Auswahl.';

  @override
  String get examPlanDelete => 'Plan löschen';

  @override
  String get jellyfinTitle => 'Jellyfin';

  @override
  String get jellyfinSubtitle =>
      'Schau Serien und Filme und hör Musik von deinem eigenen Jellyfin-Server und lerne die Wörter ihrer Untertitel und Liedtexte. Angemeldet bietet „Material hinzufügen“ eines Lernsets „Aus Jellyfin“ an.';

  @override
  String get jellyfinPrivacy =>
      'Die Adresse deines Servers und deine Anmeldung bleiben auf diesem Gerät, und was du mit einem Lernset verbindest, folgt dir als IDs, nie als Titel. Um die Wörter einer Zeile zu finden, fragt die App die Instanz nach ihrem Text; sie antwortet und speichert ihn nicht, außer die japanischen Wörterbücher sind auf diesem Gerät (Einstellungen): Dann schlägt die App sie hier nach. Wörter, die du hinzufügst, bekommen Tags, wo du ihnen begegnet bist, gespeichert mit deinen Karteikarten wie jeder Tag.';

  @override
  String get deviceDictionaryOfferTitle =>
      'Wörter auf diesem Gerät nachschlagen?';

  @override
  String deviceDictionaryOfferBody(String size) {
    return 'Lade die japanischen Wörterbücher einmal herunter ($size, eingerichtet mehr), um Zeilen hier in Wörter zu zerlegen, wie Jisho.org es tut. Ihr Text verlässt dieses Gerät dann nicht mehr.';
  }

  @override
  String get deviceDictionaryOfferDownload => 'Herunterladen';

  @override
  String get deviceDictionaryOfferLater => 'Nicht jetzt';

  @override
  String deviceDictionaryDownloading(String received, String total) {
    return 'Wird heruntergeladen: $received von $total';
  }

  @override
  String get deviceDictionaryPreparing => 'Wird eingerichtet…';

  @override
  String get deviceDictionaryReady =>
      'Wörter werden jetzt auf diesem Gerät nachgeschlagen.';

  @override
  String get deviceDictionaryFailed =>
      'Die Wörterbücher konnten nicht heruntergeladen werden. Versuch es in den Einstellungen noch einmal.';

  @override
  String get settingsDeviceDictionaryTitle => 'Wörterbücher auf diesem Gerät';

  @override
  String get settingsDeviceDictionaryAbout =>
      'Die Wörterbücher einer Sprache, auf dieses Gerät geladen, schlagen Wörter hier nach, und der Text verlässt es nicht. Ohne sie fragt die App die Instanz, die antwortet und nichts speichert. Die japanischen sind das von MeCab, das die Zeilen von Videos und Liedern in Wörter zerlegt, wie Jisho.org es tut, und JMdict, mit den Lesungen und Bedeutungen jedes Worts.';

  @override
  String settingsDeviceDictionaryHeld(String size) {
    return 'Auf diesem Gerät: $size';
  }

  @override
  String get settingsDeviceDictionaryGet => 'Herunterladen';

  @override
  String get settingsDeviceDictionaryRemove => 'Entfernen';

  @override
  String settingsDeviceDictionaryRemoveTitle(String language) {
    return 'Die Wörterbücher für $language entfernen?';
  }

  @override
  String settingsDeviceDictionaryRemoveMessage(String size) {
    return 'Das gibt $size auf diesem Gerät frei. Wörter schlägt dann die Instanz nach, bis du sie wieder herunterlädst.';
  }

  @override
  String get settingsDeviceDictionaryFailed =>
      'Das Herunterladen ist fehlgeschlagen.';

  @override
  String jellyfinSignedInAs(String user, String server) {
    return '$user auf $server';
  }

  @override
  String get jellyfinSignOut => 'Von Jellyfin abmelden';

  @override
  String jellyfinSignOutTitle(String server) {
    return 'Von $server abmelden?';
  }

  @override
  String get jellyfinSignOutMessage =>
      'Seine Videos, Lieder und Bücher bleiben, wo sie sind; um sie hier wieder zu erreichen, meldest du dich erneut an.';

  @override
  String get jellyfinSignOutConfirm => 'Abmelden';

  @override
  String get jellyfinAddress => 'Serveradresse';

  @override
  String get jellyfinAddressHint => 'jellyfin.example.org';

  @override
  String get jellyfinFind => 'Weiter';

  @override
  String get jellyfinUser => 'Benutzername';

  @override
  String get jellyfinPublicUsers => 'Auf diesem Server';

  @override
  String get jellyfinPassword => 'Passwort';

  @override
  String get jellyfinPasswordNone => 'Leer lassen, wenn das Konto keins hat';

  @override
  String get jellyfinSignIn => 'Anmelden';

  @override
  String get jellyfinQuickConnect => 'Mit einem Code anmelden';

  @override
  String get jellyfinQuickConnectCode =>
      'Gib diesen Code unter Quick Connect in einer Jellyfin-App ein, in der du angemeldet bist:';

  @override
  String get jellyfinQuickConnectWaiting =>
      'Warte, bis der Code bestätigt ist …';

  @override
  String get jellyfinOtherServer => 'Anderer Server';

  @override
  String get jellyfinUnreachable =>
      'Unter dieser Adresse antwortet kein Server über HTTPS.';

  @override
  String get jellyfinNotEncrypted =>
      'Diese Adresse ist nicht verschlüsselt, und dein Passwort ginge im Klartext. Nutze die HTTPS-Adresse des Servers.';

  @override
  String get jellyfinNotJellyfin =>
      'Unter dieser Adresse ist kein Jellyfin-Server.';

  @override
  String get jellyfinWrongCredentials =>
      'Benutzername oder Passwort stimmt nicht.';

  @override
  String get jellyfinSignedOut =>
      'Du wurdest von Jellyfin abgemeldet. Melde dich erneut an.';

  @override
  String get jellyfinFailed =>
      'Das hat auf dem Jellyfin-Server nicht geklappt. Versuch es noch einmal.';

  @override
  String get jellyfinDownloadForbidden =>
      'Dein Jellyfin-Konto darf keine Dateien herunterladen. Die Verwaltung des Servers kann es unter Benutzer › dein Konto › Herunterladen von Medien erlauben.';

  @override
  String get studysetWatch => 'Aus Jellyfin';

  @override
  String get jellyfinBrowseTitle => 'Jellyfin';

  @override
  String get jellyfinTied => 'Mit diesem Lernset verbunden';

  @override
  String get jellyfinAll => 'Alles';

  @override
  String get jellyfinLibraries => 'Mediatheken';

  @override
  String get jellyfinSearchHint => 'Serien, Filme und Musik suchen';

  @override
  String get jellyfinTie => 'Mit diesem Lernset verbinden';

  @override
  String get jellyfinUntie => 'Vom Lernset lösen';

  @override
  String get jellyfinEmpty => 'Hier ist nichts';

  @override
  String jellyfinEpisode(int season, int episode) {
    return 'S$season F$episode';
  }

  @override
  String get jellyfinNoPlayer =>
      'Auf diesem Gerät können keine Videos abgespielt werden.';

  @override
  String get jellyfinNoPlayerLinux =>
      'Auf diesem Gerät können keine Videos abgespielt werden: Dafür braucht es libmpv (das Paket libmpv2).';

  @override
  String get watchNoSubtitles =>
      'Dieses Video hat keine Untertitel in der Sprache des Lernsets als Text, es gibt also nichts nachzuschlagen.';

  @override
  String get watchSubtitles => 'Untertitel';

  @override
  String get watchTranslation => 'Übersetzung';

  @override
  String get watchAudio => 'Audio';

  @override
  String get watchBack10 => '10 Sekunden zurück';

  @override
  String get watchForward10 => '10 Sekunden vor';

  @override
  String get watchSettings => 'Einstellungen';

  @override
  String get watchShortcuts => 'Tastenkürzel';

  @override
  String get watchTrackForced => 'erzwungen';

  @override
  String get watchTrackCaptions => 'für Hörgeschädigte';

  @override
  String get watchKeyPlayPause => 'Abspielen oder pausieren';

  @override
  String get watchKeyFive => '5 Sekunden zurück oder vor';

  @override
  String get watchKeyTen => '10 Sekunden zurück oder vor';

  @override
  String get watchKeyLines => 'Vorige oder nächste Zeile';

  @override
  String get watchKeyJump => 'Zu 0 %, 10 %, … 90 % des Videos';

  @override
  String get watchKeyStartEnd => 'Zum Anfang oder zum Ende';

  @override
  String get watchKeyClose => 'Wort oder Einstellungen schließen';

  @override
  String get watchKeyShortcuts => 'Diese Tastenkürzel';

  @override
  String get watchKeySpace => 'Leertaste';

  @override
  String get watchKeyShift => 'Umschalt';

  @override
  String get watchKeyHome => 'Pos1';

  @override
  String get watchKeyEnd => 'Ende';

  @override
  String get watchProgressNew => 'Neu';

  @override
  String get watchProgressLearning => 'Am Lernen';

  @override
  String get watchProgressDue => 'Fällig';

  @override
  String watchProgressLearned(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'in $days Tagen wieder',
      one: 'morgen wieder',
      zero: 'heute wieder',
    );
    return 'Gelernt · $_temp0';
  }

  @override
  String watchLookUpOn(String site) {
    return 'Auf $site nachschlagen';
  }

  @override
  String get watchWider => 'Längere Wörter hier';

  @override
  String get watchWordsTitleSong => 'Wörter in diesem Lied';

  @override
  String get watchStudyWordsSong => 'Die Wörter dieses Lieds lernen';

  @override
  String get watchNoLyrics =>
      'Dieses Lied hat keinen Liedtext, es gibt nichts nachzuschlagen.';

  @override
  String get jellyfinNoLyrics => 'Kein Liedtext';

  @override
  String get watchStudy => 'Lernen';

  @override
  String get watchStudyWords => 'Die Wörter dieses Videos lernen';

  @override
  String watchAddListed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Wörter hinzufügen',
      one: '1 Wort hinzufügen',
    );
    return '$_temp0';
  }

  @override
  String get watchAddListedHint =>
      'Fügt die aufgelisteten Wörter dem Lernset hinzu, mit Tags, wo sie vorkamen, um sie zu lernen';

  @override
  String get watchAddNothing =>
      'Keine neuen Wörter in der Liste: ändere den Filter';

  @override
  String watchAddNew(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Die $count neuen Wörter der Liste hinzufügen',
      one: 'Das 1 neue Wort der Liste hinzufügen',
    );
    return '$_temp0';
  }

  @override
  String watchAddedWords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Wörter hinzugefügt',
      one: '1 Wort hinzugefügt',
      zero: 'Keine Wörter hinzugefügt',
    );
    return '$_temp0';
  }

  @override
  String get watchStudyScheduled => 'Lernen, nach Plan';

  @override
  String get watchStudyCram => 'Pauken, jedes einmal';

  @override
  String get watchFilter => 'Wörter filtern';

  @override
  String get watchFilterFresh => 'Neue Wörter';

  @override
  String get watchFilterHeld => 'Wörter im Lernset';

  @override
  String get watchFilterAll => 'Alle Wörter';

  @override
  String watchFilterNoLevel(String levels) {
    return 'Ohne $levels-Stufe';
  }

  @override
  String get watchFilterClass => 'Wortart';

  @override
  String get watchFilterEmpty =>
      'Keine Wörter dieses Videos passen zum Filter.';

  @override
  String get watchClassNoun => 'Nomen';

  @override
  String get watchClassVerb => 'Verben';

  @override
  String get watchClassAdjective => 'Adjektive';

  @override
  String get watchClassAdverb => 'Adverbien';

  @override
  String get watchClassExpression => 'Ausdrücke';

  @override
  String get watchClassOther => 'Andere';

  @override
  String get watchNone => 'Keine';

  @override
  String get watchPlay => 'Abspielen';

  @override
  String get watchPause => 'Pause';

  @override
  String get watchPreviousLine => 'Vorherige Zeile';

  @override
  String get watchNextLine => 'Nächste Zeile';

  @override
  String get watchPauseAtLineEnd => 'Nach jeder Zeile anhalten';

  @override
  String get watchWordsTitle => 'Wörter in diesem Video';

  @override
  String get watchWordsFinding => 'Wörter werden gesucht …';

  @override
  String watchWordCount(int count) {
    return '$count×';
  }

  @override
  String get watchAdd => 'Hinzufügen';

  @override
  String watchAdded(String word) {
    return '$word hinzugefügt';
  }

  @override
  String watchAddFailed(String word) {
    return '$word konnte nicht hinzugefügt werden. Versuch es noch einmal.';
  }

  @override
  String watchStretchNone(String text) {
    return '„$text“ steht nicht als ein Wort im Wörterbuch.';
  }

  @override
  String get watchStretchFailed =>
      'Das Nachschlagen hat nicht geklappt. Wähle es noch einmal, um es erneut zu versuchen.';

  @override
  String watchStretchSearch(String site) {
    return 'Auf $site suchen';
  }

  @override
  String get watchTapAWord =>
      'Tipp auf ein Wort der Untertitel, um es nachzuschlagen, oder zieh über Zeichen, um einen beliebigen Teil einer Zeile nachzuschlagen (auf einem Touchscreen erst gedrückt halten).';

  @override
  String watchFormOf(String word) {
    return 'Eine Form von $word';
  }

  @override
  String watchFailedInBrowserAs(String format) {
    return 'Browser spielen Videos im Format MP4 oder WebM ab, mit H.264, VP9 oder AV1; dieses ist $format. Schau es in der App auf einem Gerät an.';
  }

  @override
  String get watchFailedInBrowser =>
      'Browser spielen Videos im Format MP4 oder WebM ab, mit H.264, VP9 oder AV1, und dieses ist keins davon. Schau es in der App auf einem Gerät an.';

  @override
  String videoFormatWith(String container, String codec) {
    return '$container mit $codec';
  }

  @override
  String get watchFailed => 'Das Video konnte nicht abgespielt werden.';

  @override
  String get publishPrivateRefused =>
      'Es ist privat: Nur deine Geräte können es lesen. Mach es zuerst in seinem Menü nicht mehr privat.';

  @override
  String get publishTagNames =>
      'Nicht alle seine Tags ließen sich benennen. Synchronisiere und versuche es noch einmal.';

  @override
  String get publishTagNamesChanged =>
      'Die Tags, die mitgehen würden, haben sich geändert, seit sie angezeigt wurden. Sieh sie dir noch einmal an und veröffentliche dann.';

  @override
  String get studysetMenuMakePrivate => 'Privat machen';

  @override
  String get studysetMenuMakeReadable => 'Nicht mehr privat';

  @override
  String studysetPrivateTitle(String title) {
    return '„$title“ privat machen?';
  }

  @override
  String get studysetPrivateBody =>
      'Alles darin wird auf deinen Geräten Ende-zu-Ende-verschlüsselt: Die Instanz kann es weder lesen noch veröffentlichen, und ein Assistent bekommt nur, was du ihm zu senden erlaubst. Kopien in den Sicherungen der Instanz bleiben lesbar, bis diese ablaufen.';

  @override
  String studysetReadableTitle(String title) {
    return '„$title“ nicht mehr privat?';
  }

  @override
  String get studysetReadableBody =>
      'Alles darin wird entschlüsselt und neu synchronisiert, sodass die Instanz es lesen kann: Du kannst es veröffentlichen.';

  @override
  String get studysetPrivateNoKeys =>
      'Melde dich auf diesem Gerät mit deinem Passwort an, um Lernsets privat zu machen.';

  @override
  String get studysetPrivateSomeLocked =>
      'Manches darin ließ sich auf diesem Gerät nicht öffnen und blieb, wie es war.';

  @override
  String publishTagsSent(String names) {
    return 'Die Namen der Tags, die mitgehen und die die Instanz erfährt: $names';
  }

  @override
  String get publishTagsSentNone => 'Es gehen keine Tags mit.';

  @override
  String get privacyAdoptTitle => 'Unsignierte Änderungen übernehmen?';

  @override
  String get privacyAdoptTake => 'Übernehmen';

  @override
  String get privacyAdoptLeave => 'Gesperrt lassen';

  @override
  String get privacyAdoptListBody =>
      'Während es privat gemacht wurde, wurde das hier ohne deine Schlüssel geschrieben: von einem Gerät, das sie nicht hatte, oder von der Instanz. Übernommen, werden genau diese als deine versiegelt; gelassen, bleiben sie gesperrt.';

  @override
  String get privacyEditCard => 'Karteikarte';

  @override
  String get privacyEditNote => 'Notiz';

  @override
  String get privacyEditPath => 'Lernpfad';

  @override
  String get privacyEditStep => 'Schritt';

  @override
  String get privacyEditPdf => 'PDF';

  @override
  String get privacyEditStudyset => 'Lernset';

  @override
  String get privacyEditAnswer => 'Antwort';

  @override
  String get privacyEditPractice => 'Übung';

  @override
  String get privacyEditNoText => '(kein Text)';

  @override
  String get studysetLockedTitle => 'Gesperrt';

  @override
  String get studysetLockedBody =>
      'Dieses Lernset ist privat, und sein Schlüssel öffnet sich auf diesem Gerät nicht: Es wurde mit Schlüsseln verschlüsselt, die dein Konto nicht mehr hat. Es lässt sich nur noch löschen.';

  @override
  String get studysetVisibilityPartly => 'Privat, teils lesbar';

  @override
  String get studysetPrivacyPartlyBody =>
      'Manches darin kann die Instanz noch lesen: was ein Gerät schrieb, bevor es davon wusste, oder Dateien, die noch nicht umgezogen sind. Es wird versiegelt, sobald ein Gerät mit deinen Schlüsseln es kann, oder jetzt mit Abschließen.';

  @override
  String get studysetPrivacyFinish => 'Abschließen';

  @override
  String get studysetLockedNoKeysBody =>
      'Dieses Lernset ist privat, und sein Schlüssel ist nicht auf diesem Gerät. Melde dich auf diesem Gerät mit deinem Passwort an, um es zu öffnen.';

  @override
  String cardMovePrivateTitle(String title) {
    return '„$title“ privat machen?';
  }

  @override
  String cardMovePrivateBody(String title) {
    return 'Diese Karteikarten sind privat. „$title“ kann die Instanz lesen, also können sie erst dorthin, wenn es auch privat ist.';
  }

  @override
  String get cardMovePrivateAction => 'Privat machen und verschieben';

  @override
  String get privacyKeysMissing =>
      'Melde dich auf diesem Gerät mit deinem Passwort an: Was du hier hinzufügst oder änderst, wäre privat.';

  @override
  String get exportReadableNote =>
      'Das Archiv ist nicht verschlüsselt: Wer die Datei hat, kann es lesen.';

  @override
  String get studysetVisibilityReadable => 'Nicht privat, nicht veröffentlicht';

  @override
  String get studysetShareReadable => 'Teilen: nicht privat';

  @override
  String studysetPrivacyPrivateTitle(String title) {
    return '„$title“ ist privat';
  }

  @override
  String get studysetPrivacyPrivateBody =>
      'Alles darin ist Ende-zu-Ende-verschlüsselt: Nur deine Geräte können es lesen. Die Instanz kann es nicht veröffentlichen, und ein Assistent bekommt nur, was du ihm zu senden erlaubst. Nicht mehr privat, wird es entschlüsselt und neu synchronisiert, sodass die Instanz es lesen kann.';

  @override
  String studysetPrivacyReadableTitle(String title) {
    return '„$title“ ist nicht privat';
  }

  @override
  String get studysetPrivacyReadableBody =>
      'Die Instanz kann es lesen: Du kannst es veröffentlichen. Privat wird es auf deinen Geräten Ende-zu-Ende-verschlüsselt; Kopien in den Sicherungen der Instanz bleiben lesbar, bis diese ablaufen.';

  @override
  String get studysetPrivacyTopic =>
      'Seine Privatsphäre ist die des Lernsets, in dem es liegt.';

  @override
  String get studysetPrivacyPublish => 'Veröffentlichen …';

  @override
  String get studysetSheetVisibility => 'Sichtbarkeit';

  @override
  String get studysetSheetPrivate => 'Privat';

  @override
  String get assistantAddTitle => 'Zu deiner Frage hinzufügen';

  @override
  String get assistantAddCamera => 'Kamera';

  @override
  String get assistantAddPhotos => 'Fotos';

  @override
  String get assistantAddFiles => 'Dateien';

  @override
  String workStep(int step, int steps, String name) {
    return 'Schritt $step von $steps: $name';
  }

  @override
  String workCount(String done, String total) {
    return '$done von $total';
  }

  @override
  String workCountStudysets(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$totalString Lernsets',
      one: '$totalString Lernset',
    );
    return '$doneString von $_temp0';
  }

  @override
  String workCountFlashcards(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$totalString Karteikarten',
      one: '$totalString Karteikarte',
    );
    return '$doneString von $_temp0';
  }

  @override
  String workCountNotes(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$totalString Notizen',
      one: '$totalString Notiz',
    );
    return '$doneString von $_temp0';
  }

  @override
  String workCountPaths(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$totalString Lernpfade',
      one: '$totalString Lernpfad',
    );
    return '$doneString von $_temp0';
  }

  @override
  String workCountSteps(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$totalString Schritten',
      one: '$totalString Schritt',
    );
    return '$doneString von $_temp0';
  }

  @override
  String workCountPdfs(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$totalString PDFs',
      one: '$totalString PDF',
    );
    return '$doneString von $_temp0';
  }

  @override
  String workCountFiles(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$totalString Dateien',
      one: '$totalString Datei',
    );
    return '$doneString von $_temp0';
  }

  @override
  String workCountReviews(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$totalString Wiederholungen',
      one: '$totalString Wiederholung',
    );
    return '$doneString von $_temp0';
  }

  @override
  String workCountAnswers(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$totalString Antworten',
      one: '$totalString Antwort',
    );
    return '$doneString von $_temp0';
  }

  @override
  String workCountReadings(int done, int total) {
    final intl.NumberFormat doneNumberFormat = intl.NumberFormat.decimalPattern(
      localeName,
    );
    final String doneString = doneNumberFormat.format(done);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$totalString gelesenen Seiten',
      one: '$totalString gelesenen Seite',
    );
    return '$doneString von $_temp0';
  }

  @override
  String workPercent(int percent) {
    return '$percent %';
  }

  @override
  String get workAbort => 'Abbrechen';

  @override
  String get workAborting => 'Wird abgebrochen …';

  @override
  String get workStageFiles => 'Dateien kopieren';

  @override
  String get workStageContent => 'Lernsets, Karteikarten und Notizen schreiben';

  @override
  String get workStageProgress => 'Deinen Fortschritt übernehmen';

  @override
  String get workStageCards => 'Karteikarten schreiben';

  @override
  String get workStageTags => 'Tags vergeben';

  @override
  String get workStageReviews => 'Den Lernverlauf übernehmen';

  @override
  String get workStageReading => 'Inhalte lesen';

  @override
  String get workStageGathering => 'Dateien sammeln';

  @override
  String get workStagePacking => 'Packen';

  @override
  String get importAborted =>
      'Import abgebrochen: Nichts davon wurde behalten.';

  @override
  String get exportAborted => 'Export abgebrochen.';

  @override
  String get exportProgressTitle => 'Wird exportiert';

  @override
  String get subjectGroupSciences => 'Naturwissenschaften und Gesundheit';

  @override
  String get subjectGroupComputing => 'Mathematik und Informatik';

  @override
  String get subjectGroupSociety => 'Gesellschaft';

  @override
  String get subjectGroupArts => 'Sprachen und Künste';

  @override
  String get subjectGroupEveryday => 'Alltag';

  @override
  String get subjectGroupOther => 'Sonstiges';

  @override
  String get subjectBiology => 'Biologie';

  @override
  String get subjectChemistry => 'Chemie';

  @override
  String get subjectPhysics => 'Physik';

  @override
  String get subjectAstronomy => 'Astronomie';

  @override
  String get subjectEarthSciences => 'Geowissenschaften';

  @override
  String get subjectEnvironmentalScience => 'Umweltwissenschaften';

  @override
  String get subjectMedicine => 'Medizin';

  @override
  String get subjectNursing => 'Pflege';

  @override
  String get subjectPharmacy => 'Pharmazie';

  @override
  String get subjectNutrition => 'Ernährung';

  @override
  String get subjectPsychology => 'Psychologie';

  @override
  String get subjectSportsScience => 'Sportwissenschaft';

  @override
  String get subjectMathematics => 'Mathematik';

  @override
  String get subjectStatistics => 'Statistik';

  @override
  String get subjectComputerScience => 'Informatik';

  @override
  String get subjectSoftwareEngineering => 'Softwareentwicklung';

  @override
  String get subjectDataScienceAi => 'Data Science und KI';

  @override
  String get subjectItOperations => 'IT und Betrieb';

  @override
  String get subjectSecurityPrivacy => 'Sicherheit und Datenschutz';

  @override
  String get subjectEngineering => 'Ingenieurwesen';

  @override
  String get subjectArchitecture => 'Architektur';

  @override
  String get subjectHistory => 'Geschichte';

  @override
  String get subjectGeography => 'Geografie';

  @override
  String get subjectPolitics => 'Politik';

  @override
  String get subjectLaw => 'Recht';

  @override
  String get subjectEconomics => 'Volkswirtschaft';

  @override
  String get subjectBusiness => 'Betriebswirtschaft';

  @override
  String get subjectMarketing => 'Marketing';

  @override
  String get subjectAccountingFinance => 'Rechnungswesen und Finanzen';

  @override
  String get subjectSociology => 'Soziologie';

  @override
  String get subjectAnthropology => 'Anthropologie';

  @override
  String get subjectEducation => 'Pädagogik';

  @override
  String get subjectMediaStudies => 'Medienwissenschaft';

  @override
  String get subjectPhilosophy => 'Philosophie';

  @override
  String get subjectReligiousStudies => 'Religionswissenschaft';

  @override
  String get subjectLanguages => 'Sprachen';

  @override
  String get subjectLiterature => 'Literatur';

  @override
  String get subjectLinguistics => 'Linguistik';

  @override
  String get subjectArtDesign => 'Kunst und Design';

  @override
  String get subjectMusic => 'Musik';

  @override
  String get subjectTheatreFilm => 'Theater und Film';

  @override
  String get subjectCookingHospitality => 'Kochen und Gastronomie';

  @override
  String get subjectDrivingLicences => 'Führerschein und Lizenzen';

  @override
  String get subjectOther => 'Sonstiges / unsicher';

  @override
  String get studysetSheetSubject => 'Fach';

  @override
  String get studysetSheetSubjectNone => 'Fach wählen';

  @override
  String get subjectPickerTitle => 'Fach';

  @override
  String get librarySetsAll => 'Alle Lernsets';

  @override
  String get librarySetsYours => 'Von dir';

  @override
  String get librarySetsSaved => 'Gespeichert';

  @override
  String get librarySetsTooltip => 'Wessen Lernsets angezeigt werden';

  @override
  String get libraryYoursEmpty => 'Lernsets, die du erstellst, stehen hier.';

  @override
  String get librarySavedEmpty =>
      'Lernsets, die du aus Entdecken kopierst, und solche, die andere mit dir teilen, stehen hier.';

  @override
  String get libraryKindTooltip => 'Lernsets, Kurse oder beides zeigen';

  @override
  String get libraryKindAll => 'Alle Arten';

  @override
  String get libraryKindStudysets => 'Lernsets';

  @override
  String get libraryKindCourses => 'Kurse';

  @override
  String get libraryCoursesYoursEmpty =>
      'Kurse, die du erstellst, stehen hier.';

  @override
  String get libraryCoursesSavedEmpty =>
      'Kurse, die andere mit dir teilen, stehen hier.';

  @override
  String get libraryCoursesNoMatches => 'Keine Kurse für deine Suche gefunden';

  @override
  String get courseArchived => 'Kurs archiviert';

  @override
  String get courseUnarchived => 'Kurs aus dem Archiv geholt';

  @override
  String get libraryAllSubjects => 'Alle Fächer';

  @override
  String get librarySubjectTooltip => 'Ein Fach zeigen';

  @override
  String get favouritesTitle => 'Favoriten';

  @override
  String get homeFavouritesPlaceholder =>
      'Die Lernsets, die du zu deinen Favoriten hinzufügst';

  @override
  String homeFavouriteIn(String studyset) {
    return 'in $studyset';
  }

  @override
  String get favouritesRemoved => 'Aus den Favoriten entfernt';

  @override
  String get favouritesOpen => 'Öffnen';

  @override
  String get settingsFavouritesOnRail => 'Favoriten in der Navigationsleiste';

  @override
  String get settingsFavouritesOnRailDetail =>
      'Zeigt deine Lieblings-Lernsets unter den Tabs, solange die Seitenleiste geschlossen ist.';

  @override
  String get libraryShelfLastWeek => 'Letzte 7 Tage';

  @override
  String get libraryShelfLastMonth => 'Letzter Monat';

  @override
  String get libraryShelfOlder => 'Älter';

  @override
  String get studysetSideIntroduction => 'Einführung';

  @override
  String get cardHintCopy => 'Hinweis kopieren';

  @override
  String get cardHintCopied => 'Hinweis kopiert.';

  @override
  String get cardHintsFurigana => 'Furigana';

  @override
  String get cardHintsPinyin => 'Pinyin';

  @override
  String get cardHintsZhuyin => 'Zhuyin';

  @override
  String get cardHintsHangul => 'Hangul-Lesungen';

  @override
  String get cardHintsReadings => 'Text darüber';

  @override
  String get cardHintsReadingsUnreviewed =>
      'Manche Lesungen wurden automatisch erstellt und nicht geprüft.';

  @override
  String get settingsPathView => 'Lernpfade';

  @override
  String get settingsPathViewHelp =>
      'Schritte zeigt einen Schritt nach dem anderen. Scrollen zeigt einen Pfad auf einer Seite bis zu seiner nächsten Frage, mit seiner Gliederung daneben.';

  @override
  String get pathViewSteps => 'Schritte';

  @override
  String get pathViewScroll => 'Scrollen';

  @override
  String get runnerOutline => 'Gliederung';

  @override
  String get runnerScrollLocked =>
      'Beantworte die Frage oben, um weiterzumachen.';

  @override
  String get markdownNotText => 'Diese Datei ist kein Markdown-Text in UTF-8.';

  @override
  String markdownTooLarge(int megabytes) {
    return 'Diese Markdown-Datei ist größer als $megabytes MB.';
  }

  @override
  String markdownShare(int percent) {
    return '$percent %';
  }

  @override
  String markdownAt(int percent) {
    return 'Bei $percent %';
  }

  @override
  String get readerByPlace => 'Stelle';

  @override
  String get proposalsFromPart => 'Aus diesem Abschnitt';

  @override
  String readerReferencedShare(int percent) {
    return 'Referenzierte Stelle: $percent %';
  }

  @override
  String readerUseCurrentShare(int percent) {
    return 'Aktuelle verwenden ($percent %)';
  }

  @override
  String progressMarkdownShare(int percent) {
    return '$percent % gelesen';
  }

  @override
  String markdownDeadlineUpcoming(int days, int percent) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days Tagen',
      one: '1 Tag',
    );
    return 'Beginnt in $_temp0 – $percent %/Tag geplant';
  }

  @override
  String markdownDeadlinePassed(int percent) {
    return 'Frist abgelaufen – noch $percent %';
  }

  @override
  String markdownDeadlineToday(int percent) {
    return 'Heute fällig – noch $percent %';
  }

  @override
  String markdownDeadlinePace(int percent, int target, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days Tagen',
      one: '1 Tag',
    );
    return '$percent %/Tag, um in $_temp0 $target % zu erreichen';
  }

  @override
  String get markdownDeadlineHelp =>
      'Lies bis zu einem Tag einen Teil der Datei. Der Fortschritt folgt der weitesten Stelle, bis zu der du beim Lesen scrollst.';

  @override
  String get markdownDeadlineReach => 'Erreichen (%)';

  @override
  String markdownDeadlineChapterEntry(String title, int percent) {
    return '$title  ·  bis $percent %';
  }

  @override
  String markdownToShareToday(int percent) {
    return 'heute bis $percent %';
  }

  @override
  String markdownDeadlinesProgress(int furthest, int target, String when) {
    return '$furthest %/$target % · $when';
  }

  @override
  String get readerShowSource => 'Quelltext zeigen';

  @override
  String get readerShowFormatted => 'Formatiert zeigen';

  @override
  String get studysetSheetMakingPrivate =>
      'Alles darin wird verschlüsselt … Das kann eine Minute dauern; du kannst das hier solange schließen.';

  @override
  String get studysetSheetMakingReadable =>
      'Alles darin wird lesbar gemacht … Das kann eine Minute dauern; du kannst das hier solange schließen.';

  @override
  String get publishContinue => 'Weiter';

  @override
  String get publishBack => 'Zurück';

  @override
  String get publishMaterialIntro =>
      'Karteikarten und Lernpfade gehen immer mit. Hake die Notizen und Dateien an, die mit veröffentlicht werden sollen; der Rest bleibt nur deiner.';

  @override
  String get publishMaterialNone =>
      'Es enthält keine Notizen oder Dateien: seine Karteikarten und Lernpfade gehen mit.';

  @override
  String publishMaterialNotes(int count) {
    return 'Notizen ($count)';
  }

  @override
  String publishMaterialPdfs(int count) {
    return 'PDFs ($count)';
  }

  @override
  String publishMaterialFiles(int count) {
    return 'Andere Dateien ($count)';
  }

  @override
  String publishMaterialWeb(int count) {
    return 'Webquellen ($count)';
  }

  @override
  String get publishMaterialAllBut => 'Alles außer diesem';

  @override
  String get publishMaterialOnlyThis => 'Nur dieses';

  @override
  String get publishMaterialOptions => 'Damit auswählen';

  @override
  String publishMaterialCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Notizen und Dateien gehen mit',
      one: '1 Notiz oder Datei geht mit',
      zero: 'Keine Notizen oder Dateien gehen mit',
    );
    return '$_temp0';
  }

  @override
  String get studysetVisibilityShared => 'Geteilt · privat';

  @override
  String shareTitle(String title) {
    return '$title teilen';
  }

  @override
  String get sharePeople => 'Personen';

  @override
  String sharePartOf(String title) {
    return 'Teil von $title, das mit diesen Personen geteilt ist:';
  }

  @override
  String get sharePeopleIntro =>
      'Lernt und schreibt es gemeinsam. Die anderen sehen es wie du, versiegelt nur für die Personen, die du einlädst.';

  @override
  String get shareWithPeople => 'Mit Personen teilen';

  @override
  String get shareCommunity => 'Community';

  @override
  String get shareCommunityNotShared =>
      'Für Lernsets, die mit Personen geteilt sind, noch nicht.';

  @override
  String get shareAborted => 'Teilen abgebrochen. Das Lernset ist wie vorher.';

  @override
  String shareWithPeopleTitle(String title) {
    return '$title mit Personen teilen';
  }

  @override
  String get shareWithPeopleConfirm => 'Teilen';

  @override
  String get shareWithPeopleBody =>
      'Es zieht mit allem darin, auch deinem Fortschritt, in einen eigenen Bereich, der dir gehört. Dann lädst du Personen über ihr Handle ein. Themen bleiben darin, und solange es geteilt ist, lässt es sich nicht veröffentlichen.';

  @override
  String get shareRefusedPublished =>
      'Etwas darin ist veröffentlicht oder war es. Lernsets mit einer Veröffentlichung lassen sich noch nicht teilen.';

  @override
  String get shareRefusedKeys =>
      'Dieses Gerät hat die Schlüssel deines Kontos nicht. Melde dich zuerst mit deinem Passwort an.';

  @override
  String get shareRefusedUnreached =>
      'Deine Instanz war nicht erreichbar. Versuch es noch einmal, sobald du online bist.';

  @override
  String get shareFailed =>
      'Teilen ist fehlgeschlagen. Das Lernset ist wie vorher.';

  @override
  String get workStageSpace => 'Den Bereich anlegen';

  @override
  String get workStageCleaning => 'Die alte Kopie entfernen';

  @override
  String get shareRoleEditorHint => 'Lernt es und ändert es mit dir.';

  @override
  String get shareRoleViewerHint => 'Lernt es, kann es aber nicht ändern.';

  @override
  String get shareLeaveBody =>
      'Es verschwindet mit deinem Fortschritt darin aus deiner Bibliothek. Damit du zurückkommst, muss dich jemand erneut einladen.';

  @override
  String get shareDeleteBody =>
      'Es verschwindet endgültig, mit allem darin und dem Fortschritt aller, aus der Bibliothek jedes Mitglieds. Das lässt sich nicht rückgängig machen.';

  @override
  String get shareRefusedUnavailable => 'Deine Instanz teilt keine Lernsets.';

  @override
  String get studysetViewOnly =>
      'Du kannst es ansehen und lernen, aber nicht ändern.';

  @override
  String get studysetViewOnlyRefused => 'Dieses Lernset kannst du nur ansehen.';

  @override
  String get libraryJoin => 'Mit einem Link beitreten';

  @override
  String joinInvites(String inviter) {
    return '$inviter möchte ein Lernset mit dir teilen';
  }

  @override
  String get joinAsViewer => 'Du kannst es ansehen und damit lernen.';

  @override
  String get joinAsEditor =>
      'Du kannst es ansehen, damit lernen und es ändern.';

  @override
  String get joinDone =>
      'Du bist beigetreten. Das Lernset kommt mit der nächsten Synchronisierung in deine Bibliothek.';

  @override
  String inboxInvitesAgent(String inviter, String agent) {
    return '$inviter möchte ein Lernset mit deinem Agenten @$agent teilen';
  }

  @override
  String get inboxSharedArriving => 'Ein Lernset, das noch unterwegs ist';

  @override
  String get studysetNew => 'Neu';

  @override
  String get feedbackOnNewCard => 'Eine neue Karteikarte';

  @override
  String get feedbackOnNewNote => 'Eine neue Notiz';

  @override
  String get feedbackDecider => 'Besitzer:in oder Bearbeiter:in';

  @override
  String get suggestInSpace => 'Änderung vorschlagen';

  @override
  String get suggestInSpaceIntro =>
      'Besitzer:in und Bearbeiter:innen dieses Lernsets sehen es neben ihrer Fassung und übernehmen es oder nicht. Alle darin lesen es, mit deinem öffentlichen Profil.';

  @override
  String get suggestingNote =>
      'Du schlägst eine Änderung vor: Nichts ändert sich, bis Besitzer:in oder Bearbeiter:innen sie übernehmen.';

  @override
  String get suggestSend => 'Vorschlag senden';

  @override
  String get studysetSuggestMaterial => 'Material vorschlagen';

  @override
  String get suggestNewFlashcard => 'Karteikarte vorschlagen';

  @override
  String get suggestNewNote => 'Notiz vorschlagen';

  @override
  String get suggestingNew =>
      'Du schlägst etwas Neues vor: Es kommt ins Lernset, sobald Besitzer:in oder Bearbeiter:innen es annehmen.';

  @override
  String shareTopicPublished(String title) {
    return 'Mit $title veröffentlicht';
  }

  @override
  String shareTopicUnpublished(String title) {
    return 'Veröffentliche $title, um es zu teilen';
  }

  @override
  String get shareTopicHint =>
      'Ein Thema wird mit seinem Lernset veröffentlicht, als Ganzes.';

  @override
  String get shareTopicOwnPublication => 'Noch für sich in Entdecken';

  @override
  String get shareTopicOwnPublicationHint =>
      'Veröffentlicht, bevor Themen mit ihrem Lernset gingen. Es bekommt keine neue Version mehr; nimm es hier aus Entdecken.';

  @override
  String get shareMoveToTopLevel => 'Auf die oberste Ebene verschieben…';

  @override
  String get shareMoveToTopLevelHint =>
      'Als eigenes Lernset kann es veröffentlicht werden.';

  @override
  String studysetMoveToTopLevelTitle(String title) {
    return '$title auf die oberste Ebene verschieben?';
  }

  @override
  String studysetMoveToTopLevelBody(String parent) {
    return 'Es verlässt $parent mit allem, was darin ist, und wird ein eigenes Lernset, am Ende deiner Bibliothek. Einführung, Sprachen und Fach von $parent übernimmt es dann nicht mehr.';
  }

  @override
  String get publishTopicRefused =>
      'Es ist ein Thema: Nur ganze Lernsets werden veröffentlicht. Veröffentliche das Lernset, in dem es liegt, oder verschieb es zuerst auf die oberste Ebene.';

  @override
  String get publishTopicOnly =>
      'Themen werden jetzt mit ihrem Lernset veröffentlicht, darum bekommt dieses keine neue Version mehr. Nimm es hier aus Entdecken oder verschieb es auf die oberste Ebene, um es für sich zu veröffentlichen.';

  @override
  String get booksTitle => 'Bücher aus Jellyfin';

  @override
  String get booksSearchHint => 'Bücher suchen';

  @override
  String get booksRead => 'Lesen';

  @override
  String get booksContinue => 'Weiterlesen';

  @override
  String get booksAll => 'Alle Bücher';

  @override
  String get booksAuthor => 'Autor';

  @override
  String get booksSelfPublished => 'Selbstverlag';

  @override
  String get booksPublisher => 'Verlag';

  @override
  String get booksGenre => 'Genre';

  @override
  String get booksYear => 'Jahr';

  @override
  String get booksFormat => 'Format';

  @override
  String get booksOnlyReadable => 'Hier lesbar';

  @override
  String get booksNothingMatches => 'Keine Bücher gefunden.';

  @override
  String get booksClearFilters => 'Suche & Filter zurücksetzen';

  @override
  String booksMoreAuthors(String authors) {
    return '$authors und andere';
  }

  @override
  String get booksNone => 'Hier sind keine Bücher.';

  @override
  String booksCantOpen(String format) {
    return '$format-Dateien kann Halkyon noch nicht öffnen';
  }

  @override
  String get booksAdd => 'Zu einem Lernset hinzufügen';

  @override
  String get booksAddHere => 'Zu diesem Lernset hinzufügen';

  @override
  String get jellyfinPickStudyset => 'Für welches Lernset?';

  @override
  String get booksPickStudyset => 'Zu welchem Lernset hinzufügen?';

  @override
  String get booksNoStudysets =>
      'Es gibt noch kein Lernset, zu dem es hinzukommen kann.';

  @override
  String get booksAlreadyThere => 'Dieses Buch ist schon im Lernset.';

  @override
  String booksMobileData(int megabytes) {
    return 'Dieses Buch hat $megabytes MB. Über mobile Daten herunterladen?';
  }

  @override
  String get booksDownload => 'Herunterladen';

  @override
  String get booksDownloading => 'Das Buch wird heruntergeladen …';

  @override
  String booksInStudyset(String title) {
    return 'In $title';
  }

  @override
  String booksOnExplore(String title) {
    return 'Auf Entdecken: $title';
  }

  @override
  String get studysetFromBooks => 'Aus Jellyfins Büchern';

  @override
  String get draftReviewTitle => 'Entwurf prüfen';

  @override
  String get draftViewTitle => 'Entwurf';

  @override
  String get draftReview => 'Entwurf prüfen';

  @override
  String get draftView => 'Entwurf ansehen';

  @override
  String draftAcceptCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count übernehmen',
      zero: 'Übernehmen',
    );
    return '$_temp0';
  }

  @override
  String draftSummary(int added, int changed, int removed) {
    return 'Fügt $added hinzu, ändert $changed, entfernt $removed';
  }

  @override
  String draftTopics(String titles) {
    return 'Neue Themen: $titles';
  }

  @override
  String get draftNew => 'Neu';

  @override
  String get draftChanged => 'Geändert';

  @override
  String get draftRemoved => 'Entfernt';

  @override
  String get draftChangedSince => 'Seitdem geändert';

  @override
  String get draftChangedSinceInfo =>
      'Im Lernset bearbeitet, nachdem der Entwurf geschrieben wurde. Übernommen, steht die Fassung des Entwurfs neben dieser Bearbeitung, und du entscheidest.';

  @override
  String draftMovesTo(String title) {
    return 'Kommt nach $title';
  }

  @override
  String get draftGone => 'Nicht mehr im Lernset';

  @override
  String get draftCantMove =>
      'Nur Karteikarten und Themen lassen sich in ein anderes Thema verschieben';

  @override
  String get draftNow => 'Jetzt';

  @override
  String draftWorksCited(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zitierte Werke',
      one: '1 zitiertes Werk',
    );
    return '$_temp0';
  }

  @override
  String get draftPick => 'Wähle einen Eintrag, um ihn zu sehen.';

  @override
  String get draftUnreadable =>
      'Dieser Entwurf lässt sich auf diesem Gerät nicht lesen.';

  @override
  String get draftGoneThread => 'Dieser Entwurf ist nicht mehr da.';

  @override
  String draftAccepting(int done, int total) {
    return 'Wird übernommen … $done von $total';
  }

  @override
  String get draftAcceptingInfo =>
      'Abbrechen nimmt zurück, was bis dahin geschrieben wurde.';

  @override
  String draftAcceptedReply(int taken, int of) {
    return '$taken von $of Einträgen übernommen.';
  }

  @override
  String draftAccepted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einträge ins Lernset übernommen',
      one: '1 Eintrag ins Lernset übernommen',
    );
    return '$_temp0';
  }

  @override
  String get draftDeclined => 'Entwurf abgelehnt.';

  @override
  String get draftCancelled => 'Abgebrochen. Nichts wurde übernommen.';

  @override
  String get draftNotTaken =>
      'Nicht übernommen: Der Entwurf nennt etwas außerhalb dieses Lernsets oder wurde inzwischen entschieden.';

  @override
  String get draftFailed =>
      'Etwas ist schiefgegangen. Nichts wurde übernommen.';

  @override
  String get draftKindTopic => 'Thema';

  @override
  String get draftKindCard => 'Karteikarte';

  @override
  String get draftKindNote => 'Notiz';

  @override
  String get draftKindPath => 'Lernpfad';

  @override
  String get draftKindStep => 'Schritt';

  @override
  String get draftKindFile => 'Datei';

  @override
  String draftPages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Seiten',
      one: '1 Seite',
    );
    return '$_temp0';
  }

  @override
  String suggestionBy(String name) {
    return 'Vorschlag von $name';
  }

  @override
  String suggestionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Änderungen',
      one: '1 Änderung',
    );
    return '$_temp0';
  }

  @override
  String get suggestionChanges => 'Änderungen';

  @override
  String get suggestionClose => 'Vorschlag schließen';

  @override
  String suggestionNewCount(int count) {
    return '$count neu';
  }

  @override
  String suggestionChangedCount(int count) {
    return '$count geändert';
  }

  @override
  String suggestionRemovedCount(int count) {
    return '$count entfernt';
  }

  @override
  String suggestionMovedFrom(String title) {
    return 'Verschoben aus $title';
  }

  @override
  String membersWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Vorschläge',
      one: '1 Vorschlag',
    );
    return '$_temp0';
  }

  @override
  String get suggestionCardsTitle => 'Karteikarten in diesem Vorschlag';

  @override
  String suggestionPosition(int index, int count) {
    return '$index von $count';
  }

  @override
  String get draftProposed => 'Vorgeschlagen';

  @override
  String suggestionGoThroughCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Karteikarten durchgehen',
      one: '1 Karteikarte durchgehen',
    );
    return '$_temp0';
  }

  @override
  String get suggestionNotesTitle => 'Notizen in diesem Vorschlag';

  @override
  String suggestionGoThroughNotes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Notizen durchgehen',
      one: '1 Notiz durchgehen',
    );
    return '$_temp0';
  }

  @override
  String get draftUnchanged => 'Unverändert';

  @override
  String get suggestionPreviousItem => 'Zurück';

  @override
  String get suggestionNextItem => 'Weiter';

  @override
  String get suggestionPathItself => 'Der Pfad selbst';

  @override
  String suggestionAddedText(String text) {
    return 'Hinzugefügt: $text';
  }

  @override
  String suggestionRemovedText(String text) {
    return 'Entfernt: $text';
  }

  @override
  String get suggestionImageCompare =>
      'Bilder vergleichen: wie es jetzt ist und wie vorgeschlagen';

  @override
  String get coursesUnreadable => 'Deine Kurse konnten nicht gelesen werden.';

  @override
  String courseStepsDone(int done, int total) {
    return '$done von $total Schritten erledigt';
  }

  @override
  String get courseSheetCreateTitle => 'Neuer Kurs';

  @override
  String get courseSheetEditTitle => 'Kurs bearbeiten';

  @override
  String get courseTitleLabel => 'Titel';

  @override
  String get courseDescriptionLabel => 'Beschreibung';

  @override
  String get courseSheetCreate => 'Erstellen';

  @override
  String get courseSheetSave => 'Speichern';

  @override
  String get courseDiscardTitle => 'Änderungen verwerfen?';

  @override
  String get courseDiscardMessage =>
      'Du hast ungespeicherte Änderungen. Verwerfen und das Formular schließen?';

  @override
  String get courseDiscardConfirm => 'Verwerfen';

  @override
  String get courseOptions => 'Kursoptionen';

  @override
  String get courseOfferTitle => 'Auch in seine Lernsets lassen?';

  @override
  String get courseOfferBody =>
      'Einige Mitglieder des Kurses sind noch nicht in deinen Lernsets seiner Schritte. Jede Person wird über ihr Handle eingeladen, mit ihrer Rolle im Kurs, und tritt über ihre Einladungen bei.';

  @override
  String get courseOfferStudysets => 'Deine Lernsets';

  @override
  String get courseOfferPeople => 'Personen';

  @override
  String get courseOfferNoHandle =>
      'Kein öffentliches Handle, daher nicht einladbar';

  @override
  String get courseOfferInvite => 'Einladen';

  @override
  String get courseOfferSent => 'Einladungen verschickt';

  @override
  String get courseOfferFailed =>
      'Die Einladungen ließen sich nicht verschicken';

  @override
  String get courseShare => 'Teilen';

  @override
  String get courseByOthers => 'Mit dir geteilt';

  @override
  String get courseSecondaryLabel => 'Zweittitel';

  @override
  String get courseSecondaryHelper =>
      'Wird als kleines Label über dem Titel auf der Karte des Kurses und in seinem Kopf angezeigt.';

  @override
  String get courseColor => 'Farbe';

  @override
  String courseDeleteTitle(String title) {
    return '„$title“ löschen?';
  }

  @override
  String get courseDeleteMessage =>
      'Seine Schritte werden mit gelöscht. Seine Lernsets bleiben in deiner Bibliothek.';

  @override
  String get courseDeleteConfirm => 'Löschen';

  @override
  String get courseEmpty =>
      'Noch keine Schritte. Füge ein Lernset, die Kapitel eines Buchs oder einen eigenen Schritt hinzu.';

  @override
  String get courseSearch => 'Schritte durchsuchen';

  @override
  String get courseSearchHint => 'Schritte dieses Kurses durchsuchen';

  @override
  String get courseSearchNoMatches => 'Keine Schritte für deine Suche gefunden';

  @override
  String get courseBoardFit => 'Den ganzen Kurs zeigen';

  @override
  String get courseNewStage => 'Neue Etappe';

  @override
  String get courseStageName => 'Name';

  @override
  String get courseStageNameHint => 'Etwa Grundlagen';

  @override
  String get courseStageAdd => 'Hinzufügen';

  @override
  String get courseStageRename => 'Etappe umbenennen';

  @override
  String get courseStageOptions => 'Optionen der Etappe';

  @override
  String get courseStageMoveEarlier => 'Nach vorne';

  @override
  String get courseStageMoveLater => 'Nach hinten';

  @override
  String get courseStageDelete => 'Etappe löschen';

  @override
  String courseStageDeleted(String name) {
    return '$name gelöscht, Schritte verschoben';
  }

  @override
  String get courseStepMoveToStage => 'In Etappe verschieben …';

  @override
  String get courseBoardOtherStage =>
      'Nur Schritte einer Etappe lassen sich verbinden: Eine spätere Etappe kommt ohnehin nach einer früheren';

  @override
  String get courseBoardAddAfter =>
      'Schritt danach hinzufügen oder ziehen, um ihn zu verbinden';

  @override
  String get courseBoardRemoveLink => 'Verbindung entfernen';

  @override
  String get courseBoardLoop =>
      'Das ergäbe einen Kreis: Ein Schritt kann nicht nach sich selbst kommen';

  @override
  String courseStage(int number) {
    return 'Etappe $number';
  }

  @override
  String get courseAddStep => 'Schritt hinzufügen';

  @override
  String get courseAddStudyset => 'Ein Lernset';

  @override
  String get courseAddChapters => 'Die Kapitel eines Buchs';

  @override
  String get courseAddOwn => 'Ein eigener Schritt';

  @override
  String get courseStepDone => 'Erledigt';

  @override
  String get courseStepOpen => 'Offen';

  @override
  String get courseStepWaiting => 'Wartet';

  @override
  String courseStepAfter(String steps) {
    return 'Nach $steps';
  }

  @override
  String get courseStudysetNotShared =>
      'Sein Lernset ist nicht mit dir geteilt';

  @override
  String get courseStudysetGone => 'Sein Lernset gibt es nicht mehr';

  @override
  String get courseStepWithoutTopics => 'Ohne seine Themen';

  @override
  String get courseStepOptions => 'Schrittoptionen';

  @override
  String get courseStepEdit => 'Schritt bearbeiten';

  @override
  String get courseStepMoveUp => 'Nach oben';

  @override
  String get courseStepMoveDown => 'Nach unten';

  @override
  String get courseStepRemove => 'Aus dem Kurs entfernen';

  @override
  String get stepSheetKindStudyset => 'Lernset';

  @override
  String get stepSheetKindOwn => 'Eigener';

  @override
  String get stepSheetStudyset => 'Lernset';

  @override
  String get stepSheetStudysetChoose => 'Lernset wählen';

  @override
  String get stepSheetChapter => 'Kapitel';

  @override
  String get stepSheetWholeStudyset => 'Das ganze Lernset';

  @override
  String get stepSheetTopics => 'Mit seinen Themen';

  @override
  String get stepSheetDate => 'Datum';

  @override
  String get stepSheetDateAdd => 'Datum hinzufügen, etwa das einer Prüfung';

  @override
  String get stepSheetDateClear => 'Datum entfernen';

  @override
  String get stepSheetNeeds => 'Kommt nach';

  @override
  String get stepSheetAdd => 'Hinzufügen';

  @override
  String get chaptersSheetTitle => 'Kapitel eines Buchs hinzufügen';

  @override
  String get chaptersSheetHelper =>
      'Jedes Kapitel ist ein Schlagwort seiner Karteikarten und kommt nach dem vorigen.';

  @override
  String get chaptersSheetNone =>
      'Noch keine seiner Karteikarten hat ein Schlagwort: Seine Kapitel sind die Schlagwörter seiner Karteikarten.';

  @override
  String chaptersSheetAdd(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Kapitel hinzufügen',
      one: '1 Kapitel hinzufügen',
    );
    return '$_temp0';
  }

  @override
  String get courseStepStudy => 'Lernen';

  @override
  String courseStepMarkedDone(String name) {
    return '„$name“ ist erledigt';
  }

  @override
  String get moreInfoSteps => 'Schritte';

  @override
  String get moreInfoCourseId => 'Kurs-ID';

  @override
  String get courseStepMarkDone => 'Als erledigt markieren';

  @override
  String get courseStepUnmarkDone => 'Doch nicht erledigt';

  @override
  String courseStepLearnt(int learnt, int cards) {
    return '$learnt von $cards Karteikarten gelernt';
  }

  @override
  String courseStepDoneOn(String date) {
    return 'Erledigt am $date';
  }

  @override
  String get studysetTabPractice => 'Übung am Rechner';

  @override
  String get practiceEmpty => 'Noch keine Übungen am Rechner';

  @override
  String get practiceEmptyHint =>
      'Füge unter „Material hinzufügen“ ein Übungsszenario hinzu.';

  @override
  String get practiceReadFailed => 'Die Übungen konnten nicht gelesen werden.';

  @override
  String get practiceAddEnvironment => 'Übungsumgebung';

  @override
  String get practiceAddScenario => 'Übungsszenario';

  @override
  String get practiceEnvironmentNew => 'Neue Übungsumgebung';

  @override
  String get practiceEnvironmentEdit => 'Übungsumgebung bearbeiten';

  @override
  String get practiceTitleLabel => 'Name';

  @override
  String get practiceEnvironmentRelease => 'Ubuntu-Version';

  @override
  String get practiceEnvironmentCpus => 'Prozessoren';

  @override
  String get practiceEnvironmentMemory => 'Arbeitsspeicher in MB';

  @override
  String get practiceEnvironmentDisk => 'Festplatte in GB';

  @override
  String get practiceEnvironmentCloudInit => 'cloud-init';

  @override
  String get practiceEnvironmentCloudInitHint =>
      'Was die VM einrichtet: Pakete, Dateien, Benutzer';

  @override
  String get practiceEnvironmentFreshVm => 'Frische VM für jedes Szenario';

  @override
  String get practiceEnvironmentFreshVmHint =>
      'Für Szenarien, die das System selbst verändern. Jedes braucht bis zu einer Minute länger zum Starten.';

  @override
  String practiceEnvironmentSize(
    String release,
    int cpus,
    String memoryGb,
    int diskGb,
  ) {
    return 'Ubuntu $release · $cpus Prozessoren · $memoryGb GB Arbeitsspeicher · $diskGb GB Festplatte';
  }

  @override
  String practiceEnvironmentAbove(String studyset) {
    return 'Aus $studyset';
  }

  @override
  String get practiceScenarioNew => 'Neues Szenario';

  @override
  String get practiceScenarioEdit => 'Szenario bearbeiten';

  @override
  String get practiceScenarioEnvironment => 'Übungsumgebung';

  @override
  String get practiceScenarioTask => 'Aufgabe';

  @override
  String get practiceScenarioTaskAdd => 'Aufgabe schreiben';

  @override
  String get practiceScenarioSetup => 'Einrichtungsskript';

  @override
  String get practiceScenarioSetupHint =>
      'Stellt die Lage im Arbeitsordner her; HALKYON_SEED variiert sie';

  @override
  String get practiceScenarioCheck => 'Prüfskript';

  @override
  String get practiceScenarioCheckHint => 'Endet mit 0, sobald es gelöst ist';

  @override
  String practiceScenarioHint(int number) {
    return 'Hinweis $number';
  }

  @override
  String get practiceScenarioHintAdd => 'Hinweis hinzufügen';

  @override
  String get practiceScenarioHintRemove => 'Hinweis entfernen';

  @override
  String get practiceScenarioSolution => 'Lösung';

  @override
  String get practiceScenarioSolutionAdd => 'Lösungsweg schreiben';

  @override
  String get practiceWritten => 'Geschrieben';

  @override
  String get practiceCreate => 'Erstellen';

  @override
  String get practiceSave => 'Speichern';

  @override
  String get practiceOptions => 'Optionen';

  @override
  String get practiceEdit => 'Bearbeiten';

  @override
  String get practiceDelete => 'Löschen';

  @override
  String get practiceEnvironmentDeleteTitle => 'Diese Übungsumgebung löschen?';

  @override
  String practiceEnvironmentDeleteMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Ihre $count Szenarien gehen mit ihr, wo sie auch sind, samt Fortschritt.',
      one: 'Ihr Szenario geht mit ihr, samt Fortschritt.',
      zero: 'Sie enthält keine Szenarien.',
    );
    return '$_temp0';
  }

  @override
  String get practiceScenarioDeleteTitle => 'Dieses Szenario löschen?';

  @override
  String get practiceScenarioDeleteMessage => 'Sein Fortschritt geht mit ihm.';

  @override
  String get practiceScenarioNone => 'Hier noch keine Szenarien';

  @override
  String get practiceScenarioUnstarted => 'Neu';

  @override
  String get practiceScenarioDue => 'Fällig';

  @override
  String practiceScenarioDueIn(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'In $days Tagen fällig',
      one: 'Morgen fällig',
    );
    return '$_temp0';
  }

  @override
  String get practiceOwnMachine =>
      'Bis Halkyon dir eine VM einrichtet, übst du auf deinem eigenen Rechner: Nichts wird geprüft.';

  @override
  String get practiceSetUp => 'Einrichten';

  @override
  String get practiceSetUpHint => 'Führe das in einem leeren Ordner aus.';

  @override
  String get practiceCheck => 'Prüfen';

  @override
  String get practiceCopy => 'Kopieren';

  @override
  String get practiceLinkTitle => 'In VS Code üben';

  @override
  String get practiceLinkHelp =>
      'Halkyons Erweiterung für VS Code und VSCodium richtet ein Szenario in einer virtuellen Maschine auf diesem Computer ein, prüft deine Lösung und nimmt deine Bewertung entgegen. Verbinde sie einmal mit einem Code. Halkyon muss laufen, während du übst.';

  @override
  String get practiceLinkPrivacy =>
      'Ein verbundener Editor kann deine Übungsszenarien lesen und bewerten, sonst nichts in deinem Konto. Er erreicht Halkyon nur auf diesem Computer.';

  @override
  String get practiceLinkGet => 'Erweiterung holen';

  @override
  String get practiceLinkGetHow =>
      'VSCodium findet sie in seiner Erweiterungsansicht. Für VS Code lade sie herunter und wähle dort „Aus VSIX installieren…“.';

  @override
  String get practiceLinkPair => 'Editor verbinden';

  @override
  String get practiceLinkPairHow =>
      'Wähle in VS Code oder VSCodium „Halkyon: Pair“ in der Befehlspalette und füge diesen Code ein:';

  @override
  String get practiceLinkWaiting =>
      'Warte auf den Editor. Der Code gilt nicht mehr, sobald du das hier schließt.';

  @override
  String practiceLinkPaired(String editor) {
    return 'Mit $editor verbunden';
  }

  @override
  String practiceLinkPairedOn(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'Verbunden am $dateString';
  }

  @override
  String get practiceLinkUnpair => 'Trennen';

  @override
  String practiceLinkUnpairAsk(String editor) {
    return '$editor trennen?';
  }

  @override
  String get practiceLinkUnpairHint =>
      'Er kann deine Szenarien nicht mehr lesen oder bewerten. Deine Bewertungen bleiben.';

  @override
  String get practiceLinkUnreachable =>
      'Editoren erreichen Halkyon nicht: Andere Programme belegen die Ports, die es braucht. Beende sie und starte Halkyon neu.';

  @override
  String get practiceCopied => 'Kopiert';

  @override
  String practiceHintShow(int number) {
    return 'Hinweis $number zeigen';
  }

  @override
  String get practiceShowWay => 'Zeig mir den Weg';

  @override
  String get practiceNoWay => 'Hier ist kein Lösungsweg geschrieben.';

  @override
  String get practiceWayRated => 'Als Schlecht bewertet: Es kommt bald wieder.';

  @override
  String get practiceSolved => 'Ich habe es gelöst';

  @override
  String get practiceHowWasIt => 'Wie lief es?';

  @override
  String practiceRated(String rating) {
    return 'Bewertet: $rating';
  }

  @override
  String get practiceRatingFailed =>
      'Deine Bewertung konnte nicht gespeichert werden. Bewerte noch einmal.';

  @override
  String practiceStart(int count) {
    return 'Üben ($count)';
  }

  @override
  String get practiceStartShort => 'Üben';

  @override
  String practiceTodayLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'noch $count',
      one: 'die letzte',
    );
    return 'Heutige Übung · $_temp0';
  }

  @override
  String get practiceNext => 'Weiter';

  @override
  String get practiceDone => 'Fertig';

  @override
  String get practiceTodayDone => 'Die heutige Übung ist geschafft.';

  @override
  String get studyLimitNewScenariosPerDay =>
      'Neue Übungsszenarien pro Tag begrenzen';

  @override
  String get homeWidgetPractice => 'Heutige Übung';

  @override
  String get practiceHomePlaceholder =>
      'Zeigt die heute übrigen Übungsszenarien, sobald ein Lernset welche hat.';

  @override
  String practiceScenarioCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Szenarien',
      one: '1 Szenario',
    );
    return '$_temp0';
  }

  @override
  String get materialMenu => 'Mehr';

  @override
  String get materialAboutPaths => 'Über Pfade';

  @override
  String get materialAboutPaths1Title => 'Schritt für Schritt';

  @override
  String get materialAboutPaths1 =>
      'Ein Pfad führt in Schritten durch ein Thema: Lesen, Videos, Fragen und deine Karteikarten und Notizen, in sinnvoller Reihenfolge.';

  @override
  String get materialAboutPaths2Title => 'Einen erstellen';

  @override
  String get materialAboutPaths2 =>
      '„Material hinzufügen“ › „Pfad erstellen“ schreibt einen Schritt für Schritt; Pfade lassen sich auch importieren.';

  @override
  String get materialAboutPaths3Title => 'Dein Fortschritt';

  @override
  String get materialAboutPaths3 =>
      'Erledigte Schritte zählen im Lernplan, der zeigt, wie weit jeder Pfad ist und was als Nächstes kommt.';

  @override
  String get materialAboutFlashcards => 'Über Karteikarten';

  @override
  String get materialAboutFlashcards1Title => 'Was sie festhalten';

  @override
  String get materialAboutFlashcards1 =>
      'Karteikarten halten fest, was du dir merken willst: ein Wort, eine Tatsache, eine Formel. Neben Vorder- und Rückseite gibt es Vokabel- und Schriftzeichenkarten, Multiple Choice und Zuordnen.';

  @override
  String get materialAboutFlashcards2Title => 'Wann sie wiederkommen';

  @override
  String get materialAboutFlashcards2 =>
      '„Lernen“ zeigt die fälligen Karten und jeden Tag ein paar neue. Wie du eine Karte bewertest, entscheidet, wann sie wiederkommt: früher, wenn sie schwer war, später, wenn sie leicht war.';

  @override
  String get materialAboutFlashcards3Title => 'Sie finden';

  @override
  String get materialAboutFlashcards3 =>
      '„Durchsuchen“ listet alle Karten, um sie zu suchen und mehrere auf einmal zu bearbeiten oder zu verschieben. Tags fassen Karten über Themen hinweg zusammen; „Filtern“ grenzt die Liste auf einen Tag, eine Art oder einen Stand ein.';

  @override
  String get materialAboutNotes => 'Über Notizen';

  @override
  String get materialAboutNotes1Title => 'In deinen Worten';

  @override
  String get materialAboutNotes1 =>
      'Notizen halten fest, was du gelesen oder erarbeitet hast: Text mit Bildern, Formeln, Code und Tabellen.';

  @override
  String get materialAboutNotes2Title => 'An eine Seite gebunden';

  @override
  String get materialAboutNotes2 =>
      'Eine Notiz, die du neben einer Seite einer Datei schreibst, ist an diese Seite gebunden.';

  @override
  String get materialAboutNotes3Title => 'Ihre Reihenfolge';

  @override
  String get materialAboutNotes3 =>
      '„Umsortieren“ bringt die Notizen in die Reihenfolge, in der du sie lesen würdest.';

  @override
  String get materialAboutFiles => 'Über Dateien';

  @override
  String get materialAboutFiles1Title => 'Zum Lesen';

  @override
  String get materialAboutFiles1 =>
      'Dateien sind PDFs und Markdown-Dokumente, die du in Halkyon liest: bis zu 100 MB je PDF, 20 MB je andere Datei.';

  @override
  String get materialAboutFiles2Title => 'Wie weit du bist';

  @override
  String get materialAboutFiles2 =>
      'Halkyon merkt sich die weiteste Seite, die du erreicht hast, und eine Lesefrist sagt dir, wie viele Seiten am Tag du lesen musst, um sie einzuhalten.';

  @override
  String get materialAboutFiles3Title => 'Karten neben der Seite';

  @override
  String get materialAboutFiles3 =>
      'Neben einer Seite schreibst du Karteikarten und Notizen, die an sie gebunden sind, mit Bildschirmfotos von ihr.';

  @override
  String get materialAboutPractice => 'Über Übung am Rechner';

  @override
  String get materialAboutPractice1Title => 'Aufgaben am Rechner';

  @override
  String get materialAboutPractice1 =>
      'Übungsszenarien sind Aufgaben am Computer: einen verpatzten Merge beenden, eine Abfrage schreiben, einen Dienst einrichten.';

  @override
  String get materialAboutPractice2Title => 'Umgebungen';

  @override
  String get materialAboutPractice2 =>
      'Eine Umgebung sagt, auf welchem Rechner ein Szenario läuft: sein System, seine Größe und was installiert ist. Szenarien in Themen können die Umgebungen darüber nutzen.';

  @override
  String get materialAboutPractice3Title => 'Nach Plan';

  @override
  String get materialAboutPractice3 =>
      'Wie Karteikarten kommen Szenarien nach Plan wieder: Bewerte jedes, sobald du es gelöst hast. „Üben“ nimmt die neuen und fälligen Szenarien des Tages.';

  @override
  String get noteFilterNothing => 'Keine Notiz passt zu den Filtern.';

  @override
  String get pathFilterNothing => 'Kein Pfad passt zu den Filtern.';

  @override
  String get pathFilterProgress => 'Fortschritt';

  @override
  String get pathProgressNotStarted => 'Nicht begonnen';

  @override
  String get pathProgressUnderWay => 'Begonnen';

  @override
  String get pathProgressDone => 'Abgeschlossen';

  @override
  String courseShareTitle(String title) {
    return '$title mit Personen teilen';
  }

  @override
  String get courseShareBody =>
      'Er zieht mit seinen Schritten und deinem Fortschritt in einen eigenen Bereich, der dir gehört. Dann lädst du Personen über ihr Handle ein. Die Lernsets seiner Schritte bleiben, wo sie sind, und du kannst Personen auch dort hineinlassen.';

  @override
  String get courseShareFailed =>
      'Teilen ist fehlgeschlagen. Der Kurs ist wie vorher.';

  @override
  String courseJoinInvites(String inviter) {
    return '$inviter möchte einen Kurs mit dir teilen';
  }

  @override
  String courseInvitesAgent(String inviter, String agent) {
    return '$inviter möchte einen Kurs mit deinem Agenten @$agent teilen';
  }

  @override
  String get courseSharedArriving => 'Ein Kurs, der noch unterwegs ist';

  @override
  String get courseAsViewer => 'Du kannst ihn ansehen und ihm folgen.';

  @override
  String get courseAsEditor =>
      'Du kannst ihn ansehen, ihm folgen und ihn ändern.';

  @override
  String get courseJoinDone =>
      'Du bist beigetreten. Der Kurs kommt mit der nächsten Synchronisierung in deine Bibliothek.';

  @override
  String get courseRoleEditorHint => 'Folgt ihm und ändert ihn mit dir.';

  @override
  String get courseRoleViewerHint => 'Folgt ihm, kann ihn aber nicht ändern.';

  @override
  String get courseLeaveBody =>
      'Er verschwindet mit deinem Fortschritt darin aus deiner Bibliothek. Damit du zurückkommst, muss dich jemand erneut einladen.';

  @override
  String get courseDeleteBody =>
      'Er verschwindet endgültig, mit seinen Schritten und dem Fortschritt aller, aus der Bibliothek jedes Mitglieds. Die Lernsets seiner Schritte bleiben. Das lässt sich nicht rückgängig machen.';
}
