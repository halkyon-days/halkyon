import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/data/android_pomodoro_platform.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/model/pomodoro_profile.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/model/pomodoro_run.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/widget/pomodoro_texts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // The app has them through Material's localizations.
  setUpAll(initializeDateFormatting);
  final now = DateTime.utc(2026, 10, 8, 9);
  final german = lookupAppLocalizations(const Locale('de'));

  test("hands the service a notice in the app's language, the cycle as "
      'segments and its progress', () {
    const quietProfile = PomodoroProfile(id: 'classic', doNotDisturb: true);
    final run = PomodoroRun.ready(quietProfile).started(now);

    final json = noticeJson(
      german.pomodoroNotice(run, now.add(const Duration(minutes: 5))),
    );

    expect(json['title'], 'Fokus 1 von 4');
    expect(json['text'], 'Klassisch');
    expect(
      json['endsAt'],
      now.add(const Duration(minutes: 25)).millisecondsSinceEpoch,
    );
    expect(json['elapsedMs'], const Duration(minutes: 5).inMilliseconds);
    expect(json['index'], 0);
    expect((json['cycle']! as List).first, {
      'phase': 'focus',
      'lengthMs': const Duration(minutes: 25).inMilliseconds,
    });
    expect((json['cycle']! as List).last, {
      'phase': 'longBreak',
      'lengthMs': const Duration(minutes: 15).inMilliseconds,
    });
    expect(json['actions'], {
      'pause': 'Pausieren',
      'resume': 'Fortsetzen',
      'skip': 'Überspringen',
      'stop': 'Beenden',
    });
    expect(json['alertTitle'], 'Zeit für eine Pause');
    expect(json['alertText'], 'Kurze Pause wartet auf dich.');
    expect(json['quiet'], isTrue);
    expect(json['timerName'], 'Pomodoro-Timer');
  });

  test('a paused timer has no end, and keeps quiet no longer', () {
    const quietProfile = PomodoroProfile(id: 'classic', doNotDisturb: true);
    final run = PomodoroRun.ready(quietProfile);

    final json = noticeJson(german.pomodoroNotice(run, now));

    expect(json['endsAt'], isNull);
    expect(json['leftMs'], const Duration(minutes: 25).inMilliseconds);
    expect(json['text'], 'Pausiert · Klassisch');
    expect(json['quiet'], isFalse);
  });
}
