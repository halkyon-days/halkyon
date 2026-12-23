import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_enhydra_flutter/l10n/app_localizations.dart';
import 'package:halkyone_enhydra_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_enhydra_flutter/src/feature/practice/model/practice.dart';
import 'package:halkyone_enhydra_flutter/src/feature/practice/widget/practice_texts.dart';
import 'package:halkyone_enhydra_flutter/src/feature/settings/model/enhydra_settings.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/bloc/practice_cubit.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/bloc/sitting_cubit.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/widget/practice_widgets.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A practice's page in Explore (ADR 0038, D10): what it is, how it goes
/// (its cues in order), its lengths to choose from, its heart making it a
/// favourite, and Start. A practice this version doesn't have says so.
class const PracticeScreen({required final String practiceId, super.key})
    extends StatefulWidget {
  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState() extends State<PracticeScreen> {
  int? _minutes;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final practice = practiceById(widget.practiceId);
    final settings = context.select<PracticeCubit, EnhydraSettings>(
      (cubit) => cubit.state.settings,
    );
    final favourite = settings.isFavourite(widget.practiceId);
    final texts = practice == null ? null : practiceTexts(l10n, practice);
    final minutes = _minutes ?? practice?.lengths.first;
    return TopGradient(
      background: theme.colorScheme.surface,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          systemOverlayStyle: TopGradient.overlayStyle(context),
          title: Text(texts?.title ?? ''),
          actions: [
            if (practice != null)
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
                onPressed: () => _toggleFavourite(context, practice),
              ),
            const SizedBox(width: 4),
          ],
        ),
        body: practice == null || texts == null || minutes == null
            ? Center(child: Text(l10n.practiceGone))
            : Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: readableContentMaxWidth,
                  ),
                  child: ListView(
                    // Room at the end for the navigation bar and its fade at
                    // the foot: the page is in Explore's tab.
                    padding: EdgeInsets.fromLTRB(
                      16,
                      16,
                      16,
                      16 + FlushNavigationBar.coverOf(context),
                    ),
                    children: [
                      Row(
                        children: [
                          Icon(kindIcon(practice.kind), size: 20),
                          const SizedBox(width: 8),
                          Text(
                            kindText(l10n, practice.kind),
                            style: theme.textTheme.labelLarge,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(texts.summary, style: theme.textTheme.bodyLarge),
                      const SizedBox(height: 24),
                      Text(
                        l10n.practiceHowItGoes,
                        style: theme.textTheme.titleMedium,
                      ),
                      for (final (index, cue) in texts.cues.indexed)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            radius: 14,
                            child: Text('${index + 1}'),
                          ),
                          title: Text(cue),
                        ),
                      const SizedBox(height: 16),
                      Text(
                        l10n.practiceLength,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final length in practice.lengths)
                            ChoiceChip(
                              label: Text(l10n.minutes(length)),
                              selected: length == minutes,
                              onSelected: (_) =>
                                  setState(() => _minutes = length),
                            ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        icon: const Icon(LucideIcons.play),
                        label: Text(l10n.practiceStart),
                        onPressed: () => startSitting(
                          context,
                          SittingPlan(
                            practiceId: practice.id,
                            minutes: minutes,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Future<void> _toggleFavourite(BuildContext context, Practice practice) async {
    final cubit = context.read<PracticeCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    try {
      await cubit.writeSettings(
        cubit.state.settings.toggleFavourite(practice.id),
      );
    } on KeysMissing {
      messenger.showSnackBar(SnackBar(content: Text(l10n.keysMissing)));
    }
  }
}
