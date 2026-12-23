import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/data/jellyfin_gateway.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin_book.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/jellyfin_books.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/jellyfin_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/data/markdown_document.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/data/pdf_engine.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/model/pdf_chapter.dart';

/// A book of the person's Jellyfin server read alone (Halkyon's ADR 0048,
/// D4): the item [_itemId] found, its file had through [_fetch] (from the
/// device's cache, or downloaded) and opened, from the page reached last on
/// this device; each page shown kept.
class BookReaderCubit(
  final JellyfinRepository _jellyfin,
  final JellyfinBooks _books,
  final PdfEngine _engine,
  final String _itemId,
  final Future<Uint8List?> Function(JellyfinItem book) _fetch,
) extends Cubit<BookReaderState> {
  this : super(const BookReaderStateLoading());

  PdfDocumentView? _document;

  /// Opens the book, or tries again.
  Future<void> open() async {
    emit(const BookReaderStateLoading());
    final JellyfinItem book;
    try {
      book = await _jellyfin.item(_itemId);
    } on JellyfinException catch (error) {
      emit(BookReaderStateFailed(error.problem));
      return;
    }
    final kind = bookKindOf(book);
    if (kind == null) {
      emit(BookReaderStateUnreadable(book));
      return;
    }
    final bytes = await _fetch(book);
    if (isClosed) {
      return;
    }
    if (bytes == null) {
      emit(BookReaderStateNotFetched(book));
      return;
    }
    final PdfDocumentView document;
    try {
      document = switch (kind) {
        FileKind.markdown => MarkdownDocument(utf8.decode(bytes)),
        _ => await _engine.open(bytes),
      };
    } on FormatException catch (error) {
      log('Opening a book failed', name: 'Jellyfin', error: error);
      emit(BookReaderStateUnreadable(book));
      return;
    }
    if (isClosed) {
      await document.dispose();
      return;
    }
    await _document?.dispose();
    _document = document;
    final page = await _books.pageOf(book);
    emit(
      BookReaderStateReady(
        book: book,
        bytes: bytes,
        document: document,
        chapters: await document.chapters(),
        startPage: (page ?? 1).clamp(1, document.pageCount),
      ),
    );
  }

  /// The page [page] shows.
  void shown(int page) {
    if (state case BookReaderStateReady(:final book)) {
      unawaited(_keep(book, page));
    }
  }

  Future<void> _keep(JellyfinItem book, int page) async {
    try {
      await _books.reached(book, page);
    } on Object catch (error) {
      log('Keeping the page read failed', name: 'Jellyfin', error: error);
    }
  }

  @override
  Future<void> close() async {
    await _document?.dispose();
    await super.close();
  }
}

/// Where reading a book stands.
sealed class const BookReaderState() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// Finding the book, having its file and opening it.
final class const BookReaderStateLoading() extends BookReaderState;

/// The server couldn't be asked, for [problem].
final class const BookReaderStateFailed(final JellyfinProblem problem)
    extends BookReaderState {
  @override
  List<Object?> get props => [problem];
}

/// [book]'s file wasn't had: the person declined it on mobile data, or its
/// download failed, which was said.
final class const BookReaderStateNotFetched(final JellyfinItem book)
    extends BookReaderState {
  @override
  List<Object?> get props => [book];
}

/// [book] is of a format Halkyon can't open, or its file can't be read.
final class const BookReaderStateUnreadable(final JellyfinItem book)
    extends BookReaderState {
  @override
  List<Object?> get props => [book];
}

/// [book] is open, to read from [startPage] on; its file is [bytes], for
/// adding it to a studyset without fetching it again.
final class const BookReaderStateReady({
  required final JellyfinItem book,
  required final Uint8List bytes,
  required final PdfDocumentView document,
  required final List<PdfChapter> chapters,
  required final int startPage,
}) extends BookReaderState {
  @override
  List<Object?> get props => [book, bytes, document, chapters, startPage];
}
