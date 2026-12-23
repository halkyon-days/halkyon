import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/data/markdown_document.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/data/pdf_engine.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/model/pdf_chapter.dart';

/// A PDF being read, or a Markdown file read as one ([MarkdownDocument]):
/// its file found (downloaded if this device lacks it) and opened, its page count noted, where reading starts, and each page
/// shown recorded, the furthest kept (decided 2026-10-03).
///
/// Reading starts at [page] when asked for, else at the furthest page read
/// since the last fresh start, else (or once read to the end) at the first.
///
/// [readOnly] writes nothing, neither the page count nor the pages shown:
/// a file looked at in a suggestion (Halkyon's ADR 0065, D17), whose
/// repositories refuse every write.
class PdfReaderBloc(
  final PdfSourceRepository _pdfs,
  final AssetRepository _assets,
  final PdfEngine _engine,
  final String _pdfId, {
  final int? page,
  final bool readOnly = false,
}) extends Bloc<PdfReaderEvent, PdfReaderState> {
  this : super(const PdfReaderStateLoading()) {
    on<PdfReaderEventStarted>((event, emit) => _open(emit));
    on<PdfReaderEventPageShown>((event, emit) async {
      if (!readOnly) {
        await _pdfs.reached(_pdfId, event.page);
      }
    });
  }

  PdfDocumentView? _document;

  Future<void> _open(Emitter<PdfReaderState> emit) async {
    emit(const PdfReaderStateLoading());
    final source = await _pdfs.byId(_pdfId);
    if (source == null) {
      emit(const PdfReaderStateGone());
      return;
    }
    // A web source opens in the browser, never here (Halkyon's ADR 0047, D3).
    if (!source.content.hasFile) {
      emit(const PdfReaderStateUnreadable());
      return;
    }
    final file = await _assets.fileOf(source.content.assetId);
    if (file == null) {
      emit(PdfReaderStateMissing(source.content.assetId));
      return;
    }
    final PdfDocumentView document;
    try {
      document = switch (source.content.kind) {
        FileKind.pdf => await _engine.open(file.bytes),
        FileKind.markdown => MarkdownDocument(utf8.decode(file.bytes)),
        FileKind.web => throw StateError('A web source has no file.'),
      };
    } on FormatException catch (error) {
      log('Opening a PDF failed', name: 'PDFs', error: error);
      emit(const PdfReaderStateUnreadable());
      return;
    }
    if (isClosed) {
      await document.dispose();
      return;
    }
    await _document?.dispose();
    _document = document;
    final pageCount = document.pageCount;
    if (source.content.pageCount != pageCount && !readOnly) {
      await _pdfs.setPageCount(_pdfId, pageCount);
    }
    final furthest = (await _pdfs.furthestPages(pdfIds: {_pdfId}))[_pdfId];
    emit(
      PdfReaderStateReady(
        source: source,
        document: document,
        chapters: await document.chapters(),
        startPage:
            (page ?? (furthest == null || furthest >= pageCount ? 1 : furthest))
                .clamp(1, pageCount),
      ),
    );
  }

  @override
  Future<void> close() async {
    await _document?.dispose();
    await super.close();
  }
}

/// Where opening a PDF stands.
sealed class const PdfReaderState() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// Finding and opening the PDF.
final class const PdfReaderStateLoading() extends PdfReaderState;

/// The PDF is gone: deleted, maybe on another device.
final class const PdfReaderStateGone() extends PdfReaderState;

/// Its file isn't on this device and can't be had now: not uploaded from
/// the device that added it yet, or no connection.
final class const PdfReaderStateMissing(
  /// The asset row of its file, to find it elsewhere.
  final String assetId,
) extends PdfReaderState {
  @override
  List<Object?> get props => [assetId];
}

/// Its file can't be read as a PDF.
final class const PdfReaderStateUnreadable() extends PdfReaderState;

/// The PDF is open, to read from [startPage] on.
final class const PdfReaderStateReady({
  required final PdfSource source,
  required final PdfDocumentView document,
  required final List<PdfChapter> chapters,
  required final int startPage,
}) extends PdfReaderState {
  @override
  List<Object?> get props => [source, document, chapters, startPage];
}

/// What happens in the reader.
sealed class const PdfReaderEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// The reader opens, or tries again.
final class const PdfReaderEventStarted() extends PdfReaderEvent;

/// The viewer shows [page].
final class const PdfReaderEventPageShown(final int page)
    extends PdfReaderEvent {
  @override
  List<Object?> get props => [page];
}
