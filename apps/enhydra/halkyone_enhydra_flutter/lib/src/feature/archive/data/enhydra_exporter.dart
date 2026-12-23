import 'package:halkyone_enhydra_flutter/src/feature/archive/model/enhydra_archive.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/data/dream_repository.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/data/lesson_repository.dart';
import 'package:halkyone_enhydra_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/data/sitting_repository.dart';

/// Writes everything a person keeps in Enhydra out as an archive (ADR 0075,
/// D3): a backup, and the way from one instance to another (D1).
class EnhydraExporter({
  required final SettingsRepository settings,
  required final SittingRepository sittings,
  required final DreamRepository dreams,
  required final LessonRepository lessons,
}) {
  /// Everything that opens on this device, each kind by its records' IDs,
  /// and how many records were left out as they don't open here (D6).
  Future<({EnhydraArchive archive, int leftOut})> export() async => (
    archive: (
      settings: await settings.kept(),
      sittings: (await sittings.all())..sort((a, b) => a.id.compareTo(b.id)),
      dreams: (await dreams.all())..sort((a, b) => a.id.compareTo(b.id)),
      lessons: await lessons.doneWhen(),
    ),
    leftOut:
        await sittings.locked() +
        await dreams.locked() +
        await lessons.locked(),
  );
}
