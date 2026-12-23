import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/src/sharing/bloc/invitations_cubit.dart';
import 'package:halkyone_app/src/sharing/bloc/new_shares_cubit.dart';
import 'package:halkyone_app/src/sharing/bloc/space_owners_cubit.dart';
import 'package:halkyone_app/src/sharing/data/space_faces.dart';
import 'package:halkyone_app/src/sharing/data/space_owners.dart';
import 'package:halkyone_app/src/sync/sync_service.dart';
import 'package:halkyone_content/halkyone_content.dart';

/// What is shared in a space as an app's Inbox names it: the item at the
/// top of the space (Halkyon's studyset, Myrmex's project) and its title.
typedef SharedItem = ({String id, String title});

/// The sentences of the sharing screens that name what an app shares, or
/// its own screens (Myrmex's ADR 0052, D14): each app's in its own words,
/// from its own texts, as a noun put into halkyone_app's sentences would
/// come out wrong in German.
abstract interface class SharingTexts() {
  /// "{inviter} wants to share a studyset with you".
  String invites(String inviter);

  /// "{inviter} wants to share a studyset with your agent @{agent}".
  String invitesAgent(String inviter, String agent);

  /// An item shared with the person whose rows haven't arrived yet.
  String get arriving;

  /// What joining as an Editor lets them do.
  String get asEditor;

  /// What joining as a Viewer lets them do.
  String get asViewer;

  /// Joined: where the item arrives, and when.
  String get joined;

  /// An Editor's role, in a word or two of what they do.
  String get roleEditorHint;

  /// A Viewer's role, in a word or two of what they do.
  String get roleViewerHint;

  /// What leaving takes from the person.
  String get leaveBody;

  /// What deleting for everyone takes from every member.
  String get deleteBody;

  /// The instance shares none of the app's items.
  String get refusedUnavailable;
}

/// What members of a space wait on the person for, where an app has such
/// (Halkyon's suggestions and reports, its ADR 0065, D17): a red dot on
/// each one's face in the item's header and in the Share sheet, where a
/// button at their row's end says how many and opens them.
typedef MembersWaiting = ({
  /// How many things each member of `space` waits on the person for, by
  /// their handle; those waiting for nothing left out.
  Future<Map<String, int>> Function(String space) count,

  /// How many there are, in the app's words: "2 suggestions".
  String Function(BuildContext context, int count) label,

  /// Opens what the member with `handle` waits on the person for in
  /// `space`; their counts are read again once it is done.
  Future<void> Function(BuildContext context, String space, String handle) open,
});

/// What a person's sharing screens work with (Myrmex's ADR 0052, D14):
/// the module's shared spaces, their keys, members' faces and whose spaces
/// are whose kept on the device, the sync, and what is the app's own: its
/// words, the items at the top of the spaces, opening one, and where the
/// person goes once they left a space or deleted it. Each app builds one
/// per person and puts it above its screens with a [SharingScope].
class Sharing({
  required final SharedSpaceGateway spaces,
  required final SharedKeys keys,
  required final SpaceFaces faces,
  required final SpaceOwners owners,
  required final SyncService sync,

  /// The app's sentences, in the language [BuildContext] shows.
  required final SharingTexts Function(BuildContext context) texts,

  /// Its sentences for a space holding `kind`, where the app shares more than
  /// one kind; [texts] for every kind where left out.
  final SharingTexts Function(BuildContext context, String kind)? textsOfKind,

  /// The item at the top of each space, by space, as the device holds
  /// them; one not arrived yet left out.
  required final Stream<Map<String, SharedItem>> Function() tops,

  /// Opens the item `id`.
  required final void Function(BuildContext context, String id) open,

  /// Takes the person away from a space's screen, as they left it or
  /// deleted it; its rows go with the next sync, which starts too.
  required final void Function(BuildContext context) left,

  /// What members wait on the person for; null where the app has nothing
  /// such.
  final MembersWaiting? waiting,
}) {
  /// The app's sentences for a space holding [kind], in the language [context]
  /// shows; null for the kind every app has first.
  SharingTexts textsFor(BuildContext context, String? kind) =>
      switch ((textsOfKind, kind)) {
        (final of?, final kind?) => of(context, kind),
        _ => texts(context),
      };

  /// The [Sharing] above [context], read without depending on it, as it
  /// stays the same for a person: so a cubit's `create` reads it too.
  static Sharing of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_SharingInherited>()!.sharing;
}

/// Puts [sharing] above [child] for the sharing screens, with what follows
/// the person's spaces for all of them: the spaces new to them
/// ([NewSharesCubit]), the invitations waiting ([InvitationsCubit]) and
/// whose spaces are whose ([SpaceOwnersCubit]), each read at once.
class const SharingScope({
  required final Sharing sharing,
  required final Widget child,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => _SharingInherited(
    sharing: sharing,
    child: MultiBlocProvider(
      providers: [
        // Whose shared spaces are whose (16 Nov 2026), from the same
        // reading as the spaces new to the person.
        BlocProvider(create: (context) => SpaceOwnersCubit(sharing.owners)),
        // The spaces shared with the person, new to them (Halkyon's ADR
        // 0044, D40): the Inbox, the badge, an app's own marks.
        BlocProvider(
          create: (context) {
            final owners = context.read<SpaceOwnersCubit>();
            return NewSharesCubit(
              sharing.spaces,
              sharing.sync.merges,
              onRead: (spaces) => unawaited(owners.took(spaces)),
            )..refresh();
          },
        ),
        // The invitations waiting for Join or Decline (Halkyon's ADR
        // 0049): the Inbox, the badge.
        BlocProvider(
          create: (context) =>
              InvitationsCubit(sharing.spaces, sharing.sync.synced)..refresh(),
        ),
      ],
      child: child,
    ),
  );
}

class const _SharingInherited({
  required final Sharing sharing,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_SharingInherited oldWidget) =>
      sharing != oldWidget.sharing;
}
