import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/data/jellyfin_gateway.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/bloc/device_settings_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/jellyfin_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/model/book_shelf.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/model/book_suggestions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/book_actions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/book_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/cover_card.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The books on the person's Jellyfin the studyset [studysetId], titled
/// [title], fits (`booksFitting`), offered, never added unasked: in an
/// outlined, tinted box, "Suggested from your Jellyfin" with a × sending
/// it away for the studyset on this device, each book a small cover with
/// its title and Add, a tap on it opening its sheet (the developer's lists
/// of 27 Nov and 17 Dec 2026). Nothing signed out of Jellyfin, where none
/// fits, where the server fails, or once sent away.
class const BookSuggestionsRow({
  required final String studysetId,
  required final String title,
  super.key,
}) extends StatelessWidget {
  /// How wide a book is in the row.
  static const chipWidth = 248.0;

  /// How wide its cover is.
  static const coverWidth = 40.0;

  /// How many show on a phone, one below the other.
  static const compactCount = 3;

  @override
  Widget build(BuildContext context) {
    if (context.select<DeviceSettingsBloc, bool>(
      (bloc) => bloc.state.hiddenBookSuggestions.contains(studysetId),
    )) {
      return const SizedBox.shrink();
    }
    return BlocProvider(
      create: (context) =>
          BookSuggestionsCubit(Dependencies.of(context).jellyfin)..look(title),
      child: BlocBuilder<BookSuggestionsCubit, List<Book>>(
        builder: (context, books) {
          if (books.isEmpty) {
            return const SizedBox.shrink();
          }
          final l10n = AppLocalizations.of(context);
          final theme = Theme.of(context);
          final colors = theme.colorScheme;
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.primaryContainer.withValues(alpha: 0.35),
                border: Border.all(
                  color: colors.primary.withValues(alpha: 0.4),
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 4, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          LucideIcons.libraryBig,
                          size: 18,
                          color: colors.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: CutText(
                            l10n.booksSuggested,
                            maxLines: 1,
                            style: theme.textTheme.titleSmall,
                          ),
                        ),
                        IconButton(
                          tooltip: l10n.booksSuggestedDismiss,
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(LucideIcons.x, size: 18),
                          onPressed: () =>
                              context.read<DeviceSettingsBloc>().add(
                                DeviceSettingsEventBookSuggestionsHidden(
                                  studysetId,
                                ),
                              ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    // On a phone one below the other, the first few, as a
                    // row sideways hid all but one (the developer's
                    // feedback of 18 Dec 2026); wider, in a row.
                    if (context.windowSize == WindowSize.compact)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: Column(
                          spacing: 8,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final book in books.take(compactCount))
                              SizedBox(
                                height: coverWidth * 3 / 2 + 16,
                                child: _Suggested(
                                  book: book,
                                  studysetId: studysetId,
                                ),
                              ),
                          ],
                        ),
                      )
                    else
                      SizedBox(
                        height: coverWidth * 3 / 2 + 16,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsetsDirectional.only(end: 8),
                          itemCount: books.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(width: 8),
                          itemBuilder: (context, index) => SizedBox(
                            width: chipWidth,
                            child: _Suggested(
                              book: books[index],
                              studysetId: studysetId,
                            ),
                          ),
                        ),
                      ),
                    // Every book of the server, for the studyset.
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton.icon(
                        onPressed: () => context.push(
                          RoutePaths.books(studysetId: studysetId),
                        ),
                        icon: const Icon(LucideIcons.arrowRight, size: 18),
                        label: Text(l10n.booksSuggestedBrowse),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// A book suggested: its small cover, title and author, and Add; a tap
/// opens its sheet, to read it or add it.
class const _Suggested({
  required final Book book,
  required final String studysetId,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final byline = bookByline(l10n, book);
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => unawaited(
          showBookSheet(
            context,
            book: book,
            use: null,
            studysetId: studysetId,
            onChanged: () {},
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: SizedBox(
                  width: BookSuggestionsRow.coverWidth,
                  height: BookSuggestionsRow.coverWidth * 3 / 2,
                  child: ItemCover(
                    item: book.item,
                    title: book.title,
                    byline: byline,
                    // Too small for a title drawn on it.
                    icon: LucideIcons.book,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CutText(
                      book.title,
                      maxLines: byline == null ? 2 : 1,
                      style: theme.textTheme.labelLarge,
                    ),
                    if (byline != null)
                      CutText(
                        byline,
                        maxLines: 1,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              TextButton(
                onPressed: book.isReadable
                    ? () => unawaited(
                        addBookToStudyset(
                          context,
                          book.item,
                          studysetId: studysetId,
                        ),
                      )
                    : null,
                child: Text(l10n.booksSuggestedAdd),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The books a studyset's title fits, looked for once among every book
/// on the person's Jellyfin; none until then, signed out, or failing.
class BookSuggestionsCubit(final JellyfinRepository _jellyfin)
    extends Cubit<List<Book>> {
  this : super(const []);

  /// Looks for the books [title] fits.
  Future<void> look(String title) async {
    await _jellyfin.open();
    if (_jellyfin.account == null || booksFittingWords(title).isEmpty) {
      return;
    }
    try {
      final books = booksFitting(
        title,
        Book.booksOf(await _jellyfin.allBooks()),
      );
      if (!isClosed) {
        emit(books);
      }
    } on JellyfinException {
      // Nothing offered: the studyset is the same without.
    }
  }
}
