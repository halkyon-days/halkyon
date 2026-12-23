import 'package:halkyone_myrmex_flutter/src/feature/section/model/section.dart';

/// Where the sections of the person's projects are kept (ADR 0033, D6):
/// sealed rows synced with Serverpod's engine (`SealedSectionGateway`), each
/// in its project's space.
abstract interface class SectionGateway() {
  /// Every section, by when it was made.
  Future<List<StoredSection>> all();

  /// Keeps a new section, under [id] where given, and returns its ID.
  Future<String> insert(SectionContent content, {String? id});

  /// Replaces the section [id]'s content.
  Future<void> update(String id, SectionContent content);

  /// Deletes the sections [ids] together.
  Future<void> delete(Iterable<String> ids);

  /// Fires when the sections changed, here or on another device.
  Stream<void> get changes;

  /// Closes what it holds open.
  Future<void> dispose();
}
