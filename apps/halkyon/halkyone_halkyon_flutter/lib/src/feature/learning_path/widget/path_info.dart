import 'package:halkyone_halkyon_core/core/sync/uuid_time.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Shows what there is to know about the learning path [pathId] of the
/// studyset [studysetId]: when it was made, and its ids. A path's content
/// keeps no time of its last change.
Future<void> showPathInfo(
  BuildContext context, {
  required String pathId,
  required String studysetId,
}) {
  final l10n = AppLocalizations.of(context);
  final created = uuidV7Time(pathId);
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
      ],
    ),
    (
      title: null,
      rows: [
        (label: l10n.moreInfoItemId, value: pathId, copyable: true),
        (label: l10n.moreInfoStudysetId, value: studysetId, copyable: true),
      ],
    ),
  ]);
}
