import 'package:halkyone_taygete_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:halkyone_taygete_flutter/src/core/sealed/sealed_rows.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/data/place_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/data/place_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/equipment.dart';

/// The person's training places on Serverpod's sync engine (ADR 0034), each
/// sealed with their key for its `training_place` row (ADR 0030, D7,
/// [SealedRows]).
class SealedPlaceGateway(
  final SealedRowGateway _gateway,
  final TaygeteKeys _keys,
) implements PlaceGateway {
  late final _rows = SealedRows<PlaceContent>(
    _gateway,
    _keys,
    table: 'training_place',
    encode: encodePlace,
    decode: decodePlace,
  );

  @override
  Stream<void> get changes => _rows.changes;

  @override
  Future<List<StoredPlace>> all() async => [
    for (final (:id, :content) in await _rows.all()) StoredPlace(id, content),
  ];

  /// Throws [KeysMissing] where this device can't seal.
  @override
  Future<String> add(PlaceContent content, {String? id}) =>
      _rows.insert(content, id: id);

  @override
  Future<void> update(String id, PlaceContent content) =>
      _rows.update(id, content);

  @override
  Future<void> delete(String id) => _rows.delete(id);

  @override
  Future<void> dispose() => _rows.dispose();
}
