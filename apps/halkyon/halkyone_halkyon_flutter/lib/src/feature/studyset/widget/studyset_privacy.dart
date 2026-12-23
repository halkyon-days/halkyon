import 'package:halkyone_halkyon_core/core/privacy/model/unsigned_edit.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/private_sends.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Makes the top-level [studyset] private, with everything inside it, or
/// readable by the instance again (ADR 0019), once the person agreed: the
/// dialog says what changes, and that the instance's backups keep readable
/// copies until they expire. Where this device can't encrypt (an account
/// whose keys aren't here), says how to. Calls [onAgreed] as the person
/// agrees, before the rewrite, which takes a while. Whether it was changed.
Future<bool> setStudysetPrivacy(
  BuildContext context,
  Studyset studyset, {
  required bool private,
  VoidCallback? onAgreed,
}) async {
  final l10n = AppLocalizations.of(context);
  if (private && !PersonDependencies.of(context).studysets.canMakePrivate) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.studysetPrivateNoKeys)),
    );
    return false;
  }
  final title = studyset.content.title;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(
        private
            ? l10n.studysetPrivateTitle(title)
            : l10n.studysetReadableTitle(title),
      ),
      content: Text(
        private ? l10n.studysetPrivateBody : l10n.studysetReadableBody,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(
            private
                ? l10n.studysetMenuMakePrivate
                : l10n.studysetMenuMakeReadable,
          ),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) {
    return false;
  }
  onAgreed?.call();
  await applyStudysetPrivacy(context, studyset, private: private);
  return true;
}

/// Makes the top-level [studyset] private or not at once, the person
/// having agreed where it was explained; says when some of it couldn't be
/// opened to do so.
Future<void> applyStudysetPrivacy(
  BuildContext context,
  Studyset studyset, {
  required bool private,
}) async {
  final l10n = AppLocalizations.of(context);
  final studysets = PersonDependencies.of(context).studysets;
  final messenger = ScaffoldMessenger.of(context);
  if (private && !studysets.canMakePrivate) {
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.studysetPrivateNoKeys)),
    );
    return;
  }
  // Finishing: edits a device without the keys wrote meanwhile are taken in
  // only once the person agreed, after seeing what they are (the short
  // reading of 22 Oct).
  if (private && studyset.isPrivate && studyset.isPartlyReadable) {
    final unsigned = await studysets.unsignedEditsOf(studyset.id);
    if (unsigned.isNotEmpty &&
        context.mounted &&
        await confirmAdoptingEdits(context, unsigned)) {
      // Exactly those shown, each as it was shown (the final reading of 22
      // Oct).
      await studysets.adoptUnsignedEdits(studyset.id, unsigned);
    }
  }
  final locked = await studysets.setPrivate(studyset.id, private: private);
  if (locked > 0) {
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.studysetPrivateSomeLocked)),
    );
  }
}

/// Asks whether to take in the [unsigned] edits written readable without
/// the account's signature while the studyset was made private, each shown
/// with what it says (the final reading of 22 Oct): taken in, exactly those
/// are sealed as the person's; left, they stay locked.
Future<bool> confirmAdoptingEdits(
  BuildContext context,
  List<UnsignedEdit> unsigned,
) async {
  final l10n = AppLocalizations.of(context);
  String kindOf(UnsignedEditKind kind) => switch (kind) {
    UnsignedEditKind.card => l10n.privacyEditCard,
    UnsignedEditKind.note => l10n.privacyEditNote,
    UnsignedEditKind.path => l10n.privacyEditPath,
    UnsignedEditKind.step => l10n.privacyEditStep,
    UnsignedEditKind.pdf => l10n.privacyEditPdf,
    UnsignedEditKind.studyset => l10n.privacyEditStudyset,
    UnsignedEditKind.answer => l10n.privacyEditAnswer,
    UnsignedEditKind.practice => l10n.privacyEditPractice,
  };
  return await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          icon: const Icon(LucideIcons.shieldAlert),
          title: Text(l10n.privacyAdoptTitle),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.privacyAdoptListBody),
                const SizedBox(height: 12),
                for (final edit in unsigned)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '${kindOf(edit.kind)}: '
                      '${edit.preview.isEmpty ? l10n.privacyEditNoText : edit.preview}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.privacyAdoptLeave),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.privacyAdoptTake),
            ),
          ],
        ),
      ) ??
      false;
}

/// What the person may do from [showStudysetPrivacy].
enum PrivacyChoice() {
  /// Finishes making a partly readable studyset private.
  makePrivate,
  publish,
}

/// Says whether [studyset] is private (ADR 0019) and what that means, as
/// the lock beside it opens it. Its privacy is changed in Edit alone (the
/// developer's review of 3 Nov 2026); from here, a top-level one that isn't
/// private is published ([PrivacyChoice.publish], for the caller to open the Publish
/// sheet), and a partly readable one is finished. A topic's privacy is its
/// tree's, which it only says.
Future<void> showStudysetPrivacy(
  BuildContext context,
  Studyset studyset, {
  required VoidCallback onPublish,
}) async {
  final l10n = AppLocalizations.of(context);
  final title = studyset.content.title;
  final topLevel = studyset.parentId == null;
  final choice = await showDialog<PrivacyChoice>(
    context: context,
    builder: (context) => AlertDialog(
      icon: Icon(
        studyset.isPrivate
            ? (studyset.isPartlyReadable
                  ? LucideIcons.shieldAlert
                  : LucideIcons.lock)
            : LucideIcons.lockOpen,
      ),
      title: Text(
        studyset.isPrivate
            ? l10n.studysetPrivacyPrivateTitle(title)
            : l10n.studysetPrivacyReadableTitle(title),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              [
                if (studyset.isPrivate)
                  l10n.studysetPrivacyPrivateBody
                else
                  l10n.studysetPrivacyReadableBody,
                if (studyset.isPrivate && studyset.isPartlyReadable)
                  l10n.studysetPrivacyPartlyBody,
                if (!topLevel) l10n.studysetPrivacyTopic,
              ].join('\n\n'),
            ),
            // The assistants it may go to, taken back here (ADR 0021,
            // D17).
            if (studyset.isPrivate) PrivateAgreements(studyset: studyset),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).closeButtonLabel),
        ),
        // A topic is published with its studyset alone (the developer's,
        // 17 Nov 2026).
        if (topLevel && !studyset.isPrivate)
          TextButton(
            onPressed: () => Navigator.of(context).pop(PrivacyChoice.publish),
            child: Text(l10n.studysetPrivacyPublish),
          ),
        if (topLevel && studyset.isPrivate && studyset.isPartlyReadable)
          TextButton(
            onPressed: () =>
                Navigator.of(context).pop(PrivacyChoice.makePrivate),
            child: Text(l10n.studysetPrivacyFinish),
          ),
      ],
    ),
  );
  if (!context.mounted) {
    return;
  }
  switch (choice) {
    case PrivacyChoice.publish:
      onPublish();
    case PrivacyChoice.makePrivate:
      await applyStudysetPrivacy(context, studyset, private: true);
    case null:
      break;
  }
}
