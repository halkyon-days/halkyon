import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/data/jellyfin_gateway.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/book_uses.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/model/book_shelf.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/model/publisher_names.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/model/single_levels.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/book_actions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/book_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/cover_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/jellyfin_connect.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The books of the person's Jellyfin server (Halkyon's ADR 0048, D1, and
/// its amendment of 24 Nov 2026): what [parentId] ([name]) holds, at the
/// top the libraries of books, a level of one library or folder alone
/// skipped; their covers in a grid as wide as the window, those begun on
/// this device first. The search and the filters look through every book
/// within, at any depth, on the device. A tap shows a book's details, to
/// read it alone or add it to a studyset: [studysetId]'s where the books
/// were opened from one, else one the person picks. Formats Halkyon can't
/// open pale, saying so (D3). Signed out, the form to connect.
class const JellyfinBooksScreen({
  final String? studysetId,
  final String? parentId,
  final String? name,
  super.key,
}) extends StatefulWidget {
  @override
  State<JellyfinBooksScreen> createState() => _JellyfinBooksScreenState();
}

class _JellyfinBooksScreenState() extends State<JellyfinBooksScreen> {
  /// What the level holds.
  List<JellyfinItem>? _items;

  /// Every book within it, at any depth.
  List<Book> _books = const [];
  JellyfinProblem? _problem;
  String? _accountToken;
  var _filter = const BookFilter();

  /// The books begun on this device, the last read first; at the top alone.
  List<Book> _begun = const [];

