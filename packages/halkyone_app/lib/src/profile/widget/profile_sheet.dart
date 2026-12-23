import 'dart:async';

import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/app/app_scope.dart';
import 'package:halkyone_app/src/profile/model/public_profile.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Shows the public profile of whoever has [handle] (without its `@`) on
/// the instance, as a studyset names its author or licence holder
/// (decided 2026-10-14): their avatar, name and address, what they say
/// about themselves and their links; that nobody has it, when nobody has.
Future<void> showProfileOf(BuildContext context, String handle) {
  final profiles = AppScope.of(context).profiles;
  return showAdaptiveSheet<void>(
    context,
    builder: (context) => _ProfileSheet(profile: profiles.byHandle(handle)),
  );
}

class const _ProfileSheet({required final Future<PublicProfile?> profile})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return FutureBuilder(
      future: profile,
      builder: (context, snapshot) {
        final found = snapshot.data;
        return SheetScaffold(
          title: found == null
              ? l10n.profileSheetTitle
              : found.displayName.isEmpty
              ? '@${found.handle}'
              : found.displayName,
          body: switch (snapshot.connectionState) {
            ConnectionState.done when found == null => Text(
              snapshot.hasError
                  ? l10n.profileSheetUnreachable
                  : l10n.profileSheetNotFound,
              style: muted,
            ),
            ConnectionState.done => _Profile(profile: found!),
            _ => const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: AppLoadingIndicator()),
            ),
          },
        );
      },
    );
  }
}

class const _Profile({required final PublicProfile profile})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 28,
              foregroundImage: switch (profile.avatarUrl) {
                final url? => NetworkImage(url),
                null => null,
              },
              child: const Icon(LucideIcons.user),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: CutText(
                '@${profile.address}',
                style: muted,
                maxLines: 2,
              ),
            ),
          ],
        ),
        if (profile.bio.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(profile.bio),
        ],
        if (profile.links.isNotEmpty) ...[
          const SizedBox(height: 12),
          for (final link in profile.links)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: const Icon(LucideIcons.link),
              title: CutText(
                link.replaceFirst(RegExp('^https?://'), ''),
                maxLines: 1,
              ),
              // Its page links back to this profile's (ADR 0011).
              trailing: profile.verifiedLinks.contains(link)
                  ? Tooltip(
                      message: HalkyonAppLocalizations.of(
                        context,
                      ).profileSheetLinkVerified,
                      child: Icon(
                        LucideIcons.badgeCheck,
                        color: theme.colorScheme.primary,
                        semanticLabel: HalkyonAppLocalizations.of(
                          context,
                        ).profileSheetLinkVerified,
                      ),
                    )
                  : null,
              onTap: () => unawaited(
                launchUrl(
                  Uri.parse(link.contains('://') ? link : 'https://$link'),
                ),
              ),
            ),
        ],
      ],
    );
  }
}
