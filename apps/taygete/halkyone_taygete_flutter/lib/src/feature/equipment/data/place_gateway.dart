import 'package:halkyone_taygete_flutter/src/feature/equipment/model/equipment.dart';

/// Where the person's training places are kept (ADR 0034):
/// sealed rows synced with Serverpod's engine (`SealedPlaceGateway`).
abstract interface class PlaceGateway() {
  /// Every place, by when it was made; one that doesn't open here with
  /// its content null.
  Future<List<StoredPlace>> all();

  /// Keeps a new place and returns its ID. [id] is the one it had where it was
  /// exported (ADR 0075, D4), which nothing is kept under yet.
  Future<String> add(PlaceContent content, {String? id});

  /// Replaces the place [id]'s content; nothing for one gone.
  Future<void> update(String id, PlaceContent content);

  Future<void> delete(String id);

  /// Fires when the training places changed, here or on another device.
  Stream<void> get changes;

  /// Closes what it holds open.
  Future<void> dispose();
}