  /// Where the books listed are in use, by id (D6, D9).
  Map<String, BookUse> _uses = const {};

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
      _books = const [];
      _begun = const [];
      _problem = null;
    });
    if (token != null) {
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    try {
      final level = await withoutSingles(
        parentId: widget.parentId,
        top: _jellyfin.bookLibraries,
        within: _jellyfin.books,
      );
      // Without libraries or folders the level is all there is.
      final all =
          level.items.every((item) => item.kind == JellyfinItemKind.book)
          ? level.items
          : await _jellyfin.allBooks(parentId: level.parentId);
      if (mounted) {
        setState(() {
          _items = level.items;
          _books = Book.booksOf(
            all.where((item) => item.kind == JellyfinItemKind.book),
          );
        });
        unawaited(_markBooks());
      }
    } on JellyfinException catch (error) {
      if (mounted) {
        setState(() => _problem = error.problem);
      }
    }
  }

  /// Finds which of the books were begun here, and where they are in use,
  /// after they show, and again once one was read or added.
  Future<void> _markBooks() async {
    final person = PersonDependencies.of(context);
    final books = {for (final book in _books) book.item.id: book};
    final items = [for (final book in books.values) book.item];
    final begun = widget.parentId == null
        ? await person.jellyfinBooks.begun(items)
        : const <JellyfinItem>[];
    if (mounted) {
      setState(() => _begun = [for (final item in begun) ?books[item.id]]);
    }
    final uses = await person.bookUses.of(items);
    if (mounted) {
      setState(() => _uses = uses);
    }
  }

  void _setFilter(BookFilter filter) => setState(() => _filter = filter);

  void _openFolder(JellyfinItem item) => unawaited(
    context.push(
      RoutePaths.books(
        studysetId: widget.studysetId,
        parentId: item.id,
        name: item.name,
      ),
    ),
  );

  Widget _card(Book book) => BookCard(
    book: book,
    studysetId: widget.studysetId,
    use: _uses[book.item.id],
    onChanged: () {
      if (mounted) {
        unawaited(_markBooks());
      }
    },
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return TopGradient(
      background: theme.colorScheme.surface,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        // The search grows out of its button, Ctrl+K opening it too
        // (the developer's, 27 Nov and 17 Dec 2026), once there are books.
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(kToolbarHeight),
          child: ValueListenableBuilder(
            valueListenable: _jellyfin.state,
            builder: (context, state, _) => SearchAppBar(
              backgroundColor: Colors.transparent,
              systemOverlayStyle: TopGradient.overlayStyle(context),
              title: Text(widget.name ?? l10n.booksTitle),
              searchable:
                  state?.account != null &&
                  _problem == null &&
                  (_items?.isNotEmpty ?? false),
              hintText: l10n.booksSearchHint,
              onChanged: (query) => _setFilter(_filter.searching(query)),
            ),
          ),
        ),
        body: ValueListenableBuilder(
          valueListenable: _jellyfin.state,
          builder: (context, state, _) {
            if (state == null) {
              return const Center(child: AppLoadingIndicator());
            }
            if (state.account == null) {
              return const _Connect();
            }
            if (_problem case final problem?) {
              return _Message(text: jellyfinProblemText(l10n, problem));
            }
            final items = _items;
            if (items == null) {
              return const Center(child: AppLoadingIndicator());
            }
            if (items.isEmpty) {
              return _Message(text: l10n.booksNone);
            }

            /// Within a readable width, centred.
            Widget readable(Widget child) => Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: readableContentMaxWidth,
                ),
                child: child,
              ),
            );
            // The filters go while reading onwards (27 Nov 2026).
            return ScrollHidingHeader(
              header: readable(
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: _BookFilters(
                    books: _books,
                    filter: _filter,
                    onChanged: _setFilter,
                  ),
                ),
              ),
              // A long shelf's way back up (27 Nov 2026).
              child: BackToTop(
                child: _filter.narrows ? _matches(l10n) : _level(items, l10n),
              ),
            );
          },
        ),
      ),
    );
  }

  /// The books the search and the filters leave, from every depth.
  Widget _matches(AppLocalizations l10n) {
    final found = [
      for (final book in _books)
        if (_filter.takes(book)) book,
    ];
    if (found.isEmpty) {
      return _Message(
        text: l10n.booksNothingMatches,
        // What is typed stays in the field, so it is cleared there.
        action: _filter.query.trim().isEmpty
            ? TextButton(
                onPressed: () => _setFilter(const BookFilter()),
                child: Text(l10n.booksClearFilters),
              )
            : null,
      );
    }
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          sliver: SliverCoverGrid(
            count: found.length,
            itemBuilder: (context, index) => _card(found[index]),
          ),
        ),
      ],
    );
  }

  /// What the level holds: at the top the books begun first, then its
  /// libraries or folders, then its books.
  Widget _level(List<JellyfinItem> items, AppLocalizations l10n) {
    final books = {for (final book in _books) book.item.id: book};
    final shown = [
      for (final item in items)
        if (item.kind != JellyfinItemKind.book) item,
      for (final item in items)
        if (item.kind == JellyfinItemKind.book) item,
    ];
    return CustomScrollView(
      slivers: [
        if (_begun.isNotEmpty) ...[
          _SliverHeading(text: l10n.booksContinue),
          SliverToBoxAdapter(
            child: CoverRow(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              count: _begun.length,
              itemBuilder: (context, index) => _card(_begun[index]),
            ),
          ),
          _SliverHeading(text: l10n.booksAll),
        ],
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          sliver: SliverCoverGrid(
            count: shown.length,
            itemBuilder: (context, index) {
              final item = shown[index];
              if (item.kind == JellyfinItemKind.book) {
                return _card(books[item.id] ?? Book(item));
              }
              return CoverCard(
                title: item.name,
                cover: ItemCover(
                  item: item,
                  title: item.name,
                  icon: item.kind == JellyfinItemKind.library
                      ? LucideIcons.libraryBig
                      : LucideIcons.folder,
                ),
                onTap: () => _openFolder(item),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// The filters the books offer, as every list's (ADR 0061): only those any
/// of them has a value for.
class const _BookFilters({
  required final List<Book> books,
  required final BookFilter filter,
  required final ValueChanged<BookFilter> onChanged,
}) extends StatefulWidget {
  @override
  State<_BookFilters> createState() => _BookFiltersState();
}

class _BookFiltersState() extends State<_BookFilters> {
  /// What the books offer to choose, worked out once for them rather than
  /// with every letter typed and every value chosen.
  late var _values = _valuesOf(widget.books);

  static Map<BookFacet, List<FilterValue>> _valuesOf(List<Book> books) => {
    for (final facet in BookFacet.values) facet: facet.valuesOf(books),
  };

  @override
  void didUpdateWidget(_BookFilters oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.books, widget.books)) {
      _values = _valuesOf(widget.books);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final _BookFilters(:books, :filter, :onChanged) = widget;
    String labelOf(BookFacet facet, String value) =>
        facet == BookFacet.publisher && value == selfPublished
        ? l10n.booksSelfPublished
        : facet.labelOf(value);
    final chips = [
      for (final (facet, icon, name) in [
        (BookFacet.author, LucideIcons.userPen, l10n.booksAuthor),
        (BookFacet.publisher, LucideIcons.building2, l10n.booksPublisher),
        (BookFacet.genre, LucideIcons.shapes, l10n.booksGenre),
        (BookFacet.year, LucideIcons.calendar, l10n.booksYear),
        (BookFacet.format, LucideIcons.file, l10n.booksFormat),
      ])
        if (_values[facet]! case final values when values.isNotEmpty)
          ListFilterChip(
            icon: icon,
            label: filterLabel(name, {
              for (final value in filter.of(facet))
                if (facet == BookFacet.author) value else labelOf(facet, value),
            }),
            narrows: filter.of(facet).isNotEmpty,
            onOpen: () => showFilterValuesSheet(
              context,
              title: name,
              values: values,
              labelOf: (value) => labelOf(facet, value),
              chosen: filter.of(facet),
              onChanged: (chosen) => onChanged(filter.choosing(facet, chosen)),
            ),
          ),
      if (books.any((book) => !book.isReadable) &&
          books.any((book) => book.isReadable))
        ListFilterChip(
          icon: LucideIcons.bookOpenCheck,
          label: l10n.booksOnlyReadable,
          narrows: filter.onlyReadable,
          onOpen: () => onChanged(filter.readable(only: !filter.onlyReadable)),
        ),
    ];
    return chips.isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 8),
            child: ListFilters(children: chips),
          );
  }
}

/// A book: its cover, title and authors, and where it is in use; a tap
/// opens its sheet, to read it or add it to [studysetId].
class const BookCard({
  required final Book book,
  required final String? studysetId,
  required final BookUse? use,
  required final VoidCallback onChanged,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final book = this.book;
    final byline = bookByline(l10n, book);
    final facts = bookFacts(l10n, book);
    final marks = bookMarks(l10n, use);
    void open() => unawaited(
      showBookSheet(
        context,
        book: book,
        use: use,
        studysetId: studysetId,
        onChanged: onChanged,
      ),
    );
    return CoverCard(
      title: book.title,
      subtitle: book.isReadable
          ? byline
          : l10n.booksCantOpen((book.item.format ?? '?').toUpperCase()),
      mark: marks.firstOrNull,
      dimmed: !book.isReadable,
      cover: ItemCover(item: book.item, title: book.title, byline: byline),
      onTap: open,
      panel: (context) => CoverPanel(
        title: book.title,
        facts: [?byline, ...facts, ...marks],
        overview: book.item.overview,
        actions: [
          if (book.isReadable) ...[
            IconButton(
              tooltip: l10n.booksRead,
              icon: const Icon(LucideIcons.bookOpen),
              onPressed: () async {
                await readBook(context, book, studysetId: studysetId);
                onChanged();
              },
            ),
            IconButton(
              tooltip: studysetId == null ? l10n.booksAdd : l10n.booksAddHere,
              icon: const Icon(LucideIcons.bookPlus),
              onPressed: () async {
                await addBookToStudyset(
                  context,
                  book.item,
                  studysetId: studysetId,
                );
                onChanged();
              },
            ),
          ],
        ],
      ),
    );
  }
}

class const _Connect() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: readableContentMaxWidth),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.jellyfinTitle,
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
        ),
      ),
    );
  }
}

class const _SliverHeading({required final String text})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SliverToBoxAdapter(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    ),
  );
}

class const _Message({required final String text, final Widget? action})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(text, textAlign: TextAlign.center),
          ?action,
        ],
      ),
    ),
  );
}
