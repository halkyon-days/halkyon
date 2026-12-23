import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/asset/widget/studyset_files.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/bloc/device_settings_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/core_blocks.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/widget/suggestion_mode.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/jellyfin_file_offer.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/bloc/pdf_reader_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/data/markdown_document.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/data/pdf_engine.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/model/pdf_chapter.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/widget/pdf_capture.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/widget/pdf_reader_panels.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/widget/reading_progress_bar.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_focus.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_language_scope.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Reads the PDF [pdfId] in the whole window, from [page] when given, else
/// from where reading left off (see [PdfReaderBloc]).
///
/// From 600 dp on: a rail of tools on the left (search, fit, zoom,
/// fullscreen), the pages, and a sidebar of the PDF's flashcards and the
/// page's note on the right, its width dragged at its edge. Below: a bar on
/// top, a page scrubber at the right edge, and the sidebar as a sheet at the
/// bottom. Fullscreen leaves only the pages, search and the way back.
class const PdfReaderScreen({
  required final String pdfId,
  final int? page,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) {
      final person = PersonDependencies.of(context);
      return PdfReaderBloc(
        person.pdfSources,
        person.assets,
        Dependencies.of(context).pdfEngine,
        pdfId,
        page: page,
        readOnly: SuggestionMode.maybeOf(context) != null,
      )..add(const PdfReaderEventStarted());
    },
    child: BlocBuilder<PdfReaderBloc, PdfReaderState>(
      builder: (context, state) {
        final l10n = AppLocalizations.of(context);
        final suggestion = SuggestionMode.maybeOf(context) != null;
        return switch (state) {
          // Screenshots and files of the cards written beside it are the
          // PDF's studyset's, sealed where it is private (ADR 0019).
          PdfReaderStateReady(:final source) => StudysetFiles(
            studysetId: source.studysetId,
            child: _StudysetLanguages(
              studysetId: source.studysetId,
              child: DocumentReader(
                document: state.document,
                chapters: state.chapters,
                startPage: state.startPage,
                title: state.source.content.title,
                // A suggestion's file is read, nothing written beside it
                // and no reading kept (Halkyon's ADR 0065, D17), as a
                // book from Jellyfin is.
                source: suggestion ? null : state.source,
                onPageShown: (page) {
                  if (!suggestion) {
                    context.read<PdfReaderBloc>().add(
                      PdfReaderEventPageShown(page),
                    );
                  }
                },
              ),
            ),
          ),
          PdfReaderStateLoading() => const Scaffold(
            body: Center(child: AppLoadingIndicator()),
          ),
          PdfReaderStateGone() => _Message(text: l10n.notFoundGone),
          PdfReaderStateMissing(:final assetId) => _Message(
            text: l10n.readerMissing,
            onRetry: () => context.read<PdfReaderBloc>().add(
              const PdfReaderEventStarted(),
            ),
            // Or from the person's Jellyfin, where it is there too.
            extra: JellyfinFileOffer(
              assetId: assetId,
              onTaken: () => context.read<PdfReaderBloc>().add(
                const PdfReaderEventStarted(),
              ),
            ),
          ),
          PdfReaderStateUnreadable() => _Message(text: l10n.readerUnreadable),
        };
      },
    ),
  );
}

/// [child], the PDF and the cards and notes written beside it, with text
/// set for the languages of the studyset [studysetId] (Chinese in its own
/// character shapes, say), as every screen of a studyset has it.
class const _StudysetLanguages({
  required final String studysetId,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<_StudysetLanguages> createState() => _StudysetLanguagesState();
}

class _StudysetLanguagesState() extends State<_StudysetLanguages> {
  late final Stream<List<Studyset>> _studysets = PersonDependencies.of(
    context,
  ).studysets.watchAll();

  @override
  Widget build(BuildContext context) => StreamBuilder<List<Studyset>>(
    stream: _studysets,
    builder: (context, snapshot) {
      final all = snapshot.data ?? const <Studyset>[];
      return LanguageScope(
        languages: all.any((studyset) => studyset.id == widget.studysetId)
            ? languagesOf(widget.studysetId, all)
            : (front: null, back: null),
        child: widget.child,
      );
    },
  );
}

class const _Message({
  required final String text,
  final VoidCallback? onRetry,

  /// Below the rest.
  final Widget? extra,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(
    // In a suggestion, Back is its bar's (Halkyon's ADR 0065, D17).
    appBar: AppBar(
      automaticallyImplyLeading: SuggestionMode.maybeOf(context) == null,
    ),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, textAlign: TextAlign.center),
            if (onRetry case final retry?) ...[
              const SizedBox(height: 16),
              FilledButton(
                onPressed: retry,
                child: Text(AppLocalizations.of(context).commonTryAgain),
              ),
            ],
            ?extra,
          ],
        ),
      ),
    ),
  );
}

