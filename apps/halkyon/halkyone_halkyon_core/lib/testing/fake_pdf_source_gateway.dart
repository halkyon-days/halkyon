import 'dart:async';
import 'dart:typed_data';

import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_reading_gateway.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_gateway.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';

/// A [PdfSourceRepository] on [gateway] for the PDFs and their reading log
/// alike, as the app's synced gateway serves both.
PdfSourceRepository fakePdfSources(
  FakePdfSourceGateway gateway,
  AssetRepository assets,
) => PdfSourceRepository(gateway, gateway, assets);

/// A [PdfSourceGateway] and [PdfReadingGateway] in memory. Ids sort by creation, as UUID v7 ids do:
/// PDFs are `pdf-0001`, …, reading entries `read-0002`, …;
/// [receiveRemote] plays a sync that brought another device's PDF.
class FakePdfSourceGateway() implements PdfSourceGateway, PdfReadingGateway {
  final _sources = <String, PdfSourceRow>{};
  final _readings = <String, PdfReadingRow>{};
  final _remoteChanges = StreamController<void>.broadcast();
  var _nextId = 1;

  /// The deletion steps, in order: `blank <id>`, `delete <id>`.
  final deletions = <String>[];

  /// The reading log, in the order it was written.
  List<PdfReadingRow> get readingRows => [..._readings.values];

  /// Stores a PDF as if another device had written it and a sync had brought
  /// it here.
  void receiveRemote({
    required String id,
    required String studysetId,
    required ByteData payload,
    String position = 'a0',
  }) {
    _sources[id] = (
      id: id,
      studysetId: studysetId,
      position: position,
      payload: payload,
    );
    _remoteChanges.add(null);
  }

  @override
  Future<List<PdfSourceRow>> sources({String? studysetId}) async => [
    for (final source in _sources.values)
      if (studysetId == null || source.studysetId == studysetId) source,
  ];

  @override
  Future<PdfSourceRow?> byId(String id) async => _sources[id];

  @override
  Future<String> insert({
    String? id,
    required String studysetId,
    required String position,
    required ByteData payload,
  }) async {
    final made = id ?? _newId('pdf');
    _sources[made] = (
      id: made,
      studysetId: studysetId,
      position: position,
      payload: payload,
    );
    return made;
  }

  @override
  Future<void> updatePosition(String id, String position) async {
    if (_sources[id] case final source?) {
      _sources[id] = (
        id: id,
        studysetId: source.studysetId,
        position: position,
        payload: source.payload,
      );
    }
  }

  @override
  Future<void> updatePayload(String id, ByteData payload) async {
    if (_sources[id] case final source?) {
      if (payload.lengthInBytes == 0) {
        deletions.add('blank $id');
      }
      _sources[id] = (
        id: id,
        studysetId: source.studysetId,
        position: source.position,
        payload: payload,
      );
    }
  }

  @override
  Future<void> delete(String id) async {
    deletions.add('delete $id');
    _sources.remove(id);
  }

  @override
  Future<void> deleteReadingsOf(Set<String> pdfIds) async => _readings
      .removeWhere((_, reading) => pdfIds.contains(reading.pdfSourceId));

  @override
  Future<List<PdfReadingRow>> readings({Set<String>? pdfIds}) async => [
    for (final reading in _readings.values)
      if (pdfIds == null || pdfIds.contains(reading.pdfSourceId)) reading,
  ];

  @override
  Future<void> insertReading({
    required String pdfSourceId,
    required DateTime readAt,
    required String kind,
    required int page,
  }) async {
    final id = _newId('read');
    _readings[id] = (
      id: id,
      pdfSourceId: pdfSourceId,
      readAt: readAt,
      kind: kind,
      page: page,
    );
  }

  @override
  Future<void> deleteResets(Set<String> pdfIds, DateTime at) async =>
      _readings.removeWhere(
        (_, reading) =>
            reading.kind == 'reset' &&
            pdfIds.contains(reading.pdfSourceId) &&
            reading.readAt == at,
      );

  @override
  Stream<void> get remoteChanges => _remoteChanges.stream;

  String _newId(String prefix) => '$prefix-${'${_nextId++}'.padLeft(4, '0')}';
}
