import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/app/app_scope.dart';
import 'package:halkyone_app/src/profile/widget/profile_sheet.dart';
import 'package:halkyone_app/src/sharing/bloc/members_waiting_cubit.dart';
import 'package:halkyone_app/src/sharing/bloc/space_members_cubit.dart';
import 'package:halkyone_app/src/sharing/sharing.dart';
import 'package:halkyone_app/src/sharing/widget/safety_code_sheet.dart';
import 'package:halkyone_content/halkyone_content.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The members of a shared item's space, its [title] (Halkyon's ADR 0044, D2,
/// D11, D29, D32), through the [SpaceMembersCubit] above: each with their
/// role, which the Owner changes, and how this device sees their keys, a
/// tap away from their safety code; inviting by @handle or by mail (D37)
/// and the space's link (D39) for the Owner; leaving, or for the Owner
/// handing on first, and deleting it. With [pointToDeleting], the way it
/// goes for the person, Delete for everyone for the Owner and Leave for the
/// others, is scrolled to, focused and outlined, as where an item's Delete
/// leads here (the developer's, 27 Nov 2026).
class const SpaceMembers({
  super.key,
  required final String title,
  final bool pointToDeleting = false,
}) extends StatelessWidget {
  /// The key of the way out [pointToDeleting] points to.
  static const deletingKey = ValueKey('spaceMembers.deleting');

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final waiting = Sharing.of(context).waiting;
    return BlocProvider(
      create: (context) {
        final space = context.read<SpaceMembersCubit>().space;
        return MembersWaitingCubit(
          () async => waiting == null ? const {} : await waiting.count(space),
        )..load();
      },
      child: BlocBuilder<SpaceMembersCubit, SpaceMembersState>(
        builder: (context, state) => switch (state) {
          SpaceMembersStateLoading() => const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(child: AppLoadingIndicator()),
          ),
          SpaceMembersStateFailed() => Row(
            children: [
              Expanded(child: Text(l10n.shareMembersUnreachable)),
              TextButton(
                onPressed: () => context.read<SpaceMembersCubit>().load(),
                child: Text(l10n.tryAgain),
              ),
            ],
          ),
          final SpaceMembersStateReady ready => _Ready(
            title: title,
            state: ready,
            pointToDeleting: pointToDeleting,
          ),
        },
      ),
    );
  }
}

