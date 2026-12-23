import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/row_spaces.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/sealed_rows.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/data/section_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/data/section_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/model/section.dart';

/// The sections of the person's projects on Serverpod's sync engine (ADR
/// 0033, D6), each sealed with their key for its row (D5, [SealedRows]); one
/// of a shared project in its space, with its key (ADR 0052, D15).
class SealedSectionGateway(
  final SealedRowGateway _gateway,
  final MyrmexKeys _keys, {

  /// Which shared space each row is in; none: none is shared.
  final RowSpaces? spaces,
}) implements SectionGateway {
  late final _rows = SealedRows<SectionContent>(
    _gateway,
    _keys,
    table: 'section',
    encode: encodeSection,
    decode: decodeSection,
    spaces: spaces,
  );

  @override
  Stream<void> get changes => _rows.changes;

  @override
  Future<List<StoredSection>> all() async => [
    for (final (:id, :content) in await _rows.all()) StoredSection(id, content),
  ];

  /// Throws [KeysMissing] where this device can't seal.
  @override
  Future<String> insert(SectionContent content, {String? id}) async =>
      await _rows.insert(
        content,
        id: id,
        space: await spaces?.of('project', content.projectId),
      );

  @override
  Future<void> update(String id, SectionContent content) =>
      _rows.update(id, content);

  @override
  Future<void> delete(Iterable<String> ids) => _rows.delete(ids);

  @override
  Future<void> dispose() => _rows.dispose();
}
