import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/bloc/practice_link_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/data/practice_link.dart';
import 'package:halkyone_practice_link/halkyone_practice_link.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Where the extension is, which VSCodium installs from (ADR 0082, D10).
final extensionPage = Uri.parse(
  'https://open-vsx.org/extension/halkyon/halkyon',
);

/// Settings' card for practising in VS Code (ADR 0082, D7): the editors
/// paired on this device, each to unpair, and pairing another. Nothing where
/// the app can't be paired ([PersonDependencies.practiceLink]).
class const PracticeLinkCard({
  /// The space below it, left out with it.
  final double below = 0,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final link = PersonDependencies.of(context).practiceLink;
    if (link == null) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return BlocProvider(
      create: (context) => PracticeLinkCubit(link),
      child: BlocBuilder<PracticeLinkCubit, PracticeLinkState>(
        builder: (context, state) => Padding(
          padding: EdgeInsets.only(bottom: below),
          child: SectionCard(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle(
                  l10n.practiceLinkTitle,
                  help: [
                    (name: null, text: l10n.practiceLinkHelp),
                    (name: null, text: l10n.practiceLinkPrivacy),
                  ],
                ),
                if (state.unreachable)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      l10n.practiceLinkUnreachable,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ),
                for (final editor in state.editors ?? const <PairedEditor>[])
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(LucideIcons.squareTerminal),
                    title: CutText(editor.name, maxLines: 1),
                    subtitle: Text(
                      l10n.practiceLinkPairedOn(editor.pairedAt.toLocal()),
                    ),
                    trailing: IconButton(
                      icon: const Icon(LucideIcons.unlink),
                      tooltip: l10n.practiceLinkUnpair,
                      onPressed: () => unawaited(_unpair(context, editor)),
                    ),
                  ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(LucideIcons.download),
                  title: Text(l10n.practiceLinkGet),
                  subtitle: Text(l10n.practiceLinkGetHow),
                  onTap: () => unawaited(
                    launchUrl(
                      extensionPage,
                      mode: LaunchMode.externalApplication,
                    ),
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(LucideIcons.link),
                  title: Text(l10n.practiceLinkPair),
                  onTap: () => unawaited(_pair(context, link)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Future<void> _unpair(BuildContext context, PairedEditor editor) async {
    final l10n = AppLocalizations.of(context);
    final cubit = context.read<PracticeLinkCubit>();
    if (await confirmDestructiveAction(
      context,
      title: l10n.practiceLinkUnpairAsk(editor.name),
      message: l10n.practiceLinkUnpairHint,
      confirmLabel: l10n.practiceLinkUnpair,
    )) {
      await cubit.unpair(editor.id);
    }
  }

  static Future<void> _pair(BuildContext context, PracticeLink link) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final offered = await link.offer();
    if (!context.mounted) {
      await link.withdraw(offered.code);
      return;
    }
    final editor = await showAdaptiveSheet<PairedEditor>(
      context,
      builder: (context) =>
          _PairingSheet(code: offered.code, paired: offered.paired),
    );
    // closed without an editor: the code is worth nothing any more
    await link.withdraw(offered.code);
    if (editor != null) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.practiceLinkPaired(editor.name))),
      );
    }
  }
}

/// The code to paste into the extension; closes with the editor once it did.
class const _PairingSheet({
  required final PairingCode code,
  required final Future<PairedEditor?> paired,
}) extends StatefulWidget {
  @override
  State<_PairingSheet> createState() => _PairingSheetState();
}

class _PairingSheetState() extends State<_PairingSheet> {
  @override
  void initState() {
    super.initState();
    unawaited(
      widget.paired.then((editor) {
        if (mounted && editor != null) {
          Navigator.of(context).pop(editor);
        }
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SheetScaffold(
      title: l10n.practiceLinkPair,
      // "Copied" shows on it
      hasSnackBars: true,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Text(l10n.practiceLinkPairHow),
          DecoratedBox(
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: SelectableText(
                      '${widget.code}',
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        fontFamily: appMonoFontFamily,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(LucideIcons.copy),
                  tooltip: l10n.practiceCopy,
                  onPressed: () async {
                    await Clipboard.setData(
                      ClipboardData(text: '${widget.code}'),
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.practiceCopied)),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
          Text(l10n.practiceLinkWaiting, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
