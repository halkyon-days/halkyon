import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/bloc/book_reader_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/book_actions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/jellyfin_connect.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/widget/pdf_reader_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A book of the person's Jellyfin server read alone, in the whole window
/// (Halkyon's ADR 0048, D4): the reader without its panels, which need a
/// studyset, and *Add to a studyset* in its bar ([studysetId]'s where the
/// books were opened from a studyset).
class const BookReaderScreen({
  required final String itemId,
  final String? studysetId,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => BookReaderCubit(
      Dependencies.of(context).jellyfin,
      PersonDependencies.of(context).jellyfinBooks,
      Dependencies.of(context).pdfEngine,
      itemId,
      (book) => fetchBook(context, book),
    ),
    child: _Opening(studysetId: studysetId),
  );
}

/// Opens the book once the screen is up, so the questions it may ask have a
/// screen to show over.
class const _Opening({required final String? studysetId})
    extends StatefulWidget {
  @override
  State<_Opening> createState() => _OpeningState();
}

class _OpeningState() extends State<_Opening> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(context.read<BookReaderCubit>().open());
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<BookReaderCubit, BookReaderState>(
      builder: (context, state) => switch (state) {
        BookReaderStateReady(:final book, :final bytes) => DocumentReader(
          document: state.document,
          chapters: state.chapters,
          startPage: state.startPage,
          title: book.name,
          onPageShown: (page) => context.read<BookReaderCubit>().shown(page),
          action: (
            icon: LucideIcons.bookPlus,
            label: widget.studysetId == null
                ? l10n.booksAdd
                : l10n.booksAddHere,
            onPressed: () => unawaited(
              addBookToStudyset(
                context,
                book,
                studysetId: widget.studysetId,
                bytes: bytes,
              ),
            ),
          ),
        ),
        BookReaderStateLoading() => const Scaffold(
          body: Center(child: AppLoadingIndicator()),
        ),
        BookReaderStateFailed(:final problem) => _Message(
          text: jellyfinProblemText(l10n, problem),
          onRetry: () => unawaited(context.read<BookReaderCubit>().open()),
        ),
        BookReaderStateNotFetched() => _Message(
          text: l10n.bookNotFetched,
          onRetry: () => unawaited(context.read<BookReaderCubit>().open()),
        ),
        BookReaderStateUnreadable(:final book) => _Message(
          text: book.format == null || book.format == 'pdf'
              ? l10n.readerUnreadable
              : l10n.booksCantOpen(book.format!.toUpperCase()),
        ),
      },
    );
  }
}

class const _Message({required final String text, final VoidCallback? onRetry})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, textAlign: TextAlign.center),
            if (onRetry case final onRetry?) ...[
              const SizedBox(height: 16),
              FilledButton.tonal(
                onPressed: onRetry,
                child: Text(AppLocalizations.of(context).commonTryAgain),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
