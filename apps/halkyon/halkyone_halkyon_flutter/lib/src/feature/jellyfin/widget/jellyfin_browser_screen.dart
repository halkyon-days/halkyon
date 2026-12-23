import 'dart:async';
import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/data/jellyfin_gateway.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/bloc/jellyfin_ties_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/model/single_levels.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/cover_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/jellyfin_connect.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/library_cover.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_picker.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Jellyfin for a studyset: at the top, what of the server the studyset is
/// tied to, a search, and the libraries of every kind, books among films,
/// shows and music (the developer's, 27 Nov 2026: one way in), a library of
/// books opening the books' screen; within, what [parentId] ([name]) holds.
/// A show, season or film can be tied to the studyset, to be found first
/// next time; a video opens to be watched. Without [studysetId], from the
/// Library, the libraries alone: one of books opens as there, any other
/// asks first which studyset it is for, as what it plays adds words to one.
/// Signed out, the form to connect.
class const JellyfinBrowserScreen({
  final String? studysetId,
  final String? parentId,
  final String? name,
  super.key,
}) extends StatefulWidget {
  @override
  State<JellyfinBrowserScreen> createState() => _JellyfinBrowserScreenState();
}

class _JellyfinBrowserScreenState() extends State<JellyfinBrowserScreen> {
  List<JellyfinItem>? _items;
  JellyfinProblem? _problem;
  final _search = TextEditingController();
  Timer? _debounce;
  List<JellyfinItem>? _found;
  String? _accountToken;

  late final _jellyfin = Dependencies.of(context).jellyfin;

  @override
  void initState() {
    super.initState();
    _jellyfin.state.addListener(_onState);
    unawaited(_jellyfin.open());
    _onState();
  }

