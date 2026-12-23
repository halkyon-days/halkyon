import 'package:halkyone_halkyon_core/core/sync/uuid_time.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Shows what there is to know about [studyset]: when it was made and last
/// changed, its id and its parent's.
Future<void> showStudysetInfo(BuildContext context, Studyset studyset) {
  final l10n = AppLocalizations.of(context);
  final created = uuidV7Time(studyset.id);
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
        if (studyset.updatedAt case final modified?)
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
        (label: l10n.moreInfoItemId, value: studyset.id, copyable: true),
        if (studyset.parentId case final parentId?)
          (label: l10n.moreInfoParentId, value: parentId, copyable: true),
      ],
    ),
  ]);
}
