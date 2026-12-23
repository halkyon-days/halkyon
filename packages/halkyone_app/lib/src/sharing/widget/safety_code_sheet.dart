import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/sharing/bloc/space_members_cubit.dart';
import 'package:halkyone_content/halkyone_content.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Shows the safety code of the person and the member [name] (Halkyon's
/// ADR 0044, D18, D32): twelve groups of five digits, the same on both
/// devices, to compare in person or on a call; then marks it compared, or
/// where their keys changed, trusts the new ones the code was shown for.
Future<void> showSafetyCode(
  BuildContext context, {
  required String name,
  required MemberTrust trust,
  required SpaceMembersCubit cubit,
}) => showAdaptiveSheet<void>(
  context,
  builder: (context) => _SafetyCode(name: name, trust: trust, cubit: cubit),
);

class const _SafetyCode({
  required final String name,
  required final MemberTrust trust,
  required final SpaceMembersCubit cubit,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    final groups = trust.code.split(' ');
    final rows = [
      for (var i = 0; i < groups.length; i += 4)
        groups.skip(i).take(4).join('  '),
    ];
    return SheetScaffold(
      title: l10n.safetyCodeTitle(name),
      footer: trust.changed
          ? FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: theme.colorScheme.error,
                foregroundColor: theme.colorScheme.onError,
              ),
              onPressed: () async {
                await cubit.trustNewKeys(trust);
                if (context.mounted) {
                  Navigator.of(context).pop();
                }
              },
              icon: const Icon(LucideIcons.shieldCheck, size: 18),
              label: Text(l10n.safetyCodeTrustNew),
            )
          : trust.compared
          ? null
          : FilledButton.icon(
              onPressed: () async {
                await cubit.markCompared(trust);
                if (context.mounted) {
                  Navigator.of(context).pop();
                }
              },
              icon: const Icon(LucideIcons.shieldCheck, size: 18),
              label: Text(l10n.safetyCodeMarkCompared),
            ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (trust.changed) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(LucideIcons.shieldAlert, color: theme.colorScheme.error),
                const SizedBox(width: 12),
                Expanded(child: Text(l10n.safetyCodeChanged(name))),
              ],
            ),
            const SizedBox(height: 16),
          ],
          Center(
            child: Column(
              children: [
                for (final row in rows)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: SelectableText(
                      row,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(l10n.safetyCodeHowTo(name)),
          if (trust.compared && !trust.changed) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(LucideIcons.shieldCheck, size: 18),
                const SizedBox(width: 8),
                Text(l10n.shareCompared),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
