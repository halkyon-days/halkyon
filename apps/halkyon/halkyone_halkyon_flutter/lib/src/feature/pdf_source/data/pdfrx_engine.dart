import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/data/pdf_engine.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/model/pdf_chapter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

/// [PdfEngine] on pdfrx v2.6.5 (PDFium, MIT): the reader's pages, their
/// text, search and selection, and regions drawn into images. PDFium comes
/// with the build (Dart native assets); Windows builds need Developer Mode,
/// for the links its build makes.
class PdfrxEngine() implements PdfEngine {
  /// Makes pdfrx ready: on a device as the app starts; in a browser as the
  /// first PDF opens, which fetches PDFium's 5 MB then (Halkyon's ADR 0046,
  /// D20). Once made ready, it does nothing.
  static Future<void> initialize() => pdfrxFlutterInitialize();

  @override
  Future<PdfDocumentView> open(Uint8List bytes) async {
    await initialize();
    try {
      return _PdfrxDocument(
        await PdfDocument.openData(
          bytes,
          sourceName: 'pdf-${identityHashCode(bytes)}',
        ),
      );
    } on Object catch (error) {
      throw FormatException('Not a PDF this app can read: $error');
    }
  }
}

class _PdfrxDocument(final PdfDocument _document) implements PdfDocumentView {
  @override
  int get pageCount => _document.pages.length;

  @override
  Future<List<PdfChapter>> chapters() async =>
      chaptersOf(await _document.loadOutline());

  @override
  Future<Uint8List?> renderRegion(int page, Rect region) async {
    if (page < 1 || page > _document.pages.length) {
      return null;
    }
    final pdfPage = _document.pages[page - 1];
    // Twice the page's own size: 144 dpi, sharp enough on most screens.
    const scale = 2.0;
    final fullWidth = pdfPage.width * scale;
    final fullHeight = pdfPage.height * scale;
    final image = await pdfPage.render(
      x: (region.left * fullWidth).round(),
      y: (region.top * fullHeight).round(),
      width: (region.width * fullWidth).round().clamp(1, 1 << 14),
      height: (region.height * fullHeight).round().clamp(1, 1 << 14),
      fullWidth: fullWidth,
      fullHeight: fullHeight,
      backgroundColor: 0xffffffff,
    );
    if (image == null) {
      return null;
    }
    try {
      final drawn = await image.createImage();
      try {
        final png = await drawn.toByteData(format: ui.ImageByteFormat.png);
        return png?.buffer.asUint8List();
      } finally {
        drawn.dispose();
      }
    } finally {
      image.dispose();
    }
  }

  @override
  Future<String> pageText(int page) async {
    if (page < 1 || page > _document.pages.length) {
      return '';
    }
    return (await _document.pages[page - 1].loadStructuredText()).fullText;
  }

  @override
  Widget viewer(PdfReaderController controller) =>
      _PdfrxViewer(document: _document, controller: controller);

  @override
  Future<void> dispose() => _document.dispose();
}

/// The chapters of an [outline]: its entries that lead to a page, one level
/// further down where the top level is parts ("Part I") holding chapters.
List<PdfChapter> chaptersOf(List<PdfOutlineNode> outline) {
  final parts =
      outline.isNotEmpty &&
      outline.every((node) => node.children.isNotEmpty) &&
      outline.any(
        (node) =>
            RegExp(r'^\s*part\b', caseSensitive: false).hasMatch(node.title),
      );
  final nodes = parts
      ? [for (final part in outline) ...part.children]
      : outline;
  final chapters = <PdfChapter>[
    for (final node in nodes)
      if (node.dest?.pageNumber case final page? when page > 0)
        (title: node.title.trim(), page: page),
  ]..sort((a, b) => a.page.compareTo(b.page));
  return chapters;
}

class const _PdfrxViewer({
  required final PdfDocument document,
  required final PdfReaderController controller,
}) extends StatefulWidget {
  @override
  State<_PdfrxViewer> createState() => _PdfrxViewerState();
}