class const _Ready({
  required final String title,
  required final SpaceMembersStateReady state,
  required final bool pointToDeleting,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final owner = state.yourRole == SpaceRole.owner;
    final others = [
      for (final member in state.members)
        if (!member.you && !member.invited && !member.agent) member,
    ];
    Widget pointed(Widget button, {required bool here}) =>
        pointToDeleting && here
        ? _PointedOut(key: SpaceMembers.deletingKey, child: button)
        : button;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final member in state.members)
          _MemberRow(
            member: member,
            trust: state.trustOf(member),
            manage: owner && !member.you,
          ),
        if (owner) _JoinLink(link: state.link),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (owner)
              FilledButton.tonalIcon(
                onPressed: () => _invite(context),
                icon: const Icon(LucideIcons.userPlus, size: 18),
                label: Text(l10n.shareInvite),
              ),
            if (!owner || others.isNotEmpty)
              pointed(
                here: !owner,
                OutlinedButton.icon(
                  autofocus: pointToDeleting && !owner,
                  onPressed: () =>
                      _leave(context, owner: owner, others: others),
                  icon: const Icon(LucideIcons.logOut, size: 18),
                  label: Text(l10n.shareLeave),
                ),
              ),
            if (owner)
              pointed(
                here: true,
                TextButton.icon(
                  autofocus: pointToDeleting,
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                  ),
                  onPressed: () => _delete(context),
                  icon: const Icon(LucideIcons.trash2, size: 18),
                  label: Text(l10n.shareDeleteForEveryone),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Future<void> _invite(BuildContext context) async {
    final cubit = context.read<SpaceMembersCubit>();
    final language = Localizations.localeOf(context).languageCode;
    final texts = _textsOf(context);
    final asked = await showDialog<_Invitation>(
      context: context,
      builder: (context) => _InviteDialog(texts: texts),
    );
    if (asked == null || !context.mounted) {
      return;
    }
    if (asked.byEmail) {
      final outcome = await cubit.inviteByEmail(
        asked.who,
        asked.role,
        language,
      );
      if (context.mounted) {
        if (outcome is SpaceActionDone) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                HalkyonAppLocalizations.of(context)
                    .shareInviteMailed(asked.who),
              ),
            ),
          );
        } else {
          _report(context, outcome);
        }
      }
      return;
    }
    final handle = asked.who.startsWith('@')
        ? asked.who.substring(1)
        : asked.who;
    final outcome = await cubit.invite(handle, asked.role);
    if (context.mounted) {
      _report(context, outcome);
    }
  }

  Future<void> _leave(
    BuildContext context, {
    required bool owner,
    required List<SpaceMember> others,
  }) async {
    final l10n = HalkyonAppLocalizations.of(context);
    final cubit = context.read<SpaceMembersCubit>();
    SpaceMember? next;
    if (owner) {
      next = await showDialog<SpaceMember>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text(l10n.shareLeaveNextOwner),
          children: [
            for (final member in others)
              SimpleDialogOption(
                onPressed: () => Navigator.of(context).pop(member),
                child: Text(_nameOf(member)),
              ),
          ],
        ),
      );
      if (next == null) {
        return;
      }
    }
    if (!context.mounted ||
        !await _confirm(
          context,
          title: l10n.shareLeaveTitle(title),
          body: _textsOf(context).leaveBody,
          action: l10n.shareLeave,
        )) {
      return;
    }
    final outcome = await cubit.leave(nextOwner: next);
    if (context.mounted) {
      if (outcome is SpaceActionDone) {
        Sharing.of(context).left(context);
      } else {
        _report(context, outcome);
      }
    }
  }

  Future<void> _delete(BuildContext context) async {
    final l10n = HalkyonAppLocalizations.of(context);
    final cubit = context.read<SpaceMembersCubit>();
    if (!await _confirm(
      context,
      title: l10n.shareDeleteTitle(title),
      body: _textsOf(context).deleteBody,
      action: l10n.shareDeleteForEveryone,
      destroys: true,
    )) {
      return;
    }
    final outcome = await cubit.delete();
    if (context.mounted) {
      if (outcome is SpaceActionDone) {
        Sharing.of(context).left(context);
      } else {
        _report(context, outcome);
      }
    }
  }
}

