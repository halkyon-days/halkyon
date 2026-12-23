import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_paths.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/stored_project.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/bloc/project_sharing_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/data/project_sharing.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The key of the Share sheet's button sharing a project with people.
const shareWithPeopleKey = ValueKey('share-with-people');

/// Opens [project]'s Share sheet (ADR 0052, D14), as Halkyon's: the people
/// it is shared with, halkyone_app's members list, the top's for a
/// sub-project; or sharing it with people. [all] are the person's projects.
/// Shared now, the project has new IDs and opens as the top of its space.
Future<void> showProjectShare(
  BuildContext context, {
  required StoredProject project,
  required List<StoredProject> all,
}) async {
  // Taken now: the project's screen, [context] among it, may say it no
  // longer exists once the old one is deleted, before the sheet closes.
  final router = GoRouter.of(context);
  final shared = await showAdaptiveSheet<String>(
    context,
    builder: (sheet) => _ShareSheet(project: project, all: all),
  );
  if (shared != null) {
    router.go(MyrmexPaths.project(shared));
  }
}

class const _ShareSheet({
  required final StoredProject project,
  required final List<StoredProject> all,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = project.content!.name;
    return SheetScaffold(
      title: l10n.shareTitle(name),
      // What inviting or changing a member says shows on the sheet, not
      // behind its barrier (the developer's, 1 Dec 2026).
      hasSnackBars: true,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (project.sharedIn case final space?) ...[
            if (_topOf(space) case final top? when top.id != project.id)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(l10n.sharePartOf(top.content!.name)),
              ),
            BlocProvider(
              create: (context) {
                final sharing = Sharing.of(context);
                return SpaceMembersCubit(
                  sharing.spaces,
                  sharing.keys,
                  space,
                )..load();
              },
              child: SpaceMembers(
                title: _topOf(space)?.content?.name ?? name,
              ),
            ),
          ] else ...[
            Text(l10n.sharePeopleIntro),
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FilledButton.tonalIcon(
                key: shareWithPeopleKey,
                onPressed: () async {
                  final shared = await _shareWithPeople(context, project);
                  if (shared != null && context.mounted) {
                    Navigator.of(context).pop(shared);
                  }
                },
                icon: const Icon(LucideIcons.userPlus, size: 18),
                label: Text(l10n.shareWithPeople),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// The project at the top of [space]: the one whose parent is outside it.
  StoredProject? _topOf(String space) {
    final inSpace = {
      for (final project in all)
        if (project.sharedIn == space) project.id,
    };
    return all
        .where(
          (project) =>
              project.sharedIn == space &&
              !inSpace.contains(project.content?.parentId),
        )
        .firstOrNull;
  }
}

/// Shares [project] with people (ADR 0052, D17): says what it does, then,
/// confirmed, moves it into a space of its own. Completes with the shared
/// project's ID, or null where it wasn't shared, the project as it was.
Future<String?> _shareWithPeople(
  BuildContext context,
  StoredProject project,
) async {
  final ended = await showAdaptiveSheet<ProjectSharingState>(
    context,
    // Swiping away would leave it half moved, without asking.
    swipeable: false,
    builder: (context) => BlocProvider(
      create: (context) => ProjectSharingCubit(
        PersonScope.of<MyrmexPerson>(context).projectSharing!.share,
        project.id,
      ),
      child: _Sharing(name: project.content!.name),
    ),
  );
  return switch (ended) {
    ProjectSharingStateDone(:final projectId) => projectId,
    _ => null,
  };
}

class const _Sharing({required final String name}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<ProjectSharingCubit, ProjectSharingState>(
      listenWhen: (previous, current) => current is ProjectSharingStateDone,
      listener: (context, state) => Navigator.of(context).pop(state),
      builder: (context, state) {
        final running = state is ProjectSharingStateRunning;
        return SheetScaffold(
          title: l10n.shareWithPeopleTitle(name),
          // Closing would leave it half moved.
          busy: running,
          footer: switch (state) {
            ProjectSharingStateAsking() => FilledButton(
              onPressed: () => context.read<ProjectSharingCubit>().confirm(),
              child: Text(l10n.shareWithPeopleConfirm),
            ),
            ProjectSharingStateRunning() => FilledButton(
              onPressed: null,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const ButtonLoadingIndicator(),
                  const SizedBox(width: 8),
                  Text(l10n.shareSharing),
                ],
              ),
            ),
            _ => null,
          },
          body: Text(switch (state) {
            ProjectSharingStateFailed(:final reason) => switch (reason) {
              ProjectSharingRefusal.inbox => l10n.shareRefusedInbox,
              ProjectSharingRefusal.keysMissing => l10n.shareRefusedKeys,
              ProjectSharingRefusal.fileMissing => l10n.shareRefusedFileMissing,
              ProjectSharingRefusal.notReached => l10n.shareRefusedUnreached,
              null => l10n.shareFailed,
            },
            _ => l10n.shareWithPeopleBody,
          }),
        );
      },
    );
  }
}
