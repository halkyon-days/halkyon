import 'package:halkyone_taygete_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/data/place_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/data/sealed_place_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/equipment.dart';

/// The places the person trains at (ADR 0034), kept by their [PlaceGateway]: sealed
/// rows on Serverpod's engine (ADR 0030, D7).
class PlaceRepository(final PlaceGateway _gateway) {
  /// The training places in sealed rows on Serverpod's engine
  /// ([SealedPlaceGateway]).
  factory sealed(SealedRowGateway rows, TaygeteKeys keys) =>
      PlaceRepository(SealedPlaceGateway(rows, keys));

  /// Fires when the training places changed, here or on the person's other
  /// devices.
  Stream<void> get changes => _gateway.changes;

  /// Every place, in the order they were made; one that doesn't open
  /// here with its content null.
  Future<List<StoredPlace>> all() => _gateway.all();

  /// Keeps a new place and returns its id; throws [KeysMissing] where
  /// this device can't seal on Serverpod's engine.
  Future<String> save(PlaceContent content) => _gateway.add(content);

  Future<void> update(String id, PlaceContent content) =>
      _gateway.update(id, content);

  /// Keeps [content] under [id], the one it had where it was exported (ADR
  /// 0075, D4): for an ID nothing is kept under.
  Future<void> restore(String id, PlaceContent content) =>
      _gateway.add(content, id: id);

  Future<void> delete(String id) => _gateway.delete(id);

  /// Closes what it holds open.
  Future<void> dispose() => _gateway.dispose();
}
