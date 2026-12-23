import 'package:flutter/foundation.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';

/// The person's own assistants as Learn keeps them (ADR 0021, point 10): in
/// their settings, which follow them to every device, sealed with their
/// key; a key is refused where they wouldn't be ([SettingsRepository]).
class SettingsOwnAssistants(final SettingsRepository _settings)
    implements OwnAssistantStore {
  @override
  Stream<List<OwnAssistant>> watch() => _settings
      .watch()
      .map((settings) => settings.ownAssistants)
      .distinct(listEquals);

  @override
  Future<void> save(OwnAssistant assistant) =>
      _settings.update((settings) => settings.withOwnAssistant(assistant));

  @override
  Future<void> remove(String id) =>
      _settings.update((settings) => settings.withoutOwnAssistant(id));
}
