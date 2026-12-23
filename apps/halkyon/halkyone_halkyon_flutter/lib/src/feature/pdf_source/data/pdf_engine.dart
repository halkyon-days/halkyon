import 'dart:typed_data';

import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/model/pdf_chapter.dart';
import 'package:material_ui/material_ui.dart';

/// The renderer PDFs are read with: pdfrx (PDFium) in the app
/// (`PdfrxEngine`), a fake in tests, where PDFium can't be loaded.
abstract interface class PdfEngine() {
  /// Opens the PDF [bytes]. Throws a [FormatException] for a file it can't
  /// read.
  Future<PdfDocumentView> open(Uint8List bytes);
}

/// An open PDF.
abstract interface class PdfDocumentView() {
  /// How many pages it has.
  int get pageCount;

  /// Its chapters in page order, from its outline; none without one.
  Future<List<PdfChapter>> chapters();

  /// The [region] of [page] as a PNG, at twice the page's own resolution
  /// (144 dpi); the region in fractions of the page's width and height, so
  /// it is the same on every device and at every zoom. Null when it can't be
  /// drawn.
  Future<Uint8List?> renderRegion(int page, Rect region);

  /// The text of [page], as it reads; empty for a page without any, or one
  /// that isn't there.
  Future<String> pageText(int page);

  /// A viewer of its pages, one below the other, which [controller] moves and
  /// follows.
  Widget viewer(PdfReaderController controller);

  /// Closes it.
  Future<void> dispose();
}

/// What a viewer can be asked to do; the viewer gives it to its controller.
abstract interface class PdfViewerHandle() {
  /// Shows [page].
  Future<void> goToPage(int page);

  /// Zooms in a step.
  Future<void> zoomIn();

  /// Zooms out a step.
  Future<void> zoomOut();

  /// Zooms so a page fills the width.
  Future<void> fitWidth();

  /// Zooms so a whole page fits.
  Future<void> fitHeight();

  /// Zooms to [zoom], 1 being the pages' own size.
  Future<void> setZoom(double zoom);

  /// Searches the text for [text], marking the matches and showing the first.
  void search(String text);

  /// Shows the next match, after the last the first.
  Future<void> nextMatch();

  /// Shows the previous match, before the first the last.
  Future<void> previousMatch();

  /// Ends the search, its marks gone.
  void clearSearch();

  /// Where [page] is in the viewer, in its own coordinates; null when it
  /// isn't laid out.
  Rect? pageRect(int page);
}

/// Moves a viewer and follows it: the page shown, the zoom, the text
/// selected and the matches of a search. A viewer attaches itself once it
/// is ready and reports every change; until then commands do nothing.
class PdfReaderController() extends ChangeNotifier {
  PdfViewerHandle? _viewer;
  var _page = 1;
  var _zoom = 1.0;
  var _selectedText = '';
  var _matchCount = 0;
  int? _currentMatch;

  /// The page shown, from 1.
  int get page => _page;

  /// The zoom, 1 being the pages' own size.
  double get zoom => _zoom;

  /// The text selected; empty without a selection.
  String get selectedText => _selectedText;

  /// How many matches the search found so far.
  int get matchCount => _matchCount;

  /// The match shown, from 0; null without one.
  int? get currentMatch => _currentMatch;

  /// Whether a viewer is attached.
  bool get isReady => _viewer != null;

  /// Shows [page].
  Future<void> goToPage(int page) async {
    await _viewer?.goToPage(page);
  }

  /// Zooms in a step.
  Future<void> zoomIn() async {
    await _viewer?.zoomIn();
  }

  /// Zooms out a step.
  Future<void> zoomOut() async {
    await _viewer?.zoomOut();
  }

  /// Zooms so a page fills the width.
  Future<void> fitWidth() async {
    await _viewer?.fitWidth();
  }

  /// Zooms so a whole page fits.
  Future<void> fitHeight() async {
    await _viewer?.fitHeight();
  }

  /// Zooms to [zoom].
  Future<void> setZoom(double zoom) async {
    await _viewer?.setZoom(zoom);
  }

  /// Searches the text for [text]; an empty one ends the search.
  void search(String text) =>
      text.isEmpty ? _viewer?.clearSearch() : _viewer?.search(text);

  /// Shows the next match.
  Future<void> nextMatch() async {
    await _viewer?.nextMatch();
  }

  /// Shows the previous match.
  Future<void> previousMatch() async {
    await _viewer?.previousMatch();
  }

  /// Ends the search.
  void clearSearch() => _viewer?.clearSearch();

  /// Where [page] is in the viewer, in its own coordinates.
  Rect? pageRect(int page) => _viewer?.pageRect(page);

  /// For viewers: attaches [viewer], or detaches it with null.
  void attach(PdfViewerHandle? viewer) {
    _viewer = viewer;
    notifyListeners();
  }

  /// For viewers: tells what changed.
  void report({
    int? page,
    double? zoom,
    String? selectedText,
    int? matchCount,
    int? currentMatch,
    bool noMatch = false,
  }) {
    final match = noMatch ? null : currentMatch ?? _currentMatch;
    if ((page == null || page == _page) &&
        (zoom == null || zoom == _zoom) &&
        (selectedText == null || selectedText == _selectedText) &&
        (matchCount == null || matchCount == _matchCount) &&
        match == _currentMatch) {
      return;
    }
    _page = page ?? _page;
    _zoom = zoom ?? _zoom;
    _selectedText = selectedText ?? _selectedText;
    _matchCount = matchCount ?? _matchCount;
    _currentMatch = match;
    notifyListeners();
  }
}
