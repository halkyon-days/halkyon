import 'dart:async';
import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_enhydra_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_enhydra_flutter/src/feature/settings/model/enhydra_settings.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/data/sitting_repository.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/model/sitting.dart';

/// The person's practice as every tab shows it: their settings and their
/// sittings, the newest first.
final class const PracticeState({
  final bool loaded = false,
  final EnhydraSettings settings = const EnhydraSettings(),
  final List<StoredSitting> sittings = const [],
}) with Equatable {
  @override
  List<Object?> get props => [loaded, settings, sittings];
}

/// Holds the person's settings and sittings for Today, Explore, Profile and
/// Settings, read again whenever either changes, here or on another device
/// (ADR 0038, D7, D8); writes go through it.
class PracticeCubit(
  final SettingsRepository _settings,
  final SittingRepository _sittings,
) extends Cubit<PracticeState> {
  this : super(const PracticeState());

  final _subscriptions = <StreamSubscription<void>>[];

  /// Reads both again when asked while a read runs, once after it.
  late final _reads = CoalescingRunner(
    _read,
    onError: (error, stackTrace) =>
        log('The practice not read: $error', name: 'Practice'),
  );

  /// Reads them, and follows them.
  void open() {
    _subscriptions
      ..add(_settings.changes.listen((_) => unawaited(_reads.run())))
      ..add(_sittings.changes.listen((_) => unawaited(_reads.run())));
    unawaited(_reads.run());
  }

  Future<void> _read() async {
    final settings = await _settings.read();
    final sittings = await _sittings.all();
    if (!isClosed) {
      emit(
        PracticeState(loaded: true, settings: settings, sittings: sittings),
      );
    }
  }

  /// Keeps [settings]; throws `KeysMissing` where this device can't seal.
  Future<void> writeSettings(EnhydraSettings settings) async {
    emit(
      PracticeState(
        loaded: state.loaded,
        settings: settings,
        sittings: state.sittings,
      ),
    );
    await _settings.write(settings);
  }

  /// Keeps [sitting]; throws `KeysMissing` where this device can't seal.
  Future<void> keep(Sitting sitting) => _sittings.keep(sitting);

  /// Deletes the sitting [id].
  Future<void> delete(String id) => _sittings.delete(id);

  @override
  Future<void> close() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    return super.close();
  }
}
