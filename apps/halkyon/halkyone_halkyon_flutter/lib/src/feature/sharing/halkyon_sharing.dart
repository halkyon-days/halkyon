import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_core/feature/feedback/model/feedback.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/data/course_share_start.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feedback/widget/feedback_threads.dart';
import 'package:halkyone_halkyon_flutter/src/feature/sharing/widget/share_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// halkyone_app's sharing screens for [person] in Halkyon (Myrmex's ADR
/// 0052, D14): what is shared is a studyset, the top of its space; opening
/// one goes to it, and leaving one or deleting it goes back to the Library.
Sharing halkyonSharing(PersonDependencies person) => Sharing(
  spaces: person.sharedSpaces,
  keys: person.sharedKeys,
  faces: person.spaceFaces,
  owners: person.spaceOwners,
  sync: person.sync,
  texts: (context) => HalkyonSharingTexts(AppLocalizations.of(context)),
  textsOfKind: (context, kind) => kind == CourseShareStart.spaceKind
      ? CourseSharingTexts(AppLocalizations.of(context))
      : HalkyonSharingTexts(AppLocalizations.of(context)),
  tops: () => _topsOf(person),
  open: (context, id) => unawaited(_openShared(context, person, id)),
  // Synced at once, so that a studyset or course left or deleted leaves the
  // lists with it.
  left: (context) {
    person.sync.syncNow();
    backToLibrary(context);
  },
  waiting: (
    count: (space) async => {
      for (final MapEntry(:key, :value) in _waitingIn(
        await person.feedback.threadsInSpace(space),
      ).entries)
        key: value.length,
    },
    label: (context, count) =>
        AppLocalizations.of(context).membersWaiting(count),
    open: (context, space, handle) async {
      final threads =
          _waitingIn(await person.feedback.threadsInSpace(space))[handle] ??
          const <FeedbackThread>[];
      if (!context.mounted || threads.isEmpty) {
        return;
      }
      // One draft opens as the studyset would look once accepted; anything
      // else, or several, as that member's list.
      if (threads case [
        FeedbackThread(kind: FeedbackKind.draft, :final studysetId?) &&
            final draft,
      ]) {
        await context.push(
          RoutePaths.draftReview(studysetId, draft.threadId),
        );
      } else {
        await showSpaceFeedback(
          context,
          studysetId: threads.first.studysetId!,
          title: threads.first.writer.name,
          writer: handle,
        );
      }
    },
  ),
);

/// What the person's shared spaces hold at their top: studysets, and courses
/// (ADR 0084, D15), told again as either changes.
Stream<Map<String, SharedItem>> _topsOf(PersonDependencies person) {
  final courses = person.courses;
  var studysetTops = const <String, SharedItem>{};
  var courseTops = const <String, SharedItem>{};
  final subscriptions = <StreamSubscription<void>>[];
  late final StreamController<Map<String, SharedItem>> tops;
  void tell() => tops.add({...studysetTops, ...courseTops});
  tops = StreamController(
    onListen: () => subscriptions.addAll([
      person.studysets.watchAll().listen((all) {
        studysetTops = sharedTopsOf(all);
        tell();
      }, onError: tops.addError),
      courses.watch().listen((all) {
        courseTops = {
          for (final course in all)
            if (course.shared)
              course.space: (id: course.id, title: course.content.title),
        };
        tell();
      }, onError: tops.addError),
    ]),
    onCancel: () async {
      for (final subscription in subscriptions) {
        await subscription.cancel();
      }
    },
  );
  return tops.stream;
}

/// Opens the shared item [id]: a course's screen, else a studyset's.
Future<void> _openShared(
  BuildContext context,
  PersonDependencies person,
  String id,
) async {
  final router = GoRouter.of(context);
  final courses = await person.courses.read();
  router.go(
    courses.any((course) => course.id == id)
        ? RoutePaths.course(id)
        : RoutePaths.studyset(id),
  );
}

/// The threads among [threads] waiting on the person, by their writer's
/// handle (Halkyon's ADR 0065, D17): open, for them to decide on, and not
/// their own.
Map<String, List<FeedbackThread>> _waitingIn(List<FeedbackThread> threads) {
  final waiting = <String, List<FeedbackThread>>{};
  for (final thread in threads) {
    if (thread.status == FeedbackStatus.open && thread.forMe && !thread.mine) {
      (waiting[thread.writer.handle] ??= []).add(thread);
    }
  }
  return waiting;
}

/// halkyone_app's [SharingScope] over [child] with [halkyonSharing] for the
/// person above, built once.
class const HalkyonSharingScope({required final Widget child, super.key})
    extends StatefulWidget {
  @override
  State<HalkyonSharingScope> createState() => _HalkyonSharingScopeState();
}

class _HalkyonSharingScopeState() extends State<HalkyonSharingScope> {
  late final Sharing _sharing = halkyonSharing(PersonDependencies.of(context));

  @override
  Widget build(BuildContext context) =>
      SharingScope(sharing: _sharing, child: widget.child);
}

/// The studyset at the top of each shared space among [all], by space: the
/// one whose parent isn't in it (Halkyon's ADR 0044, D23); a space none of
/// whose studysets has arrived yet left out.
Map<String, SharedItem> sharedTopsOf(List<Studyset> all) {
  final inSpace = <String, Set<String>>{};
  for (final studyset in all) {
    if (studyset.sharedIn case final space?) {
      (inSpace[space] ??= {}).add(studyset.id);
    }
  }
  final tops = <String, SharedItem>{};
  for (final studyset in all) {
    if (studyset.sharedIn case final space?
        when !inSpace[space]!.contains(studyset.parentId)) {
      tops.putIfAbsent(
        space,
        () => (id: studyset.id, title: studyset.content.title),
      );
    }
  }
  return tops;
}

/// Halkyon's sentences of the sharing screens, naming studysets and the
/// Library.
class HalkyonSharingTexts(final AppLocalizations _l10n)
    implements SharingTexts {
  @override
  String invites(String inviter) => _l10n.joinInvites(inviter);

  @override
  String invitesAgent(String inviter, String agent) =>
      _l10n.inboxInvitesAgent(inviter, agent);

  @override
  String get arriving => _l10n.inboxSharedArriving;

  @override
  String get asEditor => _l10n.joinAsEditor;

  @override
  String get asViewer => _l10n.joinAsViewer;

  @override
  String get joined => _l10n.joinDone;

  @override
  String get roleEditorHint => _l10n.shareRoleEditorHint;

  @override
  String get roleViewerHint => _l10n.shareRoleViewerHint;

  @override
  String get leaveBody => _l10n.shareLeaveBody;

  @override
  String get deleteBody => _l10n.shareDeleteBody;

  @override
  String get refusedUnavailable => _l10n.shareRefusedUnavailable;
}

/// Halkyon's sentences of the sharing screens for a course.
class CourseSharingTexts(final AppLocalizations _l10n) implements SharingTexts {
  @override
  String invites(String inviter) => _l10n.courseJoinInvites(inviter);

  @override
  String invitesAgent(String inviter, String agent) =>
      _l10n.courseInvitesAgent(inviter, agent);

  @override
  String get arriving => _l10n.courseSharedArriving;

  @override
  String get asEditor => _l10n.courseAsEditor;

  @override
  String get asViewer => _l10n.courseAsViewer;

  @override
  String get joined => _l10n.courseJoinDone;

  @override
  String get roleEditorHint => _l10n.courseRoleEditorHint;

  @override
  String get roleViewerHint => _l10n.courseRoleViewerHint;

  @override
  String get leaveBody => _l10n.courseLeaveBody;

  @override
  String get deleteBody => _l10n.courseDeleteBody;

  @override
  String get refusedUnavailable => _l10n.shareRefusedUnavailable;
}
