import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/feedback/data/feedback_repository.dart';
import 'package:halkyone_halkyon_core/feature/feedback/model/feedback.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/studyset_access.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feedback/bloc/inbox_count_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/model/open_license.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

// Reporting and suggesting to the author of a published studyset (ADR 0005,
// rule 6), from the places a learner meets what they report or would change:
// the card's report, the editors, a copy's menu. Writing goes into the
// person's own synced space, offline too.

/// Whether [origin] names an item of a copy the person may report on or
/// suggest a change to: from a release, and not withdrawn by its author.
bool fromRelease(PublishedRef? origin) => origin != null && !origin.withdrawn;

/// Sends [report] on the item [origin] names, of [kind], to the author of
/// the published studyset it came from; says how it went.
Future<void> sendReportToAuthor(
  BuildContext context,
  PublishedRef origin,
  FeedbackTargetKind kind,
  CardReport report,
) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final feedback = PersonDependencies.of(context).feedback;
  await feedback.report(
    origin,
    kind: kind,
    category: report.category,
    body: report.note,
  );
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(l10n.feedbackReportSent)));
}

/// Asks what a suggestion changes and why, then suggests it through [send]
/// to the author of the published studyset the studyset [studysetId] came
/// from; says how it went. Says instead why it can't: the studyset's
/// licence forbids adaptations.
Future<void> suggestToAuthor(
  BuildContext context, {
  required String studysetId,
  required Future<void> Function(FeedbackRepository feedback, String body) send,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final person = PersonDependencies.of(context);
  void say(String message) => messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
  final license = (await person.studysets.all())
      .where((studyset) => studyset.id == studysetId)
      .firstOrNull
      ?.content
      .license;
  if (license != null && forbidsAdaptations(license)) {
    say(l10n.suggestNoDerivatives);
    return;
  }
  if (!context.mounted) {
    return;
  }
  final body = await showFeedbackMessageSheet(
    context,
    title: l10n.suggestToAuthor,
    intro: l10n.suggestIntro,
    hint: l10n.suggestHint,
  );
  if (body == null) {
    return;
  }
  await send(person.feedback, body);
  say(l10n.suggestSent);
}

/// Asks why a Viewer or an agent suggests a change within a shared
/// studyset (Halkyon's ADR 0044, D44), then suggests it through [send];
/// says how it went. Whether it went.
Future<bool> suggestInSpace(
  BuildContext context, {
  required Future<void> Function(FeedbackRepository feedback, String body) send,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final feedback = PersonDependencies.of(context).feedback;
  final body = await showFeedbackMessageSheet(
    context,
    title: l10n.suggestInSpace,
    intro: l10n.suggestInSpaceIntro,
    hint: l10n.suggestHint,
  );
  if (body == null) {
    return false;
  }
  try {
    await send(feedback, body);
  } on Object catch (error) {
    log('Suggesting failed', name: 'Feedback', error: error);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.feedbackFailed)));
    return false;
  }
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(l10n.suggestSent)));
  return true;
}

/// Above what a Viewer opens in a shared studyset (Halkyon's ADR 0044,
/// D35, D44): that it is theirs to view and study, with Suggest a change;
/// while [suggesting], that nothing changes until it is taken in, with
/// Cancel and Send suggestion; for something [isNew], that it joins the
/// studyset once taken in.
class const SuggestBar({
  required final bool suggesting,
  required final VoidCallback onStart,
  required final VoidCallback onCancel,
  required final VoidCallback onSend,
  final bool isNew = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    if (!suggesting) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ViewOnlyNote(),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              icon: const Icon(LucideIcons.pencilLine, size: 18),
              label: Text(l10n.suggestInSpace),
              onPressed: onStart,
            ),
          ),
          const SizedBox(height: 12),
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isNew ? l10n.suggestingNew : l10n.suggestingNote,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                icon: const Icon(LucideIcons.send, size: 18),
                label: Text(l10n.suggestSend),
                onPressed: onSend,
              ),
              TextButton(
                onPressed: onCancel,
                child: Text(
                  MaterialLocalizations.of(context).cancelButtonLabel,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Asks for a message: [title] on top, [intro] above the field, [hint] in
/// it; completes with what was written (perhaps empty), or null when the
/// person closes the sheet.
Future<String?> showFeedbackMessageSheet(
  BuildContext context, {
  required String title,
  required String hint,
  String? intro,
}) => showAdaptiveSheet<String>(
  context,
  builder: (context) => _MessageSheet(title: title, intro: intro, hint: hint),
);

class const _MessageSheet({
  required final String title,
  required final String? intro,
  required final String hint,
}) extends StatefulWidget {
  @override
  State<_MessageSheet> createState() => _MessageSheetState();
}

class _MessageSheetState() extends State<_MessageSheet> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SheetScaffold(
      title: widget.title,
      footer: FilledButton.icon(
        icon: const Icon(LucideIcons.send, size: 18),
        label: Text(l10n.feedbackSend),
        onPressed: () => Navigator.of(context).pop(_text.text.trim()),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.intro case final intro?) ...[
            Text(
              intro,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
          ],
          TextField(
            maxLength: TextLimits.message,
            buildCounter: nearLimitCounter,
            controller: _text,
            minLines: 3,
            maxLines: 8,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              hintText: widget.hint,
            ),
          ),
        ],
      ),
    );
  }
}

/// Counts the inbox anew, where the Profile tab's badge shows it.
void refreshInboxCount(BuildContext context) =>
    context.read<InboxCountBloc?>()?.add(const InboxCountEventRefreshed());