  @override
  void dispose() {
    _jellyfin.state.removeListener(_onState);
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  /// Lists anew once signed in, and again with another account.
  void _onState() {
    final token = _jellyfin.account?.token;
    if (token == _accountToken) {
      return;
    }
    _accountToken = token;
    setState(() {
      _items = null;
      _found = null;
      _problem = null;
    });
    if (token != null) {
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    final jellyfin = _jellyfin;
    try {
      final top = widget.parentId == null
          ? [
              ...await jellyfin.libraries(),
              ...await jellyfin.bookLibraries(),
            ]
          : null;
      if (!mounted) {
        return;
      }
      // A server of one library, of books: its own screen, in this one's
      // place.
      if (top case [final only] when only.isBookLibrary) {
        context.pushReplacement(_booksOf(only));
        return;
      }
      final level = await withoutSingles(
        parentId: widget.parentId,
        top: () async => top!,
        within: jellyfin.children,
      );
      if (!mounted) {
        return;
      }
      setState(() => _items = level.items);
    } on JellyfinException catch (error) {
      if (mounted) {
        setState(() => _problem = error.problem);
      }
    }
  }

  void _searchFor(String term) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      try {
        final found = await _jellyfin.search(term);
        if (mounted && _search.text == term) {
          setState(() => _found = term.trim().isEmpty ? null : found);
        }
      } on JellyfinException catch (error) {
        if (mounted) {
          setState(() => _problem = error.problem);
        }
      }
    });
  }

  String _booksOf(JellyfinItem library) => RoutePaths.books(
    studysetId: widget.studysetId,
    parentId: library.id,
    name: library.name,
  );

  Future<void> _open(JellyfinItem item) async {
    // A song without lyrics has nothing to learn from (decided 2026-10-13).
    if (item.kind == JellyfinItemKind.audio && !item.hasLyrics) {
      return;
    }
    if (item.isBookLibrary) {
      unawaited(context.push(_booksOf(item)));
      return;
    }
    final studysetId =
        widget.studysetId ??
        await pickStudyset(
          context,
          title: AppLocalizations.of(context).jellyfinPickStudyset,
        );
    if (studysetId == null || !mounted) {
      return;
    }
    if (item.kind.isPlayed) {
      unawaited(context.push(RoutePaths.watch(studysetId, item.id)));
    } else {
      unawaited(
        context.push(
          RoutePaths.jellyfin(studysetId, parentId: item.id, name: item.name),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final jellyfin = _jellyfin;
    return _WithTies(
      studysetId: widget.studysetId,
      child: TopGradient(
        background: theme.colorScheme.surface,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          // The search grows out of its button, Ctrl+K opening it too
          // (the developer's, 27 Nov and 17 Dec 2026): at the top, for a
          // studyset, once signed in, as what it finds is watched for one.
          appBar: PreferredSize(
            preferredSize: const Size.fromHeight(kToolbarHeight),
            child: ValueListenableBuilder(
              valueListenable: jellyfin.state,
              builder: (context, state, _) => SearchAppBar(
                backgroundColor: Colors.transparent,
                systemOverlayStyle: TopGradient.overlayStyle(context),
                title: Text(widget.name ?? l10n.jellyfinBrowseTitle),
                searchable:
                    widget.parentId == null &&
                    widget.studysetId != null &&
                    state?.account != null,
                controller: _search,
                hintText: l10n.jellyfinSearchHint,
                onChanged: _searchFor,
              ),
            ),
          ),
          body: ValueListenableBuilder(
            valueListenable: jellyfin.state,
            builder: (context, state, _) {
              if (state == null) {
                return const Center(child: AppLoadingIndicator());
              }
              if (state.account == null) {
                return _Readable(
                  children: [
                    const SizedBox(height: 8),
                    SectionCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ExplainedTitle(
                            l10n.jellyfinTitle,
                            help:
                                '${l10n.jellyfinSubtitle}\n\n'
                                '${l10n.jellyfinPrivacy}',
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const JellyfinConnectForm(),
                        ],
                      ),
                    ),
                  ],
                );
              }
              final tied = widget.studysetId == null
                  ? const <JellyfinItem>[]
                  : context.watch<JellyfinTiesCubit>().state.items ?? [];
              final found = _found;
              final items = _items;
              final atTop = widget.parentId == null;
              // What a search finds is watched for a studyset.
              final searching = atTop && widget.studysetId != null;
              // What is tied, the search's own finds and a level's items.
              List<Widget> listed(List<JellyfinItem> items) => _slivers(
                items,
                studysetId: widget.studysetId,
                onOpen: (item) => unawaited(_open(item)),
              );
              // A long library's way back up (27 Nov 2026).
              return BackToTop(
                child: CustomScrollView(
                  slivers: [
                    if (found != null && searching) ...[
                      ...listed(found),
                      if (found.isEmpty)
                        _SliverMessage(text: l10n.jellyfinEmpty),
                    ] else ...[
                      if (atTop && tied.isNotEmpty) ...[
                        _SliverHeading(text: l10n.jellyfinTied),
                        ...listed(tied),
                      ],
                      if (_problem case final problem?)
                        _SliverMessage(
                          text: jellyfinProblemText(l10n, problem),
                        )
                      else if (items == null)
                        const SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(child: AppLoadingIndicator()),
                        )
                      else if (items.isEmpty)
                        _SliverMessage(text: l10n.jellyfinEmpty)
                      else ...[
                        // Named only below what is tied: alone, the
                        // libraries need no heading (the developer's list
                        // of 17 Dec 2026). Where the one library was
                        // skipped, what it holds stands here.
                        if (atTop && tied.isNotEmpty)
                          _SliverHeading(
                            text: items.first.kind == JellyfinItemKind.library
                                ? l10n.jellyfinLibraries
                                : l10n.jellyfinAll,
                          ),
                        ...listed(items),
                      ],
                    ],
                    const SliverToBoxAdapter(
                      child: SizedBox(height: 24),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// [child] with the ties of [studysetId] to the server, where it is given.
class const _WithTies({
  required final String? studysetId,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => switch (studysetId) {
    final studysetId? => BlocProvider(
      create: (context) => JellyfinTiesCubit(
        PersonDependencies.of(context).settings,
        Dependencies.of(context).jellyfin,
        studysetId,
      ),
      child: child,
    ),
    null => child,
  };
}

/// [items] as slivers: what is opened or has a poster in grids of covers as
/// wide as the window (albums' and artists' square), episodes and songs,
/// which are in an order and told apart by their names, in a list of
/// readable width; in this order, as a level's items are mostly of a kind.
List<Widget> _slivers(
  List<JellyfinItem> items, {
  required String? studysetId,
  required void Function(JellyfinItem item) onOpen,
}) {
  bool rowed(JellyfinItem item) =>
      item.kind == JellyfinItemKind.episode ||
      item.kind == JellyfinItemKind.audio;
  bool square(JellyfinItem item) =>
      item.kind == JellyfinItemKind.album ||
      item.kind == JellyfinItemKind.artist;
  final posters = [
    for (final item in items)
      if (!rowed(item) && !square(item)) item,
  ];
  final squares = [
    for (final item in items)
      if (square(item)) item,
  ];
  final rows = [
    for (final item in items)
      if (rowed(item)) item,
  ];
  return [
    for (final (covers, ratio) in [(posters, 2 / 3), (squares, 1.0)])
      if (covers.isNotEmpty)
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          sliver: SliverCoverGrid(
            aspectRatio: ratio,
            count: covers.length,
            itemBuilder: (context, index) => _ItemCard(
              item: covers[index],
              studysetId: studysetId,
              onTap: () => onOpen(covers[index]),
            ),
          ),
        ),
    if (rows.isNotEmpty)
      SliverLayoutBuilder(
        builder: (context, constraints) => SliverPadding(
          padding: EdgeInsets.symmetric(
            horizontal: max(
              16,
              (constraints.crossAxisExtent - readableContentMaxWidth) / 2,
            ),
          ),
          sliver: SliverList.builder(
            itemCount: rows.length,
            itemBuilder: (context, index) => _ItemTile(
              item: rows[index],
              studysetId: studysetId,
              onTap: () => onOpen(rows[index]),
            ),
          ),
        ),
      ),
  ];
}

class const _Readable({required final List<Widget> children})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: readableContentMaxWidth),
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: children,
      ),
    ),
  );
}

class const _SliverHeading({required final String text})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    ),
  );
}

class const _SliverMessage({required final String text})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(text, textAlign: TextAlign.center),
    ),
  );
}

