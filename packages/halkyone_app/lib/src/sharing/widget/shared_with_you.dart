import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/sharing/bloc/invitations_cubit.dart';
import 'package:halkyone_app/src/sharing/bloc/new_shares_cubit.dart';
import 'package:halkyone_app/src/sharing/sharing.dart';
import 'package:halkyone_content/halkyone_content.dart';
import 'package:material_ui/material_ui.dart';

/// The Inbox's invitations waiting for the person (Halkyon's ADR 0049),
/// from the [InvitationsCubit] above, each joined or declined; then the
/// items shared with them that are new to them (ADR 0044, D40), from
/// the [NewSharesCubit] above: "@alice shared Japanese with you", each
/// opened (which marks it seen) or left; one whose rows haven't arrived
/// yet says it is on its way. Nothing while there is neither.
class const SharedWithYou({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final invitations =
        context.watch<InvitationsCubit?>()?.state ?? const <SpaceInvitation>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (invitations.isNotEmpty) ...[
          Text(
            HalkyonAppLocalizations.of(context).inboxInvitations,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 4),
          for (final invitation in invitations)
            _InvitationRow(invitation: invitation),
          const SizedBox(height: 12),
        ],
        const _NewShares(),
      ],
    );
  }
}

/// An invitation waiting for the person, or for their agent (D4): who
/// invites and as what, with Join and Decline. It names no item (D7).
class const _InvitationRow({required final SpaceInvitation invitation})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final inviter = switch (invitation.invitedBy) {
      final handle? => '@$handle',
      null when invitation.inviterName.isNotEmpty => invitation.inviterName,
      null => l10n.joinSomeone,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 240),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(switch (invitation.agent) {
                  final agent? =>
                    Sharing.of(
                          context,
                        )
                        .textsFor(context, invitation.kind)
                        .invitesAgent(inviter, agent),
                  null => Sharing.of(
                    context,
                  ).textsFor(context, invitation.kind).invites(inviter),
                }),
                Text(
                  invitation.role.writes
                      ? Sharing.of(
                          context,
                        ).textsFor(context, invitation.kind).asEditor
                      : Sharing.of(
                          context,
                        ).textsFor(context, invitation.kind).asViewer,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          FilledButton(
            onPressed: () => _answer(context, join: true),
            child: Text(l10n.joinAction),
          ),
          TextButton(
            onPressed: () => _answer(context, join: false),
            child: Text(l10n.inboxDecline),
          ),
        ],
      ),
    );
  }

  Future<void> _answer(BuildContext context, {required bool join}) async {
    final l10n = HalkyonAppLocalizations.of(context);
    final invitations = context.read<InvitationsCubit>();
    final shares = context.read<NewSharesCubit?>();
    final messenger = ScaffoldMessenger.of(context);
    final sharing = Sharing.of(context);
    final joined = sharing.textsFor(context, invitation.kind).joined;
    final sync = sharing.sync;
    final went = join
        ? await invitations.join(invitation.id)
        : await invitations.decline(invitation.id);
    if (!went) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.shareMembersUnreachable)),
      );
      return;
    }
    // Their agent's join brings the person nothing.
    if (join && invitation.agent == null) {
      messenger.showSnackBar(
        SnackBar(content: Text(joined)),
      );
      // What is shared comes with the next sync, which starts now; the
      // Inbox then says it is on its way.
      unawaited(shares?.refresh());
      sync.syncNow();
    }
  }
}

/// The items shared with the person that are new to them (D40).
class const _NewShares() extends StatefulWidget {
  @override
  State<_NewShares> createState() => _NewSharesState();
}

class _NewSharesState() extends State<_NewShares> {
  /// The items at the top of the spaces, followed while this shows.
  late final Stream<Map<String, SharedItem>> _tops = Sharing.of(
    context,
  ).tops();

  @override
  Widget build(BuildContext context) {
    final shares = context.watch<NewSharesCubit?>()?.state ?? const [];
    if (shares.isEmpty) {
      return const SizedBox.shrink();
    }
    final l10n = HalkyonAppLocalizations.of(context);
    return StreamBuilder<Map<String, SharedItem>>(
      stream: _tops,
      builder: (context, snapshot) {
        final tops = snapshot.data ?? const <String, SharedItem>{};
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.inboxShared,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            for (final share in shares)
              _ShareRow(share: share, top: tops[share.id]),
            const SizedBox(height: 12),
          ],
        );
      },
    );
  }
}

class const _ShareRow({
  required final SpaceInfo share,
  required final SharedItem? top,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final title =
        top?.title ??
        Sharing.of(context).textsFor(context, share.kind).arriving;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              switch (share.sharedBy) {
                final handle? => l10n.inboxSharedBy(handle, title),
                null => l10n.inboxSharedNoHandle(title),
              },
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          TextButton(
            onPressed: switch (top) {
              final top? => () {
                context.read<NewSharesCubit>().seen(share.id);
                Sharing.of(context).open(context, top.id);
              },
              null => null,
            },
            child: Text(l10n.inboxSharedOpen),
          ),
          TextButton(
            onPressed: () => _leave(context, title),
            child: Text(l10n.shareLeave),
          ),
        ],
      ),
    );
  }

  Future<void> _leave(BuildContext context, String title) async {
    final l10n = HalkyonAppLocalizations.of(context);
    final shares = context.read<NewSharesCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final sync = Sharing.of(context).sync;
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.shareLeaveTitle(title)),
        content: Text(
          Sharing.of(context).textsFor(context, share.kind).leaveBody,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.shareLeave),
          ),
        ],
      ),
    );
    if (sure != true) {
      return;
    }
    if (await shares.leave(share.id)) {
      // It goes with the next sync, which starts now.
      sync.syncNow();
    } else {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.shareMembersUnreachable)),
      );
    }
  }
}
