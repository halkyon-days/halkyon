import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_options.dart';

/// How the person's learning paths show (`StudyOptions.pathView` of their
/// settings, decided 10 Nov 2026), as their settings hold it now; null
/// until read.
class PathViewBloc(final SettingsRepository _settings)
    extends Bloc<PathViewEvent, PathView?> {
  this : super(null) {
    on<PathViewEventStarted>(
      (event, emit) => emit.forEach(
        _settings.watch(),
        onData: (settings) => settings.study.pathView,
      ),
    );
    on<PathViewEventChosen>(
      (event, emit) => _settings.update(
        (settings) =>
            settings.withStudy(settings.study.copyWith(pathView: event.view)),
      ),
    );
  }
}

/// What happens to how the person's learning paths show.
sealed class const PathViewEvent();

/// The settings show: follow them.
final class const PathViewEventStarted() extends PathViewEvent;

/// The person chose how learning paths show.
final class const PathViewEventChosen(final PathView view)
    extends PathViewEvent;
