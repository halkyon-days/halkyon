import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';

/// A day of the calendar, without a time: when a reading deadline is due or
/// starts. Days are the person's local ones.
typedef CalendarDay = ({int year, int month, int day});

/// [time]'s day in its own time zone.
CalendarDay calendarDayOf(DateTime time) =>
    (year: time.year, month: time.month, day: time.day);

/// How many days [to] is after [from]; negative when before.
int daysBetween(CalendarDay from, CalendarDay to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

/// A page of a PDF to reach by a day; the pace counts from [start], else
/// from the day it is worked out.
final class const ReadingDeadline({
  /// The page to reach, from 1.
  required final int targetPage,

  /// The day it is due, the last day to read on.
  required final CalendarDay due,

  /// The day reading starts, when later than today: until then it is upcoming.
  final CalendarDay? start,
}) with Equatable {
  @override
  List<Object?> get props => [targetPage, due, start];
}

/// What kind of file a studyset's file is (decided 10 Nov 2026): a PDF, or
/// Markdown, kept as it came and shown rendered; or no file at all, a book
/// or long text on a website, read beside the reading companion (Halkyon's
/// ADR 0047, D3), its cards and notes tied to passages of its pages.
enum FileKind() {
  pdf,
  markdown,
  web,
}

/// How many parts a Markdown file is read in, as a PDF in pages: its
/// share read, in hundredths.
const markdownParts = 100;

/// How much of a Markdown file is read, in percent, once [part] (from 1)
/// is reached: none at its first part, all at its last.
int markdownShareOf(int part) =>
    part >= markdownParts ? 100 : (part - 1).clamp(0, 100);

/// The part (from 1) reached once [share] percent of a Markdown file is
/// read; [markdownShareOf]'s inverse.
int markdownPartOf(int share) =>
    share >= 100 ? markdownParts : (share + 1).clamp(1, markdownParts);

/// A Markdown file's media type.
const markdownMediaType = 'text/markdown';

/// The kind of the file named [fileName]: Markdown where it ends in `.md`
/// or `.markdown`, else a PDF.
FileKind fileKindOf(String fileName) {
  final name = fileName.trim().toLowerCase();
  return name.endsWith('.md') || name.endsWith('.markdown')
      ? FileKind.markdown
      : FileKind.pdf;
}

/// What a file says about itself: its title, the name its file came with,
/// the file, its kind, its page count once a device has read it (a
/// Markdown file's 100, read by share), and a reading deadline.
final class const PdfSourceContent({
  /// The title; the file's name without `.pdf` until renamed.
  required final String title,

  /// The name the file came with.
  required final String fileName,

  /// The asset row of its file.
  required final String assetId,

  /// How many pages it has; null until a device has opened it.
  final int? pageCount,

  /// The reading deadline; null without one.
  final ReadingDeadline? deadline,

  /// Where it came from, in a copy of a published studyset; null for a PDF
  /// of the person's own.
  final PublishedRef? published,

  /// What kind of file it is.
  final FileKind kind = FileKind.pdf,

  /// A web source's address, the page it starts at; null for a file.
  final String? address,

  /// What a web source is, where an adapter of the reading companion knows
  /// the work (`isbn:<ISBN>` on O'Reilly's site), so that every chapter of a
  /// book finds the same source; null otherwise, and for a file.
  final String? key,
}) with Equatable {
  /// A web source titled [title], starting at [address]; [key] says what
  /// the work is, where an adapter knows. It has no file: [fileName] and
  /// [assetId] are empty.
  factory web({
    required String title,
    required String address,
    String? key,
    PublishedRef? published,
  }) => PdfSourceContent(
    title: title,
    fileName: '',
    assetId: '',
    published: published,
    kind: FileKind.web,
    address: address,
    key: key,
  );

  /// Whether it is a file, a PDF's or Markdown's, rather than a web source.
  bool get hasFile => kind != FileKind.web;

  /// This content titled [title].
  PdfSourceContent withTitle(String title) => PdfSourceContent(
    title: title,
    fileName: fileName,
    assetId: assetId,
    pageCount: pageCount,
    deadline: deadline,
    published: published,
    kind: kind,
    address: address,
    key: key,
  );

  /// This content with [pageCount] pages.
  PdfSourceContent withPageCount(int pageCount) => PdfSourceContent(
    title: title,
    fileName: fileName,
    assetId: assetId,
    pageCount: pageCount,
    deadline: deadline,
    published: published,
    kind: kind,
    address: address,
    key: key,
  );

  /// This content with [deadline], or none.
  PdfSourceContent withDeadline(ReadingDeadline? deadline) => PdfSourceContent(
    title: title,
    fileName: fileName,
    assetId: assetId,
    pageCount: pageCount,
    deadline: deadline,
    published: published,
    kind: kind,
    address: address,
    key: key,
  );

  @override
  List<Object?> get props => [
    title,
    fileName,
    assetId,
    pageCount,
    deadline,
    published,
    kind,
    address,
    key,
  ];
}

/// A PDF in a studyset.
final class const PdfSource({
  /// A UUID v7, made on the device that added it.
  required final String id,

  /// The studyset it belongs to.
  required final String studysetId,

  /// What it says about itself.
  required final PdfSourceContent content,

  /// Where it stands among its studyset's files: a fractional index. Files
  /// from before there was one all stand at `a0`, in the order they were
  /// added.
  final String position = 'a0',
}) with Equatable {
  @override
  List<Object?> get props => [id, studysetId, content, position];
}

/// The title a file named [fileName] gets: the name without `.pdf`, `.md`
/// or `.markdown`.
String titleFromFileName(String fileName) {
  final name = fileName.trim();
  final lower = name.toLowerCase();
  for (final extension in const ['.pdf', '.markdown', '.md']) {
    if (lower.endsWith(extension)) {
      return name.substring(0, name.length - extension.length);
    }
  }
  return name;
}