class _PdfrxViewerState()
    extends State<_PdfrxViewer>
    implements PdfViewerHandle {
  final _viewer = PdfViewerController();

  /// The search, made once the viewer has its document: pdfrx's searcher
  /// follows the document from the start.
  PdfTextSearcher? _searcher;
  late final _documentRef = PdfDocumentRefDirect(
    widget.document,
    // The document is the reader's; it closes it.
    autoDispose: false,
  );

  @override
  void initState() {
    super.initState();
    _viewer.addListener(_onViewer);
  }

  @override
  void dispose() {
    widget.controller.attach(null);
    _viewer.removeListener(_onViewer);
    _searcher
      ?..removeListener(_onSearch)
      ..dispose();
    super.dispose();
  }

  void _onViewer() {
    if (_viewer.isReady) {
      widget.controller.report(zoom: _viewer.currentZoom);
    }
  }

  void _onSearch() {
    if (_searcher case final searcher?) {
      widget.controller.report(
        matchCount: searcher.matches.length,
        currentMatch: searcher.currentIndex,
        noMatch: searcher.currentIndex == null,
      );
    }
  }

  @override
  Widget build(BuildContext context) => PdfViewer(
    _documentRef,
    controller: _viewer,
    params: PdfViewerParams(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
      onViewerReady: (document, viewer) {
        _searcher ??= PdfTextSearcher(_viewer)..addListener(_onSearch);
        widget.controller
          ..attach(this)
          ..report(page: viewer.pageNumber ?? 1, zoom: viewer.currentZoom);
      },
      // ← and → turn the pages, the reader's (DocumentReader), not pan
      onKey: (params, key, isRealKeyPress) =>
          key == LogicalKeyboardKey.arrowLeft ||
              key == LogicalKeyboardKey.arrowRight
          ? false
          : null,
      onPageChanged: (page) {
        if (page != null) {
          widget.controller.report(page: page);
        }
      },
      textSelectionParams: PdfTextSelectionParams(
        onTextSelectionChange: (selection) async {
          final text = await selection.getSelectedText();
          if (mounted) {
            widget.controller.report(selectedText: text);
          }
        },
      ),
      pagePaintCallbacks: [
        (canvas, pageRect, page) =>
            _searcher?.pageTextMatchPaintCallback(canvas, pageRect, page),
      ],
    ),
  );

  Rect? _layoutOf(int page) {
    if (!_viewer.isReady || page < 1) {
      return null;
    }
    final layouts = _viewer.layout.pageLayouts;
    return page <= layouts.length ? layouts[page - 1] : null;
  }

  @override
  Future<void> goToPage(int page) =>
      _viewer.goToPage(pageNumber: page, anchor: PdfPageAnchor.top);

  @override
  Future<void> zoomIn() => _viewer.zoomUp();

  @override
  Future<void> zoomOut() => _viewer.zoomDown();

  @override
  Future<void> fitWidth() async {
    if (_layoutOf(widget.controller.page) case final page?) {
      await _viewer.setZoom(page.center, _viewer.viewSize.width / page.width);
    }
  }

  @override
  Future<void> fitHeight() async {
    if (_layoutOf(widget.controller.page) case final page?) {
      await _viewer.setZoom(page.center, _viewer.viewSize.height / page.height);
    }
  }

  @override
  Future<void> setZoom(double zoom) async {
    if (_layoutOf(widget.controller.page) case final page?) {
      await _viewer.setZoom(page.center, zoom);
    }
  }

  @override
  // Case-insensitive, showing the first match: pdfrx's defaults.
  void search(String text) => _searcher?.startTextSearch(text);

  @override
  Future<void> nextMatch() async {
    await _searcher?.goToNextMatch();
  }

  @override
  Future<void> previousMatch() async {
    await _searcher?.goToPrevMatch();
  }

  @override
  void clearSearch() => _searcher?.resetTextSearch();

  @override
  Rect? pageRect(int page) {
    final layout = _layoutOf(page);
    return layout == null
        ? null
        : Rect.fromPoints(
            _viewer.documentToLocal(layout.topLeft),
            _viewer.documentToLocal(layout.bottomRight),
          );
  }
}
