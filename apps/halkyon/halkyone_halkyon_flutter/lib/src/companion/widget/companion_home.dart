import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_companion/sent_passage.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/companion/data/sent_passages.dart';
import 'package:halkyone_halkyon_flutter/src/companion/data/web_app_address.dart';
import 'package:halkyone_halkyon_flutter/src/companion/widget/companion_panel.dart';
import 'package:halkyone_halkyon_flutter/src/companion/widget/companion_settings_screen.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// The reading companion's page (Halkyon's ADR 0047, D13): the studyset the
/// person reads for on top, then the panel writing flashcards and notes
/// beside the page text is sent from ([CompanionPanel], step 4a); until one
/// is chosen, or while it is changed from its card, their studysets with
/// their topics to choose it from, narrowed by a search; Settings behind
/// the cogs. Archived and locked studysets aren't offered, nor anything
/// inside them.
class const CompanionHome({super.key}) extends StatefulWidget {
  @override
  State<CompanionHome> createState() => _CompanionHomeState();
}

class _CompanionHomeState() extends State<CompanionHome> {
  late final _search = TextEditingController()
    ..addListener(() => setState(() {}));
  late final _studysets = PersonDependencies.of(
    context,
  ).studysets.watchAll();
  final _clips = SentClips();
  StreamSubscription<SentPassage>? _sent;

  /// Whether the studysets show to choose another from.
  var _changing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sent ??= context.read<SentPassages>().sent.listen(_clips.add);
  }

  @override
  void dispose() {
    unawaited(_sent?.cancel());
    _clips.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _choose(String id) async {
    await PersonDependencies.of(context).chosenStudyset.choose(id);
    if (mounted) {
      setState(() => _changing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: [
          const _OpenInWebApp(),
          IconButton(
            tooltip: l10n.settingsTitle,
            icon: const Icon(LucideIcons.settings),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (context) => const CompanionSettingsScreen(),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _FirstSyncLine(),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _body() => StreamBuilder(
    stream: _studysets,
    builder: (context, snapshot) {
      final all = snapshot.data;
      if (all == null) {
        return const Center(child: AppLoadingIndicator());
      }
      final rows = _rowsOf(all);
      final chosen = PersonDependencies.of(context).chosenStudyset.id;
      final chosenRow = rows
          .where((row) => row.studyset.id == chosen)
          .firstOrNull;
      if (chosenRow != null && !_changing) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: _ChosenCard(
                row: chosenRow,
                onTap: () => setState(() => _changing = true),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: CompanionPanel(
                key: ValueKey(chosenRow.studyset.id),
                studysetId: chosenRow.studyset.id,
                clips: _clips,
              ),
            ),
          ],
        );
      }
      return _StudysetChoice(
        rows: rows,
        chosen: chosen,
        search: _search,
        onChosen: _choose,
      );
    },
  );
}

/// While this browser's first sync still runs, a line saying more is on its
/// way, so that the studysets shown so far don't look like all there are
/// (Halkyon's ADR 0047, D18, P6).
class const _FirstSyncLine() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final sync = PersonDependencies.of(context).sync;
    return StreamBuilder(
      stream: sync.statusChanges,
      initialData: sync.status,
      builder: (context, snapshot) {
        if (snapshot.requireData.syncedHere) {
          return const SizedBox.shrink();
        }
        final theme = Theme.of(context);
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text(
            AppLocalizations.of(context).companionStillArriving,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        );
      },
    );
  }
}

/// A studyset offered, with how deep it sits and the titles above it.
class const _Row(
  final Studyset studyset,
  final int depth,
  final List<String> above,
) {
  String get title => studyset.content.title;

  /// Its title after those above it: `Japanese › JLPT N3`.
  String get path => [...above, title].join(' › ');
}

/// Every studyset offered, in the library's tree order.
List<_Row> _rowsOf(List<Studyset> all) {
  final rows = <_Row>[];
  void add(Studyset studyset, int depth, List<String> above) {
    if (studyset.isArchived || studyset.isLocked) {
      return;
    }
    final row = _Row(studyset, depth, above);
    rows.add(row);
    for (final child in childrenOf(studyset.id, all)) {
      add(child, depth + 1, [...above, row.title]);
    }
  }

  for (final studyset in topLevel(all)) {
    add(studyset, 0, const []);
  }
  return rows;
}

class const _StudysetChoice({
  required final List<_Row> rows,
  required final String? chosen,
  required final TextEditingController search,
  required final ValueChanged<String> onChosen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final chosenRow = rows
        .where((row) => row.studyset.id == chosen)
        .firstOrNull;
    final query = search.text.trim().toLowerCase();
    final shown = query.isEmpty
        ? rows
        : rows.where((row) => row.title.toLowerCase().contains(query)).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: switch (chosenRow) {
            final row? => _ChosenCard(row: row),
            null => Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                l10n.companionChooseStudyset,
                style: theme.textTheme.bodyLarge,
              ),
            ),
          },
        ),
        const Divider(height: 1),
        if (rows.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
            child: ListSearchBar(
              controller: search,
              hintText: l10n.companionSearch,
            ),
          ),
        Expanded(
          child: rows.isEmpty || shown.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    rows.isEmpty
                        ? l10n.companionNoStudysets
                        : l10n.companionNoMatches,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                )
              : ListView.builder(
                  itemCount: shown.length,
                  itemBuilder: (context, index) {
                    final row = shown[index];
                    final selected = row.studyset.id == chosen;
                    return ListTile(
                      // Indented by depth in the tree, flat while searching,
                      // where the titles above say where it sits.
                      contentPadding: EdgeInsetsDirectional.only(
                        start: 16.0 + (query.isEmpty ? row.depth * 16 : 0),
                        end: 16,
                      ),
                      selected: selected,
                      title: Text(
                        row.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: query.isNotEmpty && row.above.isNotEmpty
                          ? Text(
                              row.above.join(' › '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            )
                          : null,
                      trailing: selected ? const Icon(LucideIcons.check) : null,
                      onTap: () => onChosen(row.studyset.id),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// The studyset read for, with where it sits; a tap, where given, changes
/// it.
class const _ChosenCard({required final _Row row, final VoidCallback? onTap})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Card.filled(
    key: const ValueKey('chosen-studyset'),
    margin: EdgeInsets.zero,
    child: ListTile(
      leading: const Icon(LucideIcons.bookOpen),
      title: Text(row.path, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: onTap == null
          ? null
          : Tooltip(
              message: AppLocalizations.of(context).companionChangeStudyset,
              child: const Icon(LucideIcons.chevronsUpDown),
            ),
      onTap: onTap,
    ),
  );
}

/// *Open in the web app*: the chosen studyset there, or its library, in a
/// tab of its own, for all the companion doesn't keep (Halkyon's ADR 0047,
/// D18, P4). Shown only where the instance serves a web app.
class const _OpenInWebApp() extends StatefulWidget {
  @override
  State<_OpenInWebApp> createState() => _OpenInWebAppState();
}

class _OpenInWebAppState() extends State<_OpenInWebApp> {
  late final _address = Dependencies.of(context).webAppAddress.address;

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _address,
    builder: (context, snapshot) {
      final app = snapshot.data;
      if (app == null) {
        return const SizedBox.shrink();
      }
      return IconButton(
        tooltip: AppLocalizations.of(context).companionOpenInWebApp,
        icon: const Icon(LucideIcons.externalLink),
        onPressed: () => unawaited(
          launchUrl(
            WebAppAddress.linkOf(
              app,
              studysetId: PersonDependencies.of(context).chosenStudyset.id,
            ),
            webOnlyWindowName: '_blank',
          ),
        ),
      );
    },
  );
}
