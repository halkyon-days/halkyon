// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Taygete';

  @override
  String get launchProduct => 'Taygete';

  @override
  String get instanceFirstStartSubtitle =>
      'Wähle die Instanz, auf der deine Trainings liegen sollen. Jede betreibt jemand; weitere kannst du später hinzufügen.';

  @override
  String get homeEmptyTitle => 'Noch keine Trainings';

  @override
  String get homeEmptyHint =>
      'Trainings, die du auf deinem Telefon aufzeichnest, erscheinen hier.';

  @override
  String get accountTitle => 'Konto';

  @override
  String get accountDeleteMessage =>
      'Dein Konto wird auf dem Server und auf all deinen Geräten gelöscht. Dies kann nicht rückgängig gemacht werden.';

  @override
  String get aboutTitle => 'Über Taygete';

  @override
  String get homeRecordHint => 'Zeichne eins im Tab Aufzeichnen auf.';

  @override
  String get recordBack => 'Zurück zur Aufzeichnung';

  @override
  String get activityRunning => 'Laufen';

  @override
  String get activityWalking => 'Gehen';

  @override
  String get activityHiking => 'Wandern';

  @override
  String get activityCycling => 'Radfahren';

  @override
  String get activityStrength => 'Krafttraining';

  @override
  String get activityIndoorCycling => 'Radfahren drinnen';

  @override
  String get activityIndoorRowing => 'Rudern drinnen';

  @override
  String get activityOther => 'Anderes Training';

  @override
  String get recordAutoPause => 'Von selbst pausieren';

  @override
  String get recordAutoPauseHint =>
      'Wenn du stehst, und weiter, sobald du dich wieder bewegst';

  @override
  String get recordStart => 'Start';

  @override
  String get recordPlan => 'Plan';

  @override
  String get recordNoPlan => 'Keiner';

  @override
  String get recordingLap => 'Runde';

  @override
  String get recordingPlanDone => 'Plan geschafft';

  @override
  String recordingStepOf(int index, int count) {
    return 'Schritt $index von $count';
  }

  @override
  String recordingNextStep(String step) {
    return 'Danach: $step';
  }

  @override
  String get recordingStepTapLap => 'Bis du auf Runde tippst';

  @override
  String get recordLocationRefused =>
      'Taygete braucht deinen Standort, um das aufzuzeichnen. Du kannst ihn in den Einstellungen des Systems erlauben.';

  @override
  String get recordActivityRefused =>
      'Taygete braucht die Berechtigung für körperliche Aktivität, um eine Fahrt drinnen aufzuzeichnen. Du kannst sie in den Systemeinstellungen erlauben.';

  @override
  String get recordingWaitingForGps => 'Warte auf GPS';

  @override
  String get recordingGpsSilent =>
      'Seit einer Minute kein GPS. Ist der Standort an und darf Taygete deinen genauen Standort verwenden?';

  @override
  String recordingWaitingForGpsAccuracy(int metres) {
    return 'Warte auf GPS · ±$metres m';
  }

  @override
  String recordingGpsAccuracy(int metres) {
    return 'GPS ±$metres m';
  }

  @override
  String get recordingMovingTime => 'Zeit in Bewegung';

  @override
  String get recordingDistance => 'Strecke';

  @override
  String get recordingPace => 'Tempo';

  @override
  String get recordingSpeed => 'Geschwindigkeit';

  @override
  String recordingDistanceValue(String km) {
    return '$km km';
  }

  @override
  String recordingPaceValue(String pace) {
    return '$pace /km';
  }

  @override
  String recordingSpeedValue(String kmh) {
    return '$kmh km/h';
  }

  @override
  String get recordingPausedAuto => 'Pausiert: keine Bewegung';

  @override
  String get recordingPausedByHand => 'Pausiert';

  @override
  String get recordingPause => 'Pause';

  @override
  String get recordingResume => 'Weiter';

  @override
  String get recordingStop => 'Stopp';

  @override
  String get recordingHoldToStop =>
      'Halte Stopp gedrückt, um das Training zu beenden';

  @override
  String get recordingStoppedTitle => 'Dieses Training speichern?';

  @override
  String get recordingSave => 'Speichern';

  @override
  String get recordingDiscard => 'Verwerfen';

  @override
  String get recordingDiscardTitle => 'Dieses Training verwerfen?';

  @override
  String get recordingDiscardMessage =>
      'Seine Zeit und Strecke werden von diesem Gerät gelöscht. Dies kann nicht rückgängig gemacht werden.';

  @override
  String get recordingSaveFailed =>
      'Es kann auf diesem Gerät nicht gespeichert werden, da es die Schlüssel deines Kontos nicht hat. Es bleibt hier, bis es gespeichert werden kann.';

  @override
  String get recordingCutOffTitle => 'Eine Aufzeichnung wurde abgebrochen';

  @override
  String recordingCutOffMessage(String start, String end) {
    return 'Eine Aufzeichnung von $start wurde abgebrochen. Bis $end speichern oder verwerfen?';
  }

  @override
  String get recordingNotificationChannel => 'Aufzeichnung';

  @override
  String recordingNotificationPaused(String activity) {
    return '$activity · pausiert';
  }

  @override
  String workoutName(String when) {
    String _temp0 = intl.Intl.selectLogic(
      when,
      {
        'morning_strength': 'Krafttraining am Morgen',
        'afternoon_strength': 'Krafttraining am Nachmittag',
        'evening_strength': 'Krafttraining am Abend',
        'night_strength': 'Krafttraining in der Nacht',
        'morning_running': 'Morgenlauf',
        'morning_walking': 'Morgenspaziergang',
        'morning_hiking': 'Morgenwanderung',
        'morning_cycling': 'Morgenradfahrt',
        'morning_indoorCycling': 'Radfahren drinnen am Morgen',
        'afternoon_indoorCycling': 'Radfahren drinnen am Nachmittag',
        'evening_indoorCycling': 'Radfahren drinnen am Abend',
        'night_indoorCycling': 'Radfahren drinnen in der Nacht',
        'morning_indoorRowing': 'Rudern am Morgen',
        'afternoon_running': 'Nachmittagslauf',
        'afternoon_walking': 'Nachmittagsspaziergang',
        'afternoon_hiking': 'Nachmittagswanderung',
        'afternoon_cycling': 'Nachmittagsradfahrt',
        'afternoon_indoorRowing': 'Rudern am Nachmittag',
        'evening_running': 'Abendlauf',
        'evening_walking': 'Abendspaziergang',
        'evening_hiking': 'Abendwanderung',
        'evening_cycling': 'Abendradfahrt',
        'evening_indoorRowing': 'Rudern am Abend',
        'night_running': 'Nachtlauf',
        'night_walking': 'Nachtspaziergang',
        'night_hiking': 'Nachtwanderung',
        'night_cycling': 'Nachtradfahrt',
        'night_indoorRowing': 'Rudern in der Nacht',
        'other': 'Training',
      },
    );
    return '$_temp0';
  }

  @override
  String get workoutLocked => 'Gesperrtes Training';

  @override
  String get workoutLockedHint =>
      'Dieses Gerät hat den Schlüssel nicht, mit dem es versiegelt ist.';

  @override
  String get workoutEdit => 'Bearbeiten';

  @override
  String get workoutEditTitle => 'Training bearbeiten';

  @override
  String get workoutNameLabel => 'Name';

  @override
  String get workoutActivityLabel => 'Aktivität';

  @override
  String get workoutNotesLabel => 'Notizen';

  @override
  String get workoutSave => 'Speichern';

  @override
  String get workoutDelete => 'Löschen';

  @override
  String get workoutDeleteTitle => 'Dieses Training löschen?';

  @override
  String get workoutDeleteMessage => 'Es wird auf all deinen Geräten gelöscht.';

  @override
  String get workoutDeleted => 'Training gelöscht';

  @override
  String get workoutMovingTime => 'Zeit in Bewegung';

  @override
  String get workoutTotalTime => 'ganze Zeit';

  @override
  String get workoutDistance => 'Strecke';

  @override
  String get workoutPace => 'Tempo';

  @override
  String get workoutSpeed => 'Geschwindigkeit';

  @override
  String get workoutClimb => 'Aufstieg';

  @override
  String workoutClimbValue(int metres) {
    return '$metres m';
  }

  @override
  String get workoutSplits => 'Abschnitte';

  @override
  String workoutSteps(String plan) {
    return 'Schritte aus $plan';
  }

  @override
  String get workoutOnTarget => 'Im Ziel';

  @override
  String get workoutOffTarget => 'Neben dem Ziel';

  @override
  String workoutSplitKm(int number) {
    return 'km $number';
  }

  @override
  String workoutSplitFiveKm(int from, int to) {
    return '$from–$to km';
  }

  @override
  String get workoutPaceChart => 'Tempo';

  @override
  String get workoutSpeedChart => 'Geschwindigkeit';

  @override
  String get workoutElevationChart => 'Höhe';

  @override
  String workoutMapSource(String name) {
    return 'Karte von $name: sieht die Adresse deines Geräts und den gezeigten Ausschnitt, nicht deine Strecke.';
  }

  @override
  String workoutMapOwn(String name) {
    return 'Karte von deiner Instanz, $name, aus OpenStreetMap: sie speichert nichts vom gezeigten Ausschnitt.';
  }

  @override
  String workoutMapSourceAbout(String name) {
    return 'Was $name speichert';
  }

  @override
  String get workoutMapUnavailable =>
      'Die Karte kann gerade nicht geladen werden.';

  @override
  String get workoutMapAbout => 'Über die Karte';

  @override
  String get workoutShowMap => 'Karte zeigen';

  @override
  String get mapCredits => 'Kartennachweise';

  @override
  String get routeHelpTitle => 'Eine Route planen';

  @override
  String get workoutNotFound => 'Dieses Training gibt es nicht mehr.';

  @override
  String get recordHeartRate => 'Herzfrequenz';

  @override
  String get recordNoStrap => 'Kein Brustgurt';

  @override
  String get recordHeartLoop => 'Vom Polar Loop';

  @override
  String recordHeartStrapThenLoop(String strap) {
    return '$strap, der Loop, solange er nicht verbunden ist';
  }

  @override
  String get strapSheetTitle => 'Brustgurt';

  @override
  String get strapSearching => 'Suche Brustgurte in der Nähe …';

  @override
  String get strapSearchingHint =>
      'Leg den Gurt an: Die meisten wachen erst auf, wenn sie die Haut berühren.';

  @override
  String get strapNear => 'ganz nah';

  @override
  String get strapFar => 'weiter weg';

  @override
  String get strapUnnamed => 'Brustgurt ohne Namen';

  @override
  String get strapForget => 'Brustgurt vergessen';

  @override
  String get strapRefused =>
      'Taygete braucht Geräte in der Nähe, um deinen Brustgurt zu finden. Du kannst das in den Systemeinstellungen erlauben.';

  @override
  String get strapBluetoothOff =>
      'Bluetooth ist aus. Schalte es ein, um nach Geräten in der Nähe zu suchen.';

  @override
  String get recordingHeartRate => 'Herzfrequenz';

  @override
  String get recordingStrapLost => 'Brustgurt nicht verbunden';

  @override
  String get workoutAverageHeartRate => 'mittlere Herzfrequenz';

  @override
  String get workoutMaxHeartRate => 'höchste Herzfrequenz';

  @override
  String workoutBpmValue(int bpm) {
    return '$bpm bpm';
  }

  @override
  String get workoutHeartRateChart => 'Herzfrequenz';

  @override
  String get recordRower => 'Rudergerät';

  @override
  String get recordNoRower => 'Wähle dein Rudergerät';

  @override
  String get recordRowerRefused =>
      'Taygete braucht Geräte in der Nähe, um von deinem Rudergerät aufzuzeichnen. Du kannst das in den Systemeinstellungen erlauben.';

  @override
  String get rowerSheetTitle => 'Rudergerät';

  @override
  String get rowerSearching => 'Suche Rudergeräte in der Nähe …';

  @override
  String get rowerSearchingHint =>
      'Weck die Konsole: Die meisten erscheinen, sobald du ziehst oder eine Taste drückst. Eines, das eine andere App hält (Christopeit Connect, Kinomap), ist nicht zu finden: Schließ diese App zuerst.';

  @override
  String get rowerUnnamed => 'Rudergerät ohne Namen';

  @override
  String get rowerForget => 'Rudergerät vergessen';

  @override
  String get rowerRefused =>
      'Taygete braucht Geräte in der Nähe, um dein Rudergerät zu finden. Du kannst das in den Systemeinstellungen erlauben.';

  @override
  String get recordingRowerConnecting => 'Suche das Rudergerät';

  @override
  String get recordingRowerLost => 'Rudergerät nicht verbunden';

  @override
  String get recordingSplit => 'Zeit pro 500 m';

  @override
  String get recordingStrokeRate => 'Schläge pro Minute';

  @override
  String get recordingWatts => 'Watt';

  @override
  String workoutSplitValue(String split) {
    return '$split /500 m';
  }

  @override
  String get workoutAverageSplit => 'mittlere Zeit pro 500 m';

  @override
  String get workoutAverageStrokeRate => 'mittlere Schlagzahl';

  @override
  String workoutStrokeRateValue(String rate) {
    return '$rate /min';
  }

  @override
  String get workoutAveragePower => 'mittlere Leistung';

  @override
  String get workoutMaxPower => 'höchste Leistung';

  @override
  String workoutWattsValue(int watts) {
    return '$watts W';
  }

  @override
  String get workoutStrokes => 'Schläge';

  @override
  String workoutSplitMetres(int from, int to) {
    return '$from–$to m';
  }

  @override
  String get workoutSplitChart => 'Zeit pro 500 m';

  @override
  String get workoutStrokeRateChart => 'Schlagzahl';

  @override
  String get workoutPowerChart => 'Leistung';

  @override
  String get recordAutoPauseRowingHint =>
      'Wenn du aufhörst zu rudern, weiter mit dem nächsten Schlag';

  @override
  String get recordingMetres => 'Meter';

  @override
  String get healthTitle => 'Health Connect';

  @override
  String get healthHint =>
      'Trainings mit anderen Apps auf diesem Telefon teilen';

  @override
  String get healthUnavailable =>
      'Health Connect ist auf diesem Telefon nicht da. Ab Android 14 ist es eingebaut, davor eine eigene App.';

  @override
  String get healthNeedsUpdate =>
      'Aktualisiere die App Health Connect, um sie mit Taygete zu nutzen.';

  @override
  String get healthWrite => 'Meine Trainings schreiben';

  @override
  String get healthWriteHint =>
      'Jedes Training auf diesem Telefon, auf dem neuesten Stand, wenn du es bearbeitest oder löschst';

  @override
  String get healthTakenBack =>
      'Health Connect hat das zurückgenommen. Erlaube es dort, um es wieder einzuschalten.';

  @override
  String get healthRefused =>
      'Health Connect hat es nicht erlaubt. Du kannst es in seinen Einstellungen erlauben.';

  @override
  String get healthOpenSettings => 'Health Connect öffnen';

  @override
  String get healthWhy => 'Warum Taygete fragt';

  @override
  String get healthRationaleTitle => 'Taygete und Health Connect';

  @override
  String get healthRationaleWrite =>
      'Taygete schreibt deine Trainings erst in Health Connect, wenn du es einschaltest: jedes mit Strecke, Herzfrequenz, Tempo, Leistung, Distanz und Anstieg, damit andere Apps auf diesem Telefon sie nutzen können. Bearbeitest oder löschst du ein Training in Taygete, geschieht das dort auch.';

  @override
  String get healthRationaleRead =>
      'Taygete liest die Trainings anderer Apps erst, wenn du es einschaltest, und nur von den Apps, die du wählst: Ihre Herzfrequenz, Distanz und Leistung kommen als Trainings in Taygete, mit deinem Schlüssel versiegelt, bevor sie mit deiner Instanz abgeglichen werden, die sie nicht lesen kann.';

  @override
  String get healthRationaleNothingElse =>
      'Was Taygete dort liest, wird dir gezeigt und niemandem sonst, und für nichts anderes genutzt. Schaltest du einen Schalter aus oder nimmst eine Erlaubnis in Health Connect zurück, hört es auf.';

  @override
  String get healthRead => 'Von anderen Apps lesen';

  @override
  String get healthReadHint =>
      'Ihre Trainings kommen in Taygete, von den Apps, die du unten wählst';

  @override
  String get healthReadWeight => 'Mein Gewicht lesen';

  @override
  String get healthReadWeightHint =>
      'Was andere Apps an Gewicht schrieben, etwa die einer Waage, kommt in Taygete';

  @override
  String get healthRationaleWeight =>
      'Taygete liest das Gewicht, das andere Apps schrieben, erst, wenn du es einschaltest: Jeder Wert kommt einmal in Taygete, mit deinem Schlüssel versiegelt, bevor er mit deiner Instanz synchronisiert wird, die ihn nicht lesen kann.';

  @override
  String get healthApps => 'Apps';

  @override
  String get healthAppsEmpty =>
      'Noch keine App hat Trainings in Health Connect geschrieben.';

  @override
  String workoutFromList(String app) {
    return 'von $app';
  }

  @override
  String workoutFrom(String app) {
    return 'Von $app, über Health Connect';
  }

  @override
  String get workoutBringTrack => 'Strecke holen';

  @override
  String get workoutNoTrack => 'Health Connect hat keine Strecke dazu gegeben.';

  @override
  String get profileTitle => 'Dein Körper';

  @override
  String get profileHint =>
      'Woraus dein Armband und deine Herzfrequenzzonen rechnen';

  @override
  String get profileIntro =>
      'Jede Angabe ist freiwillig und mit deinem Schlüssel versiegelt, wie deine Trainings; deine Instanz kann sie nicht lesen.';

  @override
  String get profileLocked =>
      'Dein Profil ist mit einem Schlüssel versiegelt, den dieses Gerät nicht hat.';

  @override
  String get profileSex => 'Geschlecht';

  @override
  String get profileSexHint =>
      'Wie Polars Formeln es nehmen: das, dem die Werte deines Körpers folgen';

  @override
  String get profileSexFemale => 'Weiblich';

  @override
  String get profileSexMale => 'Männlich';

  @override
  String get profileNotGiven => 'Keine Angabe';

  @override
  String get profileBirthDate => 'Geburtsdatum';

  @override
  String get profileHeight => 'Größe';

  @override
  String get profileHeightUnit => 'cm';

  @override
  String get profileWeight => 'Gewicht';

  @override
  String get profileWeightUnit => 'kg';

  @override
  String get profileRestingHeartRate => 'Ruhepuls';

  @override
  String get profileMaxHeartRate => 'Höchste Herzfrequenz';

  @override
  String get profileBpmUnit => 'S/min';

  @override
  String get profileVo2Max => 'VO2max';

  @override
  String get profileVo2MaxUnit => 'ml/kg/min';

  @override
  String get profileTrainingBackground => 'Trainingshintergrund';

  @override
  String get trainingOccasional => 'Gelegentlich';

  @override
  String get trainingRegular => 'Regelmäßig';

  @override
  String get trainingFrequent => 'Häufig';

  @override
  String get trainingHeavy => 'Intensiv';

  @override
  String get trainingSemiPro => 'Halbprofi';

  @override
  String get trainingPro => 'Profi';

  @override
  String get profileTypicalDay => 'Typischer Tag';

  @override
  String get typicalDaySitting => 'Meist sitzend';

  @override
  String get typicalDayStanding => 'Meist stehend';

  @override
  String get typicalDayMoving => 'Meist in Bewegung';

  @override
  String get profileSleepGoal => 'Schlafziel';

  @override
  String get profileSave => 'Speichern';

  @override
  String get profileSaved => 'Gespeichert';

  @override
  String get profileInvalid => 'Prüfe die markierten Angaben.';

  @override
  String get profileNeeded => 'Braucht dein Band';

  @override
  String get loopTitle => 'Polar Loop';

  @override
  String get loopHint => 'Dein Band: Einrichtung, Akku und Uhrzeit';

  @override
  String get loopNone =>
      'Taygete richtet einen Polar Loop ein und betreut ihn selbst, ohne Polar Flow und ohne Polar-Konto. Ein Band, das mit Polar Flow verbunden war, braucht zuerst einen Werksreset.';

  @override
  String get loopSetUp => 'Loop einrichten';

  @override
  String get loopSetUpAgain => 'Neu einrichten';

  @override
  String get loopLetGo => 'Band freigeben';

  @override
  String get loopLetGoTitle => 'Band freigeben?';

  @override
  String get loopLetGoText =>
      'Das Band wird auf Werkseinstellungen zurückgesetzt, und was es hält und noch nicht bei Taygete angekommen ist, geht verloren. Danach kannst du es mit einem anderen Handy oder mit Polar Flow koppeln.';

  @override
  String get loopLetGoConfirm => 'Band zurücksetzen';

  @override
  String get loopConnected => 'Verbunden';

  @override
  String loopLastSeen(String when) {
    return 'Zuletzt gesehen $when';
  }

  @override
  String get loopNotInReach => 'Nicht in Reichweite';

  @override
  String loopBattery(int level) {
    return 'Akku $level %';
  }

  @override
  String loopCharging(int level) {
    return 'Akku $level %, lädt';
  }

  @override
  String loopFirmware(String version) {
    return 'Firmware $version';
  }

  @override
  String get loopFirmwareCheck => 'Nach Firmware-Update suchen';

  @override
  String get loopFirmwareCurrent => 'Die Firmware des Armbands ist aktuell.';

  @override
  String loopFirmwareOffered(String version) {
    return 'Firmware $version verfügbar';
  }

  @override
  String get loopFirmwareViaPolar =>
      'Direkt von Polar geholt: Polar erfährt die Adresse dieses Telefons (oder die seines VPN), dazu Firmware-Version und Hardware-Code des Armbands.';

  @override
  String get loopFirmwareViaInstance =>
      'Über deine Instanz geholt: Polar erfährt die Adresse der Instanz, nicht die dieses Telefons, dazu Firmware-Version und Hardware-Code des Armbands.';

  @override
  String get loopFirmwareErases =>
      'Das Update löscht das Armband. Taygete sichert zuerst, was darauf ist, und richtet es danach wieder mit deinem Profil ein.';

  @override
  String get loopFirmwareUpdate => 'Aktualisieren';

  @override
  String get loopFirmwareUpdateTitle => 'Firmware des Armbands aktualisieren?';

  @override
  String get loopFirmwareUpdateText =>
      'Taygete sichert zuerst, was auf dem Armband ist, da das Update es löscht. Das Armband startet neu, was einige Minuten dauert, und Taygete richtet es danach wieder mit deinem Profil ein. Lass es bis dahin beim Telefon.';

  @override
  String loopFirmwareStage(String stage) {
    String _temp0 = intl.Intl.selectLogic(
      stage,
      {
        'reading': 'Sichere, was auf dem Armband ist …',
        'fetching': 'Hole die Firmware …',
        'preparing': 'Bereite das Armband vor …',
        'writing': 'Schreibe die Firmware …',
        'finalizing': 'Schließe das Update ab …',
        'done': 'Geschrieben',
        'restarting': 'Das Armband startet neu …',
        'other': 'Aktualisiere …',
      },
    );
    return '$_temp0';
  }

  @override
  String get loopFirmwareStageHint =>
      'Lass das Armband beim Telefon und Taygete geöffnet.';

  @override
  String get loopFirmwareUpdated =>
      'Firmware aktualisiert; das Armband ist wieder eingerichtet.';

  @override
  String get loopFirmwareThroughInstance => 'Firmware über deine Instanz';

  @override
  String get loopFirmwareThroughInstanceHint =>
      'Polar erfährt dann die Adresse der Instanz statt die dieses Telefons. Aus, fragt das Telefon Polar direkt.';

  @override
  String get loopProfileChanged =>
      'Dein Körper hat sich geändert, seit das Band eingerichtet wurde';

  @override
  String get loopProfileChangedHint =>
      'Senden richtet das Band mit deinen jetzigen Angaben neu ein.';

  @override
  String get loopSend => 'Ans Band senden';

  @override
  String get loopSent => 'Ans Band gesendet.';

  @override
  String get loopFailed =>
      'Das Band hat nicht geantwortet. Halte es nah und versuch es noch mal.';

  @override
  String get loopSearching => 'Suche Loops in der Nähe';

  @override
  String get loopSearchingHint =>
      'Halte das Band nah; tipp darauf, um es zu wecken.';

  @override
  String get loopRefused =>
      'Ohne Geräte in der Nähe kann Taygete dein Band nicht suchen. Erlaube sie in den Android-Einstellungen.';

  @override
  String get loopUnnamed => 'Polar Loop';

  @override
  String get loopSettingUp => 'Richte das Band ein …';

  @override
  String get loopSettingUpHint =>
      'Android fragt dich vielleicht, ob du es koppeln willst.';

  @override
  String get loopSetUpDone => 'Das Band ist eingerichtet.';

  @override
  String get loopFormTitle => 'Für dein Band';

  @override
  String get loopFormIntro =>
      'Dein Band braucht diese Angaben. Sie bleiben in „Dein Körper“, mit deinem Schlüssel versiegelt. Für einen Ruhe- oder Maximalpuls oder eine VO2max, die du nicht angegeben hast, nimmt das Band Polars Standardwerte, und „Dein Körper“ bleibt, wie er ist.';

  @override
  String get loopFormSave => 'Band einrichten';

  @override
  String get homeWorkouts => 'Workouts';

  @override
  String get profileTabProgress => 'Fortschritt';

  @override
  String get homeDays => 'Tage';

  @override
  String get homePlans => 'Pläne';

  @override
  String get plansNew => 'Neuer Plan';

  @override
  String get plansNewEmpty => 'Leer';

  @override
  String get plansEmptyTitle => 'Noch keine Pläne';

  @override
  String get plansEmptyHint =>
      'Die Schritte eines Plans führen dich beim Aufzeichnen durch Intervalle, mit Ton, Vibration und Stimme bei jedem Wechsel. Beginne mit einer Vorlage oder leer.';

  @override
  String get planLocked => 'Ein Plan, der sich hier nicht öffnet';

  @override
  String get planTemplateFourByFour => '4×4 Minuten';

  @override
  String get planTemplateTabata => 'Tabata';

  @override
  String get planTemplateFourHundreds => '10×400 m';

  @override
  String get planTitle => 'Plan';

  @override
  String get planNewTitle => 'Neuer Plan';

  @override
  String get planName => 'Name';

  @override
  String get planActivity => 'Für';

  @override
  String get planActivityAny => 'Jede Aktivität';

  @override
  String get planOffTarget => 'Sagen, wenn ich vom Ziel abweiche';

  @override
  String get planOffTargetHint =>
      'Ein kurzer Hinweis, höchstens alle 30 Sekunden.';

  @override
  String get planSave => 'Speichern';

  @override
  String get planNotSaved => 'Der Plan wurde nicht gespeichert.';

  @override
  String get planAddStep => 'Schritt hinzufügen';

  @override
  String get planAddRepeat => 'Wiederholung hinzufügen';

  @override
  String planRepeat(int count) {
    return '$count×';
  }

  @override
  String get planFewer => 'Weniger Runden';

  @override
  String get planMore => 'Mehr Runden';

  @override
  String get planBlockMenu => 'Mehr';

  @override
  String get planMoveUp => 'Nach oben';

  @override
  String get planMoveDown => 'Nach unten';

  @override
  String get planRemove => 'Entfernen';

  @override
  String get planDelete => 'Löschen';

  @override
  String get planDeleteTitle => 'Diesen Plan löschen?';

  @override
  String get planDeleteMessage =>
      'Er wird auf all deinen Geräten gelöscht; Trainings, die mit ihm aufgezeichnet wurden, behalten ihre Schritte.';

  @override
  String get planDeleted => 'Plan gelöscht';

  @override
  String planSteps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Schritte',
      one: '1 Schritt',
    );
    return '$_temp0';
  }

  @override
  String planSayRound(int round, int rounds) {
    return '$round von $rounds';
  }

  @override
  String planSayMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Minuten',
      one: '1 Minute',
    );
    return '$_temp0';
  }

  @override
  String planSaySeconds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Sekunden',
      one: '1 Sekunde',
    );
    return '$_temp0';
  }

  @override
  String planSayMetres(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Meter',
      one: '1 Meter',
    );
    return '$_temp0';
  }

  @override
  String planSayKilometres(String km) {
    return '$km Kilometer';
  }

  @override
  String get planSayUntilLap => 'bis du auf Runde tippst';

  @override
  String planSayPace(String from, String to) {
    return '$from bis $to pro Kilometer';
  }

  @override
  String planSaySpeed(String from, String to) {
    return '$from bis $to Kilometer pro Stunde';
  }

  @override
  String planSayHeartRate(String from, String to) {
    return '$from bis $to Schläge pro Minute';
  }

  @override
  String planSayZone(int zone) {
    return 'Zone $zone';
  }

  @override
  String planSaySplit(String from, String to) {
    return '$from bis $to pro 500 Meter';
  }

  @override
  String planSayWatts(String from, String to) {
    return '$from bis $to Watt';
  }

  @override
  String planSayStrokeRate(String from, String to) {
    return '$from bis $to Ruderschläge pro Minute';
  }

  @override
  String get planSayHarder => 'Etwas mehr';

  @override
  String get planSayEasier => 'Etwas ruhiger';

  @override
  String get planSayDone => 'Plan geschafft';

  @override
  String get stepTitle => 'Schritt';

  @override
  String get stepKind => 'Art';

  @override
  String get stepWarmUp => 'Aufwärmen';

  @override
  String get stepWork => 'Belastung';

  @override
  String get stepRecovery => 'Erholung';

  @override
  String get stepCoolDown => 'Auslaufen';

  @override
  String get stepEnds => 'Endet';

  @override
  String get stepEndTime => 'Nach einer Zeit';

  @override
  String get stepEndDistance => 'Nach einer Strecke';

  @override
  String get stepEndLap => 'Mit der Rundentaste';

  @override
  String get stepTimeLabel => 'Zeit (min:s)';

  @override
  String get stepMetresLabel => 'Meter';

  @override
  String get stepTarget => 'Ziel';

  @override
  String get stepZone => 'Zone';

  @override
  String get stepDone => 'Fertig';

  @override
  String stepMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String stepSeconds(int seconds) {
    return '$seconds s';
  }

  @override
  String stepMinutesSeconds(int minutes, int seconds) {
    return '$minutes min $seconds s';
  }

  @override
  String stepMetres(int metres) {
    return '$metres m';
  }

  @override
  String stepKilometres(String km) {
    return '$km km';
  }

  @override
  String get stepUntilLap => 'bis zur Rundentaste';

  @override
  String get targetNone => 'Keins';

  @override
  String get targetFrom => 'Von';

  @override
  String get targetTo => 'Bis';

  @override
  String get targetKindPace => 'Tempo (pro km)';

  @override
  String get targetKindSpeed => 'Geschwindigkeit (km/h)';

  @override
  String get targetKindHeartRate => 'Herzfrequenz (Schläge/min)';

  @override
  String get targetKindHeartZone => 'Herzfrequenzzone';

  @override
  String get targetKindSplit => 'Split (pro 500 m)';

  @override
  String get targetKindWatts => 'Leistung (W)';

  @override
  String get targetKindStrokeRate => 'Schlagzahl (pro min)';

  @override
  String targetPace(String from, String to) {
    return '$from–$to pro km';
  }

  @override
  String targetSpeed(String from, String to) {
    return '$from–$to km/h';
  }

  @override
  String targetHeartRate(String from, String to) {
    return '$from–$to Schläge/min';
  }

  @override
  String targetZone(int zone) {
    return 'Zone $zone';
  }

  @override
  String targetSplit(String from, String to) {
    return '$from–$to pro 500 m';
  }

  @override
  String targetWatts(String from, String to) {
    return '$from–$to W';
  }

  @override
  String targetStrokeRate(String from, String to) {
    return '$from–$to Schläge/min';
  }

  @override
  String get daysEmptyTitle => 'Noch keine Tage';

  @override
  String get daysEmptyHint =>
      'Die Tage und Nächte, die dein Polar Loop zählt, erscheinen hier.';

  @override
  String daysSteps(int steps) {
    String _temp0 = intl.Intl.pluralLogic(
      steps,
      locale: localeName,
      other: '$steps Schritte',
      one: '1 Schritt',
    );
    return '$_temp0';
  }

  @override
  String daysActive(String time) {
    return '$time aktiv';
  }

  @override
  String daysAsleep(String time) {
    return '$time geschlafen';
  }

  @override
  String daysRecharge(int level) {
    return 'Erholung $level von 6';
  }

  @override
  String dayHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String dayMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String dayCalories(int calories) {
    return '$calories kcal';
  }

  @override
  String dayGoal(int percent) {
    return '$percent % des Tagesziels';
  }

  @override
  String get dayNothing => 'Das Band hat für diesen Tag noch nichts geliefert.';

  @override
  String get dayTimes => 'Die Zeit des Tages';

  @override
  String get dayTimeNonWear => 'Nicht getragen';

  @override
  String get dayTimeSleep => 'Geschlafen';

  @override
  String get dayTimeSedentary => 'Still gesessen';

  @override
  String get dayTimeLight => 'Leichte Aktivität';

  @override
  String get dayTimeModerate => 'Mittlere Aktivität';

  @override
  String get dayTimeVigorous => 'Intensive Aktivität';

  @override
  String get dayHeartRate => 'Herzfrequenz';

  @override
  String dayBpm(int bpm) {
    return '$bpm S/min';
  }

  @override
  String get dayNight => 'Die Nacht';

  @override
  String dayNightSpan(String from, String to) {
    return '$from – $to';
  }

  @override
  String get daySleepWake => 'Wach';

  @override
  String get daySleepRem => 'REM';

  @override
  String get daySleepLight => 'Leicht';

  @override
  String get daySleepDeep => 'Tief';

  @override
  String get dayRatingPoorly => 'Du hast schlecht geschlafen';

  @override
  String get dayRatingSomewhatPoorly => 'Du hast eher schlecht geschlafen';

  @override
  String get dayRatingNeither => 'Du hast weder schlecht noch gut geschlafen';

  @override
  String get dayRatingSomewhatWell => 'Du hast eher gut geschlafen';

  @override
  String get dayRatingWell => 'Du hast gut geschlafen';

  @override
  String get dayRecharge => 'Nightly Recharge';

  @override
  String get dayRecovery => 'Erholung';

  @override
  String dayRecoveryOf(int level) {
    return '$level von 6';
  }

  @override
  String get dayAns => 'Autonomes Nervensystem';

  @override
  String get dayHrvName => 'Herzfrequenzvariabilität';

  @override
  String get dayBreathingName => 'Atmung';

  @override
  String dayPerMinute(String rate) {
    return '$rate pro Minute';
  }

  @override
  String dayMs(int ms) {
    return '$ms ms';
  }

  @override
  String dayUsual(String value) {
    return 'sonst $value';
  }

  @override
  String get dayRechargeHelp =>
      'Nightly Recharge ist Polars Maß dafür, wie sich dein Körper in den ersten Stunden des Schlafs erholt hat, gemessen an deinem eigenen Üblichen. Die Erholung reicht von 1 bis 6. Der Status des autonomen Nervensystems reicht von −10 bis +10: über 0 hat es sich besser beruhigt als sonst. Die Herzfrequenzvariabilität ist, wie sehr die Zeit zwischen den Herzschlägen schwankt; höher als sonst spricht meist für eine bessere Erholung. Die Atmung zählt deine Atemzüge pro Minute. Was das Band noch nicht kennt, fehlt.';

  @override
  String get daySkin => 'Hauttemperatur';

  @override
  String dayCelsius(String value) {
    return '$value °C';
  }

  @override
  String daySkinDeviation(String value) {
    return '$value °C gegenüber deinen Nächten sonst';
  }

  @override
  String get homeRoutes => 'Routen';

  @override
  String get routesNew => 'Neue Route';

  @override
  String get routesEmptyTitle => 'Noch keine Routen';

  @override
  String get routesEmptyHint =>
      'Tipp auf die Karte, um Wegpunkte zu setzen, und deine Instanz plant den Weg dazwischen über Wege und Straßen, mit Anstieg und Untergrund.';

  @override
  String get routeLocked => 'Eine Route, die sich hier nicht öffnet';

  @override
  String get routeTitle => 'Route';

  @override
  String get routeNewTitle => 'Neue Route';

  @override
  String get routeName => 'Name';

  @override
  String get routeActivity => 'Für';

  @override
  String get routeActivityAny => 'Jede Aktivität';

  @override
  String get routeProfile => 'Geplant für';

  @override
  String get routeProfileRun => 'Laufen';

  @override
  String get routeProfileHike => 'Wandern';

  @override
  String get routeProfileRoadBike => 'Rennrad';

  @override
  String get routeProfileTrekkingBike => 'Trekkingrad';

  @override
  String get routeProfileGravel => 'Gravelbike';

  @override
  String get routeProfileMtb => 'Mountainbike';

  @override
  String get routeTapHint =>
      'Tipp auf die Karte, um einen Wegpunkt hinzuzufügen, und auf einen, um ihn zu entfernen. Halt einen gedrückt, um ihn zu ziehen, oder die Linie, um einen weiteren herauszuziehen.';

  @override
  String get routeWaypointRemove => 'Diesen Wegpunkt entfernen';

  @override
  String get routeUndo => 'Letzten Wegpunkt entfernen';

  @override
  String get routeSearchHint => 'Nach einem Ort suchen';

  @override
  String get routeSearchClear => 'Suche leeren';

  @override
  String get routeSearchNothing => 'Nichts gefunden.';

  @override
  String get routeSearchTooOften =>
      'Gerade zu viele Suchen; versuch es in einer Minute noch einmal.';

  @override
  String get routeSearchUnreachable => 'Die Suche ist gerade nicht erreichbar.';

  @override
  String get routePlanning => 'Wird geplant …';

  @override
  String get routeRefusedInvalid =>
      'Ein Wegpunkt zu viel, oder einer außerhalb der Karte.';

  @override
  String get routeRefusedTooOften =>
      'Zu oft geplant: versuch es in einer Minute wieder.';

  @override
  String get routeRefusedNoRoute =>
      'Dort wurde kein Weg gefunden: Ein Wegpunkt liegt vielleicht abseits der Wege oder außerhalb des Gebiets, in dem deine Instanz plant.';

  @override
  String get routeRefusedUnreachable =>
      'Deine Instanz ist nicht erreichbar, um den Weg zu planen.';

  @override
  String get routeNotOffered => 'Deine Instanz plant keine Routen.';

  @override
  String routeAscent(int metres) {
    return '$metres m bergauf';
  }

  @override
  String routeDescent(int metres) {
    return '$metres m bergab';
  }

  @override
  String routeSummary(String distance, String ascent) {
    return '$distance · $ascent';
  }

  @override
  String get routesBringIn => 'GPX-Datei hereinholen';

  @override
  String routeBringInTitle(String name) {
    return '$name hereinholen';
  }

  @override
  String get routeBringInSnap => 'Entlang der Wege planen';

  @override
  String get routeBringInSnapHint =>
      'Durch ihre Punkte, mit dem Profil deiner Wahl; ihre Abzweigungen angesagt';

  @override
  String get routeBringInDrawn => 'So lassen, wie sie ist';

  @override
  String get routeBringInDrawnHint =>
      'Ihr Weg, wie ihn die Datei hat, ohne Ansagen';

  @override
  String get routeNotGpx =>
      'In dieser Datei steckt keine Route, die Taygete lesen kann';

  @override
  String get routeShareGpx => 'Als GPX teilen';

  @override
  String get routeSaveGpx => 'Als GPX speichern';

  @override
  String get routeOffline => 'Karte offline behalten';

  @override
  String get routeOfflineOff =>
      'Die Karte entlang des Wegs, 2 km zu beiden Seiten, auf diesem Gerät für unterwegs ohne Netz';

  @override
  String routeOfflineLoading(int done, int total) {
    return 'Karte wird gespeichert: $done von $total Kacheln';
  }

  @override
  String routeOfflineKept(String size) {
    return 'Auf diesem Gerät: $size MB';
  }

  @override
  String routeOfflineMissing(int missing, int total) {
    return '$missing von $total Kacheln kamen nicht an: sie werden beim nächsten Öffnen mit Netz erneut geladen';
  }

  @override
  String get routeOfflineNoMap =>
      'Die Karte ist gerade nicht erreichbar: versuch es mit Netz noch einmal';

  @override
  String get routeOfflineSaveFirst =>
      'Speichere die Route, um ihre Karte offline zu behalten';

  @override
  String get routeKeptOffline => 'Karte offline gespeichert';

  @override
  String get routeSurfaces => 'Untergrund';

  @override
  String get surfacePaved => 'Befestigt';

  @override
  String get surfaceCompacted => 'Verdichtet';

  @override
  String get surfaceGravel => 'Schotter';

  @override
  String get surfaceNatural => 'Naturboden';

  @override
  String get surfaceUnknown => 'Unbekannt';

  @override
  String get routeSave => 'Speichern';

  @override
  String get routeNotSaved => 'Die Route wurde nicht gespeichert.';

  @override
  String get routeDelete => 'Löschen';

  @override
  String get routeDeleteTitle => 'Diese Route löschen?';

  @override
  String get routeDeleteMessage => 'Sie wird auf all deinen Geräten gelöscht.';

  @override
  String get routeDeleted => 'Route gelöscht';

  @override
  String get turnStraight => 'Geradeaus';

  @override
  String get turnLeft => 'Links abbiegen';

  @override
  String get turnSlightLeft => 'Leicht links';

  @override
  String get turnSharpLeft => 'Scharf links';

  @override
  String get turnRight => 'Rechts abbiegen';

  @override
  String get turnSlightRight => 'Leicht rechts';

  @override
  String get turnSharpRight => 'Scharf rechts';

  @override
  String get turnKeepLeft => 'Links halten';

  @override
  String get turnKeepRight => 'Rechts halten';

  @override
  String get turnAround => 'Wenden';

  @override
  String turnRoundabout(int exit) {
    return 'Im Kreisverkehr die $exit. Ausfahrt nehmen';
  }

  @override
  String get turnExitLeft => 'Die Ausfahrt links nehmen';

  @override
  String get turnExitRight => 'Die Ausfahrt rechts nehmen';

  @override
  String routeSayIn(int metres, String turn) {
    return 'In $metres Metern: $turn';
  }

  @override
  String routeSayOff(String metres, String direction) {
    return 'Abseits der Route. Sie liegt $metres Meter $direction.';
  }

  @override
  String get routeSayOn => 'Zurück auf der Route';

  @override
  String get routeSayArrived => 'Ende der Route';

  @override
  String get directionNorth => 'nördlich';

  @override
  String get directionNorthEast => 'nordöstlich';

  @override
  String get directionEast => 'östlich';

  @override
  String get directionSouthEast => 'südöstlich';

  @override
  String get directionSouth => 'südlich';

  @override
  String get directionSouthWest => 'südwestlich';

  @override
  String get directionWest => 'westlich';

  @override
  String get directionNorthWest => 'nordwestlich';

  @override
  String get recordRoute => 'Route';

  @override
  String get recordNoRoute => 'Keine';

  @override
  String recordingNextTurn(String distance) {
    return 'In $distance';
  }

  @override
  String recordingOffRoute(String distance, String direction) {
    return 'Abseits der Route: $distance $direction';
  }

  @override
  String get recordingRouteEnd => 'Ende der Route';

  @override
  String recordingFollowRoute(String name) {
    return 'Route: $name';
  }

  @override
  String get recordingMapHint => 'Wischen für die Karte';

  @override
  String get recordingFiguresHint => 'Zurückwischen für die Werte';

  @override
  String get recordingNorthUp => 'Norden oben';

  @override
  String get recordingHeadingUp => 'Bewegungsrichtung oben';

  @override
  String get musicTitle => 'Musik';

  @override
  String get musicHint => 'Jellyfin-Playlists zum Laufen';

  @override
  String get musicIntro =>
      'Taygete spielt Musik von deinem Jellyfin-Server und wählt Titel, deren Takt zu deinen Schritten passt. Dein Konto und deine Musik bleiben auf diesem Telefon.';

  @override
  String get musicServer => 'Jellyfin-Server';

  @override
  String get musicConnect => 'Verbinden';

  @override
  String get musicBadAddress =>
      'Gib die Adresse des Servers ein, etwa jellyfin.example.org.';

  @override
  String get musicInClear =>
      'Taygete verbindet sich mit Jellyfin nur über https: Über http ginge das Passwort unverschlüsselt durchs Netz. Gib die https-Adresse des Servers ein.';

  @override
  String get musicUnreachable =>
      'Der Server ist nicht erreichbar. Prüfe die Adresse und die Verbindung.';

  @override
  String get musicNotJellyfin =>
      'Unter dieser Adresse ist kein Jellyfin-Server.';

  @override
  String get musicRefused =>
      'Jellyfin hat abgelehnt. Prüfe Benutzername und Passwort.';

  @override
  String get musicCodeExpired => 'Der Code ist abgelaufen.';

  @override
  String get musicFailed =>
      'Jellyfin hat mit einem Fehler geantwortet. Versuch es später noch einmal.';

  @override
  String musicQuickConnect(String server) {
    return 'Um dich bei $server anzumelden, gib diesen Code in Jellyfin auf einem anderen Gerät ein, unter Einstellungen, Quick Connect.';
  }

  @override
  String get musicNewCode => 'Neuer Code';

  @override
  String get musicBack => 'Zurück';

  @override
  String get musicUsePassword => 'Mit Passwort';

  @override
  String musicPasswordIntro(String server) {
    return 'Melde dich mit deinem Jellyfin-Benutzernamen und Passwort bei $server an.';
  }

  @override
  String get musicUserName => 'Benutzername';

  @override
  String get musicPassword => 'Passwort';

  @override
  String get musicSignIn => 'Anmelden';

  @override
  String musicSignedInAs(String name) {
    return 'Angemeldet als $name';
  }

  @override
  String get musicSignOut => 'Abmelden';

  @override
  String get musicPlaylists => 'Playlists zum Laufen';

  @override
  String get musicPlaylistsHint =>
      'Taygete wählt aus den Titeln der Playlists, die du markierst, und behält sie auf diesem Telefon.';

  @override
  String get musicNoPlaylists =>
      'Auf diesem Server gibt es noch keine Musik-Playlists.';

  @override
  String get musicRetry => 'Erneut versuchen';

  @override
  String musicTracks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Titel',
      one: '1 Titel',
    );
    return '$_temp0';
  }

  @override
  String get musicKept => 'Auf diesem Telefon';

  @override
  String musicKeptWaiting(int done, int total) {
    return '$done von $total Titeln: der Rest wartet auf WLAN';
  }

  @override
  String musicKeptLoading(int done, int total) {
    return 'Lädt: $done von $total Titeln';
  }

  @override
  String musicKeptDone(int count, String size, int tempo) {
    return '$count Titel, $size MB, $tempo mit Tempo';
  }

  @override
  String get musicKeptDelete => 'Löschen';

  @override
  String get musicKeptDeleteTitle => 'Die Musik auf diesem Telefon löschen?';

  @override
  String get musicKeptDeleteText =>
      'Alle Playlists werden abgewählt und ihre Titel von diesem Telefon gelöscht. Auf deinem Jellyfin-Server bleiben sie.';

  @override
  String get musicSmaller => 'Kleinere Kopien';

  @override
  String get musicSmallerHint =>
      'Verlustfreie Dateien wie FLAC als Opus mit 128 kbit/s, die dein Server erstellt. MP3 und AAC bleiben, wie sie sind.';

  @override
  String get recordMusic => 'Musik';

  @override
  String get recordMusicOn => 'Musik';

  @override
  String get recordMetronome => 'Metronom';

  @override
  String get recordMusicOff => 'Aus';

  @override
  String get recordAnnounce => 'Ansagen';

  @override
  String get recordAnnounceFoot => 'Jeden Kilometer: Zeit, Pace und Puls';

  @override
  String get recordAnnounceBike => 'Alle 5 km: Zeit, Tempo und Puls';

  @override
  String announceKilometres(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Kilometer',
      one: '1 Kilometer',
    );
    return '$_temp0';
  }

  @override
  String announceHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Stunden',
      one: '1 Stunde',
    );
    return '$_temp0';
  }

  @override
  String announceTime(String time) {
    return 'Zeit $time';
  }

  @override
  String announcePace(String pace) {
    return 'Pace $pace pro Kilometer';
  }

  @override
  String announceSpeed(String speed) {
    return 'Tempo $speed Kilometer pro Stunde';
  }

  @override
  String announceHeartRate(String bpm) {
    return 'Puls $bpm';
  }

  @override
  String get workoutExport => 'Exportieren';

  @override
  String get workoutExportTitle => 'Training exportieren';

  @override
  String get workoutExportGpxHint => 'Die Strecke, für Karten und andere Apps';

  @override
  String get workoutExportTcxHint =>
      'Runden, Puls und Kadenz, für die meisten Trainingsseiten';

  @override
  String get workoutExportFitHint =>
      'Was Strava, Garmin und intervals.icu am besten lesen';

  @override
  String get recordSpeedSensor => 'Geschwindigkeits- und Trittfrequenzsensor';

  @override
  String get recordNoSpeedSensor => 'Keiner gewählt';

  @override
  String get recordPowerMeter => 'Leistungsmesser';

  @override
  String get recordNoPowerMeter => 'Keiner gewählt';

  @override
  String get speedSensorSheetTitle =>
      'Geschwindigkeits- und Trittfrequenzsensor';

  @override
  String get speedSensorSearching => 'Suche Sensoren in der Nähe …';

  @override
  String get speedSensorSearchingHint =>
      'Dreh das Rad oder die Kurbel, um ihn zu wecken. Einer, den eine andere App hält, ist nicht zu finden: Schließ diese App zuerst.';

  @override
  String get speedSensorUnnamed => 'Sensor ohne Namen';

  @override
  String get speedSensorForget => 'Sensor vergessen';

  @override
  String get speedSensorRefused =>
      'Taygete braucht Geräte in der Nähe, um deinen Sensor zu finden. Du kannst das in den Systemeinstellungen erlauben.';

  @override
  String get powerMeterSheetTitle => 'Leistungsmesser';

  @override
  String get powerMeterSearching => 'Suche Leistungsmesser in der Nähe …';

  @override
  String get powerMeterSearchingHint =>
      'Dreh die Kurbel, um ihn zu wecken. Einer, den eine andere App hält, ist nicht zu finden: Schließ diese App zuerst.';

  @override
  String get powerMeterUnnamed => 'Leistungsmesser ohne Namen';

  @override
  String get powerMeterForget => 'Leistungsmesser vergessen';

  @override
  String get powerMeterRefused =>
      'Taygete braucht Geräte in der Nähe, um deinen Leistungsmesser zu finden. Du kannst das in den Systemeinstellungen erlauben.';

  @override
  String get recordingCadence => 'Umdrehungen pro Minute';

  @override
  String get workoutPedalling => 'Trittfrequenz';

  @override
  String get workoutAverageCadence => 'durchschnittliche Trittfrequenz';

  @override
  String get workoutNormalisedPower => 'normalisierte Leistung';

  @override
  String workoutRpmValue(int rpm) {
    return '$rpm U/min';
  }

  @override
  String get recordWheel => 'Radumfang';

  @override
  String recordWheelMeasured(int mm) {
    return '$mm mm, per GPS gemessen';
  }

  @override
  String recordWheelTyped(int mm) {
    return '$mm mm, wie du ihn eingegeben hast';
  }

  @override
  String recordWheelDefault(int mm) {
    return '$mm mm, bis GPS ihn auf 2 km Fahrt gemessen hat';
  }

  @override
  String get recordWheelHint =>
      'In Millimetern, wie auf dem Reifen (700×25C: 2105); leer, damit GPS ihn misst';

  @override
  String get recordWheelSave => 'Speichern';

  @override
  String get shellTabHome => 'Startseite';

  @override
  String get shellTabMaps => 'Karten';

  @override
  String get shellTabRecord => 'Aufzeichnen';

  @override
  String get shellTabGroups => 'Gruppen';

  @override
  String get shellTabProfile => 'Profil';

  @override
  String get groupsLaterTitle => 'Gruppen kommen später';

  @override
  String get groupsLaterHint =>
      'Mit anderen trainieren, in euren eigenen Gruppen, kommt in einer späteren Version von Taygete.';

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get settingsTraining => 'Training';

  @override
  String settingsVersion(String version, String build) {
    return 'Version $version (Build $build)';
  }

  @override
  String get recordingBarStopped => 'Angehalten: speichern oder verwerfen';

  @override
  String recordingBarDistance(String km) {
    return '$km km';
  }

  @override
  String get homeWeekTitle => 'Diese Woche';

  @override
  String get homeWeekTime => 'Zeit';

  @override
  String get homeWeekDistance => 'Distanz';

  @override
  String get homeWeekWorkouts => 'Trainings';

  @override
  String get recordPlansHeading => 'Intervallpläne';

  @override
  String get profileWeeksTitle => 'Letzte 12 Wochen';

  @override
  String profileWeekOf(String date) {
    return 'Woche vom $date';
  }

  @override
  String profileWorkouts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Trainings',
      one: '1 Training',
    );
    return '$_temp0';
  }

  @override
  String get profileYearEmpty => 'Dieses Jahr noch keine Trainings.';

  @override
  String bodyWeight(String kg) {
    return '$kg kg';
  }

  @override
  String get weightTitle => 'Gewicht';

  @override
  String get weightAdd => 'Gewicht eintragen';

  @override
  String get weightAll => 'Alle';

  @override
  String get weightEmpty =>
      'Trag dein Gewicht ein, um es hier zu verfolgen; das neueste ist auch das Gewicht deines Körpers.';

  @override
  String get weightOverTime => 'Im Verlauf';

  @override
  String get weightField => 'Gewicht';

  @override
  String get weightInvalid => 'Ein Gewicht zwischen 20 und 400 kg';

  @override
  String get weightWhen => 'Gemessen';

  @override
  String get weightDelete => 'Löschen';

  @override
  String weightFromHealth(String app) {
    return 'von $app';
  }

  @override
  String bodyResting(int bpm) {
    return 'Ruhepuls $bpm';
  }

  @override
  String bodyMax(int bpm) {
    return 'Maximalpuls $bpm';
  }

  @override
  String get homeToday => 'Heute';

  @override
  String get equipmentTitle => 'Ausrüstung';

  @override
  String get equipmentHint => 'Wo du trainierst und was es dort gibt';

  @override
  String get equipmentEmptyTitle => 'Noch keine Orte';

  @override
  String get equipmentEmptyHint =>
      'Füge die Orte hinzu, an denen du trainierst, etwa dein Zuhause und dein Studio, mit dem, was es dort gibt. Beginne mit dem, was ein Zuhause oder ein Studio meist hat, oder mit nichts.';

  @override
  String get equipmentAddPlace => 'Ort hinzufügen';

  @override
  String equipmentItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Ausrüstungsstücke',
      one: '1 Ausrüstungsstück',
      zero: 'Noch nichts',
    );
    return '$_temp0';
  }

  @override
  String get equipmentChosen => 'Hier trainierst du gerade';

  @override
  String get equipmentChoose => 'Hier trainieren';

  @override
  String get equipmentLocked => 'Lässt sich auf diesem Gerät nicht öffnen';

  @override
  String get placeNewTitle => 'Neuer Ort';

  @override
  String get placeName => 'Name';

  @override
  String get placeStartFrom => 'Beginnen mit';

  @override
  String get placeStartHome => 'Zuhause';

  @override
  String get placeStartGym => 'Studio';

  @override
  String get placeStartNothing => 'Nichts';

  @override
  String get placeDefaultHome => 'Zuhause';

  @override
  String get placeDefaultGym => 'Studio';

  @override
  String get placeAdd => 'Hinzufügen';

  @override
  String get placeRename => 'Umbenennen';

  @override
  String get placeSave => 'Speichern';

  @override
  String get placeDelete => 'Ort löschen';

  @override
  String get placeDeleteMessage =>
      'Der Ort und seine Ausrüstung werden auf all deinen Geräten gelöscht.';

  @override
  String get placeAddEquipment => 'Ausrüstung hinzufügen';

  @override
  String get placeEmptyHint =>
      'Hier ist noch nichts. Füge die Ausrüstung hinzu, die es an diesem Ort gibt.';

  @override
  String equipmentKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(
      kind,
      {
        'barbell': 'Langhantel',
        'ezBar': 'SZ-Stange',
        'trapBar': 'Trap Bar',
        'dumbbellHandle': 'Kurzhantelgriffe',
        'plates': 'Hantelscheiben',
        'fixedDumbbells': 'Kurzhanteln',
        'kettlebells': 'Kettlebells',
        'weightVest': 'Gewichtsweste',
        'bench': 'Bank',
        'rack': 'Rack',
        'pullUpBar': 'Klimmzugstange',
        'dipBars': 'Dipstation',
        'cableMachine': 'Kabelzug',
        'bands': 'Widerstandsbänder',
        'other': 'Eigenes',
      },
    );
    return '$_temp0';
  }

  @override
  String get itemName => 'Was es ist';

  @override
  String get itemHowMany => 'Wie viele';

  @override
  String get itemOwnWeight => 'Eigengewicht';

  @override
  String get itemWeights => 'Gewichte';

  @override
  String get itemAddWeight => 'Gewicht hinzufügen';

  @override
  String get itemDone => 'Fertig';

  @override
  String get itemRemove => 'Entfernen';

  @override
  String get itemWeightInvalid => 'Ein Gewicht in Kilogramm, über 0';

  @override
  String weightRangeKg(String from, String to) {
    return '$from–$to kg';
  }

  @override
  String get itemVestWeight => 'Gewicht, oder das geringste';

  @override
  String get itemVestUpTo => 'Bis';

  @override
  String get itemVestUpToHint => 'Nur, wenn sie verstellbar ist';

  @override
  String get itemVestUpToInvalid => 'Mehr als das geringste Gewicht';

  @override
  String strengthWearVest(String name, String weight) {
    return '$name, $weight';
  }

  @override
  String weightKg(String weight) {
    return '$weight kg';
  }

  @override
  String weightCount(int count, String weight) {
    return '$count × $weight kg';
  }

  @override
  String get plateCalculatorTitle => 'Scheibenrechner';

  @override
  String get plateCalculatorHint =>
      'Was du auflegst und was sich zwischen den Sätzen ändert';

  @override
  String get platePlace => 'Ort';

  @override
  String get plateBar => 'Stange';

  @override
  String get plateDumbbellPair => 'Zwei Kurzhantelgriffe';

  @override
  String get plateTargets => 'Gewichte, kg';

  @override
  String get plateTargetsHelper => 'Eins für jeden Satz, etwa 60, 80, 100';

  @override
  String get plateNoPlace =>
      'Füge zuerst einen Ort hinzu, an dem du trainierst, mit seinen Scheiben.';

  @override
  String get plateNoBar =>
      'An diesem Ort gibt es nichts, worauf Scheiben passen. Füge eine Langhantel oder Kurzhantelgriffe hinzu.';

  @override
  String plateBelowBar(String weight) {
    return 'Unter den $weight kg der Stange';
  }

  @override
  String plateShort(String weight) {
    return '$weight kg unter deinem Ziel: Näher kommen die Scheiben nicht';
  }

  @override
  String plateSide(String plates) {
    return 'Jede Seite, von innen: $plates';
  }

  @override
  String get plateBarAlone => 'Nur die Stange';

  @override
  String plateOff(String plates) {
    return 'Nimm ab: $plates';
  }

  @override
  String plateOn(String plates) {
    return 'Leg auf: $plates';
  }

  @override
  String get plateNoChange => 'Nichts ändert sich';

  @override
  String plateMoves(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Scheiben je Seite bewegen sich',
      one: '1 Scheibe je Seite bewegt sich',
      zero: 'Keine Scheibe bewegt sich',
    );
    return '$_temp0';
  }

  @override
  String plateSet(int number) {
    return 'Satz $number';
  }

  @override
  String exerciseName(String id) {
    String _temp0 = intl.Intl.selectLogic(
      id,
      {
        'backSquat': 'Kniebeuge',
        'frontSquat': 'Frontkniebeuge',
        'gobletSquat': 'Goblet Squat',
        'kettlebellGobletSquat': 'Goblet Squat mit Kettlebell',
        'bodyweightSquat': 'Kniebeuge ohne Gewicht',
        'lunge': 'Ausfallschritt',
        'bulgarianSplitSquat': 'Bulgarische Kniebeuge',
        'bodyweightLunge': 'Ausfallschritt ohne Gewicht',
        'deadlift': 'Kreuzheben',
        'romanianDeadlift': 'Rumänisches Kreuzheben',
        'trapBarDeadlift': 'Kreuzheben mit Trap Bar',
        'dumbbellRomanianDeadlift': 'Rumänisches Kreuzheben mit Kurzhanteln',
        'kettlebellSwing': 'Kettlebell Swing',
        'hipThrust': 'Hip Thrust',
        'gluteBridge': 'Glute Bridge',
        'benchPress': 'Bankdrücken',
        'inclineBenchPress': 'Schrägbankdrücken',
        'dumbbellBenchPress': 'Kurzhantel-Bankdrücken',
        'pushUp': 'Liegestütz',
        'dip': 'Dip',
        'overheadPress': 'Schulterdrücken',
        'dumbbellShoulderPress': 'Kurzhantel-Schulterdrücken',
        'pikePushUp': 'Pike-Liegestütz',
        'barbellRow': 'Langhantelrudern',
        'dumbbellRow': 'Einarmiges Kurzhantelrudern',
        'cableRow': 'Rudern am Kabelzug',
        'invertedRow': 'Umgekehrtes Rudern',
        'bandPullApart': 'Band Pull-Apart',
        'facePull': 'Face Pull',
        'pullUp': 'Klimmzug',
        'chinUp': 'Klimmzug im Untergriff',
        'latPulldown': 'Latzug',
        'bandPulldown': 'Latzug mit Band',
        'barbellCurl': 'Langhantel-Curl',
        'ezBarCurl': 'SZ-Curl',
        'dumbbellCurl': 'Kurzhantel-Curl',
        'hammerCurl': 'Hammer-Curl',
        'tricepsPushdown': 'Trizepsdrücken am Kabel',
        'skullCrusher': 'French Press',
        'overheadTricepsExtension': 'Trizepsstrecken über Kopf',
        'benchDip': 'Dip an der Bank',
        'lateralRaise': 'Seitheben',
        'cableLateralRaise': 'Seitheben am Kabel',
        'calfRaise': 'Wadenheben',
        'plank': 'Unterarmstütz',
        'sidePlank': 'Seitstütz',
        'hangingLegRaise': 'Beinheben im Hang',
        'crunch': 'Crunch',
        'farmersCarry': 'Farmer’s Walk',
        'other': 'Übung',
      },
    );
    return '$_temp0';
  }

  @override
  String exerciseNeed(String need) {
    String _temp0 = intl.Intl.selectLogic(
      need,
      {
        'barbell': 'eine Langhantel',
        'ezBar': 'eine SZ-Stange',
        'trapBar': 'eine Trap Bar',
        'dumbbells': 'Kurzhanteln',
        'kettlebell': 'eine Kettlebell',
        'bench': 'eine Bank',
        'rack': 'ein Rack',
        'pullUpBar': 'eine Klimmzugstange',
        'dipBars': 'eine Dipstation',
        'cableMachine': 'einen Kabelzug',
        'bands': 'Widerstandsbänder',
        'other': 'etwas',
      },
    );
    return '$_temp0';
  }

  @override
  String exercisePattern(String pattern) {
    String _temp0 = intl.Intl.selectLogic(
      pattern,
      {
        'squat': 'Kniebeugen',
        'lunge': 'Ausfallschritte',
        'hinge': 'Hüftstreckung',
        'horizontalPush': 'Drücken',
        'verticalPush': 'Drücken über Kopf',
        'horizontalPull': 'Rudern',
        'verticalPull': 'Klimmzüge und Latzug',
        'curl': 'Curls',
        'extension': 'Trizeps',
        'raise': 'Heben',
        'calf': 'Waden',
        'core': 'Rumpf',
        'carry': 'Tragen',
        'other': 'Andere',
      },
    );
    return '$_temp0';
  }

  @override
  String exerciseLoad(String load) {
    String _temp0 = intl.Intl.selectLogic(
      load,
      {
        'barbell': 'Langhantel mit Scheiben',
        'ezBar': 'SZ-Stange mit Scheiben',
        'trapBar': 'Trap Bar mit Scheiben',
        'dumbbellPair': 'Eine Kurzhantel in jeder Hand',
        'dumbbell': 'Eine Kurzhantel',
        'kettlebell': 'Kettlebell',
        'cable': 'Kabelzug',
        'band': 'Band',
        'body': 'Körpergewicht',
        'other': 'Anderes',
      },
    );
    return '$_temp0';
  }

  @override
  String get activityStrengthCard => 'Kraft';

  @override
  String get strengthPlansHeading => 'Kraftpläne';

  @override
  String get strengthPlansNew => 'Neuer Kraftplan';

  @override
  String get strengthPlansEmpty =>
      'Kraftpläne listen Übungen mit Sätzen, Wiederholungen, Gewichten und Pausen auf, einzeln oder als Supersätze und Zirkel.';

  @override
  String get strengthPlanLocked => 'Lässt sich auf diesem Gerät nicht öffnen';

  @override
  String get strengthPlanDeleted => 'Kraftplan gelöscht';

  @override
  String get strengthStart => 'Start';

  @override
  String get strengthChoosePlan => 'Welcher Plan?';

  @override
  String get strengthNoPlans =>
      'Leg zuerst einen Kraftplan an: Die Liste unten hat „Neuer Kraftplan“.';

  @override
  String get strengthPlanTitle => 'Kraftplan';

  @override
  String get strengthPlanName => 'Name';

  @override
  String get strengthPlanSave => 'Speichern';

  @override
  String get strengthPlanDelete => 'Löschen';

  @override
  String get strengthAddExercise => 'Übung hinzufügen';

  @override
  String get strengthAddToBlock => 'Übung im Wechsel hinzufügen';

  @override
  String get strengthOwnExercise => 'Eigene Übung';

  @override
  String get strengthOwnExercises => 'Eigene';

  @override
  String get strengthExerciseName => 'Was es ist';

  @override
  String get strengthExerciseNeeds => 'Was es braucht';

  @override
  String get strengthExerciseLoad => 'Womit';

  @override
  String get strengthExercisePattern => 'Bewegung';

  @override
  String get strengthExerciseTimed => 'Wird gehalten';

  @override
  String get strengthExerciseDone => 'Fertig';

  @override
  String get strengthAddSet => 'Satz hinzufügen';

  @override
  String get strengthReps => 'Wdh.';

  @override
  String get strengthSeconds => 'Sekunden';

  @override
  String get strengthKg => 'kg';

  @override
  String get strengthRemoveExercise => 'Übung entfernen';

  @override
  String get strengthRemoveSet => 'Satz entfernen';

  @override
  String get strengthMoveUp => 'Nach oben';

  @override
  String get strengthMoveDown => 'Nach unten';

  @override
  String get strengthRest => 'Pause';

  @override
  String get strengthRestBetween => 'Pause zwischen den Übungen';

  @override
  String get strengthDiscardTitle => 'Änderungen verwerfen?';

  @override
  String get strengthDiscard => 'Verwerfen';

  @override
  String get strengthDiscardMessage =>
      'Was du an diesem Plan geändert hast, geht verloren.';

  @override
  String get strengthAbandon => 'Ohne Speichern beenden';

  @override
  String get strengthAbandonMessage =>
      'Die bisherigen Sätze werden von diesem Gerät gelöscht. Dies kann nicht rückgängig gemacht werden.';

  @override
  String get strengthFinish => 'Beenden und speichern';

  @override
  String get strengthAllDone => 'Alle Sätze sind durch.';

  @override
  String get strengthSetDone => 'Geschafft';

  @override
  String get strengthSkip => 'Satz überspringen';

  @override
  String get strengthSwap => 'Übung tauschen';

  @override
  String get strengthSwapTitle => 'Stattdessen';

  @override
  String get strengthNoSwaps => 'Nichts anderes hier bewegt sich so.';

  @override
  String get strengthRestSkip => 'Pause überspringen';

  @override
  String get strengthResting => 'Pause';

  @override
  String get strengthCarryOn => 'Ein Training läuft';

  @override
  String get strengthCarryOnAction => 'Weiter';

  @override
  String get strengthWeightNotMadeUp =>
      'Hier lässt sich dieses Gewicht nicht zusammenstellen.';

  @override
  String strengthFixed(Object weight) {
    return '$weight kg, das nächste darunter';
  }

  @override
  String get strengthNoPlace => 'Kein Ort gewählt: Gewichte wie geplant.';

  @override
  String strengthTrainsAt(Object place) {
    return 'In $place';
  }

  @override
  String strengthWorkoutVolume(Object weight) {
    return '$weight kg bewegt';
  }

  @override
  String strengthWorkoutSets(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Sätze',
      one: '1 Satz',
    );
    return '$_temp0';
  }

  @override
  String strengthMissing(String needs) {
    return 'Fehlt hier: $needs';
  }

  @override
  String strengthPlanSummary(int exercises, int sets) {
    String _temp0 = intl.Intl.pluralLogic(
      exercises,
      locale: localeName,
      other: '$exercises Übungen',
      one: '1 Übung',
    );
    String _temp1 = intl.Intl.pluralLogic(
      sets,
      locale: localeName,
      other: '$sets Sätze',
      one: '1 Satz',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String strengthBlockKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(
      kind,
      {
        'superset': 'Supersatz',
        'circuit': 'Zirkel',
        'other': 'Übung',
      },
    );
    return '$_temp0';
  }

  @override
  String strengthSetOf(int set, int sets) {
    return 'Satz $set von $sets';
  }

  @override
  String strengthRoundOf(int round, int rounds) {
    return 'Runde $round von $rounds';
  }

  @override
  String strengthTarget(int reps, String weight) {
    return '$reps × $weight kg';
  }

  @override
  String strengthTargetReps(int reps) {
    String _temp0 = intl.Intl.pluralLogic(
      reps,
      locale: localeName,
      other: '$reps Wdh.',
      one: '1 Wdh.',
    );
    return '$_temp0';
  }

  @override
  String strengthTargetSeconds(int seconds) {
    return '$seconds s';
  }

  @override
  String strengthNextUp(String exercise) {
    return 'Als Nächstes: $exercise';
  }

  @override
  String strengthBarAndPlates(String bar, String plates) {
    return '$bar-kg-Stange, jede Seite: $plates';
  }

  @override
  String strengthHandlesAndPlates(String bar, String plates) {
    return '$bar-kg-Griffe, jede Seite: $plates';
  }

  @override
  String strengthWeightShort(String weight) {
    return '$weight kg unter dem Plan';
  }

  @override
  String get weatherHeading => 'Wetter';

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
  String weatherTemperature(String temperature) {
    return '$temperature °C';
  }

  @override
  String weatherTemperatureRange(String low, String high) {
    return '$low–$high °C';
  }

  @override
  String weatherFeelsLike(String temperature) {
    return 'Gefühlt $temperature °C';
  }

  @override
  String weatherWind(String speed, String direction) {
    return 'Wind $speed km/h aus $direction';
  }

  @override
  String weatherWindNoDirection(String speed) {
    return 'Wind $speed km/h';
  }

  @override
  String get weatherCalm => 'Kaum Wind';

  @override
  String weatherGusts(String speed) {
    return 'Böen bis $speed km/h';
  }

  @override
  String weatherDirection(String direction) {
    String _temp0 = intl.Intl.selectLogic(
      direction,
      {
        'n': 'Nord',
        'ne': 'Nordost',
        'e': 'Ost',
        'se': 'Südost',
        's': 'Süd',
        'sw': 'Südwest',
        'w': 'West',
        'nw': 'Nordwest',
        'other': 'Wind',
      },
    );
    return '$_temp0';
  }

  @override
  String weatherPrecipitation(String amount) {
    return '$amount mm Niederschlag';
  }

  @override
  String get weatherDry => 'Trocken';

  @override
  String get weatherBy => 'Wetterdaten von Open-Meteo.com';

  @override
  String get movementTitle => 'Mehr bewegen';

  @override
  String get movementHint =>
      'Erinnerungen aufzustehen und Trainings, wenn du dich bewegst';

  @override
  String get movementRemind => 'Ans Bewegen erinnern';

  @override
  String get movementRemindHint =>
      'Wenn das Handy eine Weile kaum einen Schritt gezählt hat; nie beim Aufzeichnen oder im Auto.';

  @override
  String get movementIdle => 'Nach';

  @override
  String movementIdleMinutes(int minutes) {
    return '$minutes Min. ohne Bewegung';
  }

  @override
  String get movementHours => 'Uhrzeit';

  @override
  String get movementBreak => 'Pause';

  @override
  String get movementBreakHint => 'Darin keine Erinnerungen.';

  @override
  String get movementDays => 'Tage';

  @override
  String get movementSuggest => 'Trainings vorschlagen';

  @override
  String get movementSuggestHint =>
      'Wenn deine Schritte nach Gehen oder Laufen aussehen und nichts aufzeichnet: tippen, um den Rest aufzuzeichnen. Die eigene Erkennung deines Loop ist auf seiner Seite.';

  @override
  String get movementUnavailable =>
      'Dieses Handy zählt keine Schritte, kann also weder erinnern noch vorschlagen.';

  @override
  String get movementRefused =>
      'Taygete braucht dafür die Berechtigungen für körperliche Aktivität und Benachrichtigungen.';

  @override
  String get movementLate =>
      'Die Schritte werden alle 15 Minuten gezählt, eine Erinnerung kann also etwas später kommen.';

  @override
  String get movementChannel => 'Mehr bewegen';

  @override
  String get movementRemindTitle => 'Zeit für Bewegung';

  @override
  String movementRemindText(int minutes) {
    return '$minutes Minuten kaum ein Schritt. Lust auf einen kurzen Spaziergang?';
  }

  @override
  String get movementWalkingTitle => 'Unterwegs zu Fuß?';

  @override
  String get movementRunningTitle => 'Beim Laufen?';

  @override
  String get movementSuggestText => 'Tippen, um den Rest aufzuzeichnen.';

  @override
  String get loopDetection => 'Training selbst erkennen';

  @override
  String get loopDetectionHint =>
      'Das Band bemerkt ein Training, das du nicht aufgezeichnet hast, und es kommt als Training herein.';

  @override
  String get loopDetectionMinimum => 'Behält Trainings ab';

  @override
  String loopDetectionMinutes(int minutes) {
    return '$minutes Min.';
  }

  @override
  String bodyWeightPounds(String lb) {
    return '$lb lb';
  }

  @override
  String get weightInvalidPounds => 'Ein Gewicht zwischen 44 und 880 lb';

  @override
  String get profileWeightUnitPounds => 'lb';

  @override
  String get profileWeightIn => 'Gewicht in';

  @override
  String get profileWeightKilograms => 'Kilogramm';

  @override
  String get profileWeightPounds => 'Pfund';

  @override
  String get archiveExport => 'Alles exportieren';

  @override
  String get archiveExportHint =>
      'Dein Profil, deine Trainings, Tage und Nächte, Gewichte, Pläne, Routen, Orte und Kraftpläne in einer Datei, um sie wieder zu importieren: eine Sicherung oder ein Umzug zu einem anderen Konto';

  @override
  String get archiveImport => 'Importieren';

  @override
  String get archiveImportHint =>
      'Aus einer in Taygete exportierten Datei: was du noch nicht hast, neben dem, was du hast';

  @override
  String get archiveFileType => 'Taygete-Export';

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
      'Diese Datei ist kein Export aus Taygete.';

  @override
  String get archiveImportUnreadable =>
      'Diese Datei wurde von einer neueren Taygete-Version exportiert oder ist beschädigt. Nichts wurde importiert.';

  @override
  String get archiveImportFileMissing =>
      'In dieser Datei fehlen die Messreihen eines Trainings oder die Herzfrequenz eines Tages. Nichts wurde importiert.';

  @override
  String get archiveImportFailed =>
      'Die Datei konnte nicht ganz importiert werden. Importiere sie noch einmal, um den Rest zu übernehmen.';
}