/// What lists say of [item] beside its name.
List<String> _detailsOf(AppLocalizations l10n, JellyfinItem item) => [
  if (item.kind == JellyfinItemKind.episode &&
      item.seasonNumber != null &&
      item.episodeNumber != null)
    l10n.jellyfinEpisode(item.seasonNumber!, item.episodeNumber!),
  if (item.kind == JellyfinItemKind.album ||
      (item.kind == JellyfinItemKind.audio && !item.hasLyrics))
    ?item.artist,
  if (item.kind == JellyfinItemKind.audio && !item.hasLyrics)
    l10n.jellyfinNoLyrics,
  ?item.year?.toString(),
  if (item.runTime case final runTime? when item.kind == JellyfinItemKind.audio)
    '${runTime.inMinutes}:'
        '${(runTime.inSeconds % 60).toString().padLeft(2, '0')}'
  else if (item.runTime case final runTime?)
    '${runTime.inMinutes} min',
];

IconData _iconOf(JellyfinItem item) => switch (item.kind) {
  JellyfinItemKind.library => LucideIcons.library,
  JellyfinItemKind.folder => LucideIcons.folder,
  JellyfinItemKind.series || JellyfinItemKind.season => LucideIcons.tv,
  JellyfinItemKind.artist => LucideIcons.micVocal,
  JellyfinItemKind.album => LucideIcons.disc3,
  JellyfinItemKind.audio => LucideIcons.music,
  _ => LucideIcons.film,
};

