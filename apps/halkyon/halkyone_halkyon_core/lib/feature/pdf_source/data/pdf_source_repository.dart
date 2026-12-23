import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:equatable/equatable.dart';
import 'package:fractional_indexing_dart/fractional_indexing_dart.dart';
import 'package:halkyone_core/halkyone_core.dart' show SerialQueue;
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/core/async/watch_reads.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/core/sync/fractional_position.dart';
import 'package:halkyone_halkyon_core/feature/draft/data/suggested_gateways.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_reading_gateway.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_gateway.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_payload.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';

/// What importing a PDF came to.
sealed class const PdfImport() with Equatable;

/// The PDF was added as [id].
final class const PdfImported(final String id) extends PdfImport {
  @override
  List<Object?> get props => [id];
}

/// The studyset holds the same file already, as [id]; nothing was added.
final class const PdfAlreadyThere(final String id) extends PdfImport {
  @override
  List<Object?> get props => [id];
}

/// Why a file wasn't taken.
enum PdfRefusal() {
  /// It isn't a PDF.
  notPdf,

  /// It is a PDF larger than the instance takes.
  tooLarge,

  /// It is named a Markdown file but isn't text in UTF-8.
  notText,

  /// It is a Markdown file larger than the server takes of a file
  /// ([AssetRepository.maxBytes]).
  textTooLarge,
}

/// The file wasn't taken, for [reason]; [maxBytes] the most taken of its
/// kind, where it was too large.
final class const PdfRefused(final PdfRefusal reason, {final int? maxBytes})
    extends PdfImport {
  @override
  List<Object?> get props => [reason, maxBytes];
}

