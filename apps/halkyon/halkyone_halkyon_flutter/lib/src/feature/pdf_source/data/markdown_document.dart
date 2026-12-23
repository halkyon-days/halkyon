import 'dart:async';
import 'dart:typed_data';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/core_blocks.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/rich_content_markdown.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/data/pdf_engine.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/model/pdf_chapter.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A Markdown file read as the PDFs are (decided 10 Nov 2026): rendered by
/// the editor's Markdown reader, read-only, the file itself never changed.
///
/// It has no pages, so it reads in [markdownParts] parts, each top-level
/// block of the rendered file in the part of where it stands among them
/// ([partOf]): reading progress, deadlines and the cards tied to a page take
/// a part as a PDF's page, shown as a share.
class MarkdownDocument(final String source) implements PdfDocumentView {
  late final Document _document = markdownToRichDocument(source);

  List<Node> get _blocks => _document.root.children;

  /// How many top-level blocks it has.
  int get blockCount => _blocks.length;

  @override
  int get pageCount => markdownParts;

  /// The part the block at [index] (from 0) is in, from 1.
  int partOf(int index) => blockCount == 0
      ? 1
      : 1 + (index * markdownParts ~/ blockCount).clamp(0, markdownParts - 1);

  /// The first block in [part] or after it, the last block for a part
  /// beyond them.
  int firstBlockOf(int part) {
    for (var index = 0; index < blockCount; index++) {
      if (partOf(index) >= part) {
        return index;
      }
    }
    return blockCount == 0 ? 0 : blockCount - 1;
  }

  @override
  Future<List<PdfChapter>> chapters() async {
    final headings = [
      for (final (index, block) in _blocks.indexed)
        if (block.type == HeadingBlockKeys.type)
          (
            index: index,
            level: block.attributes[HeadingBlockKeys.level] as int? ?? 1,
            title: _textOf(block).trim(),
          ),
    ];
    if (headings.isEmpty) {
      return const [];
    }
    final outermost = headings
        .map((heading) => heading.level)
        .reduce((a, b) => a < b ? a : b);
    return [
      for (final heading in headings)
        if (heading.level == outermost && heading.title.isNotEmpty)
          (title: heading.title, page: partOf(heading.index)),
    ];
  }

  @override
  Future<Uint8List?> renderRegion(int page, Rect region) async => null;

  @override
  Future<String> pageText(int page) async => [
    for (final (index, block) in _blocks.indexed)
      if (partOf(index) == page) _textOf(block),
  ].where((text) => text.isNotEmpty).join('\n');

  @override
  Widget viewer(PdfReaderController controller) =>
      _MarkdownViewer(document: this, controller: controller);

  @override
  Future<void> dispose() async {}
}

/// The text of [node] and of the blocks inside it, a line each.
String _textOf(Node node) => [
  if (textOfNode(node) case final text? when text.isNotEmpty) text,
  for (final child in node.children) _textOf(child),
].where((text) => text.isNotEmpty).join('\n');

class const _MarkdownViewer({
  required final MarkdownDocument document,
  required final PdfReaderController controller,
}) extends StatefulWidget {
  @override
  State<_MarkdownViewer> createState() => _MarkdownViewerState();
}

/// The rendered file, its text selectable but not editable; the part in
/// view is that of the first block on screen, or the last part once the
/// last block is.
class _MarkdownViewerState()
    extends State<_MarkdownViewer>
    implements PdfViewerHandle {
  // A document of its own: the editor's state disposes it with itself.
  late final _editorState = EditorState(
    document: markdownToRichDocument(widget.document.source),
  )..editable = false;
  late final _scroll = EditorScrollController(editorState: _editorState);

  @override
  void initState() {
    super.initState();
    _scroll.visibleRangeNotifier.addListener(_onScroll);
    _editorState.selectionNotifier.addListener(_onSelection);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.controller
          ..attach(this)
          ..report(zoom: 1);
      }
    });
  }

  @override
  void dispose() {
    widget.controller.attach(null);
    _scroll.visibleRangeNotifier.removeListener(_onScroll);
    _editorState.selectionNotifier.removeListener(_onSelection);
    _scroll.dispose();
    _editorState.dispose();
    super.dispose();
  }

  void _onScroll() {
    final (first, last) = _scroll.visibleRangeNotifier.value;
    if (first < 0) {
      return;
    }
    final document = widget.document;
    widget.controller.report(
      page: last >= document.blockCount - 1
          ? markdownParts
          : document.partOf(first),
    );
  }

  void _onSelection() {
    final selection = _editorState.selection;
    widget.controller.report(
      selectedText: selection == null || selection.isCollapsed
          ? ''
          : _editorState.selectedText(selection),
    );
  }

  @override
  Widget build(BuildContext context) {
    final blocks = blocksOf(context);
    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: readableContentMaxWidth),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: AppFlowyEditor(
              editorState: _editorState,
              editorScrollController: _scroll,
              editorStyle: editorStyleOf(
                context,
                editing: false,
                blocks: blocks,
              ).copyWith(padding: const EdgeInsets.symmetric(vertical: 24)),
              blockComponentBuilders: buildersWithUnknown(
                blocks,
                HalkyonEditorLocalizations.of(context),
              ),
              editable: false,
              disableKeyboardService: true,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Future<void> goToPage(int page) async {
    if (widget.document.blockCount > 0) {
      _scroll.itemScrollController.jumpTo(
        index: widget.document.firstBlockOf(page),
      );
    }
  }

  // A rendered text has no zoom nor search of its own; the reader offers
  // neither for it.
  @override
  Future<void> zoomIn() async {}

  @override
  Future<void> zoomOut() async {}

  @override
  Future<void> fitWidth() async {}

  @override
  Future<void> fitHeight() async {}

  @override
  Future<void> setZoom(double zoom) async {}

  @override
  void search(String text) {}

  @override
  Future<void> nextMatch() async {}

  @override
  Future<void> previousMatch() async {}

  @override
  void clearSearch() {}

  @override
  Rect? pageRect(int page) => null;
}
