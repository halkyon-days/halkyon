import 'dart:typed_data';

import 'package:halkyone_content/halkyone_content.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/privacy.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_reading_gateway.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// [PdfSourceGateway] and [PdfReadingGateway] on the person's local
/// database, which the sync engine keeps in step with their other devices.
/// In a private studyset a PDF's payload is sealed with its tree's key
/// ([Privacy], ADR 0019).
class SyncPdfSourceGateway(
  final OfflineSyncDatabaseSession _db,
  final SyncRequests _sync,
  final Privacy _privacy,
  final SpaceWrites _writes,
) implements PdfSourceGateway, PdfReadingGateway {
  @override
  Future<List<PdfSourceRow>> sources({String? studysetId}) async {
    await _privacy.keys.refresh();
    final treeKey = await _privacy.treeKeys();
    return [
      for (final source in await protocol.PdfSource.db.find(
        _db,
        where: studysetId == null
            ? null
            : (t) => t.studysetId.equals(_uuid(studysetId)),
      ))
        _row(source, treeKey(source.studysetId.uuid)),
    ];
  }

  @override
  Future<PdfSourceRow?> byId(String id) async {
    final protocol.UuidValue uuid;
    try {
      uuid = _uuid(id);
    } on FormatException {
      // A route or a card can name anything; a name that is no id names no
      // PDF.
      return null;
    }
    await _privacy.keys.refresh();
    // Read as every list is: reading never refuses, whatever a write would.
    final treeKey = await _privacy.treeKeys();
    return switch (await protocol.PdfSource.db.findById(_db, uuid)) {
      final source? => _row(source, treeKey(source.studysetId.uuid)),
      null => null,
    };
  }

  @override
  Future<String> insert({
    String? id,
    required String studysetId,
    required String position,
    required ByteData payload,
  }) async {
    final uuid = id == null ? Privacy.newId() : _uuid(id);
    final sealed = _privacy.seal(
      payload,
      keyId: await _privacy.keyToWriteIn(studysetId),
      table: 'pdf_source',
      id: uuid.uuid,
      bound: 'studyset:$studysetId',
      item: 'pdf:${uuid.uuid}',
    );
    final sourceRow = protocol.PdfSource(
      id: uuid,
      studysetId: _uuid(studysetId),
      position: position,
      keyId: sealed.keyId,
      nonce: sealed.nonce,
      payload: sealed.payload,
    );
    final source = await _writes.forNew(
      sourceRow,
      (transaction) => protocol.PdfSource.db.insertRow(
        _db,
        sourceRow,
        transaction: transaction,
      ),
    );
    _sync.requestSync();
    return source.id!.uuid;
  }

  @override
  Future<void> updatePayload(String id, ByteData payload) async {
    if (await protocol.PdfSource.db.findById(_db, _uuid(id))
        case final source?) {
      final sealed = _privacy.seal(
        payload,
        keyId: await _privacy.keyOfPdf(id, source.studysetId.uuid),
        table: 'pdf_source',
        id: id,
        bound: 'studyset:${source.studysetId.uuid}',
        item: 'pdf:$id',
      );
      // Only the named columns change (ADR 0001, rule 1).
      await _writes.forRows(
        protocol.PdfSource.t,
        [source.id!],
        (transaction, _) => protocol.PdfSource.db.updateRow(
          _db,
          source.copyWith(
            keyId: sealed.keyId,
            nonce: sealed.nonce,
            payload: sealed.payload,
          ),
          columns: (t) => [t.keyId, t.nonce, t.payload],
          transaction: transaction,
        ),
      );
      _sync.requestSync();
    }
  }

  @override
  Future<void> updatePosition(String id, String position) async {
    if (await protocol.PdfSource.db.findById(_db, _uuid(id))
        case final source?) {
      // Only the named column changes (ADR 0001, rule 1).
      await _writes.forRows(
        protocol.PdfSource.t,
        [source.id!],
        (transaction, _) => protocol.PdfSource.db.updateRow(
          _db,
          source.copyWith(position: position),
          columns: (t) => [t.position],
          transaction: transaction,
        ),
      );
      _sync.requestSync();
    }
  }

  @override
  Future<void> delete(String id) async {
    await _writes.forRows(
      protocol.PdfSource.t,
      [_uuid(id)],
      (transaction, _) => protocol.PdfSource.db.deleteWhere(
        _db,
        where: (t) => t.id.equals(_uuid(id)),
        transaction: transaction,
      ),
    );
    _sync.requestSync();
  }

  @override
  Future<void> deleteReadingsOf(Set<String> pdfIds) async {
    if (pdfIds.isEmpty) {
      return;
    }
    // No content, but personal data that would otherwise stay on the server
    // as hidden rows.
    await protocol.PdfReading.db.deleteWhere(
      _db,
      where: (t) => t.pdfSourceId.inSet({for (final id in pdfIds) _uuid(id)}),
    );
    _sync.requestSync();
  }

  @override
  Future<List<PdfReadingRow>> readings({Set<String>? pdfIds}) async {
    if (pdfIds != null && pdfIds.isEmpty) {
      return const [];
    }
    return [
      for (final reading in await protocol.PdfReading.db.find(
        _db,
        where: pdfIds == null
            ? null
            : (t) => t.pdfSourceId.inSet({for (final id in pdfIds) _uuid(id)}),
      ))
        (
          id: reading.id!.uuid,
          pdfSourceId: reading.pdfSourceId.uuid,
          readAt: reading.readAt,
          kind: reading.kind,
          page: reading.page,
        ),
    ];
  }

  @override
  Future<void> insertReading({
    required String pdfSourceId,
    required DateTime readAt,
    required String kind,
    required int page,
  }) async {
    await protocol.PdfReading.db.insertRow(
      _db,
      protocol.PdfReading(
        pdfSourceId: _uuid(pdfSourceId),
        readAt: readAt,
        kind: kind,
        page: page,
      ),
    );
    _sync.requestSync();
  }

  @override
  Future<void> deleteResets(Set<String> pdfIds, DateTime at) async {
    if (pdfIds.isEmpty) {
      return;
    }
    await protocol.PdfReading.db.deleteWhere(
      _db,
      where: (t) =>
          t.pdfSourceId.inSet({for (final id in pdfIds) _uuid(id)}) &
          t.kind.equals('reset') &
          t.readAt.equals(at),
    );
    _sync.requestSync();
  }

  @override
  Stream<void> get remoteChanges => _sync.merges;

  PdfSourceRow _row(protocol.PdfSource source, String? treeKey) => (
    id: source.id!.uuid,
    studysetId: source.studysetId.uuid,
    position: source.position,
    // A PDF in a private studyset whose key doesn't open here, or that is
    // readable there without the account's signature, reads as blank (ADR
    // 0019).
    payload: switch (_privacy.openItem(
      (keyId: source.keyId, nonce: source.nonce, payload: source.payload),
      table: 'pdf_source',
      id: source.id!.uuid,
      bound: 'studyset:${source.studysetId.uuid}',
      item: 'pdf:${source.id!.uuid}',
      treeKey: treeKey,
    )) {
      Readable(:final payload) => payload,
      Locked() => redactedPayload,
    },
  );

  protocol.UuidValue _uuid(String id) => protocol.UuidValue.withValidation(id);
}
