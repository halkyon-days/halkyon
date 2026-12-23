import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/sharing/widget/share_with_people.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Opens [studyset]'s Share sheet (Halkyon's ADR 0044, D29): the people it
/// is shared with first, or sharing it with people; then the community:
/// what the instance sees of it ([communityIcon], [communityLabel]), which
/// [openCommunity] explains and changes (privacy, publishing). [all] are the person's studysets.
/// [community], where given, builds the community's rows in that row's
/// place, from within the sheet, as for a topic, which is published with its
/// studyset alone (the developer's, 17 Nov 2026). [pointToDeleting] points
/// to the way out of a shared one, as its Delete does (27 Nov 2026).
Future<void> showStudysetShare(
  BuildContext context, {
  required Studyset studyset,
  required List<Studyset> all,
  required IconData communityIcon,
  required String communityLabel,
  required VoidCallback openCommunity,
  WidgetBuilder? community,
  bool pointToDeleting = false,
}) async {
  // Taken now: the studyset's screen, [context] among it, says it no longer
  // exists once the old one is deleted, before the sheet closes.
  final router = GoRouter.of(context);
  final shared = await showAdaptiveSheet<String>(
    context,
    builder: (sheet) => _ShareSheet(
      studyset: studyset,
      all: all,
      pointToDeleting: pointToDeleting,
      communityIcon: communityIcon,
      communityLabel: communityLabel,
      community: community,
      openCommunity: () {
        Navigator.of(sheet).pop();
        openCommunity();
      },
    ),
  );
  // Shared with people now: the studyset has new IDs (D14), and opens as
  // the top of its space (D23).
  if (shared != null) {
    router.go(RoutePaths.studyset(shared));
  }
}

class const _ShareSheet({
  required final Studyset studyset,
  required final List<Studyset> all,
  required final IconData communityIcon,
  required final String communityLabel,
  required final VoidCallback openCommunity,
  required final WidgetBuilder? community,
  required final bool pointToDeleting,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
    final top = studyset.isShared
        ? ancestorsOf(studyset.id, all).firstOrNull ?? studyset
        : studyset;
    return SheetScaffold(
      title: l10n.shareTitle(studyset.content.title),
      // What inviting or changing a member says shows on the sheet, not
      // behind its barrier (the developer's, 1 Dec 2026).
      hasSnackBars: true,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          heading(l10n.sharePeople),
          if (studyset.sharedIn case final space?) ...[
            if (top.id != studyset.id)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(l10n.sharePartOf(top.content.title)),
              ),
            BlocProvider(
              create: (context) {
                final person = PersonDependencies.of(context);
                // shown only where the instance shares (`ShareButton`)
                return SpaceMembersCubit(
                  person.sharedSpaces,
                  person.sharedKeys,
                  space,
                )..load();
              },
              child: SpaceMembers(
                title: top.content.title,
                pointToDeleting: pointToDeleting,
              ),
            ),
          ] else ...[
            Text(l10n.sharePeopleIntro),
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton.tonalIcon(
                onPressed: studyset.isLocked
                    ? null
                    : () async {
                        final shared = await shareWithPeople(
                          context,
                          studyset,
                        );
                        if (shared != null && context.mounted) {
                          Navigator.of(context).pop(shared);
                        }
                      },
                icon: const Icon(LucideIcons.userPlus, size: 18),
                label: Text(l10n.shareWithPeople),
              ),
            ),
          ],
          const SizedBox(height: 16),
          const Divider(height: 1),
          heading(l10n.shareCommunity),
          if (community case final community? when !studyset.isShared)
            community(context)
          else
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(communityIcon),
              title: Text(communityLabel),
              // Not for a shared studyset yet (D27).
              subtitle: studyset.isShared
                  ? Text(l10n.shareCommunityNotShared)
                  : null,
              enabled: !studyset.isShared,
              trailing: studyset.isShared
                  ? null
                  : const Icon(LucideIcons.chevronRight),
              onTap: studyset.isShared ? null : openCommunity,
            ),
        ],
      ),
    );
  }
}

/// Closes the Share sheet above [context] and returns to the library, on a
/// studyset the person left or deleted: it goes with the next sync, which
/// starts now.
void backToLibrary(BuildContext context) {
  final sync = PersonDependencies.of(context).sync;
  final router = GoRouter.of(context);
  Navigator.of(context).pop();
  router.go(RoutePaths.library);
  sync.syncNow();
}
