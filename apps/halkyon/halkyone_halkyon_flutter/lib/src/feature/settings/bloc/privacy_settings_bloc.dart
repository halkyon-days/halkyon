import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';

/// Whether the person's learning counts in Explore (`countLearning` of
/// their settings), as their settings hold it now; null until read.
class PrivacySettingsBloc(final SettingsRepository _settings)
    extends Bloc<PrivacySettingsEvent, bool?> {
  this : super(null) {
    on<PrivacySettingsEventStarted>(
      (event, emit) => emit.forEach(
        _settings.watch(),
        onData: (settings) => settings.countLearning,
      ),
    );
    on<PrivacySettingsEventCountingChosen>(
      (event, emit) => _settings.update(
        (settings) => settings.copyWith(countLearning: event.counted),
      ),
    );
  }
}

/// What happens to the person's privacy settings.
sealed class const PrivacySettingsEvent();

/// The settings show: follow them.
final class const PrivacySettingsEventStarted() extends PrivacySettingsEvent;

/// The person chose whether their learning counts in Explore.
final class const PrivacySettingsEventCountingChosen(final bool counted)
    extends PrivacySettingsEvent;
