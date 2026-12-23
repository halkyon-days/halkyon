import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/bloc/jellyfin_file_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/book_actions.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Where the file of the asset row [assetId], which this device lacks, is
/// on the person's Jellyfin server by its name and size: "Found on your
/// Jellyfin" and a button downloading it, checked by its hash and put back
/// on this device, then [onTaken] (the developer's, 27 Nov 2026). Nothing
/// where it isn't there, or no server is signed in to.
class const JellyfinFileOffer({
  required final String assetId,
  required final VoidCallback onTaken,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => JellyfinFileCubit(
      Dependencies.of(context).jellyfin,
      PersonDependencies.of(context).assets,
      assetId,
    )..look(),
    child: BlocBuilder<JellyfinFileCubit, JellyfinFileState>(
      builder: (context, state) {
        final l10n = AppLocalizations.of(context);
        final theme = Theme.of(context);
        Future<void> take(JellyfinFileStateFound found) async {
          if (await context.read<JellyfinFileCubit>().take(
            found.book,
            (book) => fetchBook(context, book),
          )) {
            onTaken();
          }
        }

        return switch (state) {
          JellyfinFileStateLooking() ||
          JellyfinFileStateNone() ||
          JellyfinFileStateTaken() => const SizedBox.shrink(),
          JellyfinFileStateFound() || JellyfinFileStateTaking() => Padding(
            padding: const EdgeInsets.only(top: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.readerFoundOnJellyfin,
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                FilledButton.tonalIcon(
                  onPressed: switch (state) {
                    final JellyfinFileStateFound found => () => unawaited(
                      take(found),
                    ),
                    _ => null,
                  },
                  icon: state is JellyfinFileStateTaking
                      ? const ButtonLoadingIndicator()
                      : const Icon(LucideIcons.hardDrive),
                  label: Text(l10n.readerTakeFromJellyfin),
                ),
              ],
            ),
          ),
          JellyfinFileStateOther() => Padding(
            padding: const EdgeInsets.only(top: 24),
            child: Text(
              l10n.readerJellyfinOther,
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ),
        };
      },
    ),
  );
}