/// The person's PDFs and how far they have read them (decided 2026-10-03):
/// a PDF's content in its row, the last writer winning, as a learning
/// path's; its file a file of the person's; its reading an append-only log,
/// as a path's answers, so reading on two devices never conflicts.
class PdfSourceRepository(
  final PdfSourceGateway _gateway,

  /// Their reading log, the person's own: in the account's own space on the
  /// core, apart from the PDFs (ADR 0071, A34).
  final PdfReadingGateway _readings,
  final AssetRepository _assets,
) {
  this {
    _remoteChanges = [
      _gateway.remoteChanges.listen((_) => _changes.add(null)),
      _readings.remoteChanges.listen((_) => _changes.add(null)),
    ];
  }

  final _changes = StreamController<void>.broadcast();
  late final List<StreamSubscription<void>> _remoteChanges;

  /// Reading one entry at a time, so the furthest page is read before it is
  /// written.
  final _reading = SerialQueue();

  /// Fires after every change of any PDF or its reading, made on this device
  /// or synced from another.
  Stream<void> get changes => _changes.stream;

  /// The PDFs of [studysetId] in the order they were added, now and after
  /// every change.
  Stream<List<PdfSource>> watch(String studysetId) =>
      _watch(() => sourcesOf(studysetId), 'PDFs');

  /// How far each PDF of [studysetId] has been read (see [furthestPages]),
  /// now and after every change.
  Stream<Map<String, int>> watchReading(String studysetId) => _watch(
    () async => await furthestPages(
      pdfIds: {for (final source in await sourcesOf(studysetId)) source.id},
    ),
    'reading',
  );

  /// The PDFs of [studysetId] on this device right now, in their order (as
  /// added, until reordered); PDFs this app can't read are left out.
  Future<List<PdfSource>> sourcesOf(String studysetId) async =>
      [
        for (final row in await _gateway.sources(studysetId: studysetId))
          ?_decode(row),
      ]..sort(
        (a, b) => switch (a.position.compareTo(b.position)) {
          0 => a.id.compareTo(b.id),
          final order => order,
        },
      );

  /// Every PDF of the person, in the order they were added.
  Future<List<PdfSource>> all() async => [
    for (final row in await _gateway.sources()) ?_decode(row),
  ]..sort((a, b) => a.id.compareTo(b.id));

  /// The PDF [id]; null if there is none, or it can't be read.
  Future<PdfSource?> byId(String id) async => switch (await _gateway.byId(
    id,
  )) {
    final row? => _decode(row),
    null => null,
  };

  /// How many PDFs each studyset holds, by the studyset's id; studysets
  /// without PDFs are left out.
  Future<Map<String, int>> countsByStudyset() async {
    final counts = <String, int>{};
    for (final source in await all()) {
      counts.update(source.studysetId, (count) => count + 1, ifAbsent: () => 1);
    }
    return counts;
  }

  /// The largest file of [kind] the instance takes.
  Future<int> maxBytesOf(FileKind kind) => _assets.maxBytesOf(_mimeOf(kind));

  static String _mimeOf(FileKind kind) => switch (kind) {
    FileKind.pdf => AssetRepository.pdfMediaType,
    FileKind.markdown => markdownMediaType,
    // fileKindOf names no web source: it is no file.
    FileKind.web => throw StateError('A web source is not imported.'),
  };

  /// Adds the file [bytes], named [fileName], to [studysetId], titled by
  /// its name: a Markdown file where the name ends in `.md` or `.markdown`
  /// (decided 10 Nov 2026), read by share ([markdownParts]), else a PDF. A
  /// file the studyset holds already is added again only [evenIfThere]; a
  /// file that isn't what its name says, or is too large, not at all.
  Future<PdfImport> import(
    String studysetId, {
    required Uint8List bytes,
    required String fileName,
    bool evenIfThere = false,
  }) async {
    final kind = fileKindOf(fileName);
    final mimeType = _mimeOf(kind);
    final most = await _assets.maxBytesOf(mimeType);
    if (bytes.length > most) {
      return PdfRefused(switch (kind) {
        FileKind.pdf => PdfRefusal.tooLarge,
        FileKind.markdown || FileKind.web => PdfRefusal.textTooLarge,
      }, maxBytes: most);
    }
    switch (kind) {
      case FileKind.pdf when !_isPdf(bytes):
        return const PdfRefused(PdfRefusal.notPdf);
      case FileKind.markdown when !_isText(bytes):
        return const PdfRefused(PdfRefusal.notText);
      case _:
    }
    final assetId = await _assets.add(
      bytes,
      fileName: fileName,
      mimeType: mimeType,
      studysetId: studysetId,
    );
    if (!evenIfThere) {
      for (final source in await sourcesOf(studysetId)) {
        if (source.content.assetId == assetId) {
          return PdfAlreadyThere(source.id);
        }
      }
    }
    return PdfImported(
      await add(
        studysetId,
        PdfSourceContent(
          title: titleFromFileName(fileName),
          fileName: fileName,
          assetId: assetId,
          kind: kind,
          pageCount: kind == FileKind.markdown ? markdownParts : null,
        ),
      ),
    );
  }

  /// Adds a PDF with [content], its file among the person's files already,
  /// at the end of [studysetId]'s files, as [id] where given (an archive's,
  /// decided 5 Dec 2026); returns its id.
  Future<String> add(
    String studysetId,
    PdfSourceContent content, {
    String? id,
  }) async {
    final stored = await _gateway.insert(
      id: id,
      studysetId: studysetId,
      // At the end of the studyset's files, even of those this app can't
      // read.
      position: FractionalIndexing.generateKeyBetween(
        lastPosition([
          for (final row in await _gateway.sources(studysetId: studysetId))
            row.position,
        ]),
        null,
      ),
      payload: encodePdfSourcePayload(content),
    );
    _changes.add(null);
    return stored;
  }

  /// The ids of the PDFs of [studysetId] on this device.
  Future<Set<String>> idsIn(String studysetId) async => {
    for (final row in await _gateway.sources(studysetId: studysetId)) row.id,
  };

  /// Moves the PDF [id] to [toIndex] among the PDFs of [studysetId] the
  /// list shows: those [hidden] (their deletion can still be undone) left
  /// out, as the list leaves them out.
  Future<void> move(
    String studysetId,
    String id, {
    required int toIndex,
    Set<String> hidden = const {},
  }) async {
    final others = [
      for (final source in await sourcesOf(studysetId))
        if (source.id != id && !hidden.contains(source.id))
          (id: source.id, position: source.position),
    ];
    for (final MapEntry(key: moved, value: position) in placeAmong(
      others,
      toIndex,
      id,
    ).entries) {
      await _gateway.updatePosition(moved, position);
    }
    _changes.add(null);
  }

  /// Gives the PDF [id] [content], all of it.
  Future<void> update(String id, PdfSourceContent content) =>
      _update(id, (_) => content);

  /// Titles the PDF [id] [title], without surrounding spaces.
  Future<void> rename(String id, String title) =>
      _update(id, (content) => content.withTitle(title.trim()));

  /// Records that the PDF [id] has [pageCount] pages, as a device that opened
  /// it found.
  Future<void> setPageCount(String id, int pageCount) =>
      _update(id, (content) => content.withPageCount(pageCount));

  /// Sets the reading deadline of the PDF [id], or removes it.
  Future<void> setDeadline(String id, ReadingDeadline? deadline) =>
      _update(id, (content) => content.withDeadline(deadline));

  /// Deletes the PDF [id] with its reading, blanked first (ADR 0002, rule
  /// 2), and its file unless another PDF has the same one.
  Future<void> delete(String id) async {
    await _deleteNow(id);
    _changes.add(null);
  }

  /// Deletes every PDF of [studysetId] as [delete] does, before the studyset
  /// itself goes.
  Future<void> deleteAllOf(String studysetId) async {
    for (final row in await _gateway.sources(studysetId: studysetId)) {
      await _deleteNow(row.id);
    }
    _changes.add(null);
  }

  /// The furthest page reached in each PDF since its last fresh start, by
  /// the PDF's id; PDFs not read are left out.
  Future<Map<String, int>> furthestPages({Set<String>? pdfIds}) async =>
      furthestOf(await _readings.readings(pdfIds: pdfIds));

  /// The reading log of the PDFs [ids], fresh starts included, unordered:
  /// for an archive.
  Future<List<PdfReading>> readingsOf(Set<String> ids) async => [
    for (final row in await _readings.readings(pdfIds: ids))
      (
        pdfId: row.pdfSourceId,
        readAt: row.readAt,
        kind: row.kind,
        page: row.page,
      ),
  ];

  /// Appends [readings] as they were logged elsewhere (an archive's), each
  /// at its own time.
  Future<void> recordReadings(List<PdfReading> readings) =>
      _reading.run(() async {
        if (readings.isEmpty) {
          return;
        }
        for (final reading in readings) {
          await _readings.insertReading(
            pdfSourceId: reading.pdfId,
            readAt: reading.readAt,
            kind: reading.kind,
            page: reading.page,
          );
        }
        _changes.add(null);
      });

  /// Records that [page] of the PDF [id] was reached now, if it is further
  /// than any reached since the last fresh start.
  Future<void> reached(String id, int page) => _reading.run(() async {
    final furthest = (await furthestPages(pdfIds: {id}))[id] ?? 0;
    if (page <= furthest) {
      return;
    }
    await _readings.insertReading(
      pdfSourceId: id,
      readAt: clock.now().toUtc(),
      kind: PdfReadingKind.reached.name,
      page: page,
    );
    _changes.add(null);
  });

  /// Marks the PDF [id] as read to its last page, if its page count is
  /// known.
  Future<void> finish(String id) async {
    if ((await byId(id))?.content.pageCount case final last?) {
      await reached(id, last);
    }
  }

  /// Starts reading the PDF [id] afresh: no page counts as reached.
  Future<void> resetReading(String id) => resetReadings({id});

  /// Starts reading the PDFs [ids] afresh, now: no page counts as reached;
  /// returns when, for [undoResetReadings].
  Future<DateTime> resetReadings(Set<String> ids) => _reading.run(() async {
    final at = clock.now().toUtc();
    for (final id in ids) {
      await _readings.insertReading(
        pdfSourceId: id,
        readAt: at,
        kind: PdfReadingKind.reset.name,
        page: 0,
      );
    }
    _changes.add(null);
    return at;
  });

  /// Undoes [resetReadings] of [ids] at [at].
  Future<void> undoResetReadings(Set<String> ids, DateTime at) =>
      _reading.run(() async {
        await _readings.deleteResets(ids, at);
        _changes.add(null);
      });

  /// Stops following remote changes.
  /// A repository of its own reading what accepting the draft [layer] is
  /// made of would leave, and writing nothing (Halkyon's ADR 0065, D17).
  /// Its own to dispose.
  PdfSourceRepository suggesting(SuggestedLayer layer) => PdfSourceRepository(
    SuggestedPdfSourceGateway(_gateway, layer),
    SuggestedPdfReadingGateway(_readings),
    _assets,
  );

  Future<void> dispose() async {
    for (final subscription in _remoteChanges) {
      await subscription.cancel();
    }
    await _changes.close();
  }

  /// [read] now and after every change, one read at a time and in order.
  Stream<T> _watch<T>(Future<T> Function() read, String what) =>
      watchReads(_changes.stream, read, what: what, logName: 'PDFs');

  Future<void> _update(
    String id,
    PdfSourceContent Function(PdfSourceContent) change,
  ) async {
    if (await byId(id) case final source?) {
      await _gateway.updatePayload(
        id,
        encodePdfSourcePayload(change(source.content)),
      );
      _changes.add(null);
    }
  }

  Future<void> _deleteNow(String id) async {
    // A web source has no file (Halkyon's ADR 0047, D3).
    final assetId = switch ((await byId(id))?.content) {
      final content? when content.hasFile => content.assetId,
      _ => null,
    };
    await _gateway.updatePayload(id, redactedPayload);
    await _readings.deleteReadingsOf({id});
    await _gateway.delete(id);
    if (assetId != null &&
        !(await all()).any(
          (other) => other.content.hasFile && other.content.assetId == assetId,
        )) {
      await _assets.delete(assetId);
    }
  }

  PdfSource? _decode(PdfSourceRow row) {
    try {
      return PdfSource(
        id: row.id,
        studysetId: row.studysetId,
        position: row.position,
        content: decodePdfSourcePayload(row.payload),
      );
    } on FormatException catch (error) {
      log('Skipped PDF ${row.id}: ${error.message}', name: 'PDFs');
      return null;
    }
  }
}

