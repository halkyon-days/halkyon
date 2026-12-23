import 'package:go_router/go_router.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/book_uses.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/model/book_shelf.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/book_actions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/cover_card.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Who wrote [book], as its card says it; null where nobody is named.
String? bookByline(AppLocalizations l10n, Book book) =>
    switch (book.authors.join(', ')) {
      '' => null,
      final authors when book.hasMoreAuthors => l10n.booksMoreAuthors(authors),
      final authors => authors,
    };

/// What else is known of [book], a line each.
List<String> bookFacts(AppLocalizations l10n, Book book) {
  final item = book.item;
  return [
    if ([...book.publishers, ?item.year?.toString()] case final line
        when line.isNotEmpty)
      line.join(' · '),
    if (item.genres.isNotEmpty) item.genres.join(', '),
    if (!book.isReadable)
      l10n.booksCantOpen((item.format ?? '?').toUpperCase())
    else
      [
        if (item.format case final format?) format.toUpperCase(),
        if (item.size case final size?)
          '${(size / 1e6).toStringAsFixed(size < 10e6 ? 1 : 0)} MB',
      ].join(' · '),
  ];
}

/// Where a book is in use, a line each.
List<String> bookMarks(AppLocalizations l10n, BookUse? use) => [
  if (use?.studysets case final titles? when titles.isNotEmpty)
    l10n.booksInStudyset(titles.join(', ')),
  if (use?.onExplore case final titles? when titles.isNotEmpty)
    l10n.booksOnExplore(titles.join(', ')),
];

/// Opens [book] to be read alone (Halkyon's ADR 0048, D4).
Future<void> readBook(
  BuildContext context,
  Book book, {
  required String? studysetId,
}) async {
  await context.push(
    RoutePaths.readBook(book.item.id, studysetId: studysetId),
  );
}

/// Everything known of [book], with Read and Add to a studyset
/// ([studysetId]'s where the books were opened from one) where Halkyon can
/// open it. [onChanged] is told once it was read or added.
Future<void> showBookSheet(
  BuildContext context, {
  required Book book,
  required BookUse? use,
  required String? studysetId,
  required VoidCallback onChanged,
}) => showAdaptiveSheet<void>(
  context,
  builder: (sheetContext) {
    final l10n = AppLocalizations.of(sheetContext);
    final theme = Theme.of(sheetContext);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final byline = bookByline(l10n, book);
    return SheetScaffold(
      title: book.title,
      footer: !book.isReadable
          ? null
          : OverflowBar(
              alignment: MainAxisAlignment.end,
              overflowAlignment: OverflowBarAlignment.end,
              spacing: 8,
              overflowSpacing: 8,
              children: [
                OutlinedButton.icon(
                  icon: const Icon(LucideIcons.bookPlus, size: 18),
                  label: Text(
                    studysetId == null ? l10n.booksAdd : l10n.booksAddHere,
                  ),
                  onPressed: () async {
                    Navigator.of(sheetContext).pop();
                    await addBookToStudyset(
                      context,
                      book.item,
                      studysetId: studysetId,
                    );
                    onChanged();
                  },
                ),
                FilledButton.icon(
                  icon: const Icon(LucideIcons.bookOpen, size: 18),
                  label: Text(l10n.booksRead),
                  onPressed: () async {
                    Navigator.of(sheetContext).pop();
                    await readBook(context, book, studysetId: studysetId);
                    onChanged();
                  },
                ),
              ],
            ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // A tap shows it over the whole window, as a profile's
              // picture (the developer's feedback of 18 Dec 2026).
              Semantics(
                button: book.item.hasImage,
                child: GestureDetector(
                  onTap: book.item.hasImage
                      ? () => showCoverPicture(
                          context,
                          item: book.item,
                          label: book.title,
                        )
                      : null,
                  child: MouseRegion(
                    cursor: book.item.hasImage
                        ? SystemMouseCursors.zoomIn
                        : MouseCursor.defer,
                    child: Hero(
                      tag: coverTag(book.item),
                      child: SizedBox(
                        width: 120,
                        height: 180,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: ItemCover(
                            item: book.item,
                            title: book.title,
                            byline: byline,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (byline != null)
                      Text(byline, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 4),
                    for (final fact in bookFacts(l10n, book))
                      Text(fact, style: muted),
                    if (book.isbn case final isbn?)
                      SelectableText('ISBN $isbn', style: muted),
                    for (final mark in bookMarks(l10n, use))
                      Text(
                        mark,
                        style: muted?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (book.item.overview case final overview?) ...[
            const SizedBox(height: 16),
            Text(overview),
          ],
          const SizedBox(height: 16),
        ],
      ),
    );
  },
);
