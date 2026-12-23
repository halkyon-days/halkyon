import 'dart:async';
import 'dart:ui' as ui;

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/services.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/asset/widget/studyset_files.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/data/pdf_engine.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A screenshot taken: the file it was kept as, and its page.
typedef PdfShot = ({String assetId, int page});

/// A screenshot asked for by an editor, and the overlay that takes it.
class PdfCapture() extends ChangeNotifier {
  Completer<PdfShot?>? _pending;

  /// Whether a screenshot is being taken.
  bool get active => _pending != null;

  /// Asks for a screenshot; completes with it, or with null when cancelled.
  Future<PdfShot?> request() {
    _pending?.complete(null);
    final pending = _pending = Completer<PdfShot?>();
    notifyListeners();
    return pending.future;
  }

  /// Ends the screenshot under way with [shot], or cancels it with null.
  void finish(PdfShot? shot) {
    _pending?.complete(shot);
    _pending = null;
    notifyListeners();
  }
}

/// The editors' block for a screenshot of the PDF [pdfId] through [capture]:
/// an image of the person's that knows its page (decided 2026-10-03).
EditorBlocks screenshotBlocks(PdfCapture capture, String pdfId) => EditorBlocks(
  builders: const {},
  insertable: [
    InsertableBlock(
      name: (context) => AppLocalizations.of(context).blockScreenshot,
      icon: LucideIcons.crop,
      group: InsertGroup.media,
      keywords: const ['screenshot', 'capture', 'clip', 'pdf', 'image'],
      inFormatBar: true,
      insert: (context, editorState, at) async {
        final shot = await capture.request();
        if (shot == null) {
          return;
        }
        await insertBlock(
          editorState,
          Node(
            type: ImageBlockKeys.type,
            attributes: {
              ImageBlockKeys.url: assetUrl(shot.assetId),
              ImageBlockKeys.align: 'center',
              imagePdfKey: pdfId,
              imagePageKey: shot.page,
            },
          ),
          at: at,
        );
      },
    ),
  ],
);

/// Over the pages while a screenshot is taken: the page shown stays clear,
/// the rest dims, and a rectangle dragged on the page becomes the
/// screenshot, kept as a file of the person's. Escape or "Cancel screenshot"
/// takes none.
class const PdfCaptureOverlay({
  required final PdfCapture capture,
  required final PdfReaderController controller,
  required final PdfDocumentView document,
  required final AssetRepository assets,
  super.key,
}) extends StatefulWidget {
  @override
  State<PdfCaptureOverlay> createState() => _PdfCaptureOverlayState();
}

class _PdfCaptureOverlayState() extends State<PdfCaptureOverlay> {
  Offset? _start;
  Offset? _end;
  var _working = false;

  Rect? get _page => widget.controller.pageRect(widget.controller.page);

  Offset _onPage(Offset position) {
    final page = _page!;
    return Offset(
      position.dx.clamp(page.left, page.right),
      position.dy.clamp(page.top, page.bottom),
    );
  }

  Future<void> _take() async {
    final page = _page;
    final start = _start;
    final end = _end;
    if (page == null || start == null || end == null) {
      return;
    }
    final drawn = Rect.fromPoints(start, end);
    if (drawn.width < 4 || drawn.height < 4) {
      setState(() => _start = _end = null);
      return;
    }
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    setState(() => _working = true);
    // Its studyset's: sealed with its key where it is private (ADR 0019).
    final studysetId = StudysetFiles.of(context);
    final number = widget.controller.page;
    final region = Rect.fromLTRB(
      (drawn.left - page.left) / page.width,
      (drawn.top - page.top) / page.height,
      (drawn.right - page.left) / page.width,
      (drawn.bottom - page.top) / page.height,
    );
    final png = await widget.document.renderRegion(number, region);
    if (png == null) {
      messenger?.showSnackBar(
        SnackBar(content: Text(l10n.readerCaptureFailed)),
      );
      widget.capture.finish(null);
      return;
    }
    final assetId = await widget.assets.add(
      png,
      fileName: 'page-$number.png',
      mimeType: 'image/png',
      studysetId: studysetId,
    );
    messenger?.showSnackBar(
      SnackBar(content: Text(l10n.readerScreenshotSaved)),
    );
    widget.capture.finish((assetId: assetId, page: number));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final page = _page;
    final start = _start;
    final end = _end;
    final selection = start == null || end == null
        ? null
        : Rect.fromPoints(start, end);
    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.escape) {
          widget.capture.finish(null);
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: _working || page == null
                  ? null
                  : (details) {
                      if (page.contains(details.localPosition)) {
                        setState(
                          () => _start = _end = _onPage(details.localPosition),
                        );
                      }
                    },
              onPanUpdate: (details) {
                if (_start != null && !_working) {
                  setState(() => _end = _onPage(details.localPosition));
                }
              },
              onPanEnd: (_) => unawaited(_take()),
              child: CustomPaint(
                painter: _Dim(page: page, selection: selection, colors: colors),
              ),
            ),
          ),
          Positioned(
            top: 12,
            left: 0,
            right: 0,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ActionChip(
                    avatar: const Icon(LucideIcons.x, size: 16),
                    label: Text(l10n.readerCaptureCancel),
                    onPressed: () => widget.capture.finish(null),
                  ),
                  const SizedBox(height: 8),
                  if (_working)
                    const AppLoadingIndicator()
                  else
                    Text(
                      l10n.readerCaptureHint,
                      style: TextStyle(
                        color: colors.onInverseSurface,
                        backgroundColor: colors.inverseSurface,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dims all but the page strongly, the page lightly, and the selection not
/// at all, outlining it.
class const _Dim({
  required final Rect? page,
  required final Rect? selection,
  required final ColorScheme colors,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final everything = Offset.zero & size;
    final page = this.page;
    final outside = ui.Path()..addRect(everything);
    if (page != null) {
      outside.addRect(page);
    }
    canvas.drawPath(
      outside..fillType = ui.PathFillType.evenOdd,
      Paint()..color = const Color(0x99000000),
    );
    if (page == null) {
      return;
    }
    final onPage = ui.Path()..addRect(page);
    final selection = this.selection;
    if (selection != null) {
      onPage.addRect(selection);
    }
    canvas.drawPath(
      onPage..fillType = ui.PathFillType.evenOdd,
      Paint()..color = const Color(0x40000000),
    );
    if (selection != null) {
      canvas.drawRect(
        selection,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = colors.primary,
      );
    }
  }

  @override
  bool shouldRepaint(_Dim oldDelegate) =>
      oldDelegate.page != page || oldDelegate.selection != selection;
}
