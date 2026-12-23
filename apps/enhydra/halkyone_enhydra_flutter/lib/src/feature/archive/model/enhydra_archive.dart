import 'package:halkyone_enhydra_flutter/src/feature/journal/model/dream.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/model/library.dart';
import 'package:halkyone_enhydra_flutter/src/feature/settings/model/enhydra_settings.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/model/sitting.dart';

/// Everything a person keeps in Enhydra, as an export holds it (ADR 0075,
/// D3): their settings where they set any, the sittings and the dreams
/// under their IDs, and the lessons done, which a device names by their
/// course and item.
typedef EnhydraArchive = ({
  EnhydraSettings? settings,
  List<StoredSitting> sittings,
  List<StoredDream> dreams,
  List<({DoneLesson lesson, DateTime at})> lessons,
});

/// Why an archive isn't read.
enum ArchiveRefusal() {
  /// It is no archive of Enhydra's: not a zip, or none of everything kept
  /// here.
  notAnArchive,

  /// A newer Enhydra made it, or it is damaged: something in it doesn't
  /// read here, so none of it is taken (ADR 0075, D5).
  unreadable,
}

/// An archive not read, for [reason].
final class const ArchiveRefused(final ArchiveRefusal reason)
    implements Exception {
  @override
  String toString() => 'ArchiveRefused(${reason.name})';
}
