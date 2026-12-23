import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/row_spaces.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/data/sealed_section_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/data/section_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/model/section.dart';

/// The sections of the person's projects (ADR 0033, D6), kept by their
/// [SectionGateway]: sealed rows on Serverpod's engine, each in its project's space.
class SectionRepository(final SectionGateway _gateway) {
  /// The sections in sealed rows on Serverpod's engine
  /// ([SealedSectionGateway]).
  factory sealed(
    SealedRowGateway rows,
    MyrmexKeys keys, {
    RowSpaces? spaces,
  }) => SectionRepository(SealedSectionGateway(rows, keys, spaces: spaces));

  /// Fires when the sections changed, here or on another device.
  Stream<void> get changes => _gateway.changes;

  /// Every section, by when it was made.
  Future<List<StoredSection>> all() => _gateway.all();

  /// Keeps a new section and returns its ID; throws [KeysMissing] where this
  /// device can't seal on Serverpod's engine.
  Future<String> add(SectionContent content, {String? id}) =>
      _gateway.insert(content, id: id);

  Future<void> update(String id, SectionContent content) =>
      _gateway.update(id, content);

  /// Deletes the sections [ids] together (their tasks are the caller's).
  Future<void> delete(Iterable<String> ids) => _gateway.delete(ids);

  /// Closes what it holds open.
  Future<void> dispose() => _gateway.dispose();
}
