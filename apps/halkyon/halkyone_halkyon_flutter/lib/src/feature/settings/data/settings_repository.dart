import 'dart:async';
import 'dart:developer';

import 'package:halkyone_app/halkyone_app.dart' show OwnAssistantRefused;
import 'package:halkyone_core/halkyone_core.dart' show SerialQueue;
import 'package:halkyone_halkyon_core/core/async/latest_value.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/feature/settings/data/settings_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_payload.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/model/person_settings.dart';

/// The person's settings, which follow them to every device: read from this
/// device, changed offline, and synced in the background.
///
/// Meant as one row (ADR 0004, rule 4). Two devices making one each offline
/// make two; they fold into the one with the smallest id, which gets what
/// only the other has, and the other is deleted. Every device picks the same
/// one, so they all end up alike. A row in a schema of a newer app version
/// is left to that version.
class SettingsRepository(final SettingsGateway _gateway) {
  this {
    _remoteChanges = _gateway.remoteChanges.listen(
      (_) => unawaited(_refresh()),
    );
  }

  /// The settings as last read, and after every change.
  late final _settings = LatestValue<PersonSettings>(
    () => unawaited(_refresh()),
  );
  late final StreamSubscription<void> _remoteChanges;

  // Every read and write waits for the one before, so a fold never meets a
  // half-done change.
  final _queue = SerialQueue();

  /// The settings now and after every change, local or synced. A read that
  /// fails arrives as an error; the next change reads again.
  Stream<PersonSettings> watch() => _settings.stream;

  /// The settings on this device right now, read once; [watch] follows every
  /// change.
  Future<PersonSettings> read() async => (await _queue.run(_read)).settings;

  /// Stores the settings [change] makes of them as they are; refused
  /// ([OwnAssistantRefused]) where they would hold a person's own
  /// assistant, with its key, and this device wouldn't seal them (ADR 0021,
  /// point 10).
  Future<void> update(
    PersonSettings Function(PersonSettings settings) change,
  ) async {
    await _queue.run(() async {
      final (:id, :settings) = await _read();
      final changed = change(settings);
      if (changed.ownAssistants.isNotEmpty && !await _gateway.seals()) {
        throw const OwnAssistantRefused();
      }
      final payload = encodeSettingsPayload(changed);
      if (id == null) {
        await _gateway.insert(payload);
      } else {
        await _gateway.updatePayload(id, payload);
      }
    });
    await _refresh();
  }

  /// Stops following remote changes.
  Future<void> dispose() async {
    await _remoteChanges.cancel();
    await _settings.close();
  }

  /// The refresh waiting in the queue, not started yet: several screens
  /// opening at once wait for it rather than each reading again.
  Future<void>? _waitingRefresh;

  // A failed read goes to the listeners and never ends the queue: the next
  // change refreshes again.
  Future<void> _refresh() => _waitingRefresh ??= _queue.run(() async {
    // Started: what changes from now on needs a refresh of its own.
    _waitingRefresh = null;
    // Nobody following: whoever starts to has them read.
    if (_settings.isClosed || !_settings.hasListener) {
      return;
    }
    try {
      final (:id, :settings) = await _read();
      if (!_settings.isClosed) {
        _settings.add(settings);
      }
    } on Object catch (error, st) {
      log('Reading settings failed', name: 'Settings', error: error);
      if (!_settings.isClosed) {
        _settings.addError(error, st);
      }
    }
  });

  /// The settings and the id of the row holding them (null while there is
  /// none), folding rows first; call it only in [_queue].
  Future<({String? id, PersonSettings settings})> _read() async {
    final rows = [
      for (final row in await _gateway.rows())
        if (_decode(row) case final settings?) (id: row.id, settings: settings),
    ]..sort((a, b) => a.id.compareTo(b.id));
    if (rows.isEmpty) {
      return (id: null, settings: const PersonSettings());
    }
    final [keeper, ...others] = rows;
    if (others.isEmpty) {
      return keeper;
    }
    var settings = keeper.settings;
    for (final other in others) {
      settings = settings.foldedWith(other.settings);
    }
    await _gateway.updatePayload(keeper.id, encodeSettingsPayload(settings));
    for (final other in others) {
      // Blanked first (ADR 0002, rule 2).
      await _gateway.updatePayload(other.id, redactedPayload);
      await _gateway.delete(other.id);
    }
    return (id: keeper.id, settings: settings);
  }

  /// The settings in [row], or null for a row this app can't read: one
  /// written by a newer app version, or one being deleted.
  PersonSettings? _decode(SettingsRow row) {
    try {
      return decodeSettingsPayload(row.payload);
    } on FormatException catch (error) {
      log('Skipped settings ${row.id}: ${error.message}', name: 'Settings');
      return null;
    }
  }
}
