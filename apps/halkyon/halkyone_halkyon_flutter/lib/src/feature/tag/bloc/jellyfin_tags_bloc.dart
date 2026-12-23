import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';

/// Whether cards being studied leave out the tags made for where words were
/// met on Jellyfin (`hideJellyfinTags` of the person's settings), as their
/// settings hold it now; null until read.
class JellyfinTagsBloc(final SettingsRepository _settings)
    extends Bloc<JellyfinTagsEvent, bool?> {
  this : super(null) {
    on<JellyfinTagsEventStarted>(
      (event, emit) => emit.forEach(
        _settings.watch(),
        onData: (settings) => settings.hideJellyfinTags,
      ),
    );
    on<JellyfinTagsEventHidingChosen>(
      (event, emit) => _settings.update(
        (settings) => settings.copyWith(hideJellyfinTags: event.hidden),
      ),
    );
  }
}

/// What happens to hiding the tags from Jellyfin.
sealed class const JellyfinTagsEvent();

/// Tags show: follow the setting.
final class const JellyfinTagsEventStarted() extends JellyfinTagsEvent;

/// The person chose whether cards being studied leave them out.
final class const JellyfinTagsEventHidingChosen(final bool hidden)
    extends JellyfinTagsEvent;