/// A member's row: who they are, their role as an icon beside their name
/// (for the Owner, a menu changing it), whether their keys changed or were
/// compared, and what they wait on the person for: a red dot on their
/// face, and a button at the row's end saying how many and opening them
/// (Halkyon's ADR 0065, D17).
class const _MemberRow({
  required final SpaceMember member,
  required final MemberTrust? trust,
  required final bool manage,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    final role = _roleName(l10n, member.role);
    final waiting = Sharing.of(context).waiting;
    final count = switch (member.handle) {
      final handle? => context.select<MembersWaitingCubit, int>(
        (cubit) => cubit.state[handle] ?? 0,
      ),
      null => 0,
    };
    final note = member.you
        ? l10n.shareYou
        : member.agent
        ? l10n.shareAgent
        : member.invited
        ? l10n.shareInvited
        : switch (trust) {
            MemberTrust(changed: true) => l10n.shareKeysChanged,
            MemberTrust(compared: true) => l10n.shareCompared,
            _ => null,
          };
    final trailing = switch ((manage, trust)) {
      (true, _) => _RoleMenu(member: member),
      (false, MemberTrust(changed: true)) => Icon(
        LucideIcons.shieldAlert,
        color: theme.colorScheme.error,
      ),
      (false, MemberTrust(compared: true)) => const Icon(
        LucideIcons.shieldCheck,
      ),
      _ => null,
    };
    return ListTile(
      contentPadding: EdgeInsets.zero,
      // Their face opens their profile (the developer's, 2 Dec 2026); the
      // row, their safety code. An agent and an address have no profile.
      leading: _ProfileTap(
        handle: member.agent || member.byEmail ? null : member.handle,
        child: Badge(
          isLabelVisible: count > 0,
          smallSize: 10,
          backgroundColor: theme.colorScheme.error,
          child: CircleAvatar(
            // Their profile's picture, as their face in the header shows it
            // (the developer's, 2 Dec 2026); their initial while it loads or
            // without one.
            foregroundImage: switch (member.avatarUrl) {
              final url? when !member.byEmail => NetworkImage(url),
              _ => null,
            },
            onForegroundImageError: member.avatarUrl == null ? null : (_, _) {},
            child: member.byEmail
                ? const Icon(LucideIcons.mail, size: 18)
                : member.agent
                ? const Icon(LucideIcons.bot, size: 18)
                : Text(
                    _nameOf(member)
                            .replaceFirst('@', '')
                            .characters
                            .firstOrNull
                            ?.toUpperCase() ??
                        '',
                  ),
          ),
        ),
      ),
      title: Row(
        children: [
          Flexible(
            child: Text(
              member.byEmail ? l10n.shareInvitedByEmail : _nameOf(member),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          _RolePill(role: member.role, name: role),
        ],
      ),
      subtitle: note == null
          ? null
          : Text(
              note,
              style: trust?.changed ?? false
                  ? TextStyle(color: theme.colorScheme.error)
                  : null,
            ),
      trailing: switch ((waiting, member.handle)) {
        (final waiting?, final handle?) when count > 0 => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            FilledButton.tonal(
              onPressed: () async {
                final counts = context.read<MembersWaitingCubit>();
                final space = context.read<SpaceMembersCubit>().space;
                await waiting.open(context, space, handle);
                await counts.load();
              },
              child: Text(waiting.label(context, count)),
            ),
            ?trailing,
          ],
        ),
        _ => trailing,
      },
      onTap: switch (trust) {
        final trust? when !member.you => () => showSafetyCode(
          context,
          name: _nameOf(member),
          trust: trust,
          cubit: context.read<SpaceMembersCubit>(),
        ),
        _ => null,
      },
    );
  }
}

/// [child], a member's face, opening the profile of [handle] when tapped;
/// as it is without one.
class const _ProfileTap({
  required final String? handle,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => switch (handle) {
    final handle? => Tooltip(
      message: HalkyonAppLocalizations.of(context).profileSheetTitle,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => unawaited(showProfileOf(context, handle)),
        child: child,
      ),
    ),
    null => child,
  };
}

