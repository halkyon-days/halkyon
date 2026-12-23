import 'package:halkyone_enhydra_flutter/src/feature/archive/model/enhydra_archive.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/data/dream_repository.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/data/lesson_repository.dart';
import 'package:halkyone_enhydra_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/data/sitting_repository.dart';

/// Reads an archive of everything back into the person's Enhydra (ADR 0075,
/// D4).
class EnhydraImporter({
  required final SettingsRepository settings,
  required final SittingRepository sittings,
  required final DreamRepository dreams,
  required final LessonRepository lessons,
}) {
  /// Keeps what [archive] holds and the account lacks, and returns how many
  /// records that were: a sitting and a dream under the ID it had, the
  /// settings where none are kept, a lesson where it isn't done here. What
  /// is there stays as it is, so a second import adds nothing. Throws
  /// `KeysMissing` where this device can't seal.
  Future<int> import(EnhydraArchive archive) async {
    var added = 0;
    if (archive.settings case final kept? when !await settings.areKept()) {
      await settings.write(kept);
      added++;
    }
    for (final (:id, :sitting) in archive.sittings) {
      if (await sittings.restore(id, sitting)) {
        added++;
      }
    }
    for (final (:id, :dream) in archive.dreams) {
      if (await dreams.restore(id, dream)) {
        added++;
      }
    }
    for (final (:lesson, :at) in archive.lessons) {
      if (await lessons.markDone(lesson, at)) {
        added++;
      }
    }
    return added;
  }
}
