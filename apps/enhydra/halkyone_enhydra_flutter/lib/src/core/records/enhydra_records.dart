/// A record as read: its `id` and what it holds, or `content` null where it
/// can't be read here (another person's, readable, moved from another row, of
/// a newer schema): shown as locked, never half.
typedef KeptRecord<T> = ({String id, T? content});

/// The records of one of Enhydra's kinds (the settings, sittings, dreams,
/// lessons done), as its repository keeps them: sealed rows on
/// Serverpod's sync (`SealedRows`), in the repository's terms.
abstract interface class EnhydraRecords<T>() {
  /// Fires when they changed, here or on the person's other devices.
  Stream<void> get changes;

  /// Every record, read where it reads, by ID (so by when it was made, as
  /// UUID v7 tells).
  Future<List<KeptRecord<T>>> all();

  /// Whether a record [id] is kept, read or not.
  Future<bool> has(String id);

  /// Keeps a new record, under [id] where given (one of [idOf]'s), and
  /// returns its ID; throws `KeysMissing` where this device can't seal.
  Future<String> insert(T content, {String? id});

  /// Replaces the record [id]'s content; throws `KeysMissing` where this
  /// device can't seal.
  Future<void> update(String id, T content);

  /// Deletes the records [ids] together.
  Future<void> delete(Iterable<String> ids);

  /// The ID of the one record [parts] name, which every device of the
  /// person's writes alike (their settings, a lesson done); throws
  /// `KeysMissing` where it is keyed by the account and this device lacks
  /// its keys.
  String idOf(List<String> parts);

  /// Whether this device reads the records now: on Serverpod's sync, once
  /// the person's key is open here, as [all] last found it.
  bool get readable;

  /// Closes what it holds open.
  Future<void> dispose();
}