/// A member's role as a small outlined pill beside their name, as an icon
/// alone (a crown, a pencil, an eye), its name its tooltip and what a
/// screen reader says.
class const _RolePill({
  required final SpaceRole role,
  required final String name,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: name,
      child: Semantics(
        label: name,
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: ShapeDecoration(
            shape: StadiumBorder(side: BorderSide(color: scheme.outline)),
          ),
          child: Icon(
            _roleIcon(role),
            size: 14,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

/// What the Owner may do with a member: give them another role, make them
/// Owner, remove them.
enum _MemberAction() {
  editor,
  viewer,
  owner,
  remove,
}

class const _RoleMenu({required final SpaceMember member})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    return PopupMenuButton<_MemberAction>(
      tooltip: l10n.shareMemberOptions,
      icon: const Icon(LucideIcons.ellipsisVertical),
      itemBuilder: (context) => [
        if (member.role != SpaceRole.editor)
          PopupMenuItem(
            value: _MemberAction.editor,
            child: Text(l10n.shareMakeEditor),
          ),
        if (member.role != SpaceRole.viewer)
          PopupMenuItem(
            value: _MemberAction.viewer,
            child: Text(l10n.shareMakeViewer),
          ),
        if (!member.invited && !member.agent)
          PopupMenuItem(
            value: _MemberAction.owner,
            child: Text(l10n.shareMakeOwner),
          ),
        PopupMenuItem(
          value: _MemberAction.remove,
          child: Text(
            l10n.shareRemove,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      ],
      onSelected: (action) async {
        final cubit = context.read<SpaceMembersCubit>();
        final asked = switch (action) {
          _MemberAction.owner => _confirm(
            context,
            title: l10n.shareMakeOwnerTitle(_nameOf(member)),
            body: l10n.shareMakeOwnerBody,
            action: l10n.shareMakeOwner,
          ),
          _MemberAction.remove => _confirm(
            context,
            title: l10n.shareRemoveTitle(_nameOf(member)),
            body: l10n.shareRemoveBody,
            action: l10n.shareRemove,
            destroys: true,
          ),
          _ => Future.value(true),
        };
        if (!await asked) {
          return;
        }
        final outcome = switch (action) {
          _MemberAction.editor => await cubit.setRole(member, SpaceRole.editor),
          _MemberAction.viewer => await cubit.setRole(member, SpaceRole.viewer),
          _MemberAction.owner => await cubit.handOn(member),
          _MemberAction.remove => await cubit.remove(member),
        };
        if (context.mounted) {
          _report(context, outcome);
        }
      },
    );
  }
}

/// Whom to invite and as what: a handle, or an address mailed (`byEmail`).
typedef _Invitation = ({String who, SpaceRole role, bool byEmail});

/// The space's link (D39), for its Owner: a switch letting anyone with it
/// join as a Viewer, and while on, the link with a button copying it.
class const _JoinLink({required final String? link}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.shareLinkTitle),
          subtitle: Text(l10n.shareLinkHint),
          value: link != null,
          onChanged: (on) async {
            final outcome = await context.read<SpaceMembersCubit>().setJoinLink(
              on: on,
            );
            if (context.mounted) {
              _report(context, outcome);
            }
          },
        ),
        if (link case final link?)
          Row(
            children: [
              Expanded(
                child: SelectableText(
                  link,
                  maxLines: 1,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              TextButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: link));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.shareLinkCopied)),
                    );
                  }
                },
                icon: const Icon(LucideIcons.copy, size: 18),
                label: Text(l10n.shareLinkCopy),
              ),
            ],
          ),
      ],
    );
  }
}

/// Asks whom to invite, by handle or by address, and as what role: an
/// Editor at first, but an agent of the person's own a Viewer, as an agent
/// writes by itself where it edits (Halkyon's ADR 0044, D10). One field takes both: what is written is a handle
/// until it reads as an address ([invitesByEmail]), which no handle can,
/// as a handle holds letters, digits and underscores alone.
class const _InviteDialog({required final SharingTexts texts})
    extends StatefulWidget {
  @override
  State<_InviteDialog> createState() => _InviteDialogState();
}

/// Whether [written] in the invite dialog is an email address, to be
/// mailed, rather than a handle: something, an @, and a domain with a dot.
bool invitesByEmail(String written) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(written.trim());

class _InviteDialogState() extends State<_InviteDialog> {
  final _who = TextEditingController();

  /// The role chosen; until then [_role] suggests one.
  SpaceRole? _picked;

  /// The person's own agents' handles, in lowercase; empty until they are
  /// read, or where they can't be, as the invitation then can't go either.
  var _agents = const <String>{};
  late final Future<void> _reading = _readAgents();

  SpaceRole get _role {
    final handle = _who.text.trim().replaceFirst('@', '').toLowerCase();
    return _picked ??
        (_agents.contains(handle) ? SpaceRole.viewer : SpaceRole.editor);
  }

  @override
  void initState() {
    super.initState();
    unawaited(_reading);
  }

  Future<void> _readAgents() async {
    try {
      final mine = await AppScope.of(context).agents.mine();
      if (mounted) {
        setState(
          () => _agents = {
            for (final agent in mine) agent.handle.toLowerCase(),
          },
        );
      }
    } on Object {
      // Out of reach: the Editor's role stays suggested, and seen.
    }
  }

