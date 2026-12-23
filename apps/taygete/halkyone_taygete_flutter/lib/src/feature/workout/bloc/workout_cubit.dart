import 'dart:async';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/data/map_source_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/model/map_source.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/model/recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/weather/data/weather_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/weather/model/workout_weather.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_analysis.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_export.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// One workout's page (ADR 0030, D24): the workout and what its series show,
/// read again whenever the workouts change, and the instance's map source
/// where it has a track to show; the workout as a file (D49); its weather
/// asked for once where it has a track and none yet (ADR 0036, D4).
class WorkoutCubit(
  final WorkoutRepository _workouts,
  final MapSourceRepository _maps,
  final WeatherGateway _weather,

  /// Which workout.
  final String id,
) extends Cubit<WorkoutState> {
  this : super(const WorkoutState());

  StreamSubscription<void>? _changes;
  var _weatherAsked = false;

  /// Reads the workout, and follows it.
  Future<void> open() async {
    _changes = _workouts.changes.listen((_) => unawaited(_read()));
    await _read();
  }

  /// Names it [name] with [notes] (blank: none), as [activity] where given
  /// (one the Loop brought as another, D39).
  Future<void> edit({String? name, String? notes, Activity? activity}) async {
    final content = state.content;
    if (content == null) {
      return;
    }
    await _workouts.update(
      id,
      content.withText(name: name, notes: notes, activity: activity),
    );
  }

  /// The workout as a file in [format] (D49), [name] inside where the
  /// format names it; null where it is gone or [format] can't take it (GPX
  /// without a track).
  Future<Uint8List?> export(ExportFormat format, {required String name}) async {
    final content = state.content;
    if (content == null) {
      return null;
    }
    final track = exportTrackOf(content, await _workouts.series(id));
    return format.takes(track)
        ? exportOf(format, content, track, name: name)
        : null;
  }

  Future<void> _read() async {
    final stored = [
      for (final workout in await _workouts.all())
        if (workout.id == id) workout,
    ].firstOrNull;
    final content = stored?.content;
    if (content == null) {
      // Deleted, here or elsewhere, or no longer opened here.
      if (!isClosed) {
        emit(const WorkoutState(phase: WorkoutPhase.gone));
      }
      return;
    }
    final analysis = analyse(content, await _workouts.series(id));
    if (isClosed) {
      return;
    }
    emit(
      WorkoutState(
        phase: WorkoutPhase.loaded,
        content: content,
        analysis: analysis,
        map: state.map,
      ),
    );
    if (content.weather == null && !_weatherAsked) {
      if (analysis.track.expand((piece) => piece).firstOrNull
          case final start?) {
        _weatherAsked = true;
        unawaited(_askWeather(content, start));
      }
    }
    if (analysis.track.isNotEmpty && state.map == null) {
      final source = await _maps.source();
      if (!isClosed) {
        emit(
          state._withMap(
            source == null ? const MapUnavailable() : MapFrom(source),
          ),
        );
      }
    }
  }

  /// Asks for the weather where [start] was over [content]'s span, and
  /// keeps it with the workout; none came: asked again on the next opening.
  Future<void> _askWeather(WorkoutContent content, Fix start) async {
    final List<WeatherHour> hours;
    try {
      hours = await _weather.hours(
        lat: start.latE7 / 1e7,
        lon: start.lonE7 / 1e7,
        from: content.startedAt,
        to: content.endedAt,
      );
    } on WeatherUnavailable {
      return;
    }
    if (hours.isEmpty || isClosed) {
      return;
    }
    // Read again: it may have been renamed meanwhile.
    final current = state.content;
    if (current == null || current.weather != null) {
      return;
    }
    await _workouts.update(id, current.withWeather(WorkoutWeather(hours)));
  }

  @override
  Future<void> close() async {
    await _changes?.cancel();
    await super.close();
  }
}

/// Where a workout's page stands.
enum WorkoutPhase() {
  loading,
  loaded,
  gone,
}

/// The map a workout's page shows: from a source, or none for now.
sealed class const WorkoutMap() with Equatable;

/// The instance's map source.
final class const MapFrom(final MapSource source) extends WorkoutMap {
  @override
  List<Object?> get props => [source];
}

/// The instance couldn't be asked for its map source.
final class const MapUnavailable() extends WorkoutMap {
  @override
  List<Object?> get props => [];
}

/// What a workout's page shows.
final class const WorkoutState({
  final WorkoutPhase phase = WorkoutPhase.loading,
  final WorkoutContent? content,
  final WorkoutAnalysis? analysis,

  /// Null until asked, or where it has no track.
  final WorkoutMap? map,
}) with Equatable {
  WorkoutState _withMap(WorkoutMap map) => WorkoutState(
    phase: phase,
    content: content,
    analysis: analysis,
    map: map,
  );

  @override
  List<Object?> get props => [phase, content, analysis, map];
}
