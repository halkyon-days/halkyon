import 'package:halkyone_halkyon_core/core/sync/uuid_time.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Shows what there is to know about [note], in the studyset [studysetId]:
/// when it was made and last changed, and its ids.
Future<void> showNoteInfo(
  BuildContext context,
  Note note, {
  required String studysetId,
}) {
  final l10n = AppLocalizations.of(context);
  final created = uuidV7Time(note.id);
  return showMoreInfoSheet(context, [
    (
      title: null,
      rows: [
        if (created != null)
          (
            label: l10n.moreInfoCreated,
            value: infoTime(context, created),
            copyable: false,
          ),
        if (note.editedAt case final modified?)
          (
            label: l10n.moreInfoModified,
            value: infoTime(context, modified),
            copyable: false,
          ),
      ],
    ),
    (
      title: null,
      rows: [
        (label: l10n.moreInfoItemId, value: note.id, copyable: true),
        (label: l10n.moreInfoStudysetId, value: studysetId, copyable: true),
        if (note.content.source case (:final pdfId, page: _))
          (label: l10n.moreInfoPdfId, value: pdfId, copyable: true),
      ],
    ),
  ]);
}
