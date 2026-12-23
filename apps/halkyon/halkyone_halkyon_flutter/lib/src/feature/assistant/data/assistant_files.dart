import 'dart:ui' show Rect;

import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/data/pdf_engine.dart';
import 'package:halkyone_llm/halkyone_llm.dart';

/// What an assistant's lookups read of the person's files (ADR 0021, D12):
/// a PDF's pages, as text and as pictures, and images, each as a model is
/// sent them. Null wherever the file can't be had now, or won't do.
abstract interface class AssistantFiles() {
  /// The text of [pdf]'s [page] as PDFium reads it; empty for a page
  /// without any.
  Future<String?> pageText(PdfSource pdf, int page);

  /// [pdf]'s [page] drawn whole, as a PNG.
  Future<LlmImage?> pageImage(PdfSource pdf, int page);

  /// The image of the asset row [assetId], where it is one a model reads.
  Future<LlmImage?> image(String assetId);
}

/// [AssistantFiles] on this device: files through [_assets], from the
/// device or downloaded, PDFs opened with [_engine] for each page read.
class DeviceAssistantFiles(
  final AssetRepository _assets,
  final PdfEngine _engine,
) implements AssistantFiles {
  /// The images every provider reads.
  static const imageTypes = {
    'image/png',
    'image/jpeg',
    'image/gif',
    'image/webp',
  };

  /// How large an image may be: the smallest of the providers' limits for
  /// one (Anthropic's).
  static const maxImageBytes = 5 * 1024 * 1024;

  @override
  Future<String?> pageText(PdfSource pdf, int page) =>
      _withPage(pdf, page, (document) => document.pageText(page));

  @override
  Future<LlmImage?> pageImage(PdfSource pdf, int page) async {
    final png = await _withPage(
      pdf,
      page,
      (document) =>
          document.renderRegion(page, const Rect.fromLTWH(0, 0, 1, 1)),
    );
    return png == null || png.lengthInBytes > maxImageBytes
        ? null
        : LlmImage(mediaType: 'image/png', bytes: png);
  }

  @override
  Future<LlmImage?> image(String assetId) async {
    final file = await _assets.fileOf(assetId);
    if (file == null ||
        !imageTypes.contains(file.mimeType) ||
        file.bytes.lengthInBytes > maxImageBytes) {
      return null;
    }
    return LlmImage(mediaType: file.mimeType, bytes: file.bytes);
  }

  /// What [read] reads of [pdf] opened, where it has [page].
  Future<T?> _withPage<T extends Object>(
    PdfSource pdf,
    int page,
    Future<T?> Function(PdfDocumentView document) read,
  ) async {
    final file = await _assets.fileOf(pdf.content.assetId);
    if (file == null) {
      return null;
    }
    final PdfDocumentView document;
    try {
      document = await _engine.open(file.bytes);
    } on FormatException {
      return null;
    }
    try {
      return page < 1 || page > document.pageCount
          ? null
          : await read(document);
    } finally {
      await document.dispose();
    }
  }
}
