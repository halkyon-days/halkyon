import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:halkyone_llm/halkyone_llm.dart';

/// What a lookup looks through, with the name of the tool that does.
enum LookupKind(
  /// The tool's name, as the model calls it.
  final String tool,
) {
  /// The studysets within the scope.
  studysets('list_studysets'),

  /// Cards, by what they say.
  cards('find_cards'),

  /// Notes, by what they say.
  notes('find_notes'),

  /// One note, read whole.
  note('read_note'),

  /// PDFs, by their titles (D12).
  pdfs('find_pdfs'),

  /// A page of a PDF, its text as PDFium reads it (D12).
  pdfPage('read_pdf_page'),

  /// An image on a card, shown once the person approves (D12).
  cardImage('view_card_image'),

  /// A page of a PDF as a picture, shown once the person approves (D12).
  pageImage('view_pdf_page');

  /// Whether it shows the model an image, which the person approves each
  /// time (D12).
  bool get showsImage => this == cardImage || this == pageImage;

  /// The kind [tool] looks through; null for a tool this app doesn't
  /// offer.
  static LookupKind? ofTool(String tool) =>
      values.where((kind) => kind.tool == tool).firstOrNull;
}

/// A lookup as the conversation shows it: what it looked through, for
/// what, and how much it found.
final class const AssistantLookup({
  /// What it looked through.
  required final LookupKind kind,

  /// What it looked for; null where it looked for nothing in particular.
  final String? query,

  /// How many it found: studysets, cards, notes or PDFs, or 1 for a note
  /// or page read and an image shown.
  required final int found,
}) with Equatable {
  @override
  List<Object?> get props => [kind, query, found];
}

/// An image the model asks to see (D12), within reach, as the person is
/// asked to approve it: an image on a card, or a page of a PDF.
final class const AskedImage({
  /// What shows it: a card's image, or a PDF's page.
  required final LookupKind kind,

  /// The card's front, or the PDF's title.
  required final String title,

  /// The image's number on the card, from 1, or the page.
  required final int number,

  /// The asset row of a card's image; null for a page.
  final String? assetId,

  /// The PDF of a page; null for a card's image.
  final String? pdfId,
}) with Equatable {
  /// What the model is told it is looking at, before the image.
  String get label => switch (kind) {
    LookupKind.pageImage => 'Page $number of the PDF “$title”:',
    _ => 'Image $number of the card “$title”:',
  };

  @override
  List<Object?> get props => [kind, title, number, assetId, pdfId];
}

/// [call] and its [result] as the conversation shows them; null for a tool
/// this app doesn't offer.
AssistantLookup? describeLookup(LlmToolCall call, LlmToolResult result) {
  final kind = LookupKind.ofTool(call.name);
  if (kind == null) {
    return null;
  }
  final found = result.isError
      ? 0
      : kind.showsImage
      ? 1
      : switch (_decoded(result.content)) {
          final List<Object?> items => items.length,
          Map<Object?, Object?>() => 1,
          _ => 0,
        };
  return AssistantLookup(
    kind: kind,
    query: switch (call.input['query']) {
      final String query => query,
      _ => null,
    },
    found: found,
  );
}

Object? _decoded(String json) {
  try {
    return jsonDecode(json);
  } on FormatException {
    return null;
  }
}