/// Ties [item] to the studyset or unties it; nothing for what can't be tied.
class const _TieButton({required final JellyfinItem item})
    extends StatelessWidget {
  static bool isFor(JellyfinItem item) => switch (item.kind) {
    JellyfinItemKind.series ||
    JellyfinItemKind.season ||
    JellyfinItemKind.movie ||
    JellyfinItemKind.video ||
    JellyfinItemKind.artist ||
    JellyfinItemKind.album ||
    JellyfinItemKind.folder => true,
    _ => false,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final tied = context.select<JellyfinTiesCubit, bool>(
      (ties) => ties.state.isTied(item.id),
    );
    // Material 3's filled toggle: tied, filled in the primary colour; not
    // yet, tonal (the developer's list of 17 Dec 2026: the same thin link a
    // shade apart was hardly told apart)
    return IconButton.filledTonal(
      tooltip: tied ? l10n.jellyfinUntie : l10n.jellyfinTie,
      isSelected: tied,
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? theme.colorScheme.primary
              : theme.colorScheme.secondaryContainer,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? theme.colorScheme.onPrimary
              : theme.colorScheme.onSecondaryContainer,
        ),
      ),
      icon: const Icon(LucideIcons.link2),
      selectedIcon: const Icon(LucideIcons.link),
      onPressed: () => tied
          ? context.read<JellyfinTiesCubit>().untie(item.id)
          : context.read<JellyfinTiesCubit>().tie(item),
    );
  }
}

/// A library, folder, show, film or album as a cover, what can be tied to
/// the studyset with its button in the corner.
class const _ItemCard({
  required final JellyfinItem item,
  required final String? studysetId,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final details = _detailsOf(AppLocalizations.of(context), item).join(' · ');
    // tied to the studyset it is opened for; the Library's Jellyfin has none
    final tieable = studysetId != null && _TieButton.isFor(item);
    final isPlace =
        item.kind == JellyfinItemKind.library ||
        item.kind == JellyfinItemKind.folder;
    return CoverCard(
      title: item.name,
      subtitle: details.isEmpty ? null : details,
      onTap: onTap,
      corner: tieable ? _TieButton(item: item) : null,
      cover: Stack(
        fit: StackFit.expand,
        children: [
          if (item.kind == JellyfinItemKind.library)
            LibraryCover(
              library: item,
              fallback: ItemCover(
                item: item,
                title: item.name,
                icon: _iconOf(item),
                besideCorner: tieable,
              ),
            )
          else
            ItemCover(
              item: item,
              title: item.name,
              byline: item.artist ?? item.seriesName,
              icon: isPlace ? _iconOf(item) : null,
              besideCorner: tieable,
            ),
          if (item.progress case final progress?)
            Align(
              alignment: Alignment.bottomCenter,
              child: LinearProgressIndicator(value: progress, minHeight: 3),
            ),
        ],
      ),
      panel: item.overview == null
          ? null
          : (context) => CoverPanel(
              title: item.name,
              besideCorner: tieable,
              facts: [if (details.isNotEmpty) details],
              overview: item.overview,
            ),
    );
  }
}

/// An episode or song: its picture, name and what it is.
class const _ItemTile({
  required final JellyfinItem item,
  required final String? studysetId,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final jellyfin = Dependencies.of(context).jellyfin;
    final item = this.item;
    // Songs without lyrics are listed, greyed, and don't open.
    final silent = item.kind == JellyfinItemKind.audio && !item.hasLyrics;
    final image = item.hasImage ? jellyfin.imageOf(item, height: 120) : null;
    final details = _detailsOf(l10n, item);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      enabled: !silent,
      onTap: onTap,
      leading: SizedBox(
        width: 72,
        height: 48,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: ColoredBox(
            color: theme.colorScheme.surfaceContainerHighest,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (image != null)
                  Image.network(
                    '${image.url}',
                    headers: image.headers,
                    fit: BoxFit.cover,
                    errorBuilder: (imageContext, _, _) => const SizedBox(),
                  )
                else
                  Icon(
                    _iconOf(item),
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                if (item.progress case final progress?)
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 3,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      title: CutText(item.name, maxLines: 2),
      subtitle: details.isEmpty
          ? null
          : CutText(
              details.join(' · '),
              maxLines: 1,
            ),
      trailing: silent ? null : const Icon(LucideIcons.chevronRight),
    );
  }
}
