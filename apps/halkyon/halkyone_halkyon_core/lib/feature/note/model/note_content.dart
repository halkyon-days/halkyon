import 'package:equatable/equatable.dart';
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_core/core/content/pdf_page_ref.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/core/content/revision_merge.dart';
import 'package:halkyone_halkyon_core/core/content/web_passage_ref.dart';

/// The parts of a note that merge separately when devices edited it while
/// offline (ADR 0003): a title changed on one device and the body on another
/// both survive.
enum NoteField() {
  /// The title.
  title,

  /// The text.
  body,

  /// The page of a PDF it is about.
  source,

  /// The passage of a web source it is about.
  web,

  /// Where a copy's note came from.
  published,
}

/// What a note holds: a title and rich text, and the page of a PDF it is
/// about, if any (a page note).
final class const NoteContent({
  /// The title; empty for an untitled note.
  final String title = '',

  /// The text.
  required final RichContent body,

  /// The page of a PDF it is about; null for a note of its own.
  final PdfPageRef? source,

  /// The passage of a web source it is about; null for a note of its own.
  final WebPassageRef? web,

  /// Where it came from, in a copy of a published studyset; null for a
  /// note of the person's own.
  final PublishedRef? published,
}) with Equatable implements MergeableContent<NoteField, NoteContent> {
  /// A note with no title and no text.
  factory empty() => NoteContent(body: RichContent.empty());

  @override
  Object? operator [](NoteField field) => switch (field) {
    NoteField.title => title,
    NoteField.body => body,
    NoteField.source => source,
    NoteField.web => web,
    NoteField.published => published,
  };

  @override
  NoteContent withField(NoteField field, Object? value) => NoteContent(
    title: field == NoteField.title ? value! as String : title,
    body: field == NoteField.body ? value! as RichContent : body,
    source: field == NoteField.source ? value as PdfPageRef? : source,
    web: field == NoteField.web ? value as WebPassageRef? : web,
    published: field == NoteField.published
        ? value as PublishedRef?
        : published,
  );

  /// Whether it holds nothing: no title and no text.
  bool get isBlank => title.trim().isEmpty && body.isBlank;

  /// This content as it is stored: the title without surrounding spaces.
  NoteContent get normalized => NoteContent(
    title: title.trim(),
    body: body,
    source: source,
    web: web,
    published: published,
  );

  @override
  List<Object?> get props => [title, body, source, web, published];
}
