import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/agent/bloc/agents_cubit.dart';
import 'package:halkyone_app/src/agent/widget/agents_section.dart';
import 'package:halkyone_app/src/app/app_scope.dart';
import 'package:halkyone_app/src/auth/bloc/sign_in_ways_cubit.dart';
import 'package:halkyone_app/src/password/widget/account_security_section.dart';
import 'package:halkyone_app/src/profile/bloc/public_profile_bloc.dart';
import 'package:halkyone_app/src/profile/model/public_profile.dart';
import 'package:halkyone_app/src/profile/widget/handle_sheet.dart';
import 'package:halkyone_app/src/profile/widget/public_profile_section.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A row of the Profile's own tab opening a screen of its own (the
/// developer's, 27 Nov 2026, as Vaia's Profile): its [icon] and [title],
/// [trailing] before the chevron (a count of what is new), and what the
/// screen shows ([builder]), in a card.
final class const ProfileEntry({
  required final String title,
  required final IconData icon,
  required final WidgetBuilder builder,
  final Widget? trailing,
});

/// Every Halkyon app's Profile (decided 2026-11-02, the developer's wish
/// for one profile in function and look across the apps; as Vaia's since
/// 27 Nov 2026): the person's own tab first, the same in every app (who
/// they are, the app's [highlights], then a row each for their account and
/// the ways they sign in, the app's own [sections], the public profile
/// others see, one for all apps, and their agents, each opening its own
/// screen), and after it the app's own [tabs] (Learn's My progress,
/// Taygete's progress). With several tabs, the tab row folds into the
/// title as the content scrolls, the tab's name small beneath it
/// ([ScreenTabs]); with none of the
/// app's, the person's tab alone, under the title. The [actions] stand in
/// the app bar (the app's Settings); the app's colour washes down from the
/// top ([TopGradient], [color], into [background]).
class const HalkyonProfile({
  final List<Widget> actions = const [],
  final List<Widget> highlights = const [],
  final List<ProfileEntry> sections = const [],
  final List<ScreenTab> tabs = const [],
  final Color? color,
  final Color? background,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final mine = _Mine(highlights: highlights, sections: sections);
    final scope = AppScope.of(context);
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => SignInWaysCubit(scope.auth)..load(),
        ),
        BlocProvider(
          create: (context) =>
              PublicProfileBloc(scope.profiles)
                ..add(const PublicProfileEventStarted()),
        ),
        BlocProvider(create: (context) => AgentsCubit(scope.agents)..load()),
      ],
      child: TopGradient(
        color: color,
        background: background ?? Theme.of(context).colorScheme.surface,
        child: tabs.isEmpty
            ? Scaffold(
                backgroundColor: Colors.transparent,
                appBar: AppBar(
                  backgroundColor: Colors.transparent,
                  systemOverlayStyle: TopGradient.overlayStyle(context),
                  title: Text(l10n.profileTitle),
                  actions: actions,
                ),
                body: mine,
              )
            : ScreenTabs(
                title: l10n.profileTitle,
                actions: actions,
                tabs: [
                  ScreenTab(label: l10n.profileTabProfile, body: mine),
                  ...tabs,
                ],
              ),
      ),
    );
  }
}

