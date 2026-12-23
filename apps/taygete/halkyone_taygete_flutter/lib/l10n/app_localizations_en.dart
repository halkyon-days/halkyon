// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Taygete';

  @override
  String get launchProduct => 'Taygete';

  @override
  String get instanceFirstStartSubtitle =>
      'Choose the instance to keep your workouts on. Someone runs each one; you can add others later.';

  @override
  String get homeEmptyTitle => 'No workouts yet';

  @override
  String get homeEmptyHint => 'Workouts recorded on your phone show here.';

  @override
  String get accountTitle => 'Account';

  @override
  String get accountDeleteMessage =>
      'Your account is deleted on the server and on all your devices. This can\'t be undone.';

  @override
  String get aboutTitle => 'About Taygete';

  @override
  String get homeRecordHint => 'Record one from the Record tab.';

  @override
  String get recordBack => 'Back to the recording';

  @override
  String get activityRunning => 'Running';

  @override
  String get activityWalking => 'Walking';

  @override
  String get activityHiking => 'Hiking';

  @override
  String get activityCycling => 'Cycling';

  @override
  String get activityStrength => 'Strength training';

  @override
  String get activityIndoorCycling => 'Cycling indoors';

  @override
  String get activityIndoorRowing => 'Rowing indoors';

  @override
  String get activityOther => 'Other workout';

  @override
  String get recordAutoPause => 'Pause by itself';

  @override
  String get recordAutoPauseHint =>
      'When you stand still, and going on as you move again';

  @override
  String get recordStart => 'Start';

  @override
  String get recordPlan => 'Plan';

  @override
  String get recordNoPlan => 'None';

  @override
  String get recordingLap => 'Lap';

  @override
  String get recordingPlanDone => 'Plan done';

  @override
  String recordingStepOf(int index, int count) {
    return 'Step $index of $count';
  }

  @override
  String recordingNextStep(String step) {
    return 'Next: $step';
  }

  @override
  String get recordingStepTapLap => 'Until you tap Lap';

  @override
  String get recordLocationRefused =>
      'Taygete needs your location to record this. You can allow it in the system\'s settings.';

  @override
  String get recordActivityRefused =>
      'Taygete needs the physical activity permission to record a ride indoors. You can allow it in the system\'s settings.';

  @override
  String get recordingWaitingForGps => 'Waiting for GPS';

  @override
  String get recordingGpsSilent =>
      'No GPS for a minute. Is location on, and is Taygete allowed your precise location?';

  @override
  String recordingWaitingForGpsAccuracy(int metres) {
    return 'Waiting for GPS · ±$metres m';
  }

  @override
  String recordingGpsAccuracy(int metres) {
    return 'GPS ±$metres m';
  }

  @override
  String get recordingMovingTime => 'moving time';

  @override
  String get recordingDistance => 'distance';

  @override
  String get recordingPace => 'pace';

  @override
  String get recordingSpeed => 'speed';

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
  String get recordingPausedAuto => 'Paused: not moving';

  @override
  String get recordingPausedByHand => 'Paused';

  @override
  String get recordingPause => 'Pause';

  @override
  String get recordingResume => 'Resume';

  @override
  String get recordingStop => 'Stop';

  @override
  String get recordingHoldToStop => 'Hold Stop to end the workout';

  @override
  String get recordingStoppedTitle => 'Save this workout?';

  @override
  String get recordingSave => 'Save';

  @override
  String get recordingDiscard => 'Discard';

  @override
  String get recordingDiscardTitle => 'Discard this workout?';

  @override
  String get recordingDiscardMessage =>
      'Its time and track are deleted from this device. This can\'t be undone.';

  @override
  String get recordingSaveFailed =>
      'It can\'t be saved on this device, which doesn\'t hold your account\'s keys. It stays here until it can be.';

  @override
  String get recordingCutOffTitle => 'A recording was cut off';

  @override
  String recordingCutOffMessage(String start, String end) {
    return 'A recording from $start was cut off. Save it up to $end, or discard it?';
  }

  @override
  String get recordingNotificationChannel => 'Recording';

  @override
  String recordingNotificationPaused(String activity) {
    return '$activity · paused';
  }

  @override
  String workoutName(String when) {
    String _temp0 = intl.Intl.selectLogic(
      when,
      {
        'morning_strength': 'Morning strength',
        'afternoon_strength': 'Afternoon strength',
        'evening_strength': 'Evening strength',
        'night_strength': 'Night strength',
        'morning_running': 'Morning run',
        'morning_walking': 'Morning walk',
        'morning_hiking': 'Morning hike',
        'morning_cycling': 'Morning ride',
        'morning_indoorCycling': 'Morning indoor ride',
        'afternoon_indoorCycling': 'Afternoon indoor ride',
        'evening_indoorCycling': 'Evening indoor ride',
        'night_indoorCycling': 'Night indoor ride',
        'morning_indoorRowing': 'Morning row',
        'afternoon_running': 'Afternoon run',
        'afternoon_walking': 'Afternoon walk',
        'afternoon_hiking': 'Afternoon hike',
        'afternoon_cycling': 'Afternoon ride',
        'afternoon_indoorRowing': 'Afternoon row',
        'evening_running': 'Evening run',
        'evening_walking': 'Evening walk',
        'evening_hiking': 'Evening hike',
        'evening_cycling': 'Evening ride',
        'evening_indoorRowing': 'Evening row',
        'night_running': 'Night run',
        'night_walking': 'Night walk',
        'night_hiking': 'Night hike',
        'night_cycling': 'Night ride',
        'night_indoorRowing': 'Night row',
        'other': 'Workout',
      },
    );
    return '$_temp0';
  }

  @override
  String get workoutLocked => 'Locked workout';

  @override
  String get workoutLockedHint =>
      'This device doesn\'t hold the key it\'s sealed with.';

  @override
  String get workoutEdit => 'Edit';

  @override
  String get workoutEditTitle => 'Edit workout';

  @override
  String get workoutNameLabel => 'Name';

  @override
  String get workoutActivityLabel => 'Activity';

  @override
  String get workoutNotesLabel => 'Notes';

  @override
  String get workoutSave => 'Save';

  @override
  String get workoutDelete => 'Delete';

  @override
  String get workoutDeleteTitle => 'Delete this workout?';

  @override
  String get workoutDeleteMessage => 'It\'s deleted on all your devices.';

  @override
  String get workoutDeleted => 'Workout deleted';

  @override
  String get workoutMovingTime => 'moving time';

  @override
  String get workoutTotalTime => 'whole time';

  @override
  String get workoutDistance => 'distance';

  @override
  String get workoutPace => 'pace';

  @override
  String get workoutSpeed => 'speed';

  @override
  String get workoutClimb => 'climbed';

  @override
  String workoutClimbValue(int metres) {
    return '$metres m';
  }

  @override
  String get workoutSplits => 'Splits';

  @override
  String workoutSteps(String plan) {
    return 'Steps of $plan';
  }

  @override
  String get workoutOnTarget => 'On target';

  @override
  String get workoutOffTarget => 'Off target';

  @override
  String workoutSplitKm(int number) {
    return 'km $number';
  }

  @override
  String workoutSplitFiveKm(int from, int to) {
    return '$from–$to km';
  }

  @override
  String get workoutPaceChart => 'Pace';

  @override
  String get workoutSpeedChart => 'Speed';

  @override
  String get workoutElevationChart => 'Elevation';

  @override
  String workoutMapSource(String name) {
    return 'Map by $name: it sees your device\'s address and the area shown, not your track.';
  }

  @override
  String workoutMapOwn(String name) {
    return 'Map by your instance, $name, from OpenStreetMap: it keeps nothing of the area shown.';
  }

  @override
  String workoutMapSourceAbout(String name) {
    return 'What $name keeps';
  }

  @override
  String get workoutMapUnavailable => 'The map can\'t be loaded now.';

  @override
  String get workoutMapAbout => 'About the map';

  @override
  String get workoutShowMap => 'Show the map';

  @override
  String get mapCredits => 'Map credits';

  @override
  String get routeHelpTitle => 'Planning a route';

  @override
  String get workoutNotFound => 'This workout is gone.';

  @override
  String get recordHeartRate => 'Heart rate';

  @override
  String get recordNoStrap => 'No strap';

  @override
  String get recordHeartLoop => 'From the Polar Loop';

  @override
  String recordHeartStrapThenLoop(String strap) {
    return '$strap, the Loop while it is lost';
  }

  @override
  String get strapSheetTitle => 'Heart-rate strap';

  @override
  String get strapSearching => 'Looking for straps nearby…';

  @override
  String get strapSearchingHint =>
      'Put the strap on: most wake up only once they touch skin.';

  @override
  String get strapNear => 'close by';

  @override
  String get strapFar => 'further off';

  @override
  String get strapUnnamed => 'Unnamed strap';

  @override
  String get strapForget => 'Forget strap';

  @override
  String get strapRefused =>
      'Taygete needs nearby devices to find your strap. You can allow it in the system\'s settings.';

  @override
  String get strapBluetoothOff =>
      'Bluetooth is off. Turn it on to look for devices nearby.';

  @override
  String get recordingHeartRate => 'heart rate';

  @override
  String get recordingStrapLost => 'Strap lost';

  @override
  String get workoutAverageHeartRate => 'average heart rate';

  @override
  String get workoutMaxHeartRate => 'highest heart rate';

  @override
  String workoutBpmValue(int bpm) {
    return '$bpm bpm';
  }

  @override
  String get workoutHeartRateChart => 'Heart rate';

  @override
  String get recordRower => 'Rowing machine';

  @override
  String get recordNoRower => 'Choose your rowing machine';

  @override
  String get recordRowerRefused =>
      'Taygete needs nearby devices to record from your rowing machine. You can allow it in the system\'s settings.';

  @override
  String get rowerSheetTitle => 'Rowing machine';

  @override
  String get rowerSearching => 'Looking for rowing machines nearby…';

  @override
  String get rowerSearchingHint =>
      'Wake the console: most show once you pull or press a button. One another app holds (Christopeit Connect, Kinomap) can\'t be found: close that app first.';

  @override
  String get rowerUnnamed => 'Unnamed rowing machine';

  @override
  String get rowerForget => 'Forget rowing machine';

  @override
  String get rowerRefused =>
      'Taygete needs nearby devices to find your rowing machine. You can allow it in the system\'s settings.';

  @override
  String get recordingRowerConnecting => 'Looking for the rowing machine';

  @override
  String get recordingRowerLost => 'Rowing machine lost';

  @override
  String get recordingSplit => 'split';

  @override
  String get recordingStrokeRate => 'strokes a minute';

  @override
  String get recordingWatts => 'watts';

  @override
  String workoutSplitValue(String split) {
    return '$split /500 m';
  }

  @override
  String get workoutAverageSplit => 'average split';

  @override
  String get workoutAverageStrokeRate => 'average stroke rate';

  @override
  String workoutStrokeRateValue(String rate) {
    return '$rate /min';
  }

  @override
  String get workoutAveragePower => 'average power';

  @override
  String get workoutMaxPower => 'highest power';

  @override
  String workoutWattsValue(int watts) {
    return '$watts W';
  }

  @override
  String get workoutStrokes => 'strokes';

  @override
  String workoutSplitMetres(int from, int to) {
    return '$from–$to m';
  }

  @override
  String get workoutSplitChart => 'Split';

  @override
  String get workoutStrokeRateChart => 'Stroke rate';

  @override
  String get workoutPowerChart => 'Power';

  @override
  String get recordAutoPauseRowingHint =>
      'When you stop rowing, going on with the next stroke';

  @override
  String get recordingMetres => 'metres';

  @override
  String get healthTitle => 'Health Connect';

  @override
  String get healthHint => 'Share workouts with other apps on this phone';

  @override
  String get healthUnavailable =>
      'Health Connect isn\'t on this phone. Android 14 and later have it built in; before 14, it\'s an app of its own.';

  @override
  String get healthNeedsUpdate =>
      'Update the Health Connect app to use it with Taygete.';

  @override
  String get healthWrite => 'Write my workouts';

  @override
  String get healthWriteHint =>
      'Every workout on this phone, kept up to date as you edit or delete it';

  @override
  String get healthTakenBack =>
      'Health Connect took this back. Allow it there to turn it on again.';

  @override
  String get healthRefused =>
      'Health Connect didn\'t allow it. You can allow it in its settings.';

  @override
  String get healthOpenSettings => 'Open Health Connect';

  @override
  String get healthWhy => 'Why Taygete asks';

  @override
  String get healthRationaleTitle => 'Taygete and Health Connect';

  @override
  String get healthRationaleWrite =>
      'Taygete writes your workouts to Health Connect only once you turn it on: each one with its route, heart rate, speed, power, distance and climb, so that other apps on this phone can use them. A workout edited or deleted in Taygete is edited or deleted there too.';

  @override
  String get healthRationaleRead =>
      'Taygete reads other apps\' workouts only once you turn it on, and only from the apps you choose: their heart rate, distance and power come into Taygete as workouts, sealed with your key before they\'re synced to your instance, which can\'t read them.';

  @override
  String get healthRationaleNothingElse =>
      'What Taygete reads there is shown to you and nobody else, and isn\'t used for anything else. Turning a switch off, or taking a permission back in Health Connect, stops it.';

  @override
  String get healthRead => 'Read from other apps';

  @override
  String get healthReadHint =>
      'Their workouts come into Taygete, from the apps you choose below';

  @override
  String get healthReadWeight => 'Read my weight';

  @override
  String get healthReadWeightHint =>
      'Weights other apps wrote, a scale\'s say, come into Taygete';

  @override
  String get healthRationaleWeight =>
      'Taygete reads the weights other apps wrote only once you turn it on: each comes into Taygete once, sealed with your key before it\'s synced to your instance, which can\'t read it.';

  @override
  String get healthApps => 'Apps';

  @override
  String get healthAppsEmpty =>
      'No app has written workouts to Health Connect yet.';

  @override
  String workoutFromList(String app) {
    return 'from $app';
  }

  @override
  String workoutFrom(String app) {
    return 'From $app, through Health Connect';
  }

  @override
  String get workoutBringTrack => 'Bring in the track';

  @override
  String get workoutNoTrack => 'Health Connect gave no track for it.';

  @override
  String get profileTitle => 'Your body';

  @override
  String get profileHint =>
      'What your band and your heart-rate zones work from';

  @override
  String get profileIntro =>
      'Each figure is optional and sealed with your key, as your workouts are; your instance can\'t read them.';

  @override
  String get profileLocked =>
      'Your profile is sealed with a key this device doesn\'t hold.';

  @override
  String get profileSex => 'Sex';

  @override
  String get profileSexHint =>
      'As Polar\'s formulas take it: the one your body\'s figures follow';

  @override
  String get profileSexFemale => 'Female';

  @override
  String get profileSexMale => 'Male';

  @override
  String get profileNotGiven => 'Not given';

  @override
  String get profileBirthDate => 'Birth date';

  @override
  String get profileHeight => 'Height';

  @override
  String get profileHeightUnit => 'cm';

  @override
  String get profileWeight => 'Weight';

  @override
  String get profileWeightUnit => 'kg';

  @override
  String get profileRestingHeartRate => 'Resting heart rate';

  @override
  String get profileMaxHeartRate => 'Highest heart rate';

  @override
  String get profileBpmUnit => 'bpm';

  @override
  String get profileVo2Max => 'VO2max';

  @override
  String get profileVo2MaxUnit => 'ml/kg/min';

  @override
  String get profileTrainingBackground => 'Training background';

  @override
  String get trainingOccasional => 'Occasional';

  @override
  String get trainingRegular => 'Regular';

  @override
  String get trainingFrequent => 'Frequent';

  @override
  String get trainingHeavy => 'Heavy';

  @override
  String get trainingSemiPro => 'Semi-pro';

  @override
  String get trainingPro => 'Pro';

  @override
  String get profileTypicalDay => 'Typical day';

  @override
  String get typicalDaySitting => 'Mostly sitting';

  @override
  String get typicalDayStanding => 'Mostly standing';

  @override
  String get typicalDayMoving => 'Mostly moving';

  @override
  String get profileSleepGoal => 'Sleep goal';

  @override
  String get profileSave => 'Save';

  @override
  String get profileSaved => 'Saved';

  @override
  String get profileInvalid => 'Check the figures marked.';

  @override
  String get profileNeeded => 'Needed for your band';

  @override
  String get loopTitle => 'Polar Loop';

  @override
  String get loopHint => 'Your band: its setup, battery and clock';

  @override
  String get loopNone =>
      'Taygete sets up a Polar Loop and keeps it itself, without Polar Flow or a Polar account. A band used with Polar Flow needs a factory reset first.';

  @override
  String get loopSetUp => 'Set up a Loop';

  @override
  String get loopSetUpAgain => 'Set up again';

  @override
  String get loopLetGo => 'Let the band go';

  @override
  String get loopLetGoTitle => 'Let the band go?';

  @override
  String get loopLetGoText =>
      'The band is reset to the factory\'s state, and what it holds that hasn\'t reached Taygete is lost. Afterwards it can be paired with another phone, or with Polar Flow.';

  @override
  String get loopLetGoConfirm => 'Reset the band';

  @override
  String get loopConnected => 'Connected';

  @override
  String loopLastSeen(String when) {
    return 'Last seen $when';
  }

  @override
  String get loopNotInReach => 'Not in reach';

  @override
  String loopBattery(int level) {
    return 'Battery $level %';
  }

  @override
  String loopCharging(int level) {
    return 'Battery $level %, charging';
  }

  @override
  String loopFirmware(String version) {
    return 'Firmware $version';
  }

  @override
  String get loopFirmwareCheck => 'Check for a firmware update';

  @override
  String get loopFirmwareCurrent => 'The band\'s firmware is up to date.';

  @override
  String loopFirmwareOffered(String version) {
    return 'Firmware $version available';
  }

  @override
  String get loopFirmwareViaPolar =>
      'Fetched from Polar directly: Polar learns this phone\'s address (or its VPN\'s), with the band\'s firmware version and hardware code.';

  @override
  String get loopFirmwareViaInstance =>
      'Fetched through your instance: Polar learns the instance\'s address, not this phone\'s, with the band\'s firmware version and hardware code.';

  @override
  String get loopFirmwareErases =>
      'The update erases the band. Taygete first keeps what is on it, then sets it up again with your profile.';

  @override
  String get loopFirmwareUpdate => 'Update';

  @override
  String get loopFirmwareUpdateTitle => 'Update the band\'s firmware?';

  @override
  String get loopFirmwareUpdateText =>
      'Taygete first keeps what is on the band, as the update erases it. The band restarts, which takes a few minutes, and Taygete then sets it up again with your profile. Keep it near the phone until then.';

  @override
  String loopFirmwareStage(String stage) {
    String _temp0 = intl.Intl.selectLogic(
      stage,
      {
        'reading': 'Keeping what is on the band…',
        'fetching': 'Fetching the firmware…',
        'preparing': 'Preparing the band…',
        'writing': 'Writing the firmware…',
        'finalizing': 'Finishing the update…',
        'done': 'Written',
        'restarting': 'The band restarts…',
        'other': 'Updating…',
      },
    );
    return '$_temp0';
  }

  @override
  String get loopFirmwareStageHint =>
      'Keep the band near the phone, and Taygete open.';

  @override
  String get loopFirmwareUpdated =>
      'Firmware updated; the band is set up again.';

  @override
  String get loopFirmwareThroughInstance => 'Firmware through your instance';

  @override
  String get loopFirmwareThroughInstanceHint =>
      'Polar then learns the instance\'s address rather than this phone\'s. Off, the phone asks Polar directly.';

  @override
  String get loopProfileChanged =>
      'Your body changed since the band was set up';

  @override
  String get loopProfileChangedHint =>
      'Sending sets the band up again with your figures as they are now.';

  @override
  String get loopSend => 'Send to the band';

  @override
  String get loopSent => 'Sent to the band.';

  @override
  String get loopFailed =>
      'The band didn\'t answer. Keep it close, and try again.';

  @override
  String get loopSearching => 'Looking for Loops nearby';

  @override
  String get loopSearchingHint => 'Keep the band close; tap it to wake it up.';

  @override
  String get loopRefused =>
      'Taygete can\'t look for your band without nearby devices. Allow them in Android\'s settings.';

  @override
  String get loopUnnamed => 'Polar Loop';

  @override
  String get loopSettingUp => 'Setting up the band…';

  @override
  String get loopSettingUpHint => 'Android may ask you to pair it.';

  @override
  String get loopSetUpDone => 'The band is set up.';

  @override
  String get loopFormTitle => 'For your band';

  @override
  String get loopFormIntro =>
      'Your band needs these. They\'re kept in Your body, sealed with your key. For a resting or highest heart rate or a VO2max you haven\'t given, the band takes Polar\'s defaults, and Your body stays as it is.';

  @override
  String get loopFormSave => 'Set up the band';

  @override
  String get homeWorkouts => 'Workouts';

  @override
  String get profileTabProgress => 'Progress';

  @override
  String get homeDays => 'Days';

  @override
  String get homePlans => 'Plans';

  @override
  String get plansNew => 'New plan';

  @override
  String get plansNewEmpty => 'From nothing';

  @override
  String get plansEmptyTitle => 'No plans yet';

  @override
  String get plansEmptyHint =>
      'A plan\'s steps lead you through intervals as you record, with a tone, a vibration and a voice at each change. Start from a template, or from nothing.';

  @override
  String get planLocked => 'A plan that doesn\'t open here';

  @override
  String get planTemplateFourByFour => '4×4 minutes';

  @override
  String get planTemplateTabata => 'Tabata';

  @override
  String get planTemplateFourHundreds => '10×400 m';

  @override
  String get planTitle => 'Plan';

  @override
  String get planNewTitle => 'New plan';

  @override
  String get planName => 'Name';

  @override
  String get planActivity => 'For';

  @override
  String get planActivityAny => 'Any activity';

  @override
  String get planOffTarget => 'Tell me when I\'m off target';

  @override
  String get planOffTargetHint => 'A short cue at most every 30 seconds.';

  @override
  String get planSave => 'Save';

  @override
  String get planNotSaved => 'The plan wasn\'t saved.';

  @override
  String get planAddStep => 'Add a step';

  @override
  String get planAddRepeat => 'Add a repeat';

  @override
  String planRepeat(int count) {
    return '$count×';
  }

  @override
  String get planFewer => 'Fewer rounds';

  @override
  String get planMore => 'More rounds';

  @override
  String get planBlockMenu => 'More';

  @override
  String get planMoveUp => 'Move up';

  @override
  String get planMoveDown => 'Move down';

  @override
  String get planRemove => 'Remove';

  @override
  String get planDelete => 'Delete';

  @override
  String get planDeleteTitle => 'Delete this plan?';

  @override
  String get planDeleteMessage =>
      'It\'s deleted on all your devices; workouts recorded with it keep their steps.';

  @override
  String get planDeleted => 'Plan deleted';

  @override
  String planSteps(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count steps',
      one: '1 step',
    );
    return '$_temp0';
  }

  @override
  String planSayRound(int round, int rounds) {
    return '$round of $rounds';
  }

  @override
  String planSayMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String planSaySeconds(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seconds',
      one: '1 second',
    );
    return '$_temp0';
  }

  @override
  String planSayMetres(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count metres',
      one: '1 metre',
    );
    return '$_temp0';
  }

  @override
  String planSayKilometres(String km) {
    return '$km kilometres';
  }

  @override
  String get planSayUntilLap => 'until you tap Lap';

  @override
  String planSayPace(String from, String to) {
    return '$from to $to a kilometre';
  }

  @override
  String planSaySpeed(String from, String to) {
    return '$from to $to kilometres an hour';
  }

  @override
  String planSayHeartRate(String from, String to) {
    return '$from to $to beats a minute';
  }

  @override
  String planSayZone(int zone) {
    return 'zone $zone';
  }

  @override
  String planSaySplit(String from, String to) {
    return '$from to $to per 500 metres';
  }

  @override
  String planSayWatts(String from, String to) {
    return '$from to $to watts';
  }

  @override
  String planSayStrokeRate(String from, String to) {
    return '$from to $to strokes a minute';
  }

  @override
  String get planSayHarder => 'Push a little';

  @override
  String get planSayEasier => 'Ease off a little';

  @override
  String get planSayDone => 'Plan done';

  @override
  String get stepTitle => 'Step';

  @override
  String get stepKind => 'Kind';

  @override
  String get stepWarmUp => 'Warm-up';

  @override
  String get stepWork => 'Work';

  @override
  String get stepRecovery => 'Recovery';

  @override
  String get stepCoolDown => 'Cool-down';

  @override
  String get stepEnds => 'Ends';

  @override
  String get stepEndTime => 'After a time';

  @override
  String get stepEndDistance => 'After a distance';

  @override
  String get stepEndLap => 'With a lap tap';

  @override
  String get stepTimeLabel => 'Time (min:s)';

  @override
  String get stepMetresLabel => 'Metres';

  @override
  String get stepTarget => 'Target';

  @override
  String get stepZone => 'Zone';

  @override
  String get stepDone => 'Done';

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
  String get stepUntilLap => 'until a lap tap';

  @override
  String get targetNone => 'None';

  @override
  String get targetFrom => 'From';

  @override
  String get targetTo => 'To';

  @override
  String get targetKindPace => 'Pace (per km)';

  @override
  String get targetKindSpeed => 'Speed (km/h)';

  @override
  String get targetKindHeartRate => 'Heart rate (bpm)';

  @override
  String get targetKindHeartZone => 'Heart-rate zone';

  @override
  String get targetKindSplit => 'Split (per 500 m)';

  @override
  String get targetKindWatts => 'Power (W)';

  @override
  String get targetKindStrokeRate => 'Stroke rate (per min)';

  @override
  String targetPace(String from, String to) {
    return '$from–$to per km';
  }

  @override
  String targetSpeed(String from, String to) {
    return '$from–$to km/h';
  }

  @override
  String targetHeartRate(String from, String to) {
    return '$from–$to bpm';
  }

  @override
  String targetZone(int zone) {
    return 'Zone $zone';
  }

  @override
  String targetSplit(String from, String to) {
    return '$from–$to per 500 m';
  }

  @override
  String targetWatts(String from, String to) {
    return '$from–$to W';
  }

  @override
  String targetStrokeRate(String from, String to) {
    return '$from–$to strokes/min';
  }

  @override
  String get daysEmptyTitle => 'No days yet';

  @override
  String get daysEmptyHint =>
      'The days and nights your Polar Loop counts show here.';

  @override
  String daysSteps(int steps) {
    String _temp0 = intl.Intl.pluralLogic(
      steps,
      locale: localeName,
      other: '$steps steps',
      one: '1 step',
    );
    return '$_temp0';
  }

  @override
  String daysActive(String time) {
    return '$time active';
  }

  @override
  String daysAsleep(String time) {
    return '$time asleep';
  }

  @override
  String daysRecharge(int level) {
    return 'Recharge $level of 6';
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
    return '$percent % of the day\'s goal';
  }

  @override
  String get dayNothing => 'The band has given nothing for this day yet.';

  @override
  String get dayTimes => 'The day\'s time';

  @override
  String get dayTimeNonWear => 'Not worn';

  @override
  String get dayTimeSleep => 'Asleep';

  @override
  String get dayTimeSedentary => 'Sitting still';

  @override
  String get dayTimeLight => 'Light activity';

  @override
  String get dayTimeModerate => 'Moderate activity';

  @override
  String get dayTimeVigorous => 'Vigorous activity';

  @override
  String get dayHeartRate => 'Heart rate';

  @override
  String dayBpm(int bpm) {
    return '$bpm bpm';
  }

  @override
  String get dayNight => 'The night';

  @override
  String dayNightSpan(String from, String to) {
    return '$from – $to';
  }

  @override
  String get daySleepWake => 'Awake';

  @override
  String get daySleepRem => 'REM';

  @override
  String get daySleepLight => 'Light';

  @override
  String get daySleepDeep => 'Deep';

  @override
  String get dayRatingPoorly => 'You slept poorly';

  @override
  String get dayRatingSomewhatPoorly => 'You slept somewhat poorly';

  @override
  String get dayRatingNeither => 'You slept neither poorly nor well';

  @override
  String get dayRatingSomewhatWell => 'You slept somewhat well';

  @override
  String get dayRatingWell => 'You slept well';

  @override
  String get dayRecharge => 'Nightly Recharge';

  @override
  String get dayRecovery => 'Recovery';

  @override
  String dayRecoveryOf(int level) {
    return '$level of 6';
  }

  @override
  String get dayAns => 'Autonomic nervous system';

  @override
  String get dayHrvName => 'Heart rate variability';

  @override
  String get dayBreathingName => 'Breathing';

  @override
  String dayPerMinute(String rate) {
    return '$rate a minute';
  }

  @override
  String dayMs(int ms) {
    return '$ms ms';
  }

  @override
  String dayUsual(String value) {
    return 'usually $value';
  }

  @override
  String get dayRechargeHelp =>
      'Nightly Recharge is Polar\'s measure of how your body recovered in the first hours of sleep, against your own usual. Recovery runs from 1 to 6. The autonomic nervous system\'s status runs from −10 to +10: above 0, it settled better than usual. Heart rate variability is how much the time between heartbeats varies; higher than usual tends to mean a better recovery. Breathing counts your breaths a minute. A figure the band has none of yet is left out.';

  @override
  String get daySkin => 'Skin temperature';

  @override
  String dayCelsius(String value) {
    return '$value °C';
  }

  @override
  String daySkinDeviation(String value) {
    return '$value °C from your usual at night';
  }

  @override
  String get homeRoutes => 'Routes';

  @override
  String get routesNew => 'New route';

  @override
  String get routesEmptyTitle => 'No routes yet';

  @override
  String get routesEmptyHint =>
      'Tap the map to set waypoints, and your instance plans the way between them on paths and roads, with its climb and surfaces.';

  @override
  String get routeLocked => 'A route that doesn\'t open here';

  @override
  String get routeTitle => 'Route';

  @override
  String get routeNewTitle => 'New route';

  @override
  String get routeName => 'Name';

  @override
  String get routeActivity => 'For';

  @override
  String get routeActivityAny => 'Any activity';

  @override
  String get routeProfile => 'Planned for';

  @override
  String get routeProfileRun => 'Running';

  @override
  String get routeProfileHike => 'Hiking';

  @override
  String get routeProfileRoadBike => 'Road bike';

  @override
  String get routeProfileTrekkingBike => 'Trekking bike';

  @override
  String get routeProfileGravel => 'Gravel bike';

  @override
  String get routeProfileMtb => 'Mountain bike';

  @override
  String get routeTapHint =>
      'Tap the map to add a waypoint, tap one to take it off. Hold one to drag it, or hold the line to pull out another.';

  @override
  String get routeWaypointRemove => 'Take this waypoint off';

  @override
  String get routeUndo => 'Take the last waypoint off';

  @override
  String get routeSearchHint => 'Search for a place';

  @override
  String get routeSearchClear => 'Clear the search';

  @override
  String get routeSearchNothing => 'Nothing found.';

  @override
  String get routeSearchTooOften =>
      'Too many searches for now; try again in a minute.';

  @override
  String get routeSearchUnreachable => 'The search can\'t be reached now.';

  @override
  String get routePlanning => 'Planning…';

  @override
  String get routeRefusedInvalid => 'A waypoint too many, or one off the map.';

  @override
  String get routeRefusedTooOften =>
      'Planned too often: try again in a minute.';

  @override
  String get routeRefusedNoRoute =>
      'No way found there: a waypoint may be off the paths, or outside the region your instance plans in.';

  @override
  String get routeRefusedUnreachable =>
      'Your instance can\'t be reached to plan the way.';

  @override
  String get routeNotOffered => 'Your instance doesn\'t plan routes.';

  @override
  String routeAscent(int metres) {
    return '$metres m up';
  }

  @override
  String routeDescent(int metres) {
    return '$metres m down';
  }

  @override
  String routeSummary(String distance, String ascent) {
    return '$distance · $ascent';
  }

  @override
  String get routesBringIn => 'Bring in a GPX file';

  @override
  String routeBringInTitle(String name) {
    return 'Bring in $name';
  }

  @override
  String get routeBringInSnap => 'Plan it along the paths';

  @override
  String get routeBringInSnapHint =>
      'Through its points, with the profile you choose; its turns told';

  @override
  String get routeBringInDrawn => 'Keep it as drawn';

  @override
  String get routeBringInDrawnHint =>
      'Its way as the file has it, no turns told';

  @override
  String get routeNotGpx => 'This file holds no route Taygete can read';

  @override
  String get routeShareGpx => 'Share as GPX';

  @override
  String get routeSaveGpx => 'Save as GPX';

  @override
  String get routeOffline => 'Keep the map offline';

  @override
  String get routeOfflineOff =>
      'Its map along the way, 2 km either side, on this device for when there\'s no network';

  @override
  String routeOfflineLoading(int done, int total) {
    return 'Keeping the map: $done of $total tiles';
  }

  @override
  String routeOfflineKept(String size) {
    return 'Kept on this device: $size MB';
  }

  @override
  String routeOfflineMissing(int missing, int total) {
    return '$missing of $total tiles didn\'t come: asked for again when the app next opens online';
  }

  @override
  String get routeOfflineNoMap =>
      'The map can\'t be reached now: try again online';

  @override
  String get routeOfflineSaveFirst => 'Save the route to keep its map offline';

  @override
  String get routeKeptOffline => 'Map kept offline';

  @override
  String get routeSurfaces => 'Surfaces';

  @override
  String get surfacePaved => 'Paved';

  @override
  String get surfaceCompacted => 'Compacted';

  @override
  String get surfaceGravel => 'Gravel';

  @override
  String get surfaceNatural => 'Natural ground';

  @override
  String get surfaceUnknown => 'Not known';

  @override
  String get routeSave => 'Save';

  @override
  String get routeNotSaved => 'The route wasn\'t saved.';

  @override
  String get routeDelete => 'Delete';

  @override
  String get routeDeleteTitle => 'Delete this route?';

  @override
  String get routeDeleteMessage => 'It\'s deleted on all your devices.';

  @override
  String get routeDeleted => 'Route deleted';

  @override
  String get turnStraight => 'Go straight on';

  @override
  String get turnLeft => 'Turn left';

  @override
  String get turnSlightLeft => 'Bear left';

  @override
  String get turnSharpLeft => 'Turn sharp left';

  @override
  String get turnRight => 'Turn right';

  @override
  String get turnSlightRight => 'Bear right';

  @override
  String get turnSharpRight => 'Turn sharp right';

  @override
  String get turnKeepLeft => 'Keep left';

  @override
  String get turnKeepRight => 'Keep right';

  @override
  String get turnAround => 'Turn around';

  @override
  String turnRoundabout(int exit) {
    return 'At the roundabout, take exit $exit';
  }

  @override
  String get turnExitLeft => 'Take the exit on the left';

  @override
  String get turnExitRight => 'Take the exit on the right';

  @override
  String routeSayIn(int metres, String turn) {
    return 'In $metres metres: $turn';
  }

  @override
  String routeSayOff(String metres, String direction) {
    return 'Off the route. It lies $metres metres $direction.';
  }

  @override
  String get routeSayOn => 'Back on the route';

  @override
  String get routeSayArrived => 'End of the route';

  @override
  String get directionNorth => 'to the north';

  @override
  String get directionNorthEast => 'to the north-east';

  @override
  String get directionEast => 'to the east';

  @override
  String get directionSouthEast => 'to the south-east';

  @override
  String get directionSouth => 'to the south';

  @override
  String get directionSouthWest => 'to the south-west';

  @override
  String get directionWest => 'to the west';

  @override
  String get directionNorthWest => 'to the north-west';

  @override
  String get recordRoute => 'Route';

  @override
  String get recordNoRoute => 'None';

  @override
  String recordingNextTurn(String distance) {
    return 'In $distance';
  }

  @override
  String recordingOffRoute(String distance, String direction) {
    return 'Off the route: $distance $direction';
  }

  @override
  String get recordingRouteEnd => 'End of the route';

  @override
  String recordingFollowRoute(String name) {
    return 'Following $name';
  }

  @override
  String get recordingMapHint => 'Swipe for the map';

  @override
  String get recordingFiguresHint => 'Swipe back for the figures';

  @override
  String get recordingNorthUp => 'North up';

  @override
  String get recordingHeadingUp => 'Heading up';

  @override
  String get musicTitle => 'Music';

  @override
  String get musicHint => 'Jellyfin playlists to run to';

  @override
  String get musicIntro =>
      'Taygete plays music from your Jellyfin server, choosing tracks whose beat fits your steps. Your account and music stay on this phone.';

  @override
  String get musicServer => 'Jellyfin server';

  @override
  String get musicConnect => 'Connect';

  @override
  String get musicBadAddress =>
      'Enter the server\'s address, such as jellyfin.example.org.';

  @override
  String get musicInClear =>
      'Taygete connects to Jellyfin over https only: http would send the password unencrypted. Use the server\'s https address.';

  @override
  String get musicUnreachable =>
      'The server can\'t be reached. Check the address and the connection.';

  @override
  String get musicNotJellyfin => 'There is no Jellyfin server at this address.';

  @override
  String get musicRefused =>
      'Jellyfin refused. Check the user name and password.';

  @override
  String get musicCodeExpired => 'The code has expired.';

  @override
  String get musicFailed => 'Jellyfin answered with an error. Try again later.';

  @override
  String musicQuickConnect(String server) {
    return 'To sign in to $server, enter this code in Jellyfin on another device, under Settings, Quick Connect.';
  }

  @override
  String get musicNewCode => 'New code';

  @override
  String get musicBack => 'Back';

  @override
  String get musicUsePassword => 'Use a password';

  @override
  String musicPasswordIntro(String server) {
    return 'Sign in to $server with your Jellyfin user name and password.';
  }

  @override
  String get musicUserName => 'User name';

  @override
  String get musicPassword => 'Password';

  @override
  String get musicSignIn => 'Sign in';

  @override
  String musicSignedInAs(String name) {
    return 'Signed in as $name';
  }

  @override
  String get musicSignOut => 'Sign out';

  @override
  String get musicPlaylists => 'Playlists for running';

  @override
  String get musicPlaylistsHint =>
      'Taygete chooses from the tracks of the playlists you mark, and keeps them on this phone.';

  @override
  String get musicNoPlaylists =>
      'There are no music playlists on this server yet.';

  @override
  String get musicRetry => 'Try again';

  @override
  String musicTracks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tracks',
      one: '1 track',
    );
    return '$_temp0';
  }

  @override
  String get musicKept => 'On this phone';

  @override
  String musicKeptWaiting(int done, int total) {
    return '$done of $total tracks: the rest waits for Wi-Fi';
  }

  @override
  String musicKeptLoading(int done, int total) {
    return 'Downloading: $done of $total tracks';
  }

  @override
  String musicKeptDone(int count, String size, int tempo) {
    return '$count tracks, $size MB, $tempo with a tempo';
  }

  @override
  String get musicKeptDelete => 'Delete';

  @override
  String get musicKeptDeleteTitle => 'Delete the music on this phone?';

  @override
  String get musicKeptDeleteText =>
      'Every playlist is unmarked, and its tracks deleted from this phone. They stay on your Jellyfin server.';

  @override
  String get musicSmaller => 'Smaller copies';

  @override
  String get musicSmallerHint =>
      'Lossless files such as FLAC kept as Opus at 128 kbps, which your server makes. MP3 and AAC stay as they are.';

  @override
  String get recordMusic => 'Music';

  @override
  String get recordMusicOn => 'Music';

  @override
  String get recordMetronome => 'Metronome';

  @override
  String get recordMusicOff => 'Off';

  @override
  String get recordAnnounce => 'Announcements';

  @override
  String get recordAnnounceFoot => 'Every kilometre: time, pace and heart rate';

  @override
  String get recordAnnounceBike => 'Every 5 km: time, speed and heart rate';

  @override
  String announceKilometres(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kilometres',
      one: '1 kilometre',
    );
    return '$_temp0';
  }

  @override
  String announceHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours',
      one: '1 hour',
    );
    return '$_temp0';
  }

  @override
  String announceTime(String time) {
    return 'Time $time';
  }

  @override
  String announcePace(String pace) {
    return 'Pace $pace a kilometre';
  }

  @override
  String announceSpeed(String speed) {
    return 'Speed $speed kilometres an hour';
  }

  @override
  String announceHeartRate(String bpm) {
    return 'Heart rate $bpm';
  }

  @override
  String get workoutExport => 'Export';

  @override
  String get workoutExportTitle => 'Export the workout';

  @override
  String get workoutExportGpxHint => 'The track, for maps and other apps';

  @override
  String get workoutExportTcxHint =>
      'Laps, heart rate and cadence, for most training sites';

  @override
  String get workoutExportFitHint =>
      'What Strava, Garmin and intervals.icu read best';

  @override
  String get recordSpeedSensor => 'Speed and cadence sensor';

  @override
  String get recordNoSpeedSensor => 'None chosen';

  @override
  String get recordPowerMeter => 'Power meter';

  @override
  String get recordNoPowerMeter => 'None chosen';

  @override
  String get speedSensorSheetTitle => 'Speed and cadence sensor';

  @override
  String get speedSensorSearching =>
      'Looking for speed and cadence sensors nearby…';

  @override
  String get speedSensorSearchingHint =>
      'Turn the wheel or the crank to wake it. One another app holds can\'t be found: close that app first.';

  @override
  String get speedSensorUnnamed => 'Unnamed sensor';

  @override
  String get speedSensorForget => 'Forget sensor';

  @override
  String get speedSensorRefused =>
      'Taygete needs nearby devices to find your sensor. You can allow it in the system\'s settings.';

  @override
  String get powerMeterSheetTitle => 'Power meter';

  @override
  String get powerMeterSearching => 'Looking for power meters nearby…';

  @override
  String get powerMeterSearchingHint =>
      'Turn the crank to wake it. One another app holds can\'t be found: close that app first.';

  @override
  String get powerMeterUnnamed => 'Unnamed power meter';

  @override
  String get powerMeterForget => 'Forget power meter';

  @override
  String get powerMeterRefused =>
      'Taygete needs nearby devices to find your power meter. You can allow it in the system\'s settings.';

  @override
  String get recordingCadence => 'turns a minute';

  @override
  String get workoutPedalling => 'Cadence';

  @override
  String get workoutAverageCadence => 'average cadence';

  @override
  String get workoutNormalisedPower => 'normalised power';

  @override
  String workoutRpmValue(int rpm) {
    return '$rpm rpm';
  }

  @override
  String get recordWheel => 'Wheel circumference';

  @override
  String recordWheelMeasured(int mm) {
    return '$mm mm, measured by GPS';
  }

  @override
  String recordWheelTyped(int mm) {
    return '$mm mm, as you typed it';
  }

  @override
  String recordWheelDefault(int mm) {
    return '$mm mm until GPS has measured it on a ride of 2 km';
  }

  @override
  String get recordWheelHint =>
      'In millimetres, as the tyre says (700×25C: 2105); empty to have GPS measure it';

  @override
  String get recordWheelSave => 'Save';

  @override
  String get shellTabHome => 'Home';

  @override
  String get shellTabMaps => 'Maps';

  @override
  String get shellTabRecord => 'Record';

  @override
  String get shellTabGroups => 'Groups';

  @override
  String get shellTabProfile => 'Profile';

  @override
  String get groupsLaterTitle => 'Groups come later';

  @override
  String get groupsLaterHint =>
      'Training with others, in groups of your own, comes in a later version of Taygete.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsTraining => 'Training';

  @override
  String settingsVersion(String version, String build) {
    return 'Version $version (build $build)';
  }

  @override
  String get recordingBarStopped => 'Stopped: save or discard it';

  @override
  String recordingBarDistance(String km) {
    return '$km km';
  }

  @override
  String get homeWeekTitle => 'This week';

  @override
  String get homeWeekTime => 'Time';

  @override
  String get homeWeekDistance => 'Distance';

  @override
  String get homeWeekWorkouts => 'Workouts';

  @override
  String get recordPlansHeading => 'Interval plans';

  @override
  String get profileWeeksTitle => 'Last 12 weeks';

  @override
  String profileWeekOf(String date) {
    return 'Week of $date';
  }

  @override
  String profileWorkouts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count workouts',
      one: '1 workout',
    );
    return '$_temp0';
  }

  @override
  String get profileYearEmpty => 'No workouts this year yet.';

  @override
  String bodyWeight(String kg) {
    return '$kg kg';
  }

  @override
  String get weightTitle => 'Weight';

  @override
  String get weightAdd => 'Add weight';

  @override
  String get weightAll => 'All';

  @override
  String get weightEmpty =>
      'Add your weight to follow it here; the latest is also your body\'s weight.';

  @override
  String get weightOverTime => 'Over time';

  @override
  String get weightField => 'Weight';

  @override
  String get weightInvalid => 'A weight between 20 and 400 kg';

  @override
  String get weightWhen => 'Measured';

  @override
  String get weightDelete => 'Delete';

  @override
  String weightFromHealth(String app) {
    return 'from $app';
  }

  @override
  String bodyResting(int bpm) {
    return 'resting $bpm bpm';
  }

  @override
  String bodyMax(int bpm) {
    return 'max $bpm bpm';
  }

  @override
  String get homeToday => 'Today';

  @override
  String get equipmentTitle => 'Equipment';

  @override
  String get equipmentHint => 'Where you train, and what\'s there';

  @override
  String get equipmentEmptyTitle => 'No places yet';

  @override
  String get equipmentEmptyHint =>
      'Add the places you train at, such as your home and your gym, with what each has. Start from what a home or a gym usually has, or from nothing.';

  @override
  String get equipmentAddPlace => 'Add a place';

  @override
  String equipmentItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pieces of equipment',
      one: '1 piece of equipment',
      zero: 'Nothing yet',
    );
    return '$_temp0';
  }

  @override
  String get equipmentChosen => 'Where you train now';

  @override
  String get equipmentChoose => 'Train here';

  @override
  String get equipmentLocked => 'Can\'t be opened on this device';

  @override
  String get placeNewTitle => 'New place';

  @override
  String get placeName => 'Name';

  @override
  String get placeStartFrom => 'Start from';

  @override
  String get placeStartHome => 'A home';

  @override
  String get placeStartGym => 'A gym';

  @override
  String get placeStartNothing => 'Nothing';

  @override
  String get placeDefaultHome => 'Home';

  @override
  String get placeDefaultGym => 'Gym';

  @override
  String get placeAdd => 'Add';

  @override
  String get placeRename => 'Rename';

  @override
  String get placeSave => 'Save';

  @override
  String get placeDelete => 'Delete place';

  @override
  String get placeDeleteMessage =>
      'The place and its equipment are deleted on all your devices.';

  @override
  String get placeAddEquipment => 'Add equipment';

  @override
  String get placeEmptyHint =>
      'Nothing here yet. Add the equipment this place has.';

  @override
  String equipmentKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(
      kind,
      {
        'barbell': 'Barbell',
        'ezBar': 'EZ bar',
        'trapBar': 'Trap bar',
        'dumbbellHandle': 'Dumbbell handles',
        'plates': 'Weight plates',
        'fixedDumbbells': 'Dumbbells',
        'kettlebells': 'Kettlebells',
        'weightVest': 'Weight vest',
        'bench': 'Bench',
        'rack': 'Rack',
        'pullUpBar': 'Pull-up bar',
        'dipBars': 'Dip bars',
        'cableMachine': 'Cable machine',
        'bands': 'Resistance bands',
        'other': 'Your own',
      },
    );
    return '$_temp0';
  }

  @override
  String get itemName => 'What it is';

  @override
  String get itemHowMany => 'How many';

  @override
  String get itemOwnWeight => 'Its own weight';

  @override
  String get itemWeights => 'Weights';

  @override
  String get itemAddWeight => 'Add a weight';

  @override
  String get itemDone => 'Done';

  @override
  String get itemRemove => 'Remove';

  @override
  String get itemWeightInvalid => 'A weight in kilograms, above 0';

  @override
  String weightRangeKg(String from, String to) {
    return '$from–$to kg';
  }

  @override
  String get itemVestWeight => 'Weight, or its lightest';

  @override
  String get itemVestUpTo => 'Up to';

  @override
  String get itemVestUpToHint => 'Only if it\'s adjustable';

  @override
  String get itemVestUpToInvalid => 'More than its lightest weight';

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
  String get plateCalculatorTitle => 'Plate calculator';

  @override
  String get plateCalculatorHint =>
      'What to load, and what changes between sets';

  @override
  String get platePlace => 'Place';

  @override
  String get plateBar => 'Bar';

  @override
  String get plateDumbbellPair => 'Two dumbbell handles';

  @override
  String get plateTargets => 'Weights, kg';

  @override
  String get plateTargetsHelper => 'One for each set, such as 60, 80, 100';

  @override
  String get plateNoPlace =>
      'Add a place you train at, with its plates, first.';

  @override
  String get plateNoBar =>
      'This place has nothing that takes plates. Add a barbell or dumbbell handles to it.';

  @override
  String plateBelowBar(String weight) {
    return 'Below the bar\'s $weight kg';
  }

  @override
  String plateShort(String weight) {
    return '$weight kg below what you asked for: the plates make no closer weight';
  }

  @override
  String plateSide(String plates) {
    return 'Each side, from the inside: $plates';
  }

  @override
  String get plateBarAlone => 'The bar alone';

  @override
  String plateOff(String plates) {
    return 'Take off $plates';
  }

  @override
  String plateOn(String plates) {
    return 'Put on $plates';
  }

  @override
  String get plateNoChange => 'Nothing changes';

  @override
  String plateMoves(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plates move on each side',
      one: '1 plate moves on each side',
      zero: 'No plate moves',
    );
    return '$_temp0';
  }

  @override
  String plateSet(int number) {
    return 'Set $number';
  }

  @override
  String exerciseName(String id) {
    String _temp0 = intl.Intl.selectLogic(
      id,
      {
        'backSquat': 'Back squat',
        'frontSquat': 'Front squat',
        'gobletSquat': 'Goblet squat',
        'kettlebellGobletSquat': 'Kettlebell goblet squat',
        'bodyweightSquat': 'Bodyweight squat',
        'lunge': 'Lunge',
        'bulgarianSplitSquat': 'Bulgarian split squat',
        'bodyweightLunge': 'Bodyweight lunge',
        'deadlift': 'Deadlift',
        'romanianDeadlift': 'Romanian deadlift',
        'trapBarDeadlift': 'Trap bar deadlift',
        'dumbbellRomanianDeadlift': 'Dumbbell Romanian deadlift',
        'kettlebellSwing': 'Kettlebell swing',
        'hipThrust': 'Hip thrust',
        'gluteBridge': 'Glute bridge',
        'benchPress': 'Bench press',
        'inclineBenchPress': 'Incline bench press',
        'dumbbellBenchPress': 'Dumbbell bench press',
        'pushUp': 'Push-up',
        'dip': 'Dip',
        'overheadPress': 'Overhead press',
        'dumbbellShoulderPress': 'Dumbbell shoulder press',
        'pikePushUp': 'Pike push-up',
        'barbellRow': 'Barbell row',
        'dumbbellRow': 'One-arm dumbbell row',
        'cableRow': 'Seated cable row',
        'invertedRow': 'Inverted row',
        'bandPullApart': 'Band pull-apart',
        'facePull': 'Face pull',
        'pullUp': 'Pull-up',
        'chinUp': 'Chin-up',
        'latPulldown': 'Lat pulldown',
        'bandPulldown': 'Band pulldown',
        'barbellCurl': 'Barbell curl',
        'ezBarCurl': 'EZ bar curl',
        'dumbbellCurl': 'Dumbbell curl',
        'hammerCurl': 'Hammer curl',
        'tricepsPushdown': 'Triceps pushdown',
        'skullCrusher': 'Skull crusher',
        'overheadTricepsExtension': 'Overhead triceps extension',
        'benchDip': 'Bench dip',
        'lateralRaise': 'Lateral raise',
        'cableLateralRaise': 'Cable lateral raise',
        'calfRaise': 'Calf raise',
        'plank': 'Plank',
        'sidePlank': 'Side plank',
        'hangingLegRaise': 'Hanging leg raise',
        'crunch': 'Crunch',
        'farmersCarry': 'Farmer\'s carry',
        'other': 'Exercise',
      },
    );
    return '$_temp0';
  }

  @override
  String exerciseNeed(String need) {
    String _temp0 = intl.Intl.selectLogic(
      need,
      {
        'barbell': 'a barbell',
        'ezBar': 'an EZ bar',
        'trapBar': 'a trap bar',
        'dumbbells': 'dumbbells',
        'kettlebell': 'a kettlebell',
        'bench': 'a bench',
        'rack': 'a rack',
        'pullUpBar': 'a pull-up bar',
        'dipBars': 'dip bars',
        'cableMachine': 'a cable machine',
        'bands': 'bands',
        'other': 'something',
      },
    );
    return '$_temp0';
  }

  @override
  String exercisePattern(String pattern) {
    String _temp0 = intl.Intl.selectLogic(
      pattern,
      {
        'squat': 'Squats',
        'lunge': 'Lunges',
        'hinge': 'Hinges',
        'horizontalPush': 'Pushes',
        'verticalPush': 'Pushes overhead',
        'horizontalPull': 'Rows',
        'verticalPull': 'Pull-ups and pulldowns',
        'curl': 'Curls',
        'extension': 'Triceps',
        'raise': 'Raises',
        'calf': 'Calves',
        'core': 'Core',
        'carry': 'Carries',
        'other': 'Other',
      },
    );
    return '$_temp0';
  }

  @override
  String exerciseLoad(String load) {
    String _temp0 = intl.Intl.selectLogic(
      load,
      {
        'barbell': 'Barbell with plates',
        'ezBar': 'EZ bar with plates',
        'trapBar': 'Trap bar with plates',
        'dumbbellPair': 'A dumbbell in each hand',
        'dumbbell': 'One dumbbell',
        'kettlebell': 'Kettlebell',
        'cable': 'Cable stack',
        'band': 'Band',
        'body': 'Body weight',
        'other': 'Other',
      },
    );
    return '$_temp0';
  }

  @override
  String get activityStrengthCard => 'Strength';

  @override
  String get strengthPlansHeading => 'Strength plans';

  @override
  String get strengthPlansNew => 'New strength plan';

  @override
  String get strengthPlansEmpty =>
      'Strength plans list exercises with their sets, repetitions, weights and rests, alone or as supersets and circuits.';

  @override
  String get strengthPlanLocked => 'Can\'t be opened on this device';

  @override
  String get strengthPlanDeleted => 'Strength plan deleted';

  @override
  String get strengthStart => 'Start';

  @override
  String get strengthChoosePlan => 'Which plan?';

  @override
  String get strengthNoPlans =>
      'Make a strength plan first: the list below has New strength plan.';

  @override
  String get strengthPlanTitle => 'Strength plan';

  @override
  String get strengthPlanName => 'Name';

  @override
  String get strengthPlanSave => 'Save';

  @override
  String get strengthPlanDelete => 'Delete';

  @override
  String get strengthAddExercise => 'Add exercise';

  @override
  String get strengthAddToBlock => 'Add an exercise to do in turn';

  @override
  String get strengthOwnExercise => 'Your own exercise';

  @override
  String get strengthOwnExercises => 'Your own';

  @override
  String get strengthExerciseName => 'What it is';

  @override
  String get strengthExerciseNeeds => 'What it needs';

  @override
  String get strengthExerciseLoad => 'What it is done with';

  @override
  String get strengthExercisePattern => 'How it moves';

  @override
  String get strengthExerciseTimed => 'Held for a time';

  @override
  String get strengthExerciseDone => 'Done';

  @override
  String get strengthAddSet => 'Add a set';

  @override
  String get strengthReps => 'Reps';

  @override
  String get strengthSeconds => 'Seconds';

  @override
  String get strengthKg => 'kg';

  @override
  String get strengthRemoveExercise => 'Remove exercise';

  @override
  String get strengthRemoveSet => 'Remove set';

  @override
  String get strengthMoveUp => 'Move up';

  @override
  String get strengthMoveDown => 'Move down';

  @override
  String get strengthRest => 'Rest';

  @override
  String get strengthRestBetween => 'Rest between exercises';

  @override
  String get strengthDiscardTitle => 'Discard changes?';

  @override
  String get strengthDiscard => 'Discard';

  @override
  String get strengthDiscardMessage =>
      'What you changed in this plan is not kept.';

  @override
  String get strengthAbandon => 'End without saving';

  @override
  String get strengthAbandonMessage =>
      'The sets done so far are deleted from this device. This can\'t be undone.';

  @override
  String get strengthFinish => 'Finish and save';

  @override
  String get strengthAllDone => 'Every set is through.';

  @override
  String get strengthSetDone => 'Done';

  @override
  String get strengthSkip => 'Skip set';

  @override
  String get strengthSwap => 'Swap exercise';

  @override
  String get strengthSwapTitle => 'Do instead';

  @override
  String get strengthNoSwaps => 'Nothing else here moves this way.';

  @override
  String get strengthRestSkip => 'Skip rest';

  @override
  String get strengthResting => 'Rest';

  @override
  String get strengthCarryOn => 'A session is under way';

  @override
  String get strengthCarryOnAction => 'Carry on';

  @override
  String get strengthWeightNotMadeUp => 'Nothing here makes this weight up.';

  @override
  String strengthFixed(Object weight) {
    return '$weight kg, nearest at or below';
  }

  @override
  String get strengthNoPlace => 'No place chosen: weights as planned.';

  @override
  String strengthTrainsAt(Object place) {
    return 'At $place';
  }

  @override
  String strengthWorkoutVolume(Object weight) {
    return '$weight kg moved';
  }

  @override
  String strengthWorkoutSets(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sets',
      one: '1 set',
    );
    return '$_temp0';
  }

  @override
  String strengthMissing(String needs) {
    return 'Missing here: $needs';
  }

  @override
  String strengthPlanSummary(int exercises, int sets) {
    String _temp0 = intl.Intl.pluralLogic(
      exercises,
      locale: localeName,
      other: '$exercises exercises',
      one: '1 exercise',
    );
    String _temp1 = intl.Intl.pluralLogic(
      sets,
      locale: localeName,
      other: '$sets sets',
      one: '1 set',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String strengthBlockKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(
      kind,
      {
        'superset': 'Superset',
        'circuit': 'Circuit',
        'other': 'Exercise',
      },
    );
    return '$_temp0';
  }

  @override
  String strengthSetOf(int set, int sets) {
    return 'Set $set of $sets';
  }

  @override
  String strengthRoundOf(int round, int rounds) {
    return 'Round $round of $rounds';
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
      other: '$reps reps',
      one: '1 rep',
    );
    return '$_temp0';
  }

  @override
  String strengthTargetSeconds(int seconds) {
    return '$seconds s';
  }

  @override
  String strengthNextUp(String exercise) {
    return 'Next: $exercise';
  }

  @override
  String strengthBarAndPlates(String bar, String plates) {
    return '$bar kg bar, each side: $plates';
  }

  @override
  String strengthHandlesAndPlates(String bar, String plates) {
    return '$bar kg handles, each side: $plates';
  }

  @override
  String strengthWeightShort(String weight) {
    return '$weight kg below what was planned';
  }

  @override
  String get weatherHeading => 'Weather';

  @override
  String weatherConditions(String conditions) {
    String _temp0 = intl.Intl.selectLogic(
      conditions,
      {
        'clear': 'Clear',
        'partlyCloudy': 'Partly cloudy',
        'cloudy': 'Overcast',
        'fog': 'Fog',
        'drizzle': 'Drizzle',
        'rain': 'Rain',
        'freezingRain': 'Freezing rain',
        'snow': 'Snow',
        'rainShowers': 'Showers',
        'snowShowers': 'Snow showers',
        'thunderstorm': 'Thunderstorm',
        'other': 'Weather',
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
    return 'Felt like $temperature °C';
  }

  @override
  String weatherWind(String speed, String direction) {
    return 'Wind $speed km/h from the $direction';
  }

  @override
  String weatherWindNoDirection(String speed) {
    return 'Wind $speed km/h';
  }

  @override
  String get weatherCalm => 'Hardly any wind';

  @override
  String weatherGusts(String speed) {
    return 'gusts up to $speed km/h';
  }

  @override
  String weatherDirection(String direction) {
    String _temp0 = intl.Intl.selectLogic(
      direction,
      {
        'n': 'north',
        'ne': 'north-east',
        'e': 'east',
        'se': 'south-east',
        's': 'south',
        'sw': 'south-west',
        'w': 'west',
        'nw': 'north-west',
        'other': 'wind',
      },
    );
    return '$_temp0';
  }

  @override
  String weatherPrecipitation(String amount) {
    return '$amount mm fell';
  }

  @override
  String get weatherDry => 'Nothing fell';

  @override
  String get weatherBy => 'Weather data by Open-Meteo.com';

  @override
  String get movementTitle => 'Moving more';

  @override
  String get movementHint =>
      'Reminders to get up, and workouts suggested as you move';

  @override
  String get movementRemind => 'Remind me to move';

  @override
  String get movementRemindHint =>
      'When the phone counted hardly a step for a while; never while recording or in a car.';

  @override
  String get movementIdle => 'After';

  @override
  String movementIdleMinutes(int minutes) {
    return '$minutes min still';
  }

  @override
  String get movementHours => 'Hours';

  @override
  String get movementBreak => 'Break';

  @override
  String get movementBreakHint => 'No reminders over it.';

  @override
  String get movementDays => 'Days';

  @override
  String get movementSuggest => 'Suggest workouts';

  @override
  String get movementSuggestHint =>
      'When your steps look like a walk or a run and nothing records: tap to record the rest of it. Your Loop\'s own detection is on its screen.';

  @override
  String get movementUnavailable =>
      'This phone doesn\'t count steps, so it can neither remind nor suggest.';

  @override
  String get movementRefused =>
      'Taygete needs the physical activity and notification permissions for this.';

  @override
  String get movementLate =>
      'The steps are counted every 15 minutes, so a reminder can come a little late.';

  @override
  String get movementChannel => 'Moving more';

  @override
  String get movementRemindTitle => 'Time to move';

  @override
  String movementRemindText(int minutes) {
    return '$minutes minutes with hardly a step. Up for a short walk?';
  }

  @override
  String get movementWalkingTitle => 'Out for a walk?';

  @override
  String get movementRunningTitle => 'Out for a run?';

  @override
  String get movementSuggestText => 'Tap to record the rest of it.';

  @override
  String get loopDetection => 'Detect training by itself';

  @override
  String get loopDetectionHint =>
      'The band notices a session you didn\'t record, and it comes in as a workout.';

  @override
  String get loopDetectionMinimum => 'Keeps sessions from';

  @override
  String loopDetectionMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String bodyWeightPounds(String lb) {
    return '$lb lb';
  }

  @override
  String get weightInvalidPounds => 'A weight between 44 and 880 lb';

  @override
  String get profileWeightUnitPounds => 'lb';

  @override
  String get profileWeightIn => 'Weight in';

  @override
  String get profileWeightKilograms => 'Kilograms';

  @override
  String get profileWeightPounds => 'Pounds';

  @override
  String get archiveExport => 'Export everything';

  @override
  String get archiveExportHint =>
      'Your profile, workouts, days and nights, weights, plans, routes, places and strength plans in one file, to import again: a backup, or a move to another account';

  @override
  String get archiveImport => 'Import';

  @override
  String get archiveImportHint =>
      'From a file exported in Taygete: what you don\'t have yet, beside what you have';

  @override
  String get archiveFileType => 'Taygete export';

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
      'This file isn\'t an export from Taygete.';

  @override
  String get archiveImportUnreadable =>
      'This file was exported by a newer version of Taygete, or it is damaged. Nothing was imported.';

  @override
  String get archiveImportFileMissing =>
      'A workout\'s series or a day\'s heart rate is missing from this file. Nothing was imported.';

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