  @override
  void dispose() {
    _who.dispose();
    super.dispose();
  }

  /// The dialog's content's width, narrower where the window is.
  static const _width = 400.0;

  /// How long the field and its hint take to change between a handle and
  /// an address.
  static const _change = Duration(milliseconds: 200);

  /// Whom to invite: the address as written, or the handle without its @.
  _Invitation? get _invitation {
    final written = _who.text.trim();
    if (invitesByEmail(written)) {
      return (who: written, role: _role, byEmail: true);
    }
    final handle = written.startsWith('@') ? written.substring(1) : written;
    return handle.isEmpty ? null : (who: handle, role: _role, byEmail: false);
  }

  Future<void> _submit() async {
    // Whose handle it is, known before a role nobody chose goes out.
    await _reading;
    if (!mounted) {
      return;
    }
    if (_invitation case final invitation?) {
      Navigator.of(context).pop(invitation);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final small = Theme.of(context).textTheme.bodySmall;
    return AlertDialog(
      title: Text(l10n.shareInviteTitle),
      // One width, whichever hint shows: the longer wraps rather than
      // widening the dialog as an address is noticed (the developer's,
      // 1 Dec 2026).
      content: SizedBox(
        width: _width,
        child: ListenableBuilder(
          listenable: _who,
          builder: (context, _) {
            final byEmail = _invitation?.byEmail ?? false;
            final typed = _who.text.trimLeft();
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _who,
                  autofocus: true,
                  autocorrect: false,
                  // The @ at hand, for a handle or an address.
                  keyboardType: TextInputType.emailAddress,
                  maxLength: TextLimits.emailAddress,
                  buildCounter: nearLimitCounter,
                  decoration: InputDecoration(
                    labelText: l10n.shareInviteWho,
                    // A handle's @ in the field, before what is typed, but
                    // where it was typed; an address its mail beside it.
                    prefix: AnimatedSize(
                      duration: _change,
                      curve: Curves.easeOutCubic,
                      child: byEmail || typed.startsWith('@')
                          ? const SizedBox.shrink()
                          : const Text('@'),
                    ),
                    suffixIcon: AnimatedSwitcher(
                      duration: _change,
                      child: byEmail
                          ? const Icon(LucideIcons.mail, size: 18)
                          : const SizedBox.shrink(),
                    ),
                  ),
                  onSubmitted: (_) => _submit(),
                ),
                // Grows or shrinks to the hint showing, which fades in.
                AnimatedSize(
                  duration: _change,
                  curve: Curves.easeOutCubic,
                  alignment: AlignmentDirectional.topStart,
                  child: AnimatedSwitcher(
                    duration: _change,
                    layoutBuilder: (current, previous) => Stack(
                      children: [...previous, ?current],
                    ),
                    child: Text(
                      byEmail
                          ? l10n.shareInviteEmailHint
                          : l10n.shareInviteHandleHint,
                      key: ValueKey(byEmail),
                      style: small,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SegmentedButton<SpaceRole>(
                  // The role's own icon, as the members' list marks it.
                  showSelectedIcon: false,
                  segments: [
                    for (final role in [SpaceRole.editor, SpaceRole.viewer])
                      ButtonSegment(
                        value: role,
                        icon: Icon(_roleIcon(role)),
                        label: Text(_roleName(l10n, role)),
                      ),
                  ],
                  selected: {_role},
                  onSelectionChanged: (roles) =>
                      setState(() => _picked = roles.single),
                ),
                const SizedBox(height: 8),
                Text(
                  _role == SpaceRole.editor
                      ? widget.texts.roleEditorHint
                      : widget.texts.roleViewerHint,
                  style: small,
                ),
              ],
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        ListenableBuilder(
          listenable: _who,
          builder: (context, _) => FilledButton(
            onPressed: _invitation == null ? null : _submit,
            child: Text(l10n.shareInvite),
          ),
        ),
      ],
    );
  }
}

/// [member] as the list names them: their display name, else their handle,
/// else that they have no public profile.
String _nameOf(SpaceMember member) => member.displayName.isNotEmpty
    ? member.displayName
    : member.handle == null
    ? '—'
    : '@${member.handle}';

/// [role]'s icon, wherever it is named.
IconData _roleIcon(SpaceRole role) => switch (role) {
  SpaceRole.owner => LucideIcons.crown,
  SpaceRole.editor => LucideIcons.pencil,
  SpaceRole.viewer => LucideIcons.eye,
};

String _roleName(HalkyonAppLocalizations l10n, SpaceRole role) =>
    switch (role) {
      SpaceRole.owner => l10n.shareRoleOwner,
      SpaceRole.editor => l10n.shareRoleEditor,
      SpaceRole.viewer => l10n.shareRoleViewer,
    };

/// Asks [title] with [body] before [action]; whether the person went on.
Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
  bool destroys = false,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            style: destroys
                ? FilledButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.error,
                    foregroundColor: Theme.of(context).colorScheme.onError,
                  )
                : null,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

/// The app's sentences for what the space of [context]'s members holds.
SharingTexts _textsOf(BuildContext context) => Sharing.of(
  context,
).textsFor(context, context.read<SpaceMembersCubit>().kind);

/// Says why [outcome] didn't happen, where it didn't.
void _report(BuildContext context, SpaceAction outcome) {
  final l10n = HalkyonAppLocalizations.of(context);
  final message = switch (outcome) {
    SpaceActionDone() => null,
    SpaceActionFailed() => l10n.shareMembersUnreachable,
    SpaceActionRefused(:final reason) => switch (reason) {
      SpaceRefusal.noSuchHandle => l10n.shareRefusedNoHandle,
      SpaceRefusal.alreadyMember => l10n.shareRefusedAlreadyMember,
      SpaceRefusal.lastMember => l10n.shareRefusedLastMember,
      SpaceRefusal.unavailable => Sharing.of(
        context,
      ).texts(context).refusedUnavailable,
      SpaceRefusal.notAnAddress => l10n.shareRefusedNotAnAddress,
      SpaceRefusal.tooManyMails => l10n.shareRefusedTooManyMails,
      SpaceRefusal.mailFailed => l10n.shareRefusedMailFailed,
      SpaceRefusal.handleNeeded => l10n.shareRefusedHandleNeeded,
      SpaceRefusal.agentOwner => l10n.shareRefusedAgentOwner,
      SpaceRefusal.notAllowed ||
      SpaceRefusal.ownerRole ||
      SpaceRefusal.self ||
      SpaceRefusal.nextOwnerNeeded ||
      SpaceRefusal.otherAddress ||
      SpaceRefusal.wrongCode ||
      SpaceRefusal.codeExpired ||
      SpaceRefusal.notFound => l10n.shareRefusedNotAllowed,
    },
  };
  if (message != null) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

/// [child] scrolled into view and outlined in the error colour, pulsing
/// three times, then held; held at once where animations are off.
class const _PointedOut({super.key, required final Widget child})
    extends StatefulWidget {
  @override
  State<_PointedOut> createState() => _PointedOutState();
}

class _PointedOutState()
    extends State<_PointedOut>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) {
        return;
      }
      final still = MediaQuery.disableAnimationsOf(context);
      await Scrollable.ensureVisible(
        context,
        alignment: 0.5,
        duration: still ? Duration.zero : const Duration(milliseconds: 300),
      );
      if (!mounted) {
        return;
      }
      if (still) {
        _pulse.value = 1;
      } else {
        await _pulse
            .repeat(reverse: true, count: 6)
            .orCancel
            .then(
              (_) {},
              onError: (_) {},
            );
        if (mounted) {
          _pulse.value = 1;
        }
      }
    });
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final error = Theme.of(context).colorScheme.error;
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: error.withValues(alpha: _pulse.value),
            width: 2,
          ),
        ),
        child: Padding(padding: const EdgeInsets.all(2), child: child),
      ),
      child: widget.child,
    );
  }
}
