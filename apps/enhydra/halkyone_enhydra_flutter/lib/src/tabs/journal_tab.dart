import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_enhydra_flutter/l10n/app_localizations.dart';
import 'package:halkyone_enhydra_flutter/src/app/enhydra_paths.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/bloc/journal_cubit.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/model/dream.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/model/journal.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/widget/journal_texts.dart';
import 'package:halkyone_enhydra_flutter/src/tabs/tab_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The Journal (ADR 0038, D14): the dreams the person wrote down, the
/// newest first by month, found by a search over their titles, texts and
/// labels (without case or accents, as Explore's) and filtered by their
/// marks; each opens to read and edit, and *+* writes a new one. Empty, it
/// says that what is written is sealed on the device.
class const JournalTab({super.key}) extends StatefulWidget {
  @override
  State<JournalTab> createState() => _JournalTabState();
}

class _JournalTabState() extends State<JournalTab> {
  var _query = '';
  var _marks = <DreamMark>{};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final journal = context.watch<JournalCubit>().state;
    final months = dreamsByMonth(
      findDreams(journal.dreams, query: _query, marks: _marks),
    );
    return TabScreen(
      title: l10n.shellTabJournal,
      floatingActionButton: FloatingActionButton(
        tooltip: l10n.journalAdd,
        onPressed: () => context.push(EnhydraPaths.newDream),
        child: const Icon(LucideIcons.plus),
      ),
      body: !journal.loaded
          ? const SizedBox.shrink()
          : journal.dreams.isEmpty
          ? const _Empty()
          : CardColumn(
              children: [
                TextField(
                  maxLength: TextLimits.search,
                  buildCounter: nearLimitCounter,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(LucideIcons.search),
                    hintText: l10n.journalSearch,
                    border: const OutlineInputBorder(),
                  ),
                  onChanged: (query) => setState(() => _query = query),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final mark in DreamMark.values)
                      FilterChip(
                        showCheckmark: false,
                        avatar: Icon(markIcon(mark)),
                        label: Text(markText(l10n, mark)),
                        selected: _marks.contains(mark),
                        onSelected: (on) => setState(
                          () => _marks = on
                              ? {..._marks, mark}
                              : ({..._marks}..remove(mark)),
                        ),
                      ),
                  ],
                ),
                if (months.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      l10n.journalNoMatch,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                for (final month in months)
                  SectionCard(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        CardHeading(
                          DateFormat.yMMMM(locale).format(month.month),
                        ),
                        for (final stored in month.dreams) DreamTile(stored),
                      ],
                    ),
                  ),
                // Room for the button floating over the list's end.
                const SizedBox(height: 72),
              ],
            ),
    );
  }
}

/// A dream in the Journal: its title or first line, its night and its
/// marks; it opens to read.
class const DreamTile(final StoredDream stored, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final dream = stored.dream;
    return ListTile(
      leading: Icon(
        dream.has(DreamMark.lucid)
            ? markIcon(DreamMark.lucid)
            : LucideIcons.moon,
      ),
      title: Text(
        dreamHeading(dream),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        [
          nightText(context, dream.night),
          for (final mark in DreamMark.values)
            if (dream.has(mark)) markText(l10n, mark),
        ].join(' · '),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      onTap: () => context.push(EnhydraPaths.dream(stored.id)),
    );
  }
}

/// The Journal before its first dream: what it is for, and that what is
/// written is sealed on the device.
class const _Empty() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                LucideIcons.moonStar,
                size: 48,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                l10n.journalEmptyTitle,
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                l10n.journalEmpty,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
