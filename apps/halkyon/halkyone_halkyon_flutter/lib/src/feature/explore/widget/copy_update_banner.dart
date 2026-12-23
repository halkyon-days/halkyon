import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/bloc/copy_updates_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/copy_updater.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// On the top studyset of a copy of a published one: says when a newer
/// release is out and what it would bring (changed, new, withdrawn), with
/// Update; nothing otherwise, nor for a studyset of the person's own. Once
/// taken, says so, and how many have a change of the learner's there too,
/// to settle where they show. A line below it.
class const CopyUpdateBanner({required final Studyset studyset, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (studyset.content case StudysetContent(
      published: PublishedRef(withdrawn: false),
      publishedAt: _?,
    )) {
      return BlocProvider(
        // Another studyset's screen checks for its own.
        key: ValueKey(studyset.id),
        create: (context) => CopyUpdatesBloc(
          PersonDependencies.of(context).explore,
          rootId: studyset.id,
        )..add(const CopyUpdatesEventChecked()),
        child: const _Banner(),
      );
    }
    return const SizedBox.shrink();
  }
}

class const _Banner() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return BlocConsumer<CopyUpdatesBloc, CopyUpdatesState>(
      listenWhen: (before, now) => now.outcome != null,
      listener: (context, state) {
        final message = switch (state.outcome) {
          CopyUpdated(:final version, toSettle: 0) => l10n.copyUpdated(
            version,
          ),
          CopyUpdated(:final version, :final toSettle) => [
            l10n.copyUpdated(version),
            l10n.copyUpdatedToSettle(toSettle),
          ].join(' '),
          _ => l10n.copyUpdateFailed,
        };
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      },
      builder: (context, state) => switch (state.update) {
        null => const SizedBox.shrink(),
        final update => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ColoredBox(
              color: theme.colorScheme.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                child: Row(
                  children: [
                    Icon(
                      LucideIcons.refreshCw,
                      size: 20,
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        l10n.copyUpdateOut(
                          update.version,
                          _summary(l10n, update),
                        ),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSecondaryContainer,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: state.taking
                          ? null
                          : () => context.read<CopyUpdatesBloc>().add(
                              const CopyUpdatesEventTaken(),
                            ),
                      child: Text(l10n.copyUpdate),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
          ],
        ),
      },
    );
  }

  static String _summary(AppLocalizations l10n, CopyUpdate update) =>
      update.isEmpty
      ? l10n.copyUpdateNothing
      : [
          if (update.changed > 0) l10n.copyUpdateChanged(update.changed),
          if (update.added > 0) l10n.copyUpdateAdded(update.added),
          if (update.withdrawn > 0) l10n.copyUpdateWithdrawn(update.withdrawn),
        ].join(', ');
}
