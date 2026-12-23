import 'package:halkyone_halkyon_core/core/sync/uuid_time.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
// Material's Card widget would clash with the domain's Card.
import 'package:material_ui/material_ui.dart' hide Card;

/// Shows what there is to know about [card], in the studyset [studysetId]:
/// when it was made and last changed, its ids, and how often it was studied.
Future<void> showCardInfo(
  BuildContext context,
  Card card, {
  required String studysetId,
}) async {
  final l10n = AppLocalizations.of(context);
  final ratings = [
    for (final review in await PersonDependencies.of(
      context,
    ).reviews.reviewsOf({card.id}))
      if (review.mode.rates) review.reviewedAt,
  ]..sort();
  if (!context.mounted) {
    return;
  }
  String when(DateTime at) => infoTime(context, at);
  final created = uuidV7Time(card.id);
  // Revision ids sort by when they were written: the last is the latest.
  final modified = uuidV7Time((card.heads.toList()..sort()).last);
  await showMoreInfoSheet(context, [
    (
      title: null,
      rows: [
        if (created != null)
          (label: l10n.moreInfoCreated, value: when(created), copyable: false),
        if (modified != null)
          (
            label: l10n.moreInfoModified,
            value: when(modified),
            copyable: false,
          ),
      ],
    ),
    (
      title: null,
      rows: [
        (label: l10n.moreInfoItemId, value: card.id, copyable: true),
        (label: l10n.moreInfoStudysetId, value: studysetId, copyable: true),
        if (card.content.source case (:final pdfId, page: _))
          (label: l10n.moreInfoPdfId, value: pdfId, copyable: true),
      ],
    ),
    (
      title: l10n.moreInfoReviews,
      rows: [
        (
          label: l10n.moreInfoReviewCount,
          value: NumberFormat.decimalPattern(
            Localizations.localeOf(context).toLanguageTag(),
          ).format(ratings.length),
          copyable: false,
        ),
        if (ratings.lastOrNull case final last?)
          (
            label: l10n.moreInfoLastReviewed,
            value: when(last),
            copyable: false,
          ),
      ],
    ),
  ]);
}
