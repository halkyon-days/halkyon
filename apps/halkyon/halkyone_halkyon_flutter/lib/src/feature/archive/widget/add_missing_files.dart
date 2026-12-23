import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_reader.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/read_picked.dart';
import 'package:material_ui/material_ui.dart';

/// Takes the files this device lacks from an archive the person picks, a
/// studyset's or a library's (the developer's, 21 Nov 2026): those a row
/// names by their SHA-256, as the archive keeps them, and nothing else, so
/// files a device added and never uploaded come back from the archives
/// they came from. Says how many it took.
Future<void> addMissingFiles(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final dependencies = Dependencies.of(context);
  final assets = PersonDependencies.of(context).assets;
  final file = await dependencies.files.pickLarge(
    label: l10n.archiveFileType,
    extensions: const ['zip'],
  );
  if (file == null) {
    return;
  }
  String said;
  try {
    final archives = await readPicked(dependencies.archives, file);
    var putBack = 0;
    for (final archive in archives) {
      putBack += await assets.putBackMissing(archive.files);
    }
    said = l10n.libraryMissingFilesAdded(putBack);
  } on ArchiveUnreadable {
    said = l10n.archiveUnreadable;
  }
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(said)));
}
