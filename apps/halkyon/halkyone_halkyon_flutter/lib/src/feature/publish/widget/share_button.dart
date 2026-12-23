import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/bloc/publish_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/widget/publish_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/sharing/widget/share_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_actions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_privacy.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Share, in a studyset's action row beside Study and Add material: its
/// icon says what the instance sees of the studyset, as the library's cards
/// do ([visibilityIcon]), and opens its Share sheet ([openVisibility]). Only an icon below medium windows, so the row fits a
/// phone's app bar.
class const ShareButton({
  required final Studyset studyset,
  required final List<Studyset> all,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    // Keyed by the studyset, so another one's screen reads its own.
    key: ValueKey(studyset.id),
    create: (context) => _publishBloc(context, studyset.id),
    child: BlocBuilder<PublishBloc, PublishState>(
      buildWhen: (before, now) => _published(before) != _published(now),
      builder: (context, state) => _Button(
        studyset: studyset,
        all: all,
        published: _published(state),
      ),
    ),
  );

  /// Whether the studyset is out on Explore: published, not withdrawn.
  static bool _published(PublishState state) =>
      state is PublishStateReady &&
      state.publication != null &&
      !state.publication!.withdrawn;
}

/// What a studyset's marker shows (decided 21 Oct 2026): a lock while it
/// is private (end-to-end encrypted, ADR 0019), published before or not,
/// and a shield with a warning while something in it is still readable or
/// unsealed (the reading of 22 Oct); else a globe once it is published, an
/// open lock while the instance can read it and it isn't. People for a
/// shared studyset, always sealed (Halkyon's ADR 0044, D21, D31).
IconData visibilityIcon(Studyset studyset, {required bool published}) =>
    studyset.isShared
    ? LucideIcons.users
    : studyset.isPrivate
    ? (studyset.isPartlyReadable ? LucideIcons.shieldAlert : LucideIcons.lock)
    : published
    ? LucideIcons.globe
    : LucideIcons.lockOpen;

/// What a studyset's marker says of it, as [visibilityIcon] shows it.
String visibilityLabel(
  AppLocalizations l10n,
  Studyset studyset, {
  required bool published,
}) => studyset.isShared
    ? l10n.studysetVisibilityShared
    : studyset.isPrivate
    ? (studyset.isPartlyReadable
          ? l10n.studysetVisibilityPartly
          : l10n.studysetVisibilityPrivate)
    : published
    ? l10n.studysetVisibilityPublic
    : l10n.studysetVisibilityReadable;

/// Opens [studyset]'s Share sheet (Halkyon's ADR 0044, D29): the people it
/// is shared with, then the community, whose row says what the instance
/// sees of it and opens what explains and changes that: the Publish sheet
/// once it is [published]; else the privacy dialog, which makes it private
/// or not and, while it isn't private, leads to publishing it
/// ([openPublish], the Publish sheet). [all] are the person's studysets.
///
/// A topic is published with its studyset alone (the developer's, 17 Nov
/// 2026): its community rows say whether that one is published and open
/// its sharing, offer to move the topic to the top level, and, while the
/// topic is still [published] on its own from before, open its Publish
/// sheet to take it off Explore. [pointToDeleting] points to the way out of
/// a shared studyset, as its Delete does.
Future<void> openVisibility(
  BuildContext context, {
  required Studyset studyset,
  required List<Studyset> all,
  required bool published,
  required VoidCallback openPublish,
  bool pointToDeleting = false,
}) => showStudysetShare(
  context,
  studyset: studyset,
  all: all,
  pointToDeleting: pointToDeleting,
  community: switch (ancestorsOf(studyset.id, all).firstOrNull) {
    final top? => (sheet) => _TopicCommunity(
      studyset: studyset,
      top: top,
      published: published,
      onOpenTop: (topPublished) {
        Navigator.of(sheet).pop();
        unawaited(
          openVisibility(
            context,
            studyset: top,
            all: all,
            published: topPublished,
            openPublish: () => showShareSheet(context, studyset: top, all: all),
          ),
        );
      },
      onOpenOwn: () {
        Navigator.of(sheet).pop();
        openPublish();
      },
      onMove: () {
        Navigator.of(sheet).pop();
        unawaited(moveToTopLevel(context, studyset, all));
      },
    ),
    null => null,
  },
  communityIcon: studyset.isShared
      ? LucideIcons.globe
      : visibilityIcon(studyset, published: published),
  communityLabel: studyset.isShared
      ? AppLocalizations.of(context).shareCommunity
      : visibilityLabel(
          AppLocalizations.of(context),
          studyset,
          published: published,
        ),
  openCommunity: () {
    if (published && !studyset.isPrivate) {
      openPublish();
    } else {
      unawaited(
        showStudysetPrivacy(context, studyset, onPublish: openPublish),
      );
    }
  },
);

/// Opens the Publish sheet of [studyset] where no Share button is, as from
/// a card in the library: with a [PublishBloc] of its own while it is open.
Future<void> showShareSheet(
  BuildContext context, {
  required Studyset studyset,
  required List<Studyset> all,
}) async {
  final bloc = _publishBloc(context, studyset.id);
  try {
    await showPublishSheet(context, studyset: studyset, all: all, bloc: bloc);
  } finally {
    await bloc.close();
  }
}