/// The person's own tab: who they are, the app's highlights, and a row for
/// each part, in the middle and as wide as readable text.
class const _Mine({
  required final List<Widget> highlights,
  required final List<ProfileEntry> sections,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final agents = context.watch<AgentsCubit>().state.shown;
    final entries = [
      ProfileEntry(
        title: l10n.profileAccount,
        icon: LucideIcons.keyRound,
        // its own page, outside the Profile's providers
        builder: (context) => BlocProvider(
          create: (context) =>
              SignInWaysCubit(AppScope.of(context).auth)..load(),
          child: const _Account(),
        ),
      ),
      ...sections,
      ProfileEntry(
        title: l10n.publicProfileTitle,
        icon: LucideIcons.globe,
        builder: (context) => const PublicProfileSection(titled: false),
      ),
    ];
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: readableContentMaxWidth),
        child: ListView(
          // Room at the end for the navigation bar and its fade at the foot.
          padding: EdgeInsets.fromLTRB(
            12,
            12,
            12,
            12 + FlushNavigationBar.coverOf(context),
          ),
          children: [
            const _Header(),
            for (final highlight in highlights) ...[
              const SizedBox(height: 12),
              highlight,
            ],
            const SizedBox(height: 12),
            SectionCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  for (final entry in entries) _EntryRow(entry: entry),
                  // The person's agents (Halkyon's ADR 0044, D45), where the
                  // instance offers them or they have some.
                  if (agents)
                    _EntryRow(
                      entry: ProfileEntry(
                        title: l10n.agentsTitle,
                        icon: LucideIcons.bot,
                        builder: (context) =>
                            const AgentsSection(titled: false),
                      ),
                      carded: false,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Who the person is: their picture, their name and handle, as their public
/// profile has them; their address while they have none. As Moshidon's
/// (the developer's, 2 Dec 2026): the picture grows to the whole window
/// when tapped, and the handle explains itself when tapped
/// ([showHandleSheet]) and is copied, `@` and all, by a long press.
class const _Header() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profile = switch (context.watch<PublicProfileBloc>().state) {
      PublicProfileStateReady(:final profile) => profile,
      _ => null,
    };
    final email = context.watch<SignInWaysCubit>().state.emailAddress;
    final name = switch (profile) {
      PublicProfile(:final displayName) when displayName.isNotEmpty =>
        displayName,
      PublicProfile(:final handle) => handle,
      null => email ?? '',
    };
    final url = profile?.avatarUrl;
    final fallback = Icon(
      LucideIcons.user,
      size: 32,
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: url == null
                ? null
                : () => showProfilePicture(context, url: url, tag: _pictureTag),
            child: CircleAvatar(
              radius: 36,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              child: ClipOval(
                child: url == null
                    ? fallback
                    : Hero(
                        tag: _pictureTag,
                        child: Image.network(
                          url,
                          width: 72,
                          height: 72,
                          fit: BoxFit.cover,
                          errorBuilder: (context, _, _) => fallback,
                        ),
                      ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CutText(
                  name,
                  maxLines: 1,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (profile != null) _Handle(handle: '@${profile.address}'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The tag of the Profile's own picture as it grows ([showProfilePicture]).
const _pictureTag = 'halkyon-profile-picture';

/// The person's [handle] in the header: a tap explains it, a long press
/// copies it.
class const _Handle({required final String handle}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(4),
      onTap: () => showHandleSheet(context, handle),
      onLongPress: () async {
        final messenger = ScaffoldMessenger.of(context);
        final copied = HalkyonAppLocalizations.of(context).profileHandleCopied;
        await Clipboard.setData(ClipboardData(text: handle));
        messenger.showSnackBar(SnackBar(content: Text(copied)));
      },
      child: CutText(
        handle,
        maxLines: 1,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// A row opening [entry]'s screen, its content in a card unless it brings
/// its own ([carded]). Back on the Profile, who the person is is read
/// again, as the public profile may have changed.
class const _EntryRow({
  required final ProfileEntry entry,
  final bool carded = true,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(entry.icon),
    title: Text(entry.title),
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ?entry.trailing,
        const SizedBox(width: 4),
        const Icon(LucideIcons.chevronRight),
      ],
    ),
    onTap: () async {
      final profile = context.read<PublicProfileBloc>();
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (context) => _EntryScreen(entry: entry, carded: carded),
        ),
      );
      if (!profile.isClosed) {
        profile.add(const PublicProfileEventStarted());
      }
    },
  );
}

/// [entry]'s own screen: its title above, what it shows beneath, as wide as
/// readable text.
class const _EntryScreen({
  required final ProfileEntry entry,
  required final bool carded,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final content = entry.builder(context);
    return Scaffold(
      appBar: AppBar(title: Text(entry.title)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: readableContentMaxWidth),
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              12,
              12,
              12,
              12 + FlushNavigationBar.coverOf(context),
            ),
            children: [if (carded) SectionCard(child: content) else content],
          ),
        ),
      ),
    );
  }
}

/// The account's screen: that progress is kept with it, and how the person
/// signs in.
class const _Account() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(HalkyonAppLocalizations.of(context).profileIdentified),
      const _SignInWays(),
    ],
  );
}

/// How the person signs in: an email address, with the password and
/// authenticators beneath (Halkyon's ADR 0055).
class const _SignInWays() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    final ways = context.watch<SignInWaysCubit>().state;
    Widget way(String label, String linkedAs) => ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      subtitle: Text(linkedAs, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Icon(LucideIcons.circleCheck, color: theme.colorScheme.primary),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Text(l10n.profileSignInWays, style: theme.textTheme.titleSmall),
        if (ways.ways.email)
          way(l10n.profileWayEmail, ways.emailAddress ?? l10n.profileWayLinked),
        const SizedBox(height: 16),
        // The password and authenticators, and setting them up (ADR 0017),
        // which brings the address.
        const AccountSecuritySection(),
      ],
    );
  }
}
