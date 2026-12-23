import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_paths.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_view.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/stored_project.dart';
import 'package:halkyone_myrmex_flutter/src/feature/report/model/productivity.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';
import 'package:material_ui/material_ui.dart';

/// halkyone_app's sharing screens for [person] in Myrmex (ADR 0052, D14):
/// what is shared is a project, the top of its space; opening one goes to
/// it, and leaving one or deleting it goes back to Browse. None where the
/// instance doesn't share ([MyrmexPerson.sharesProjects]).
Sharing? myrmexSharing(MyrmexPerson person) =>
    switch ((person.sharedSpaces, person.sharedKeys)) {
      (final spaces?, final keys?) when person.sharesProjects => _sharing(
        person,
        spaces,
        keys,
      ),
      _ => null,
    };

Sharing _sharing(
  MyrmexPerson person,
  SharedSpaceGateway spaces,
  SharedKeys keys,
) => Sharing(
  spaces: spaces,
  keys: keys,
  faces: person.spaceFaces,
  owners: person.spaceOwners,
  sync: person.sync,
  texts: (context) => MyrmexSharingTexts(AppLocalizations.of(context)),
  tops: () async* {
    yield sharedTopsOf(await person.projects.all());
    await for (final _ in person.projects.changes) {
      yield sharedTopsOf(await person.projects.all());
    }
  },
  open: (context, id) => GoRouter.of(context).go(MyrmexPaths.project(id)),
  left: (context) {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.go(MyrmexPaths.browse);
    person.sync.syncNow();
  },
);

/// halkyone_app's [SharingScope] over [child] with [myrmexSharing] for the
/// person above, built once; [child] alone where the instance doesn't share.
class const MyrmexSharingScope({required final Widget child, super.key})
    extends StatefulWidget {
  @override
  State<MyrmexSharingScope> createState() => _MyrmexSharingScopeState();
}

class _MyrmexSharingScopeState() extends State<MyrmexSharingScope> {
  late final Sharing? _sharing = myrmexSharing(
    PersonScope.of<MyrmexPerson>(context),
  );

  @override
  Widget build(BuildContext context) => switch (_sharing) {
    final sharing? => SharingScope(sharing: sharing, child: widget.child),
    null => widget.child,
  };
}

/// The project at the top of each shared space among [all], by space: the
/// one whose parent isn't in it (ADR 0052, D4); a space none of whose
/// projects has arrived or opens yet left out.
Map<String, SharedItem> sharedTopsOf(List<StoredProject> all) {
  final inSpace = <String, Set<String>>{};
  for (final project in all) {
    if (project.sharedIn case final space?) {
      (inSpace[space] ??= {}).add(project.id);
    }
  }
  return {
    for (final project in all)
      if ((project.sharedIn, project.content)
          case (
            final space?,
            final content?,
          )
          when !inSpace[space]!.contains(content.parentId))
        space: (id: project.id, title: content.name),
  };
}

/// Myrmex's sentences of the sharing screens, naming projects and Browse.
class MyrmexSharingTexts(final AppLocalizations _l10n) implements SharingTexts {
  @override
  String invites(String inviter) => _l10n.sharingInvites(inviter);

  @override
  String invitesAgent(String inviter, String agent) =>
      _l10n.sharingInvitesAgent(inviter, agent);

  @override
  String get arriving => _l10n.sharingArriving;

  @override
  String get asEditor => _l10n.sharingAsEditor;

  @override
  String get asViewer => _l10n.sharingAsViewer;

  @override
  String get joined => _l10n.sharingJoined;

  @override
  String get roleEditorHint => _l10n.sharingRoleEditorHint;

  @override
  String get roleViewerHint => _l10n.sharingRoleViewerHint;

  @override
  String get leaveBody => _l10n.sharingLeaveBody;

  @override
  String get deleteBody => _l10n.sharingDeleteBody;

  @override
  String get refusedUnavailable => _l10n.sharingRefusedUnavailable;
}

/// The person's membership in [space], as the device keeps its members
/// (ADR 0052, D7); none where it wasn't read yet.
String? meIn(BuildContext context, String space) =>
    PersonScope.of<MyrmexPerson>(context).spaceFaces
        .of(space)
        .where((face) => face.you)
        .firstOrNull
        ?.member;

/// Whether a task done by a member counts as the person's own (D8): every
/// one of their own projects', and of a shared one's those done by their
/// membership alone, nobody's where it wasn't read yet.
CountsAsOwn countsAsOwn(BuildContext context, MyrmexState state) {
  final mine = <String, String?>{};
  return (task, by) {
    final space = state.projectOf(task.content.projectId)?.sharedIn;
    if (space == null) {
      return true;
    }
    final me = mine.putIfAbsent(space, () => meIn(context, space));
    return me != null && by == me;
  };
}

/// Whose a task is to the person (ADR 0052, D9): a task of their own
/// project theirs, of a shared one by its assignee and their membership,
/// as the device keeps the members.
WhoseOf whoseOf(BuildContext context, MyrmexState state) {
  final mine = <String, String?>{};
  return (content) {
    final space = state.projectOf(content.projectId)?.sharedIn;
    return whoseIn(
      content,
      me: space == null
          ? null
          : (member: mine.putIfAbsent(space, () => meIn(context, space))),
    );
  };
}

/// [tasks] whose Today or Upcoming keep, by [assignees], else the person's
/// and nobody's (D9).
List<OpenTask> assignedFor(
  BuildContext context,
  MyrmexState state,
  Iterable<OpenTask> tasks,
  AssigneeFilter? assignees,
) {
  final whose = whoseOf(context, state);
  final keeps = assignees ?? AssigneeFilter.meAndUnassigned;
  return [
    for (final task in tasks)
      if (keeps.keeps(whose(task.content))) task,
  ];
}