/// Publishing [studysetId], started.
PublishBloc _publishBloc(BuildContext context, String studysetId) {
  final person = PersonDependencies.of(context);
  final sync = context.read<SyncStatusBloc>();
  return PublishBloc(
    person.publishing,
    Dependencies.of(context).profiles,
    person.cards,
    person.notes,
    person.paths,
    person.pdfSources,
    studysetId: studysetId,
    sync: () => syncAndWait(sync),
  )..add(const PublishEventStarted());
}

class const _Button({
  required final Studyset studyset,
  required final List<Studyset> all,
  required final bool published,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final icon = visibilityIcon(studyset, published: published);
    Future<void> open() => openVisibility(
      context,
      studyset: studyset,
      all: all,
      published: published,
      openPublish: () =>
          showPublishSheet(context, studyset: studyset, all: all),
    );
    // The members, opening the same sheet (Halkyon's ADR 0049, D5), in the
    // Share button's place once anyone but the person is in it, as Vaia's
    // header has it (the developer's, 27 Nov 2026).
    if (studyset.sharedIn case final space?) {
      return MemberFaces(
        space: space,
        onTap: () {
          tick();
          return open();
        },
        alone: (tapped) => _button(context, l10n, icon, tapped),
      );
    }
    return _button(context, l10n, icon, open);
  }

  Widget _button(
    BuildContext context,
    AppLocalizations l10n,
    IconData icon,
    Future<void> Function() open,
  ) {
    if (!context.windowSize.isAtLeastMedium) {
      return IconButton(
        tooltip: published
            ? l10n.studysetSharePublished
            : studyset.isPrivate
            ? l10n.studysetSharePrivate
            : l10n.studysetShareReadable,
        icon: Icon(icon),
        onPressed: ticked(open),
      );
    }
    return OutlinedButton.icon(
      onPressed: ticked(open),
      icon: Icon(icon, size: 18),
      label: Text(l10n.studysetShare),
      // As tall as Study and Add material beside it.
      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
    );
  }
}

/// The community rows of a topic's Share sheet (the developer's, 17 Nov
/// 2026): a topic is published with its [top] studyset alone, so the first
/// says whether that one is out on Explore, as the device knows and then as
/// the instance says, and opens its sharing ([onOpenTop], with whether it
/// is published); the topic [published] on its own from before opens its
/// Publish sheet to take it off Explore ([onOpenOwn]); and moving it to the
/// top level ([onMove]) makes it a studyset of its own, which can be
/// published. Neither for a locked topic, which moves nowhere.
class const _TopicCommunity({
  required final Studyset studyset,
  required final Studyset top,
  required final bool published,
  required final ValueChanged<bool> onOpenTop,
  required final VoidCallback onOpenOwn,
  required final VoidCallback onMove,
}) extends StatefulWidget {
  @override
  State<_TopicCommunity> createState() => _TopicCommunityState();
}

class _TopicCommunityState() extends State<_TopicCommunity> {
  /// The person's studysets out on Explore, by id.
  var _published = const <String>{};

  StreamSubscription<Set<String>>? _subscription;

  @override
  void initState() {
    super.initState();
    final publishing = PersonDependencies.of(context).publishing;
    _subscription = publishing.watchPublished().listen((published) {
      if (mounted) {
        setState(() => _published = published);
      }
    });
    unawaited(_refresh(publishing.refreshPublished));
  }

  /// Asks the instance; what the device knew stands when it can't be
  /// reached.
  Future<void> _refresh(Future<void> Function() refresh) async {
    try {
      await refresh();
    } on Object catch (error) {
      log('Asking what is published failed', name: 'Publish', error: error);
    }
  }

  @override
  void dispose() {
    // Not awaited: a finished subscription's cancel never completes under
    // a widget test's fake clock.
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final top = widget.top;
    final topPublished = _published.contains(top.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            top.isShared
                ? LucideIcons.globe
                : visibilityIcon(top, published: topPublished),
          ),
          title: CutText(
            topPublished
                ? l10n.shareTopicPublished(top.content.title)
                : l10n.shareTopicUnpublished(top.content.title),
            maxLines: 2,
          ),
          subtitle: Text(l10n.shareTopicHint),
          trailing: const Icon(LucideIcons.chevronRight),
          onTap: () => widget.onOpenTop(topPublished),
        ),
        if (widget.published)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(LucideIcons.eyeOff),
            title: Text(l10n.shareTopicOwnPublication),
            subtitle: Text(l10n.shareTopicOwnPublicationHint),
            trailing: const Icon(LucideIcons.chevronRight),
            onTap: widget.onOpenOwn,
          ),
        if (!widget.studyset.isLocked)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(LucideIcons.arrowUpToLine),
            title: Text(l10n.shareMoveToTopLevel),
            subtitle: Text(l10n.shareMoveToTopLevelHint),
            onTap: widget.onMove,
          ),
      ],
    );
  }
}
