import 'dart:typed_data';

import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/assistant_files.dart';
import 'package:halkyone_llm/halkyone_llm.dart';

/// [AssistantFiles] in memory: [pages]' text by PDF id and page, [images]
/// by asset id, and every page drawn as a PNG of its PDF's id and page.
class FakeAssistantFiles() implements AssistantFiles {
  /// The text of each PDF's pages, by its id, then by page.
  final pages = <String, Map<int, String>>{};

  /// The images, by their asset rows' ids.
  final images = <String, LlmImage>{};

  /// The pages drawn, as `<pdf id>:<page>`.
  final drawn = <String>[];

  @override
  Future<String?> pageText(PdfSource pdf, int page) async =>
      pages[pdf.id]?[page];

  @override
  Future<LlmImage?> pageImage(PdfSource pdf, int page) async {
    if (pages[pdf.id]?[page] == null) {
      return null;
    }
    drawn.add('${pdf.id}:$page');
    return LlmImage(
      mediaType: 'image/png',
      bytes: Uint8List.fromList('${pdf.id}:$page'.codeUnits),
    );
  }

  @override
  Future<LlmImage?> image(String assetId) async => images[assetId];
}
