import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_enhydra_flutter/l10n/app_localizations.dart';
import 'package:halkyone_enhydra_flutter/src/app/enhydra_paths.dart';
import 'package:halkyone_enhydra_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/bloc/library_cubit.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/bloc/listening_cubit.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/model/library.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/model/library_catalogue.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/widget/library_widgets.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/bloc/practice_cubit.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/bloc/sitting_cubit.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/widget/practice_widgets.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A library item's page in Explore (ADR 0038, D16): what it is and who
/// speaks it, its recordings to choose from, its heart making it a
/// favourite, Play, keeping it on the device and removing it again, and for
/// a sound, sitting in silence with it looped; at its foot, its credit and
/// licence. One gone from the library says so.
class const LibraryItemScreen({
  required final String itemId,
  final String? courseId,
  super.key,
}) extends StatefulWidget {
  @override
  State<LibraryItemScreen> createState() => _LibraryItemScreenState();
}

class _LibraryItemScreenState() extends State<LibraryItemScreen> {
  int _recording = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final library = context.watch<LibraryCubit>().state;
    final item = library.catalogue.itemById(widget.itemId);
    final favouriteId = libraryPracticeId(widget.itemId);
    final favourite = context.select<PracticeCubit, bool>(
      (cubit) => cubit.state.settings.isFavourite(favouriteId),
    );
    final audio = item?.audio[_recording.clamp(0, item.audio.length - 1)];
    return TopGradient(
      background: theme.colorScheme.surface,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          systemOverlayStyle: TopGradient.overlayStyle(context),
          title: Text(item?.title ?? ''),
          actions: [
            if (item != null)
              IconButton(
                tooltip: favourite
                    ? l10n.practiceUnfavourite
                    : l10n.practiceFavourite,
                isSelected: favourite,
                icon: const Icon(LucideIcons.heart),
                // Filled, which Lucide has no heart for.
                selectedIcon: Icon(
                  Icons.favorite,
                  color: theme.colorScheme.primary,
                ),
                onPressed: () => _toggleFavourite(context, favouriteId),
              ),
            const SizedBox(width: 4),
          ],
        ),
        body: item == null || audio == null
            ? Center(child: Text(l10n.libraryGone))
            : Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: readableContentMaxWidth,
                  ),
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      16,
                      16,
                      16 + FlushNavigationBar.coverOf(context),
                    ),
                    children: [
                      Row(
                        children: [
                          CategoryBadge(item.category, size: 56),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  categoryName(
                                    context,
                                    library.catalogue,
                                    item.category,
                                  ),
                                  style: theme.textTheme.labelLarge,
                                ),
                                if (item.speaker case final speaker?)
                                  Text(l10n.libraryWith(speaker)),
                                Text(
                                  l10n.librarySpokenIn(
                                    languageName(l10n, item.language),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (item.description case final description?) ...[
                        const SizedBox(height: 16),
                        Text(description, style: theme.textTheme.bodyLarge),
                      ],
                      if (item.audio.length > 1) ...[
                        const SizedBox(height: 24),
                        Text(
                          l10n.libraryRecording,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final (index, recording) in item.audio.indexed)
                              ChoiceChip(
                                label: Text(
                                  recording.label ??
                                      l10n.minutes(minutesOf(recording)),
                                ),
                                selected: index == _recording,
                                onSelected: (_) =>
                                    setState(() => _recording = index),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        icon: const Icon(LucideIcons.play),
                        label: Text(
                          '${l10n.libraryPlay} · '
                          '${l10n.minutes(minutesOf(audio))}',
                        ),
                        onPressed: () => unawaited(
                          context.push(
                            EnhydraPaths.listening,
                            extra: ListeningPlan(
                              item: item,
                              audio: audio,
                              courseId: widget.courseId,
                            ),
                          ),
                        ),
                      ),
                      if (item.category == soundCategory) ...[
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          icon: const Icon(LucideIcons.timer),
                          label: Text(l10n.librarySitWithSound),
                          onPressed: () => startSitting(
                            context,
                            SittingPlan(
                              minutes: context
                                  .read<PracticeCubit>()
                                  .state
                                  .settings
                                  .timerMinutes,
                              sound: (item: item.id, file: audio.file),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      _Keeping(audio),
                      const SizedBox(height: 24),
                      _Credit(item),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Future<void> _toggleFavourite(BuildContext context, String id) async {
    final cubit = context.read<PracticeCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final keysMissing = AppLocalizations.of(context).keysMissing;
    try {
      await cubit.writeSettings(cubit.state.settings.toggleFavourite(id));
    } on KeysMissing {
      messenger.showSnackBar(SnackBar(content: Text(keysMissing)));
    }
  }
}

/// Keeping [audio] on the device, or removing it again.
class const _Keeping(final LibraryAudio audio) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<LibraryCubit>().state;
    if (state.keeping.contains(audio.file)) {
      return TextButton.icon(
        icon: const SizedBox.square(
          dimension: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        label: Text(l10n.libraryKeeping),
        onPressed: null,
      );
    }
    if (state.kept.contains(audio.file)) {
      return TextButton.icon(
        icon: const Icon(LucideIcons.trash2),
        label: Text(l10n.libraryRemove),
        onPressed: () =>
            unawaited(context.read<LibraryCubit>().delete(audio.file)),
      );
    }
    return TextButton.icon(
      icon: const Icon(LucideIcons.download),
      label: Text(l10n.libraryKeep),
      onPressed: () => _keep(context),
    );
  }

  Future<void> _keep(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = AppLocalizations.of(context).libraryKeepFailed;
    try {
      await context.read<LibraryCubit>().keep(audio.file);
    } on Object {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
  }
}

/// Whom [item] is credited to, and under which licence.
class const _Credit(final LibraryItem item) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${l10n.libraryCredit}: ${item.credit}', style: style),
        Text(
          '${l10n.libraryLicence}: ${item.licence}'
          '${item.licenceUrl == null ? '' : ' (${item.licenceUrl})'}',
          style: style,
        ),
      ],
    );
  }
}