/// What a reader's bar offers beside its tools: an action of its own.
typedef ReaderAction = ({IconData icon, String label, VoidCallback onPressed});

/// A PDF, or a Markdown file read as one, [document], open from
/// [startPage], each page shown told [onPageShown]. A PDF of a studyset,
/// [source], has its panels beside it (cards, notes, screenshots) and
/// suggests studying a chapter read through; a book read alone (Halkyon's
/// ADR 0048, D4) has none, and [action] in its bar instead.
class const DocumentReader({
  required final PdfDocumentView document,
  required final List<PdfChapter> chapters,
  required final int startPage,
  required final String title,
  required final ValueChanged<int> onPageShown,
  final PdfSource? source,
  final ReaderAction? action,
  super.key,
}) extends StatefulWidget {
  @override
  State<DocumentReader> createState() => _ReaderState();
}

class _ReaderState() extends State<DocumentReader> {
  final _controller = PdfReaderController();
  final _viewerKey = GlobalKey();
  final _clips = PdfClips();
  final _capture = PdfCapture();
  var _keepLineBreaks = false;

  /// A chapter just read through, with cards of its own to study: its
  /// title, how many cards, and its tag.
  ({String chapter, int count, TagRef tag})? _suggestion;
  var _started = false;
  var _searching = false;
  var _fullscreen = false;

  /// A Markdown file shown as written rather than formatted.
  var _showSource = false;

  /// The Markdown file read, null for a PDF: it has no pages to zoom,
  /// search or take screenshots of, and reads in shares.
  MarkdownDocument? get _markdown => switch (widget.document) {
    final MarkdownDocument markdown => markdown,
    _ => null,
  };

  /// The editor's width as dragged here; null until dragged, when it is
  /// the share of the room last dragged on this device, else the default.
  double? _sidebarWidth;

  /// While the divider is dragged: the editor's width and the pointer's
  /// position when the drag started.
  ({double width, double x})? _drag;

  /// The editor blocks of the panels, with screenshots of the pages: made
  /// anew only when the app's change, so dragging the divider (a rebuild
  /// each move) doesn't make every editor below rebuild its services.
  EditorBlocks? _appBlocks;
  EditorBlocks? _panelBlocks;
  var _sheetOpen = false;
  var _lastPage = 0;

  static const _sidebarDefault = 360.0;
  static const _sidebarMin = 300.0;
  static const _viewerMin = 360.0;

