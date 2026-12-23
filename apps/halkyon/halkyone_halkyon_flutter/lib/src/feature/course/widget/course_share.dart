import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart'
    show HalkyonAppLocalizations, SpaceMembers, SpaceMembersCubit, SpaceRole;
import 'package:halkyone_halkyon_core/feature/course/model/course.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/bloc/course_share_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/data/course_share_start.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/data/course_studyset_offer.dart';
import 'package:halkyone_halkyon_flutter/src/feature/sharing/data/studyset_sharing.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Shares [course] (ADR 0079, A5; ADR 0084, D15). One of the person's own is
/// moved into a shared space first, once they confirm, and opens there. For a
/// shared one, its space's members, as a studyset's; once they close, the
/// offer to invite its members into the studysets of its steps that the person
/// owns, where any are missing there.
Future<void> shareCourse(BuildContext context, Course course) async {
  final person = PersonDependencies.of(context);
  if (!course.shared) {
    return await _startSharing(context, course);
  }
  await showAdaptiveSheet<void>(
    context,
    builder: (context) => _MembersSheet(course),
  );
  final offers = SharedCourseStudysetOffers(
    person.sharedSpaces,
    person.studysets.all,
  );
  if (!context.mounted) {
    return;
  }
  final CourseStudysetOffer? offer;
  try {
    offer = await offers.of(course);
  } on Object catch (error, st) {
    // nothing to offer while it can't be worked out; sharing went through
    log(
      'Working out what to offer failed',
      name: 'Course',
      error: error,
      stackTrace: st,
    );
    return;
  }
  if (offer == null || !context.mounted) {
    return;
  }
  final chosen = await showAdaptiveSheet<Set<String>>(
    context,
    builder: (context) => _OfferSheet(offer: offer!),
  );
  if (chosen == null || chosen.isEmpty || !context.mounted) {
    return;
  }
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  try {
    await offers.invite(offer, chosen);
    messenger.showSnackBar(SnackBar(content: Text(l10n.courseOfferSent)));
  } on Object catch (error, st) {
    log(
      'Inviting into the studysets failed',
      name: 'Course',
      error: error,
      stackTrace: st,
    );
    messenger.showSnackBar(SnackBar(content: Text(l10n.courseOfferFailed)));
  }
}

/// Moves [course] into a shared space, asked first, and opens it there.
Future<void> _startSharing(BuildContext context, Course course) async {
  // Taken now: a course's screen, [context] among it, says it no longer exists
  // once it moved, before the sheet closes.
  final router = GoRouter.of(context);
  final person = PersonDependencies.of(context);
  final shared = await showAdaptiveSheet<String>(
    context,
    // Swiping away would leave it half moved, without asking.
    swipeable: false,
    builder: (context) => BlocProvider(
      create: (context) => CourseShareCubit(
        CourseShareStart(
          person.sharedSpaces,
          person.spaceSetup,
          person.courses,
        ),
        course.id,
      ),
      child: _StartSheet(title: course.content.title),
    ),
  );
  if (shared != null) {
    router.go(RoutePaths.course(shared));
  }
}

class const _StartSheet({required final String title}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<CourseShareCubit, CourseShareState>(
      listener: (context, state) {
        if (state case CourseShareStateDone(:final courseId)) {
          Navigator.of(context).pop(courseId);
        }
      },
      builder: (context, state) {
        final running =
            state is CourseShareStateRunning || state is CourseShareStateDone;
        return SheetScaffold(
          title: l10n.courseShareTitle(title),
          // Closing would leave it half moved.
          busy: running,
          footer: state is CourseShareStateFailed
              ? null
              : FilledButton(
                  onPressed: running
                      ? null
                      : () => context.read<CourseShareCubit>().confirm(),
                  child: running
                      ? const ButtonLoadingIndicator()
                      : Text(l10n.courseShare),
                ),
          body: Text(switch (state) {
            CourseShareStateFailed(:final reason) => switch (reason) {
              SharingRefusal.keysMissing => l10n.shareRefusedKeys,
              SharingRefusal.notReached => l10n.shareRefusedUnreached,
              // a course has no publication
              SharingRefusal.published || null => l10n.courseShareFailed,
            },
            _ => l10n.courseShareBody,
          }),
        );
      },
    );
  }
}

/// A shared course's members.
class const _MembersSheet(final Course course) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SheetScaffold(
    title: AppLocalizations.of(context).shareTitle(course.content.title),
    hasSnackBars: true,
    body: BlocProvider(
      create: (context) {
        final person = PersonDependencies.of(context);
        return SpaceMembersCubit(
          person.sharedSpaces,
          person.sharedKeys,
          course.space,
          kind: CourseShareStart.spaceKind,
        )..load();
      },
      child: SpaceMembers(
        title: course.content.title,
      ),
    ),
  );
}

/// The offer: the person's studysets, each ticked at first, and the people
/// with their roles; completes with the studysets' spaces chosen.
class const _OfferSheet({required final CourseStudysetOffer offer})
    extends StatefulWidget {
  @override
  State<_OfferSheet> createState() => _OfferSheetState();
}

class _OfferSheetState() extends State<_OfferSheet> {
  late final _chosen = {
    for (final studyset in widget.offer.studysets) studyset.space,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final words = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    final offer = widget.offer;
    final canInvite = _chosen.isNotEmpty && offer.invitable.isNotEmpty;
    return SheetScaffold(
      title: l10n.courseOfferTitle,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.courseOfferBody, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
          Text(l10n.courseOfferStudysets, style: theme.textTheme.titleSmall),
          for (final studyset in offer.studysets)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _chosen.contains(studyset.space),
              onChanged: (on) => setState(
                () => on ?? false
                    ? _chosen.add(studyset.space)
                    : _chosen.remove(studyset.space),
              ),
              title: Text(
                studyset.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          const SizedBox(height: 16),
          Text(l10n.courseOfferPeople, style: theme.textTheme.titleSmall),
          for (final person in offer.people)
            ListTile(
              contentPadding: EdgeInsets.zero,
              enabled: person.handle != null,
              title: Text(
                person.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: person.handle == null
                  ? Text(l10n.courseOfferNoHandle)
                  : null,
              trailing: Text(switch (person.role) {
                SpaceRole.owner => words.shareRoleOwner,
                SpaceRole.editor => words.shareRoleEditor,
                SpaceRole.viewer => words.shareRoleViewer,
              }),
            ),
        ],
      ),
      footer: FilledButton(
        onPressed: canInvite
            ? () => Navigator.of(context).pop({..._chosen})
            : null,
        child: Text(l10n.courseOfferInvite),
      ),
    );
  }
}
