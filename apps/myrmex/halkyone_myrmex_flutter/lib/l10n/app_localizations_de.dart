// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Myrmex';

  @override
  String get launchProduct => 'Myrmex';

  @override
  String get instanceFirstStartSubtitle =>
      'Wähle die Instanz, auf der deine Aufgaben liegen sollen. Jede betreibt jemand; weitere kannst du später hinzufügen.';

  @override
  String get accountTitle => 'Konto';

  @override
  String get accountDeleteMessage =>
      'Dein Konto wird auf dem Server und auf all deinen Geräten gelöscht. Dies kann nicht rückgängig gemacht werden.';

  @override
  String get aboutTitle => 'Über Myrmex';

  @override
  String get shellTabToday => 'Heute';

  @override
  String get shellTabUpcoming => 'Demnächst';

  @override
  String get shellTabInbox => 'Eingang';

  @override
  String todayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Aufgaben',
      one: '1 Aufgabe',
    );
    return '$_temp0';
  }

  @override
  String get browseProfile => 'Profil';

  @override
  String get browseProfileHint =>
      'Dein Konto, wie du dich anmeldest, und dein öffentliches Profil';

  @override
  String get shellTabBrowse => 'Übersicht';

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String settingsVersion(String version, String build) {
    return 'Version $version (Build $build)';
  }

  @override
  String get clear => 'Entfernen';

  @override
  String get colorLabel => 'Farbe';

  @override
  String get dateTitle => 'Datum';

  @override
  String get dateNextWeek => 'Nächste Woche';

  @override
  String get dateWeekend => 'Dieses Wochenende';

  @override
  String get datePick => 'Tag wählen';

  @override
  String get dateTime => 'Uhrzeit';

  @override
  String get dateNone => 'Kein Datum';

  @override
  String get dateNoneYet => 'Kein Datum';

  @override
  String get dayToday => 'Heute';

  @override
  String get dayTomorrow => 'Morgen';

  @override
  String get dayYesterday => 'Gestern';

  @override
  String dayHeadingNamed(String date, String name) {
    return '$date · $name';
  }

  @override
  String deadlineOn(String day) {
    return 'Frist $day';
  }

  @override
  String get deadlineNone => 'Keine Frist';

  @override
  String get keysMissing =>
      'Dieses Gerät kann nichts speichern: Es hat die Schlüssel deines Kontos nicht. Melde dich mit deinem Passwort oder deiner Wiederherstellungsphrase an, um sie hinzuzufügen.';

  @override
  String get tasksNotSaved =>
      'Das wurde nicht gespeichert, deine Aufgaben sind wie vorher. Versuch es noch mal.';

  @override
  String get filtersLabelsTitle => 'Filter & Labels';

  @override
  String get filtersLabelsHint => 'Gespeicherte Ansichten deiner Aufgaben';

  @override
  String get filtersTitle => 'Meine Filter';

  @override
  String get filtersNone => 'Noch keine Filter.';

  @override
  String get filterAdd => 'Neuer Filter';

  @override
  String get filterEdit => 'Filter bearbeiten';

  @override
  String get filterDelete => 'Filter löschen';

  @override
  String get filterDeleteTitle => 'Filter löschen?';

  @override
  String get filterName => 'Name';

  @override
  String get filterDescription => 'Beschreibung';

  @override
  String get filterQuery => 'Abfrage';

  @override
  String get filterQueryHint => 'heute & p1';

  @override
  String get filterFavorite => 'Zu Favoriten hinzufügen';

  @override
  String get filterUnfavorite => 'Aus Favoriten entfernen';

  @override
  String get filterPreviewEmpty => 'Noch passt nichts.';

  @override
  String get filterNothing => 'Gerade sind keine Aufgaben in diesem Filter.';

  @override
  String get filterHelp =>
      'heute, morgen, überfällig, ohne datum, 7 tage, p1 bis p4, #Projekt, ##Projekt mit Unterprojekten, /Abschnitt, @label, suche: Wort. Verbinde sie mit & (und), | (oder), ! (nicht) und Klammern; * steht für Beliebiges in einem Namen.';

  @override
  String get filterMenu => 'Filtermenü';

  @override
  String get labelMenu => 'Labelmenü';

  @override
  String get labelNothing => 'Keine offene Aufgabe hat dieses Label.';

  @override
  String get labelEditEntry => 'Label bearbeiten';

  @override
  String filterMatches(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Aufgaben passen',
      one: '1 Aufgabe passt',
    );
    return '$_temp0';
  }

  @override
  String filterNotRead(String near) {
    return 'Nicht verstanden bei „$near“';
  }

  @override
  String get filterNotReadEnd => 'Die Abfrage endet zu früh';

  @override
  String get commentShowAll => 'Alle anzeigen';

  @override
  String get commentReact => 'Reaktion hinzufügen';

  @override
  String commentReactionRemove(String emoji) {
    return '$emoji entfernen';
  }

  @override
  String get commentNone => 'Halte hier Notizen, Links oder anderes fest.';

  @override
  String get emojiSearch => 'Emoji suchen';

  @override
  String get emojiNone => 'Kein Emoji gefunden';

  @override
  String get emojiRecent => 'Zuletzt verwendet';

  @override
  String get emojiSmileys => 'Smileys & Personen';

  @override
  String get emojiAnimals => 'Tiere & Natur';

  @override
  String get emojiFoods => 'Essen & Trinken';

  @override
  String get emojiActivities => 'Aktivitäten';

  @override
  String get emojiTravel => 'Reisen & Orte';

  @override
  String get emojiObjects => 'Objekte';

  @override
  String get emojiSymbols => 'Symbole';

  @override
  String get emojiFlags => 'Flaggen';

  @override
  String get commentsTitle => 'Kommentare';

  @override
  String get commentAdd => 'Kommentar schreiben';

  @override
  String get commentSend => 'Kommentar senden';

  @override
  String get commentMenu => 'Kommentarmenü';

  @override
  String get commentFormerMember => 'Ehemaliges Mitglied';

  @override
  String get commentWriterUnknown => 'Verfasser unbestätigt';

  @override
  String get noticesChannel => 'Geteilte Projekte';

  @override
  String noticeAssigned(String name) {
    return '$name hat dir das zugewiesen';
  }

  @override
  String noticeComment(String name, String text) {
    return '$name: $text';
  }

  @override
  String get noticeSomeone => 'Jemand';

  @override
  String get commentEdit => 'Kommentar bearbeiten';

  @override
  String get commentCopy => 'Text kopieren';

  @override
  String get commentDelete => 'Kommentar löschen';

  @override
  String get commentDeleteTitle => 'Kommentar löschen?';

  @override
  String commentEdited(String when) {
    return '$when, bearbeitet';
  }

  @override
  String get reportingTitle => 'Auswertung';

  @override
  String get reportingHint => 'Ziele, Serien und was du erledigt hast';

  @override
  String get reportingDaily => 'Täglich';

  @override
  String get reportingWeekly => 'Wöchentlich';

  @override
  String get reportingHistory => 'Verlauf';

  @override
  String get reportingLast7Days => 'Erledigt in den letzten 7 Tagen';

  @override
  String get reportingLast4Weeks => 'Erledigt in den letzten 4 Wochen';

  @override
  String get historyProject => 'Projekt';

  @override
  String get historyAllProjects => 'Alle Projekte';

  @override
  String get historyNothing => 'Noch nichts erledigt.';

  @override
  String get goalsDaily => 'Aufgaben am Tag';

  @override
  String get goalsWeekly => 'Aufgaben in der Woche';

  @override
  String get goalsDaysOff => 'Freie Tage';

  @override
  String get goalsVacation => 'Urlaub';

  @override
  String get goalsVacationHint => 'Serien warten, bis du zurück bist';

  @override
  String get goalsEdit => 'Ziele bearbeiten';

  @override
  String get goalsDailyTitle => 'Tagesziel';

  @override
  String get goalsWeeklyTitle => 'Wochenziel';

  @override
  String get goalsDailyStreak => 'Tagesserie';

  @override
  String get goalsWeeklyStreak => 'Wochenserie';

  @override
  String get goalsOnVacation => 'Im Urlaub';

  @override
  String goalsProgress(int done, int goal) {
    return '$done von $goal Aufgaben';
  }

  @override
  String goalsLongest(String length, String from, String to) {
    return 'Längste: $length ($from bis $to)';
  }

  @override
  String goalsDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tage',
      one: '1 Tag',
    );
    return '$_temp0';
  }

  @override
  String goalsWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Wochen',
      one: '1 Woche',
    );
    return '$_temp0';
  }

  @override
  String reportingTasks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Aufgaben',
      one: '1 Aufgabe',
    );
    return '$_temp0';
  }

  @override
  String goalsReached(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Aufgaben',
      one: '1 Aufgabe',
    );
    return 'Tagesziel erreicht: heute $_temp0 erledigt.';
  }

  @override
  String get labelsTitle => 'Labels';

  @override
  String get labelsNone => 'Noch keine Labels.';

  @override
  String get labelsNoneSet => 'Keine Labels';

  @override
  String labelsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Labels',
      one: '1 Label',
    );
    return '$_temp0';
  }

  @override
  String get labelAdd => 'Neues Label';

  @override
  String get labelEdit => 'Label bearbeiten';

  @override
  String get labelDelete => 'Label löschen';

  @override
  String get labelDeleteTitle => 'Label löschen?';

  @override
  String labelDeleteMessage(String name) {
    return '„$name“ wird von jeder Aufgabe entfernt, die es hat.';
  }

  @override
  String get nameLabel => 'Name';

  @override
  String get save => 'Speichern';

  @override
  String get overdue => 'Überfällig';

  @override
  String get reschedule => 'Verschieben';

  @override
  String get priorityTitle => 'Priorität';

  @override
  String get priority1 => 'Priorität 1';

  @override
  String get priority2 => 'Priorität 2';

  @override
  String get priority3 => 'Priorität 3';

  @override
  String get priority4 => 'Keine Priorität';

  @override
  String get projectsTitle => 'Projekte';

  @override
  String get projectsNone => 'Noch keine eigenen Projekte.';

  @override
  String get projectAdd => 'Projekt hinzufügen';

  @override
  String get projectEdit => 'Projekt bearbeiten';

  @override
  String get projectDelete => 'Projekt löschen';

  @override
  String get projectDeleteTitle => 'Projekt löschen?';

  @override
  String get projectExport => 'Projekt exportieren';

  @override
  String get projectExporting => 'Wird exportiert …';

  @override
  String get projectExportFileMissing =>
      'Einige Dateien in diesem Projekt sind nicht auf diesem Gerät und können gerade nicht heruntergeladen werden. Versuch es noch mal, wenn du online bist.';

  @override
  String get projectExportFailed =>
      'Das Projekt konnte nicht exportiert werden.';

  @override
  String get projectImport => 'Projekt importieren';

  @override
  String get projectImportHint =>
      'Aus einer in Myrmex exportierten Datei: ein Projekt oder alles, neben deinen eigenen';

  @override
  String get projectImportFileType => 'Myrmex-Projekt';

  @override
  String get projectImporting => 'Wird importiert …';

  @override
  String projectImported(String name) {
    return '„$name“ importiert';
  }

  @override
  String get projectImportNotAnArchive =>
      'Diese Datei ist kein aus Myrmex exportiertes Projekt.';

  @override
  String get projectImportUnreadable =>
      'Dieses Projekt wurde von einer neueren Myrmex-Version exportiert, oder die Datei ist beschädigt. Nichts wurde importiert.';

  @override
  String get projectImportFileMissing =>
      'Eine Datei in diesem Projekt fehlt im Export oder wurde verändert. Nichts wurde importiert.';

  @override
  String get projectImportFailed =>
      'Das Projekt konnte nicht importiert werden. Nichts wurde geändert.';

  @override
  String get projectExportAll => 'Alles exportieren';

  @override
  String get projectExportAllHint =>
      'Alle Projekte und den Eingang in einer Datei, um sie wieder zu importieren: eine Sicherung oder ein Umzug zu einem anderen Konto';

  @override
  String projectExportedAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Projekte',
      one: '1 Projekt',
    );
    return '$_temp0 exportiert.';
  }

  @override
  String projectExportedAllWithInbox(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Projekte',
      one: '1 Projekt',
    );
    return '$_temp0 und den Eingang exportiert.';
  }

  @override
  String projectExportAllLeftOut(String names) {
    return 'Ausgelassen, da angehängte Dateien nicht auf diesem Gerät sind und sich gerade nicht herunterladen lassen: $names. Exportiere sie noch einmal, sobald du online bist.';
  }

  @override
  String get projectExportAllFailed =>
      'Deine Projekte konnten nicht exportiert werden.';

  @override
  String projectImportedAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Projekte',
      one: '1 Projekt',
    );
    return '$_temp0 importiert.';
  }

  @override
  String projectImportedAllWithInbox(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Projekte',
      one: '1 Projekt',
    );
    return '$_temp0 und den Eingang importiert.';
  }

  @override
  String projectImportStopped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count zuvor importierte Projekte bleiben',
      one: '1 zuvor importiertes Projekt bleibt',
    );
    return 'Der Import brach ab: $_temp0, das gerade importierte wurde zurückgenommen.';
  }

  @override
  String projectDeleteMessage(String name) {
    return '„$name“ wird mit seinen Abschnitten und Aufgaben auf all deinen Geräten gelöscht.';
  }

  @override
  String get projectInheritColor =>
      'Gleiche Farbe wie das übergeordnete Projekt';

  @override
  String get projectParent => 'Übergeordnetes Projekt';

  @override
  String get projectNoParent => 'Kein übergeordnetes Projekt';

  @override
  String get projectFavorite => 'Favorit';

  @override
  String get favoritesTitle => 'Favoriten';

  @override
  String get projectSubProjectsHide => 'Unterprojekte ausblenden';

  @override
  String get projectSubProjectsShow => 'Unterprojekte einblenden';

  @override
  String projectDeleteWithSubProjects(String name, String subProjects) {
    return '„$name“ wird mit seinen Unterprojekten $subProjects und ihren Abschnitten und Aufgaben auf all deinen Geräten gelöscht.';
  }

  @override
  String get projectEmptyTitle => 'Hier ist nichts zu tun';

  @override
  String get projectEmptyHint => 'Füge mit dem Plus eine Aufgabe hinzu.';

  @override
  String get projectGone => 'Dieses Projekt wurde gelöscht.';

  @override
  String get projectMenu => 'Mehr';

  @override
  String get projectPickTitle => 'Projekt';

  @override
  String get sectionAdd => 'Abschnitt hinzufügen';

  @override
  String get sectionEdit => 'Abschnitt umbenennen';

  @override
  String get sectionDelete => 'Abschnitt löschen';

  @override
  String get sectionDeleteTitle => 'Abschnitt löschen?';

  @override
  String sectionDeleteMessage(String name) {
    return '„$name“ wird mit seinen Aufgaben gelöscht.';
  }

  @override
  String get sectionMenu => 'Abschnitt';

  @override
  String get subTasks => 'Unteraufgaben';

  @override
  String subTasksDone(int done, int count) {
    return 'Unteraufgaben $done/$count';
  }

  @override
  String get subTaskAdd => 'Unteraufgabe hinzufügen';

  @override
  String get taskTitle => 'Aufgabe';

  @override
  String get taskAddTitle => 'Aufgabe hinzufügen';

  @override
  String get taskAdd => 'Hinzufügen';

  @override
  String taskAddOn(String day) {
    return 'Aufgabe für $day hinzufügen';
  }

  @override
  String get taskTitleHint => 'Aufgabenname';

  @override
  String get taskDescription => 'Beschreibung';

  @override
  String get taskDescriptionHint => 'Beschreibung';

  @override
  String get taskComplete => 'Als erledigt markieren';

  @override
  String get taskReopen => 'Als unerledigt markieren';

  @override
  String get taskCompleted => 'Aufgabe erledigt';

  @override
  String get taskDelete => 'Aufgabe löschen';

  @override
  String get taskDeleteTitle => 'Aufgabe löschen?';

  @override
  String taskDeleteMessage(String title) {
    return '„$title“ wird auf all deinen Geräten gelöscht.';
  }

  @override
  String taskDeleteWithSubTasks(String title, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'seinen $count Unteraufgaben',
      one: 'seiner Unteraufgabe',
    );
    return '„$title“ wird mit $_temp0 auf all deinen Geräten gelöscht.';
  }

  @override
  String get taskGone => 'Diese Aufgabe wurde gelöscht.';

  @override
  String get todayEmptyTitle => 'Heute ist nichts fällig';

  @override
  String get todayEmptyHint =>
      'Aufgaben mit dem heutigen Datum und überfällige erscheinen hier.';

  @override
  String lockedRows(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Einträge lassen sich auf diesem Gerät nicht öffnen.',
      one: '1 Eintrag lässt sich auf diesem Gerät nicht öffnen.',
    );
    return '$_temp0';
  }

  @override
  String get inboxMissingTitle => 'Noch kein Eingang';

  @override
  String get inboxMissingHint =>
      'Dein Eingang kommt mit dem nächsten Abgleich, oder sobald dieses Gerät die Schlüssel deines Kontos hat.';

  @override
  String get repeatTitle => 'Wiederholen';

  @override
  String get repeatNone => 'Keine Wiederholung';

  @override
  String get repeatCustom => 'Eigene Regel';

  @override
  String repeatEveryDay(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alle $count Tage',
      one: 'Jeden Tag',
    );
    return '$_temp0';
  }

  @override
  String repeatEveryWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alle $count Wochen',
      one: 'Jede Woche',
    );
    return '$_temp0';
  }

  @override
  String repeatEveryMonth(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alle $count Monate',
      one: 'Jeden Monat',
    );
    return '$_temp0';
  }

  @override
  String repeatEveryYear(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Alle $count Jahre',
      one: 'Jedes Jahr',
    );
    return '$_temp0';
  }

  @override
  String get repeatWeekdays => 'Jeden Werktag';

  @override
  String repeatOn(String rule, String on) {
    return '$rule am $on';
  }

  @override
  String repeatMonthDay(int day) {
    return '$day.';
  }

  @override
  String repeatMonthWeek(String nth, String weekday) {
    String _temp0 = intl.Intl.selectLogic(
      nth,
      {
        '1': 'ersten',
        '2': 'zweiten',
        '3': 'dritten',
        '4': 'vierten',
        'other': 'letzten',
      },
    );
    return '$_temp0 $weekday';
  }

  @override
  String repeatFromCompletion(String rule) {
    return '$rule, ab Erledigung';
  }

  @override
  String repeatUntil(String rule, String day) {
    return '$rule, bis $day';
  }

  @override
  String repeatLeft(String rule, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'noch $count-mal',
      one: 'noch einmal',
      zero: 'nur noch diesmal',
    );
    return '$rule, $_temp0';
  }

  @override
  String get repeatEvery => 'Alle';

  @override
  String get repeatUnitDays => 'Tage';

  @override
  String get repeatUnitWeeks => 'Wochen';

  @override
  String get repeatUnitMonths => 'Monate';

  @override
  String get repeatUnitYears => 'Jahre';

  @override
  String get repeatCountFromCompletion => 'Ab Erledigung zählen';

  @override
  String get repeatCountFromCompletionHint =>
      'Nicht ab ihrem Datum: später erledigt, kommt sie entsprechend später wieder.';

  @override
  String get repeatEnds => 'Endet';

  @override
  String get repeatEndsNever => 'Nie';

  @override
  String get repeatEndsOn => 'An einem Tag';

  @override
  String repeatEndsAfter(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nach $count Malen',
      one: 'Nach einem Mal',
    );
    return '$_temp0';
  }

  @override
  String get remindersTitle => 'Erinnerungen';

  @override
  String get remindersNone => 'Keine Erinnerungen';

  @override
  String get reminderAtTime => 'Zur Uhrzeit';

  @override
  String reminderMinutesBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Minuten vorher',
      one: '1 Minute vorher',
    );
    return '$_temp0';
  }

  @override
  String reminderHoursBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Stunden vorher',
      one: '1 Stunde vorher',
    );
    return '$_temp0';
  }

  @override
  String reminderDaysBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tage vorher',
      one: '1 Tag vorher',
    );
    return '$_temp0';
  }

  @override
  String reminderDue(String time) {
    return 'Fällig um $time';
  }

  @override
  String get remindersChannel => 'Erinnerungen an Aufgaben';

  @override
  String get remindersNotAllowed =>
      'Benachrichtigungen sind für Myrmex aus: Erinnerungen erscheinen, sobald du sie in den Systemeinstellungen erlaubst.';

  @override
  String get remindersOnThisDevice =>
      'Erinnerungen kommen auf jedem deiner Geräte, das deine Aufgaben öffnet.';

  @override
  String get reminderBody => 'Erinnerung';

  @override
  String get remindersAtTimes => 'Zu einer eigenen Uhrzeit';

  @override
  String get reminderAddTime => 'Zu einer Uhrzeit erinnern';

  @override
  String get reminderRemove => 'Erinnerung entfernen';

  @override
  String get durationTitle => 'Dauer';

  @override
  String get durationNone => 'Keine Dauer';

  @override
  String durationHours(int hours) {
    return '$hours Std.';
  }

  @override
  String durationMinutes(int minutes) {
    return '$minutes Min.';
  }

  @override
  String durationHoursMinutes(int hours, int minutes) {
    return '$hours Std. $minutes Min.';
  }

  @override
  String get weekPrevious => 'Vorige Woche';

  @override
  String get weekNext => 'Folgende Woche';

  @override
  String get searchTitle => 'Suchen';

  @override
  String get searchHint => 'Aufgaben und Projekte suchen';

  @override
  String get searchEmpty =>
      'Finde eine Aufgabe über die Wörter in ihrem Titel, ihrer Beschreibung oder ihren Labels. Die Suche läuft auf diesem Gerät: deine Instanz kann deine Aufgaben nicht lesen.';

  @override
  String searchNone(String query) {
    return 'Nichts gefunden für „$query“.';
  }

  @override
  String get searchProjects => 'Projekte';

  @override
  String get searchTasks => 'Aufgaben';

  @override
  String get taskMore => 'Optionen der Aufgabe';

  @override
  String get taskAdded => 'Aufgabe hinzugefügt';

  @override
  String get taskAddedOpen => 'Öffnen';

  @override
  String taskAddedOn(String when) {
    return 'Hinzugefügt am $when';
  }

  @override
  String get taskDuplicate => 'Duplizieren';

  @override
  String get taskDuplicated => 'Aufgabe dupliziert';

  @override
  String get subTasksHideDone => 'Erledigte Unteraufgaben ausblenden';

  @override
  String get subTasksShowDone => 'Erledigte Unteraufgaben zeigen';

  @override
  String get taskPath => 'Wo die Aufgabe liegt';

  @override
  String get weekToday => 'Zurück zu heute';

  @override
  String get monthPrevious => 'Voriger Monat';

  @override
  String get monthNext => 'Folgender Monat';

  @override
  String get monthShow => 'Ganzen Monat zeigen';

  @override
  String get monthHide => 'Eine Woche zeigen';

  @override
  String get selectTasks => 'Aufgaben auswählen';

  @override
  String selectionCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Aufgaben ausgewählt',
      one: '1 Aufgabe ausgewählt',
      zero: 'Aufgaben auswählen',
    );
    return '$_temp0';
  }

  @override
  String get selectionEnd => 'Auswahl beenden';

  @override
  String get selectionDate => 'Datum';

  @override
  String get selectionMove => 'Verschieben nach';

  @override
  String get selectionLabels => 'Labels';

  @override
  String get selectionPriority => 'Priorität';

  @override
  String get selectionMore => 'Mehr';

  @override
  String selectionDelete(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Aufgaben löschen',
      one: '1 Aufgabe löschen',
    );
    return '$_temp0';
  }

  @override
  String get selectionDeleteTitle => 'Die Aufgaben löschen?';

  @override
  String selectionDeleteMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count Aufgaben werden mit ihren Unteraufgaben auf all deinen Geräten gelöscht.',
      one: '1 Aufgabe wird mit ihren Unteraufgaben auf all deinen Geräten gelöscht.',
    );
    return '$_temp0';
  }

  @override
  String selectionDuplicate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Aufgaben duplizieren',
      one: '1 Aufgabe duplizieren',
    );
    return '$_temp0';
  }

  @override
  String selectionComplete(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Aufgaben erledigen',
      one: '1 Aufgabe erledigen',
    );
    return '$_temp0';
  }

  @override
  String get selectionDeadline => 'Frist';

  @override
  String tasksCompleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Aufgaben erledigt',
      one: 'Aufgabe erledigt',
    );
    return '$_temp0';
  }

  @override
  String get swipeSelect => 'Auswählen';

  @override
  String get swipeDate => 'Datum';

  @override
  String get tasksMenu => 'Mehr';

  @override
  String get quickAddMore => 'Mehr';

  @override
  String get quickAddAttachment => 'Anhang';

  @override
  String quickAddAttachmentRemove(String name) {
    return '$name entfernen';
  }

  @override
  String get quickAddSpeak => 'Aufgabe diktieren';

  @override
  String get quickAddStopListening => 'Zuhören beenden';

  @override
  String get quickAddSpeechUnavailable =>
      'Dieses Gerät kann gerade nicht zuhören. Prüfe, ob die App das Mikrofon nutzen darf und die Spracherkennung an ist.';

  @override
  String get deadlineTitle => 'Frist';

  @override
  String get orderChanged => 'Reihenfolge geändert';

  @override
  String get addTaskCancel => 'Hier ablegen zum Abbrechen';

  @override
  String taskMovedTo(String day) {
    return 'Verschoben auf $day';
  }

  @override
  String get display => 'Anzeige';

  @override
  String get displayCompleted => 'Erledigte Aufgaben';

  @override
  String get displaySort => 'Sortieren';

  @override
  String get displayGrouping => 'Gruppierung';

  @override
  String get displaySorting => 'Sortierung';

  @override
  String get displayFilter => 'Filter';

  @override
  String get displayDeadline => 'Frist';

  @override
  String get displayLabel => 'Label';

  @override
  String get displayReset => 'Alles zurücksetzen';

  @override
  String get displayDone => 'Fertig';

  @override
  String get displayAll => 'Alle';

  @override
  String get displayAny => 'Beliebig';

  @override
  String get groupingNone => 'Keine';

  @override
  String get groupingDate => 'Datum';

  @override
  String get groupingDeadline => 'Frist';

  @override
  String get groupingAdded => 'Hinzugefügt am';

  @override
  String get groupingPriority => 'Priorität';

  @override
  String get groupingLabel => 'Label';

  @override
  String get sortingManual => 'Manuell';

  @override
  String get sortingName => 'Name';

  @override
  String get sortingDate => 'Datum';

  @override
  String get sortingDeadline => 'Frist';

  @override
  String get sortingAdded => 'Hinzugefügt am';

  @override
  String get sortingPriority => 'Priorität';

  @override
  String get rangeToday => 'Heute';

  @override
  String get rangeThisWeek => 'Diese Woche';

  @override
  String get rangeNext7 => 'Nächste 7 Tage';

  @override
  String get rangeThisMonth => 'Dieser Monat';

  @override
  String get rangeNext30 => 'Nächste 30 Tage';

  @override
  String get rangeNoDate => 'Kein Datum';

  @override
  String get rangeNoDeadline => 'Keine Frist';

  @override
  String get viewNothingTitle => 'Nichts passt';

  @override
  String get viewNothingHint =>
      'Die Filter dieser Ansicht lassen hier jede Aufgabe aus. Unter Anzeige änderst du sie.';

  @override
  String get displaySave => 'Speichern';

  @override
  String get displayCancel => 'Abbrechen';

  @override
  String get groupNoLabel => 'Ohne Label';

  @override
  String get layoutTitle => 'Layout';

  @override
  String get layoutList => 'Liste';

  @override
  String get taskColumnDescription => 'Beschreibung';

  @override
  String get taskColumnCreated => 'Erstellt';

  @override
  String get tableColumns => 'Spalten';

  @override
  String get tableDetails => 'Aufgabendetails';

  @override
  String get tableSubTasks => 'Unteraufgaben';

  @override
  String get tableReminders => 'Erinnerungen';

  @override
  String get tableFilter => 'Filtern';

  @override
  String get tableSortUp => 'Aufsteigend sortieren';

  @override
  String get tableSortDown => 'Absteigend sortieren';

  @override
  String get tableMoveLeft => 'Nach links';

  @override
  String get tableMoveRight => 'Nach rechts';

  @override
  String get tableHide => 'Spalte ausblenden';

  @override
  String get layoutTable => 'Tabelle';

  @override
  String get taskColumnTask => 'Aufgabe';

  @override
  String get taskColumnDate => 'Datum';

  @override
  String get taskColumnDeadline => 'Frist';

  @override
  String get layoutBoard => 'Board';

  @override
  String get boardNoSection => '(Kein Abschnitt)';

  @override
  String get layoutCalendar => 'Kalender';

  @override
  String get displayOccurrences => 'Künftige Wiederholungen';

  @override
  String get calendarNoDate => 'Ohne Datum';

  @override
  String get calendarNoDateEmpty => 'Jede Aufgabe hier hat ein Datum';

  @override
  String get calendarNoDateHint =>
      'Aufgaben dieses Projekts ohne Datum stehen hier.';

  @override
  String get taskLater => 'Eine spätere Wiederholung';

  @override
  String get sortingSmart => 'Smart';

  @override
  String get layoutAgenda => 'Agenda';

  @override
  String get layoutThreeDay => '3 Tage';

  @override
  String get displayColoring => 'Farben';

  @override
  String get coloringProject => 'Projekt';

  @override
  String get allDay => 'Ganztägig';

  @override
  String get daysPrevious => 'Frühere Tage';

  @override
  String get daysNext => 'Spätere Tage';

  @override
  String get settingsTasks => 'Aufgaben';

  @override
  String get weekStartTitle => 'Woche beginnt am';

  @override
  String get weekStartLanguage => 'Wie in der Sprache';

  @override
  String get resetSubTasksTitle => 'Unteraufgaben zurücksetzen';

  @override
  String get resetSubTasksHint =>
      'Wieder öffnen, wenn eine wiederkehrende Aufgabe erledigt ist';

  @override
  String get completionSoundTitle => 'Ton beim Erledigen';

  @override
  String get completionSoundHint =>
      'Ein kurzer Klang, wenn du eine Aufgabe erledigst';

  @override
  String get automaticReminderTitle => 'Automatische Erinnerung';

  @override
  String get automaticReminderHint =>
      'Für eine Aufgabe mit Uhrzeit, wenn sie keine eigene Erinnerung hat';

  @override
  String get automaticReminderNone => 'Keine';

  @override
  String get snoozeTitle => 'Schlummern für';

  @override
  String snoozeMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Minuten',
      one: '1 Minute',
    );
    return '$_temp0';
  }

  @override
  String reminderSnooze(int count) {
    return '$count Min. schlummern';
  }

  @override
  String get notificationsOffTitle => 'Benachrichtigungen sind aus';

  @override
  String get notificationsOffHint =>
      'Erinnerungen erscheinen erst, wenn Myrmex dich benachrichtigen darf.';

  @override
  String get notificationsOffHintBrowser =>
      'Erinnerungen erscheinen erst, wenn diese Seite dich benachrichtigen darf: Erlaube es in den Einstellungen des Browsers für diese Seite.';

  @override
  String get remindersInBrowser =>
      'Im Browser kommen Erinnerungen nur, solange Myrmex in einem Tab offen ist.';

  @override
  String get notificationsTurnOn => 'Einschalten';

  @override
  String monthMore(int count) {
    return '$count weitere';
  }

  @override
  String get dayHeadingPattern => 'EEEE, d. MMM';

  @override
  String get overdueHide => 'Überfälliges ausblenden';

  @override
  String get overdueShow => 'Überfälliges einblenden';

  @override
  String get paneResize => 'Größe ändern';

  @override
  String planButton(int count) {
    return 'Plan: $count';
  }

  @override
  String get planTitle => 'Plan';

  @override
  String get planShow => 'Plan einblenden';

  @override
  String get planHide => 'Plan ausblenden';

  @override
  String get planNoDate => 'Ohne Datum';

  @override
  String get planToPlan => 'Zu planen';

  @override
  String get planTimeBlocked => 'Eingeplant';

  @override
  String get planEmpty => 'Nichts zu planen';

  @override
  String get planDropHint => 'Hier ablegen, um die Uhrzeit zu entfernen';

  @override
  String planGroupHide(String group) {
    return '$group ausblenden';
  }

  @override
  String planGroupShow(String group) {
    return '$group einblenden';
  }

  @override
  String get planAllProjects => 'Alle Projekte';

  @override
  String planProjectsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Projekte',
      one: '1 Projekt',
    );
    return '$_temp0';
  }

  @override
  String get planFilterTitle => 'Nach Projekt filtern';

  @override
  String get locationTitle => 'Ort';

  @override
  String get locationAdd => 'Ort hinzufügen';

  @override
  String get locationWhere => 'Wo';

  @override
  String get locationAnyOf => 'Einer davon';

  @override
  String get locationSearchHint => 'Stadt oder Stadtteil, dann der Name';

  @override
  String get locationSearchAny => 'Ort suchen';

  @override
  String locationSearchFor(String query) {
    return '„$query“ suchen';
  }

  @override
  String get locationSearchUnavailable =>
      'Die Suche ist hier nicht verfügbar. Verschiebe die Karte und tippe, um einen Pin zu setzen.';

  @override
  String get locationSearchFailed =>
      'Die Suche hat nicht geklappt. Versuch es noch einmal.';

  @override
  String get locationNoResults => 'Nichts gefunden';

  @override
  String get locationRecent => 'Zuletzt verwendet';

  @override
  String get locationNearby => 'Oder einen Ort in der Nähe wählen';

  @override
  String get locationNearbyFailed => 'Die Umgebung ließ sich nicht abfragen';

  @override
  String get locationTryAgain => 'Nochmal versuchen';

  @override
  String get locationPickHint =>
      'Zoome hinein und schiebe die Karte auf den Ort';

  @override
  String get locationNorth => 'Nach Norden ausrichten';

  @override
  String locationKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(
      kind,
      {
        'city': 'Stadt',
        'town': 'Stadt',
        'village': 'Dorf',
        'hamlet': 'Weiler',
        'isolated_dwelling': 'Einzelsiedlung',
        'locality': 'Flurname',
        'suburb': 'Stadtteil',
        'neighbourhood': 'Viertel',
        'residential': 'Straße',
        'house': 'Adresse',
        'supermarket': 'Supermarkt',
        'convenience': 'Laden',
        'bakery': 'Bäckerei',
        'butcher': 'Metzgerei',
        'chemist': 'Drogerie',
        'pharmacy': 'Apotheke',
        'doctors': 'Arztpraxis',
        'dentist': 'Zahnarztpraxis',
        'hospital': 'Krankenhaus',
        'restaurant': 'Restaurant',
        'cafe': 'Café',
        'fast_food': 'Imbiss',
        'bar': 'Bar',
        'pub': 'Kneipe',
        'fuel': 'Tankstelle',
        'bank': 'Bank',
        'post_office': 'Post',
        'school': 'Schule',
        'kindergarten': 'Kindergarten',
        'library': 'Bibliothek',
        'station': 'Bahnhof',
        'bus_stop': 'Bushaltestelle',
        'hotel': 'Hotel',
        'park': 'Park',
        'other': '',
      },
    );
    return '$_temp0';
  }

  @override
  String get locationZoomIn => 'Vergrößern';

  @override
  String get locationZoomOut => 'Verkleinern';

  @override
  String get locationPin => 'Gesetzter Ort';

  @override
  String get locationName => 'Name';

  @override
  String get locationMine => 'Mein Standort';

  @override
  String get locationRemindNone => 'Keine Erinnerung';

  @override
  String get locationRemindArrive => 'Beim Ankommen';

  @override
  String get locationRemindLeave => 'Beim Verlassen';

  @override
  String get locationRemove => 'Entfernen';

  @override
  String get locationWatching => 'Achtet auf deine Orte';

  @override
  String get locationWatchingChannel => 'Überwachte Orte';

  @override
  String get locationAccessTitle => 'Standort immer erlauben';

  @override
  String get locationAccessHint =>
      'Damit Myrmex dich beim Ankommen oder Verlassen erinnert, braucht es deinen Standort auch, wenn es geschlossen ist. Er bleibt auf diesem Gerät. Wähle als Nächstes „Immer zulassen“.';

  @override
  String get locationAccessGo => 'Weiter';

  @override
  String get locationOffTitle => 'Standort ist für Erinnerungen aus';

  @override
  String get locationOffHint =>
      'Erinnerungen an einem Ort brauchen „Immer zulassen“.';

  @override
  String locationArrived(String name) {
    return 'Du bist bei $name';
  }

  @override
  String locationLeft(String name) {
    return 'Du hast $name verlassen';
  }

  @override
  String get tasksDeleteCompleted => 'Erledigte Aufgaben löschen';

  @override
  String tasksCompletedDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count erledigte Aufgaben gelöscht',
      one: '1 erledigte Aufgabe gelöscht',
    );
    return '$_temp0';
  }

  @override
  String get projectCalendarTitle => 'Verknüpfter Kalender';

  @override
  String get projectCalendarAddress => 'Kalenderadresse (iCal)';

  @override
  String get projectCalendarHelp =>
      'Seine Termine stehen neben den Aufgaben dieses Projekts, nur zum Lesen. Jedes deiner Geräte ruft ihn selbst ab.';

  @override
  String get projectCalendarHelpBrowser =>
      'Seine Termine stehen in den Apps neben den Aufgaben dieses Projekts. Ein Browser darf Kalender anderer Seiten nicht abrufen.';

  @override
  String get projectCalendarInvalid =>
      'Eine Adresse, die mit https:// oder webcal:// beginnt';

  @override
  String eventFromCalendar(String project) {
    return 'Aus dem Kalender von $project';
  }

  @override
  String get weatherTitle => 'Wetter';

  @override
  String get weatherNeedDry => 'Trocken';

  @override
  String get weatherNeedSunny => 'Sonnig';

  @override
  String get weatherNeedCalm => 'Windstill';

  @override
  String get weatherTemperature => 'Temperatur';

  @override
  String get weatherAnyTemperature => 'Egal';

  @override
  String get weatherNotFreezing => 'Kein Frost';

  @override
  String get weatherWarm => 'Warm';

  @override
  String get weatherOwnRange => 'Von … bis …';

  @override
  String get weatherFromLabel => 'Ab';

  @override
  String get weatherToLabel => 'Bis';

  @override
  String weatherFrom(String degrees) {
    return 'ab $degrees °C';
  }

  @override
  String weatherUpTo(String degrees) {
    return 'bis $degrees °C';
  }

  @override
  String weatherBetween(String low, String high) {
    return '$low–$high °C';
  }

  @override
  String get weatherDone => 'Fertig';

  @override
  String get weatherFits => 'Die Vorhersage passt';

  @override
  String weatherDoesNotFit(String missed) {
    return 'Die Vorhersage passt nicht: $missed';
  }

  @override
  String weatherMiss(String need) {
    String _temp0 = intl.Intl.selectLogic(
      need,
      {
        'dry': 'Regen',
        'sunny': 'Wolken',
        'temperature': 'Temperatur',
        'calm': 'Wind',
        'other': 'Wetter',
      },
    );
    return '$_temp0';
  }

  @override
  String weatherConditions(String conditions) {
    String _temp0 = intl.Intl.selectLogic(
      conditions,
      {
        'clear': 'Klar',
        'partlyCloudy': 'Teils bewölkt',
        'cloudy': 'Bedeckt',
        'fog': 'Nebel',
        'drizzle': 'Nieselregen',
        'rain': 'Regen',
        'freezingRain': 'Gefrierender Regen',
        'snow': 'Schnee',
        'rainShowers': 'Schauer',
        'snowShowers': 'Schneeschauer',
        'thunderstorm': 'Gewitter',
        'other': 'Wetter',
      },
    );
    return '$_temp0';
  }

  @override
  String get weatherFittingDays => 'Tage mit passendem Wetter';

  @override
  String get weatherNoFittingDay => 'Kein Tag der Vorhersage passt';

  @override
  String get weatherSettings => 'Wetter';

  @override
  String get weatherPlace => 'Ort der Vorhersage';

  @override
  String get weatherPlaceNone => 'Keiner: der eigene Ort jeder Aufgabe';

  @override
  String get weatherPlaceHelp =>
      'Die Tage zeigen die Vorhersage für diesen Ort, und Aufgaben, die vom Wetter abhängen, richten sich nach ihr. Der Standort deines Geräts wird dafür nie verwendet.';

  @override
  String get weatherPlaceRemove => 'Ort entfernen';

  @override
  String get weatherOff => 'Diese Instanz liefert keine Vorhersagen.';

  @override
  String get weatherBy => 'Wetterdaten von Open-Meteo.com';

  @override
  String get attachmentAdd => 'Dateien anhängen';

  @override
  String get attachmentAnyFile => 'Alle Dateien';

  @override
  String attachmentTooLarge(String name) {
    return '$name ist größer als 100 MB.';
  }

  @override
  String get attachmentPickFailed =>
      'Dateien können gerade nicht ausgewählt werden.';

  @override
  String attachmentNotAdded(String name) {
    return '$name wurde nicht angehängt.';
  }

  @override
  String get attachmentDownload => 'Herunterladen';

  @override
  String get attachmentUnavailable =>
      'Die Datei lässt sich gerade nicht laden. Bist du online?';

  @override
  String get attachmentSave => 'Kopie speichern';

  @override
  String get attachmentRemove => 'Entfernen';

  @override
  String get attachmentRemoveTitle => 'Diese Datei entfernen?';

  @override
  String get attachmentMenu => 'Dateioptionen';

  @override
  String attachmentSizeKb(int size) {
    return '$size KB';
  }

  @override
  String attachmentSizeMb(String size) {
    return '$size MB';
  }

  @override
  String sharingInvites(String inviter) {
    return '$inviter möchte ein Projekt mit dir teilen';
  }

  @override
  String sharingInvitesAgent(String inviter, String agent) {
    return '$inviter möchte ein Projekt mit deinem Agenten @$agent teilen';
  }

  @override
  String get sharingArriving => 'Ein Projekt, das noch unterwegs ist';

  @override
  String get sharingAsEditor =>
      'Du kannst es ansehen, seine Aufgaben hinzufügen und ändern und kommentieren.';

  @override
  String get sharingAsViewer => 'Du kannst es ansehen.';

  @override
  String get sharingJoined =>
      'Du bist beigetreten. Das Projekt kommt mit der nächsten Synchronisierung in die Übersicht.';

  @override
  String get sharingRoleEditorHint => 'Ändert seine Aufgaben mit dir.';

  @override
  String get sharingRoleViewerHint => 'Sieht es, kann es aber nicht ändern.';

  @override
  String get sharingLeaveBody =>
      'Es verschwindet aus deinen Projekten. Damit du zurückkommst, muss dich jemand erneut einladen.';

  @override
  String get sharingDeleteBody =>
      'Es verschwindet endgültig, mit allen Aufgaben, Kommentaren und Dateien, aus den Projekten jedes Mitglieds. Das lässt sich nicht rückgängig machen.';

  @override
  String get sharingRefusedUnavailable => 'Deine Instanz teilt keine Projekte.';

  @override
  String get projectShare => 'Teilen';

  @override
  String shareTitle(String name) {
    return '$name teilen';
  }

  @override
  String get sharePeople => 'Personen';

  @override
  String sharePartOf(String name) {
    return 'Teil von $name, das mit diesen Personen geteilt ist:';
  }

  @override
  String get sharePeopleIntro =>
      'Plant es gemeinsam und erledigt es zusammen. Die Personen, die du einlädst, sehen es wie du; es ist nur für sie versiegelt.';

  @override
  String get shareWithPeople => 'Mit Personen teilen';

  @override
  String shareWithPeopleTitle(String name) {
    return '$name mit Personen teilen';
  }

  @override
  String get shareWithPeopleBody =>
      'Es zieht mit seinen Unterprojekten, Abschnitten, Aufgaben, Kommentaren und Dateien in einen eigenen Bereich, der dir gehört, ganz oben in deinen Projekten. Dann lädst du Personen über ihr Handle oder ihre E-Mail-Adresse ein. Deine Labels, Erinnerungen und Favoriten bleiben deine.';

  @override
  String get shareWithPeopleConfirm => 'Teilen';

  @override
  String get shareSharing => 'Wird geteilt …';

  @override
  String get shareRefusedInbox =>
      'Dein Eingang gehört nur dir und lässt sich nicht teilen.';

  @override
  String get shareRefusedKeys =>
      'Dieses Gerät hat die Schlüssel deines Kontos nicht. Melde dich zuerst mit deinem Passwort an.';

  @override
  String get shareRefusedFileMissing =>
      'Eine darin angehängte Datei ist nicht auf diesem Gerät. Öffne sie einmal, während du online bist, und versuch es dann noch einmal.';

  @override
  String get shareRefusedUnreached =>
      'Deine Instanz war nicht erreichbar. Versuch es noch einmal, sobald du online bist.';

  @override
  String get shareFailed =>
      'Teilen ist fehlgeschlagen. Das Projekt ist wie vorher.';

  @override
  String get projectSharedMark => 'Geteilt';

  @override
  String get notificationsTitle => 'Benachrichtigungen';

  @override
  String get notificationsNone => 'Nichts Neues';

  @override
  String get notificationsNoneHint =>
      'Einladungen und mit dir geteilte Projekte erscheinen hier.';

  @override
  String get projectMoveIntoShared =>
      'Ein Projekt kann nicht in ein geteiltes verschoben werden. Teile es stattdessen für sich.';

  @override
  String get projectMoveOutOfShared =>
      'Ein Projekt kann das geteilte Projekt, in dem es ist, nicht verlassen.';

  @override
  String get taskMoveFileMissing =>
      'Eine daran angehängte Datei ist nicht auf diesem Gerät. Öffne sie einmal, während du online bist, und verschieb die Aufgabe dann noch einmal.';

  @override
  String taskAssignedTo(String name) {
    return 'Zugewiesen an $name';
  }

  @override
  String get taskAssign => 'Zuweisen';

  @override
  String get taskAssignTitle => 'Zuweisen an';

  @override
  String get taskAssignNobody => 'Niemand';

  @override
  String taskAssignYou(String name) {
    return '$name (du)';
  }

  @override
  String get taskAssignNoMembers =>
      'Noch kann niemand sonst zugewiesen werden. Mitglieder erscheinen hier, sobald sie beigetreten sind und online gelesen wurden.';

  @override
  String get projectViewOnly =>
      'Du kannst dieses Projekt ansehen, aber nicht ändern. Deine Erinnerungen und Labels an seinen Aufgaben gehören dir.';

  @override
  String get displayAssignee => 'Zugewiesen an';

  @override
  String get assigneeMe => 'Mir';

  @override
  String get assigneeMeAndUnassigned => 'Mir und niemandem';

  @override
  String get assigneeOthers => 'Anderen';

  @override
  String get assigneeEveryone => 'Allen';

  @override
  String get quickAddDiscardTitle => 'Diese Aufgabe verwerfen?';

  @override
  String get quickAddDiscardMessage => 'Was du eingegeben hast, geht verloren.';

  @override
  String get quickAddDiscard => 'Verwerfen';
}