  /// The rail beside the pages and its line.
  static const _railWidth = 57.0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onController);
    _capture.addListener(_onCapture);
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onController)
      ..dispose();
    _capture
      ..removeListener(_onCapture)
      ..finish(null)
      ..dispose();
    _clips.dispose();
    super.dispose();
  }

  /// A screenshot is taken of the page: below 600 dp the sheet makes room.
  void _onCapture() => setState(() {
    if (_capture.active) {
      _sheetOpen = false;
    }
  });

  void _onController() {
    if (!_started && _controller.isReady) {
      _started = true;
      unawaited(_controller.goToPage(widget.startPage));
    }
    final page = _controller.page;
    if (_started && page != _lastPage) {
      final previous = _lastPage;
      _lastPage = page;
      widget.onPageShown(page);
      // Read on into the next page, not jumped to.
      if (page == previous + 1 && widget.source != null) {
        unawaited(_suggestStudying(previous, page));
      }
    }
  }

  /// Suggests studying the chapter [from] ends, when [to] starts another and
  /// the chapter's cards, made here, have its tag.
  Future<void> _suggestStudying(int from, int to) async {
    final chapters = widget.chapters;
    final finished = chapterOf(chapters, from);
    if (finished == null || chapterOf(chapters, to) == finished) {
      return;
    }
    final person = PersonDependencies.of(context);
    final source = widget.source!;
    final count = [
      for (final card in await person.cards.cardsOf(source.studysetId))
        if (card.content.source case (pdfId: final pdf, :final page)
            when pdf == source.id && chapterOf(chapters, page) == finished)
          card,
    ].length;
    final tag = (await person.tags.read()).named(finished.title);
    if (count == 0 || tag == null || !mounted) {
      return;
    }
    setState(
      () => _suggestion = (chapter: finished.title, count: count, tag: tag.ref),
    );
  }

  void _toggleSearch() {
    setState(() => _searching = !_searching);
    if (!_searching) {
      _controller.clearSearch();
    }
  }

  void _toggleSource() => setState(() {
    _showSource = !_showSource;
    _controller.report(selectedText: '');
  });

  @override
  Widget build(BuildContext context) {
    final wide = context.windowSize.isAtLeastMedium;
    Widget viewer = Stack(
      children: [
        // Kept while the source text shows, so the place read stays.
        Positioned.fill(
          child: Offstage(
            offstage: _showSource,
            child: widget.document.viewer(_controller),
          ),
        ),
        if (_markdown case final markdown? when _showSource)
          Positioned.fill(
            child: _SourceText(
              source: markdown.source,
              controller: _controller,
            ),
          ),
        // Read alone there is no card or note to send text to.
        if (widget.source != null && !_capture.active)
          Positioned(
            top: _searching ? 76 : 12,
            left: 12,
            right: 12,
            child: Center(
              child: ListenableBuilder(
                listenable: _controller,
                builder: (context, _) => _controller.selectedText.trim().isEmpty
                    ? const SizedBox.shrink()
                    : _SelectionToolbar(
                        keepLineBreaks: _keepLineBreaks,
                        onLineBreaks: () => setState(
                          () => _keepLineBreaks = !_keepLineBreaks,
                        ),
                        onSend: (target) => _clips.send(
                          target,
                          clippedText(
                            _controller.selectedText,
                            keepLineBreaks: _keepLineBreaks,
                          ),
                        ),
                      ),
              ),
            ),
          ),
        if (wide && !_fullscreen)
          Positioned(
            left: 0,
            right: 0,
            bottom: 12,
            child: Center(
              child: _PageCounter(
                controller: _controller,
                pageCount: widget.document.pageCount,
                chapters: widget.chapters,
                shares: _markdown != null,
              ),
            ),
          ),
        if (!wide && !_fullscreen)
          Positioned(
            top: 0,
            bottom: 0,
            right: 0,
            child: _PageScrubber(
              controller: _controller,
              pageCount: widget.document.pageCount,
              shares: _markdown != null,
            ),
          ),
        if (_searching)
          Positioned(
            top: 12,
            left: 12,
            right: 12,
            child: Center(
              child: _SearchBar(
                controller: _controller,
                onClose: _toggleSearch,
              ),
            ),
          ),
        if (_suggestion case final suggestion? when !_capture.active)
          Positioned(
            left: 12,
            right: 12,
            bottom: wide ? 96 : 12,
            child: Center(
              child: _ChapterSuggestion(
                chapter: suggestion.chapter,
                count: suggestion.count,
                onStudy: () {
                  setState(() => _suggestion = null);
                  unawaited(
                    context.push(
                      RoutePaths.study(
                        widget.source!.studysetId,
                        query: StudyFocus(
                          tag: suggestion.tag,
                          topics: false,
                        ).toQuery(),
                      ),
                    ),
                  );
                },
                onDismiss: () => setState(() => _suggestion = null),
              ),
            ),
          ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: ListenableBuilder(
              listenable: _controller,
              builder: (context, _) => ReadingProgressBar(
                value: _controller.page / widget.document.pageCount,
              ),
            ),
          ),
        ),
        if (_capture.active)
          Positioned.fill(
            child: PdfCaptureOverlay(
              capture: _capture,
              controller: _controller,
              document: widget.document,
              assets: PersonDependencies.of(context).assets,
            ),
          ),
        if (_fullscreen)
          Positioned(
            top: 12,
            right: 12,
            child: SafeArea(
              child: Row(
                children: [
                  if (_markdown == null) ...[
                    IconButton.filledTonal(
                      icon: const Icon(LucideIcons.search),
                      tooltip: AppLocalizations.of(context).readerSearch,
                      onPressed: _toggleSearch,
                    ),
                    const SizedBox(width: 8),
                  ],
                  IconButton.filledTonal(
                    icon: const Icon(LucideIcons.minimize2),
                    tooltip: AppLocalizations.of(context).readerExitFullscreen,
                    onPressed: () => setState(() => _fullscreen = false),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
    // ← and → turn a PDF's pages, full screen too (the developer's list of
    // 17 Dec 2026), the viewer leaving them alone (PdfrxEngine); a field's
    // arrows stay its own. A Markdown file scrolls in place of pages.
    if (_markdown == null) {
      void turn(int by) => unawaited(
        _controller.goToPage(
          (_controller.page + by).clamp(1, widget.document.pageCount),
        ),
      );
      viewer = CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.arrowRight): () => turn(1),
          const SingleActivator(LogicalKeyboardKey.arrowLeft): () => turn(-1),
        },
        child: Focus(autofocus: true, child: viewer),
      );
    }
    // One viewer, moved rather than made anew when the screen goes full
    // and back, so the page read and the zoom stay.
    viewer = KeyedSubtree(key: _viewerKey, child: viewer);
    if (_fullscreen) {
      return Scaffold(body: viewer);
    }
    final source = widget.source;
    if (source == null) {
      return _alone(viewer, wide: wide);
    }
    // The panels' editors take screenshots of the pages too.
    final appBlocks = blocksOf(context);
    if (!identical(appBlocks, _appBlocks)) {
      _appBlocks = appBlocks;
      _panelBlocks = _markdown != null
          ? appBlocks
          : appBlocks.plus(screenshotBlocks(_capture, source.id));
    }
    final panels = EditorBlocksScope(
      blocks: _panelBlocks!,
      child: PdfReaderPanels(
        source: source,
        document: widget.document,
        controller: _controller,
        chapters: widget.chapters,
        clips: _clips,
      ),
    );
    if (wide) {
      return Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              // The sidebar as wide as dragged, or the share of the room
              // last dragged on this device, leaving the pages room.
              final room =
                  constraints.maxWidth - _railWidth - _SidebarHandle.width;
              final share = context.select<DeviceSettingsBloc, double?>(
                (bloc) => bloc.state.pdfSidebarShare,
              );
              double widthOf(double? dragged) =>
                  (dragged ?? (share == null ? _sidebarDefault : share * room))
                      .clamp(
                        _sidebarMin,
                        math.max(_sidebarMin, room - _viewerMin),
                      )
                      .toDouble();
              final width = widthOf(_sidebarWidth);
              return MouseRegion(
                // While dragging, the pointer keeps its look over the pages.
                cursor: _drag == null
                    ? MouseCursor.defer
                    : SystemMouseCursors.resizeColumn,
                child: Row(
                  children: [
                    // Tab goes through the rail, the pages and the panels
                    // one after the other.
                    FocusTraversalGroup(
                      child: _Rail(
                        title: widget.title,
                        controller: _controller,
                        onSearch: _markdown == null ? _toggleSearch : null,
                        onFullscreen: () => setState(() => _fullscreen = true),
                        showingSource: _markdown == null ? null : _showSource,
                        onSource: _toggleSource,
                      ),
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(child: FocusTraversalGroup(child: viewer)),
                    _SidebarHandle(
                      dragging: _drag != null,
                      // From where the drag started: every move counts.
                      onStart: (x) => setState(() {
                        _drag = (width: width, x: x);
                      }),
                      onMove: (x) => setState(() {
                        _sidebarWidth = _drag!.width - (x - _drag!.x);
                      }),
                      onEnd: () {
                        // A press let go of without dragging ends nothing.
                        if (_drag == null) {
                          return;
                        }
                        setState(() => _drag = null);
                        // As last moved, which may not have been built yet.
                        context.read<DeviceSettingsBloc>().add(
                          DeviceSettingsEventPdfSidebarDragged(
                            widthOf(_sidebarWidth) / room,
                          ),
                        );
                      },
                    ),
                    SizedBox(
                      width: width,
                      child: FocusTraversalGroup(child: panels),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );
    }
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(
              title: widget.title,
              onSearch: _markdown == null ? _toggleSearch : null,
              onFullscreen: () => setState(() => _fullscreen = true),
              showingSource: _markdown == null ? null : _showSource,
              onSource: _toggleSource,
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => Stack(
                  children: [
                    Positioned.fill(bottom: _sheetHeader, child: viewer),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: _BottomSheet(
                        open: _sheetOpen,
                        height: _sheetOpen
                            ? constraints.maxHeight * 0.9
                            : _sheetHeader,
                        openHeight: constraints.maxHeight * 0.9,
                        onToggle: (open) => setState(() => _sheetOpen = open),
                        child: panels,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The sheet closed: its grip and its tabs.
  static const _sheetHeader = 96.0;

  /// A book read alone: the pages with the rail or the bar, no panels.
  Widget _alone(Widget viewer, {required bool wide}) => Scaffold(
    body: SafeArea(
      child: wide
          ? Row(
              children: [
                FocusTraversalGroup(
                  child: _Rail(
                    title: widget.title,
                    controller: _controller,
                    onSearch: _markdown == null ? _toggleSearch : null,
                    onFullscreen: () => setState(() => _fullscreen = true),
                    showingSource: _markdown == null ? null : _showSource,
                    onSource: _toggleSource,
                    action: widget.action,
                  ),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: FocusTraversalGroup(child: viewer)),
              ],
            )
          : Column(
              children: [
                _TopBar(
                  title: widget.title,
                  onSearch: _markdown == null ? _toggleSearch : null,
                  onFullscreen: () => setState(() => _fullscreen = true),
                  showingSource: _markdown == null ? null : _showSource,
                  onSource: _toggleSource,
                  action: widget.action,
                ),
                Expanded(child: viewer),
              ],
            ),
    ),
  );
}

/// From 600 dp on, the tools beside the pages.
class const _Rail({
  required final String title,
  required final PdfReaderController controller,
  required final VoidCallback onFullscreen,
  required final VoidCallback onSource,

  /// Searching the text; none for a Markdown file, which has no zoom
  /// either.
  final VoidCallback? onSearch,

  /// Whether a Markdown file shows its source text; null for a PDF.
  final bool? showingSource,

  /// The reader's own action, at the rail's foot.
  final ReaderAction? action,
}) extends StatelessWidget {
  /// The room between the rail's groups of buttons.
  static const _groupGap = 16.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      width: 56,
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => Column(
          children: [
            const SizedBox(height: 4),
            // In a suggestion, Back is its bar's (Halkyon's ADR 0065, D17).
            if (SuggestionMode.maybeOf(context) == null)
              IconButton(
                icon: const Icon(LucideIcons.arrowLeft),
                tooltip: l10n.readerBack,
                onPressed: () => context.pop(),
              ),
            Tooltip(
              message: title,
              child: const Padding(
                padding: EdgeInsets.all(8),
                child: Icon(LucideIcons.fileText),
              ),
            ),
            const Divider(indent: 12, endIndent: 12),
            if (showingSource case final showing?)
              _SourceToggle(showing: showing, onPressed: onSource),
            if (onSearch case final onSearch?) ...[
              IconButton(
                icon: const Icon(LucideIcons.search),
                tooltip: l10n.readerSearch,
                onPressed: onSearch,
              ),
              // Searching, fitting and zooming in groups of their own, set
              // apart by space.
              const SizedBox(height: _groupGap),
              IconButton(
                icon: const Icon(LucideIcons.moveHorizontal),
                tooltip: l10n.readerFitWidth,
                onPressed: controller.fitWidth,
              ),
              IconButton(
                icon: const Icon(LucideIcons.moveVertical),
                tooltip: l10n.readerFitHeight,
                onPressed: controller.fitHeight,
              ),
              const SizedBox(height: _groupGap),
              IconButton(
                icon: const Icon(LucideIcons.zoomIn),
                tooltip: l10n.readerZoomIn,
                onPressed: controller.zoomIn,
              ),
              Tooltip(
                message: l10n.readerSetZoom,
                child: TextButton(
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(48, 36),
                  ),
                  onPressed: () => unawaited(_askZoom(context)),
                  child: Text('${(controller.zoom * 100).round()}%'),
                ),
              ),
              IconButton(
                icon: const Icon(LucideIcons.zoomOut),
                tooltip: l10n.readerZoomOut,
                onPressed: controller.zoomOut,
              ),
            ],
            const Spacer(),
            if (action case final action?)
              IconButton(
                icon: Icon(action.icon),
                tooltip: action.label,
                onPressed: action.onPressed,
              ),
            IconButton(
              icon: const Icon(LucideIcons.maximize2),
              tooltip: l10n.readerFullscreen,
              onPressed: onFullscreen,
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _askZoom(BuildContext context) async {
    final percent = await showDialog<int>(
      context: context,
      builder: (context) =>
          _ZoomDialog(percent: (controller.zoom * 100).round()),
    );
    if (percent != null) {
      await controller.setZoom(percent / 100);
    }
  }
}

/// Asks for a zoom in percent, from 10 to 800.
class const _ZoomDialog({required final int percent}) extends StatefulWidget {
  @override
  State<_ZoomDialog> createState() => _ZoomDialogState();
}

class _ZoomDialogState() extends State<_ZoomDialog> {
  late final _field = TextEditingController(text: '${widget.percent}');

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    void apply() => Navigator.of(
      context,
    ).pop((int.tryParse(_field.text) ?? widget.percent).clamp(10, 800));
    return AlertDialog(
      title: Text(l10n.readerZoomTitle),
      content: TextField(
        controller: _field,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
          labelText: l10n.readerZoomTitle,
          suffixText: '%',
        ),
        onSubmitted: (_) => apply(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(onPressed: apply, child: Text(l10n.readerZoomApply)),
      ],
    );
  }
}

/// Below 600 dp, the bar above the pages.
class const _TopBar({
  required final String title,
  required final VoidCallback onFullscreen,
  required final VoidCallback onSource,

  /// Searching the text; none for a Markdown file.
  final VoidCallback? onSearch,

  /// Whether a Markdown file shows its source text; null for a PDF.
  final bool? showingSource,

  /// The reader's own action, before the tools.
  final ReaderAction? action,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          // In a suggestion, Back is its bar's (Halkyon's ADR 0065, D17).
          if (SuggestionMode.maybeOf(context) == null)
            IconButton(
              icon: const Icon(LucideIcons.arrowLeft),
              tooltip: l10n.readerBack,
              onPressed: () => context.pop(),
            ),
          Expanded(
            child: CutText(
              title,
              maxLines: 1,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          if (action case final action?)
            IconButton(
              icon: Icon(action.icon),
              tooltip: action.label,
              onPressed: action.onPressed,
            ),
          if (showingSource case final showing?)
            _SourceToggle(showing: showing, onPressed: onSource),
          if (onSearch case final onSearch?)
            IconButton(
              icon: const Icon(LucideIcons.search),
              tooltip: l10n.readerSearch,
              onPressed: onSearch,
            ),
          IconButton(
            icon: const Icon(LucideIcons.maximize2),
            tooltip: l10n.readerFullscreen,
            onPressed: onFullscreen,
          ),
        ],
      ),
    );
  }
}

/// From 600 dp on, below the pages: the page shown, to type another into,
/// with the chapter it is in above.
class const _PageCounter({
  required final PdfReaderController controller,
  required final int pageCount,
  required final List<PdfChapter> chapters,

  /// Whether it shows how much is read, in percent, rather than a page:
  /// a Markdown file's parts.
  final bool shares = false,
}) extends StatefulWidget {
  @override
  State<_PageCounter> createState() => _PageCounterState();
}

class _PageCounterState() extends State<_PageCounter> {
  final _field = TextEditingController();
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_follow);
    _focus.addListener(() {
      if (!_focus.hasFocus) {
        _commit();
      }
    });
    _follow();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_follow);
    _field.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _follow() {
    if (!_focus.hasFocus) {
      _field.text = '${widget.controller.page}';
    }
    setState(() {});
  }

  void _commit() {
    if (int.tryParse(_field.text) case final page?) {
      unawaited(widget.controller.goToPage(page.clamp(1, widget.pageCount)));
    }
    _field.text = '${widget.controller.page}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final page = widget.controller.page;
    final chapter = chapterOf(widget.chapters, page);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (chapter != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Chip(
              avatar: const Icon(LucideIcons.bookmark, size: 16),
              label: CutText(chapter.title),
              visualDensity: VisualDensity.compact,
            ),
          ),
        if (widget.shares)
          Material(
            elevation: 2,
            color: theme.colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(24),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(l10n.markdownShare(markdownShareOf(page))),
            ),
          )
        else
          Material(
            elevation: 2,
            color: theme.colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(24),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(LucideIcons.chevronLeft),
                    tooltip: l10n.readerPreviousPage,
                    onPressed: page > 1
                        ? () => widget.controller.goToPage(page - 1)
                        : null,
                  ),
                  SizedBox(
                    width: 48,
                    child: TextField(
                      controller: _field,
                      focusNode: _focus,
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                      ),
                      onSubmitted: (_) => _commit(),
                    ),
                  ),
                  Text(l10n.readerPageOf(widget.pageCount)),
                  IconButton(
                    icon: const Icon(LucideIcons.chevronRight),
                    tooltip: l10n.readerNextPage,
                    onPressed: page < widget.pageCount
                        ? () => widget.controller.goToPage(page + 1)
                        : null,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Below 600 dp, at the right edge of the pages: the page shown, at its
/// place in the PDF; dragging it moves through the pages.
class const _PageScrubber({
  required final PdfReaderController controller,
  required final int pageCount,

  /// Whether it shows how much is read, in percent, rather than a page.
  final bool shares = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        void goTo(double dy) {
          final fraction = (dy / constraints.maxHeight).clamp(0.0, 1.0);
          unawaited(
            controller.goToPage(
              (fraction * (pageCount - 1)).round() + 1,
            ),
          );
        }

        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onVerticalDragStart: (details) => goTo(details.localPosition.dy),
          onVerticalDragUpdate: (details) => goTo(details.localPosition.dy),
          child: SizedBox(
            width: 56,
            child: ListenableBuilder(
              listenable: controller,
              builder: (context, _) {
                final fraction = pageCount <= 1
                    ? 0.0
                    : (controller.page - 1) / (pageCount - 1);
                return Stack(
                  children: [
                    Positioned(
                      right: 4,
                      top: (constraints.maxHeight - 32) * fraction,
                      child: Material(
                        elevation: 2,
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          child: Text(
                            shares
                                ? AppLocalizations.of(
                                    context,
                                  ).markdownShare(
                                    markdownShareOf(controller.page),
                                  )
                                : '${controller.page}',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}

/// Searching the PDF's text: what to find, how many matches and which is
/// shown, the way to the others; Enter shows the next.
class const _SearchBar({
  required final PdfReaderController controller,
  required final VoidCallback onClose,
}) extends StatefulWidget {
  @override
  State<_SearchBar> createState() => _SearchBarState();
}

class _SearchBarState() extends State<_SearchBar> {
  final _field = TextEditingController();
  Timer? _typing;

  @override
  void dispose() {
    _typing?.cancel();
    _field.dispose();
    super.dispose();
  }

  void _changed(String text) {
    _typing?.cancel();
    _typing = Timer(
      const Duration(milliseconds: 300),
      () => widget.controller.search(text.trim()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: Material(
        elevation: 3,
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(28),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              const Padding(
                padding: EdgeInsets.all(8),
                child: Icon(LucideIcons.search, size: 20),
              ),
              Expanded(
                child: TextField(
                  maxLength: TextLimits.search,
                  buildCounter: nearLimitCounter,
                  controller: _field,
                  autofocus: true,
                  decoration: InputDecoration(
                    hintText: l10n.readerFindHint,
                    border: InputBorder.none,
                  ),
                  onChanged: _changed,
                  onSubmitted: (_) => widget.controller.nextMatch(),
                ),
              ),
              ListenableBuilder(
                listenable: widget.controller,
                builder: (context, _) {
                  final count = widget.controller.matchCount;
                  final current = widget.controller.currentMatch;
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_field.text.trim().isNotEmpty)
                        Text(
                          l10n.readerMatchOf(
                            count == 0 ? 0 : (current ?? 0) + 1,
                            count,
                          ),
                          style: theme.textTheme.bodySmall,
                        ),
                      IconButton(
                        icon: const Icon(LucideIcons.chevronUp),
                        tooltip: l10n.readerPreviousMatch,
                        onPressed: count > 0
                            ? widget.controller.previousMatch
                            : null,
                      ),
                      IconButton(
                        icon: const Icon(LucideIcons.chevronDown),
                        tooltip: l10n.readerNextMatch,
                        onPressed: count > 0
                            ? widget.controller.nextMatch
                            : null,
                      ),
                    ],
                  );
                },
              ),
              IconButton(
                icon: const Icon(LucideIcons.x),
                tooltip: l10n.readerCloseSearch,
                onPressed: widget.onClose,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Below 600 dp, the panels as a sheet at the bottom: its grip and the
/// panels' tabs showing while closed; open, it takes most of the height. A
/// tap on the chevron or a drag of the grip opens and closes it.
class const _BottomSheet({
  required final bool open,
  required final double height,
  required final double openHeight,
  required final ValueChanged<bool> onToggle,
  required final Widget child,
}) extends StatelessWidget {
  static const _grip = 48.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      height: height,
      child: Material(
        elevation: 4,
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onVerticalDragEnd: (details) =>
                  onToggle((details.primaryVelocity ?? 0) < 0),
              child: SizedBox(
                height: _grip,
                child: Row(
                  children: [
                    const Spacer(),
                    Container(
                      width: 32,
                      height: 4,
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.outlineVariant,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      icon: Icon(
                        open ? LucideIcons.chevronDown : LucideIcons.chevronUp,
                      ),
                      tooltip: open ? l10n.readerCollapse : l10n.readerExpand,
                      visualDensity: VisualDensity.compact,
                      onPressed: () => onToggle(!open),
                    ),
                  ],
                ),
              ),
            ),
            // Laid out as open, and cut off while closed or moving.
            Expanded(
              child: ClipRect(
                child: OverflowBox(
                  alignment: Alignment.topCenter,
                  minHeight: openHeight - _grip,
                  maxHeight: openHeight - _grip,
                  child: child,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Over the pages while text is selected: where to send it (the card's
/// question or answer, the page's note), and whether its line breaks stay.
class const _SelectionToolbar({
  required final bool keepLineBreaks,
  required final VoidCallback onLineBreaks,
  required final ValueChanged<PdfClipTarget> onSend,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Material(
      elevation: 3,
      color: theme.colorScheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(24),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(
                LucideIcons.cornerDownLeft,
                color: keepLineBreaks ? theme.colorScheme.primary : null,
              ),
              tooltip: keepLineBreaks
                  ? l10n.readerLineBreaksKept
                  : l10n.readerLineBreaksJoined,
              isSelected: keepLineBreaks,
              onPressed: onLineBreaks,
            ),
            TextButton.icon(
              icon: const Icon(LucideIcons.circleQuestionMark, size: 18),
              label: Text(l10n.readerToQuestion),
              onPressed: () => onSend(PdfClipTarget.question),
            ),
            TextButton.icon(
              icon: const Icon(LucideIcons.lightbulb, size: 18),
              label: Text(l10n.readerToAnswer),
              onPressed: () => onSend(PdfClipTarget.answer),
            ),
            TextButton.icon(
              icon: const Icon(LucideIcons.notebookPen, size: 18),
              label: Text(l10n.readerToNote),
              onPressed: () => onSend(PdfClipTarget.note),
            ),
          ],
        ),
      ),
    );
  }
}

/// After a chapter read through: the offer to study the cards made from it.
class const _ChapterSuggestion({
  required final String chapter,
  required final int count,
  required final VoidCallback onStudy,
  required final VoidCallback onDismiss,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560),
      child: Material(
        elevation: 3,
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 4, 8),
          child: Row(
            children: [
              Icon(
                LucideIcons.graduationCap,
                color: theme.colorScheme.onSecondaryContainer,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.chapterFinished(chapter, count),
                  style: TextStyle(
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                ),
              ),
              TextButton(onPressed: onStudy, child: Text(l10n.chapterStudyNow)),
              IconButton(
                icon: const Icon(LucideIcons.x),
                tooltip: l10n.chapterDismiss,
                onPressed: onDismiss,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The divider between the pages and the editor, dragged to share the room
/// between them: 16 dp to take hold of, its line darkening and a grip
/// showing under the pointer and while dragged.
class const _SidebarHandle({
  required final bool dragging,
  required final ValueChanged<double> onStart,
  required final ValueChanged<double> onMove,
  required final VoidCallback onEnd,
}) extends StatefulWidget {
  /// How wide it is to take hold of.
  static const width = 16.0;

  @override
  State<_SidebarHandle> createState() => _SidebarHandleState();
}

class _SidebarHandleState() extends State<_SidebarHandle> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final active = _hovered || widget.dragging;
    return MouseRegion(
      cursor: SystemMouseCursors.resizeColumn,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // From where it was pressed, so the divider never trails the
        // pointer by the distance a drag needs to be told from a tap.
        dragStartBehavior: DragStartBehavior.down,
        onHorizontalDragStart: (details) =>
            widget.onStart(details.globalPosition.dx),
        onHorizontalDragUpdate: (details) =>
            widget.onMove(details.globalPosition.dx),
        onHorizontalDragEnd: (_) => widget.onEnd(),
        onHorizontalDragCancel: widget.onEnd,
        child: SizedBox(
          width: _SidebarHandle.width,
          child: Stack(
            alignment: Alignment.center,
            children: [
              VerticalDivider(
                width: 1,
                color: active ? colors.outline : null,
              ),
              AnimatedOpacity(
                opacity: active ? 1 : 0,
                duration: const Duration(milliseconds: 120),
                child: Container(
                  width: 6,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colors.outline,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Switches a Markdown file between formatted and its source text.
class const _SourceToggle({
  required final bool showing,
  required final VoidCallback onPressed,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return IconButton(
      isSelected: showing,
      icon: const Icon(LucideIcons.code),
      tooltip: showing ? l10n.readerShowFormatted : l10n.readerShowSource,
      onPressed: onPressed,
    );
  }
}

/// A Markdown file as written, its text selectable for cards and notes as
/// the formatted one's.
class const _SourceText({
  required final String source,
  required final PdfReaderController controller,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ColoredBox(
      color: theme.colorScheme.surface,
      child: Scrollbar(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: readableContentMaxWidth,
              ),
              child: SelectableText(
                source,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontFamily: appMonoFontFamily,
                ),
                onSelectionChanged: (selection, _) => controller.report(
                  selectedText: selection.isCollapsed
                      ? ''
                      : selection.textInside(source),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
