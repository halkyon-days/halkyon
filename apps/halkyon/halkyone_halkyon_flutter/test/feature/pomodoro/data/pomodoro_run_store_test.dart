import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/data/pomodoro_run_store.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/model/pomodoro_profile.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pomodoro/model/pomodoro_run.dart';

void main() {
  late StoredDocument document;

  setUp(() => document = MemoryDocumentShelf().document('pomodoro.json'));

  test('keeps a timer until it is forgotten', () async {
    final run = PomodoroRun.ready(
      PomodoroProfile.classic,
    ).started(DateTime.utc(2026, 10, 8, 9));

    await DocumentPomodoroRunStore(document).write(run);
    expect(await DocumentPomodoroRunStore(document).read(), run);

    await DocumentPomodoroRunStore(document).write(null);
    expect(await DocumentPomodoroRunStore(document).read(), isNull);
    await DocumentPomodoroRunStore(document).write(null);
  });

  test('a damaged document is no timer', () async {
    await document.write('{"phase": 3}');

    expect(await DocumentPomodoroRunStore(document).read(), isNull);
  });
}
