import 'dart:async';
import 'dart:developer';

import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/learning_count_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';

/// Tells the instance whether the person chose to be counted as learning
/// what their copies come from ("Learn this here", ADR 0005, rule 8), and
/// which publications those copies are of (ADR 0019, D3): their settings
/// and private copies are encrypted, so the instance can't read either.
/// The choice stays in the person's settings, which follow them to every
/// device; this mirrors it after each sync, and reports the copies only
/// while it is on.
///
/// A device without the account's keys, on an account that has them, says
/// nothing: it can't read the choice, and would turn it off (the reading of
/// 22 Oct). The same report isn't sent twice in a row.
class LearningCounting(
  final LearningCountGateway _gateway,
  final SettingsRepository _settings,
  final StudysetRepository _studysets, {

  /// Whether this device can read the person's choice.
  final bool Function()? canCount,
}) {
  /// The copies last reported, so the same report isn't sent again.
  Map<String, Set<String>>? _reported;

  late final _runner = CoalescingRunner(
    _report,
    onError: (error, st) =>
        log('Reporting copies failed', name: 'Explore', error: error),
  );
  StreamSubscription<void>? _subscription;

  /// Reports now, and after every sync [synced] tells of.
  void start(Stream<void> synced) {
    _subscription = synced.listen((_) => unawaited(_runner.run()));
    unawaited(_runner.run());
  }

  /// Reports once more, as after a sync; tests wait for it.
  Future<void> report() => _runner.run();

  Future<void> _report() async {
    if (!(canCount?.call() ?? true)) {
      return;
    }
    final counted = (await _settings.read()).countLearning;
    if (!counted) {
      _reported = null;
      if (await _gateway.counted()) {
        await _gateway.setCounted(counted: false);
      }
      return;
    }
    if (!await _gateway.counted()) {
      await _gateway.setCounted(counted: true);
    }
    final copies = <String, Set<String>>{};
    for (final studyset in await _studysets.all()) {
      if (studyset.content.published?.publication case final publication?) {
        (copies[publication] ??= {}).add(studyset.id);
      }
    }
    if (_sameAs(_reported, copies)) {
      return;
    }
    await _gateway.reportCopies(copies);
    _reported = copies;
  }

  static bool _sameAs(
    Map<String, Set<String>>? before,
    Map<String, Set<String>> now,
  ) =>
      before != null &&
      before.length == now.length &&
      now.entries.every(
        (entry) =>
            before[entry.key]?.length == entry.value.length &&
            before[entry.key]!.containsAll(entry.value),
      );

  /// Stops following the syncs.
  Future<void> dispose() async {
    await _subscription?.cancel();
    await _runner.idle;
  }
}