/// An entry of a PDF's reading log, without its row's id: the PDF, when,
/// what it records ([PdfReadingKind], by name) and the page.
typedef PdfReading = ({String pdfId, DateTime readAt, String kind, int page});

/// What an entry of a PDF's reading log records.
enum PdfReadingKind() {
  /// A page reached.
  reached,

  /// A fresh start: only what follows counts.
  reset,
}

/// The furthest page reached in each PDF of [rows] since its last fresh
/// start, by the PDF's id; PDFs without one are left out. Entries of a kind
/// this app doesn't know are passed over.
Map<String, int> furthestOf(List<PdfReadingRow> rows) {
  final furthest = <String, int>{};
  for (final row in [...rows]..sort((a, b) => a.readAt.compareTo(b.readAt))) {
    if (row.kind == PdfReadingKind.reset.name) {
      furthest.remove(row.pdfSourceId);
    } else if (row.kind == PdfReadingKind.reached.name &&
        row.page > (furthest[row.pdfSourceId] ?? 0)) {
      furthest[row.pdfSourceId] = row.page;
    }
  }
  return furthest;
}

/// Whether [bytes] are a PDF's: they start as every PDF does.
/// Whether [bytes] are text in UTF-8.
bool _isText(Uint8List bytes) {
  try {
    utf8.decode(bytes);
    return true;
  } on FormatException {
    return false;
  }
}

bool _isPdf(Uint8List bytes) =>
    bytes.length >= 5 && String.fromCharCodes(bytes.sublist(0, 5)) == '%PDF-';
