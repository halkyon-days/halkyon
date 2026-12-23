import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/data/profile_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/model/profile.dart';
import 'package:halkyone_taygete_flutter/src/feature/weight/data/weight_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/weight/model/weight.dart';

/// The person's weights (ADR 0030, D64), the earliest first, read again
/// whenever they change, here or on another device.
final class const WeightsState({
  final bool loaded = false,

  /// Those that open on this device.
  final List<StoredWeight> weights = const [],

  /// What the person chose to see weights in, from their profile; null
  /// where they chose none (their region's then) or it doesn't open here.
  final WeightUnit? unit,
}) with Equatable {
  /// The weight measured last; null without one.
  WeightContent? get latest => weights.lastOrNull?.content;

  @override
  List<Object?> get props => [loaded, weights, unit];
}

/// Reads the person's weights, keeps one they enter and deletes one; a
/// weight entered as the latest is *Your body*'s weight from then on, which
/// the Loop's setup and the calories take (D33).
class WeightsCubit(
  final WeightRepository _weights,
  final ProfileRepository _profile,
) extends Cubit<WeightsState> {
  this : super(const WeightsState());

  StreamSubscription<void>? _changes;
  StreamSubscription<void>? _profileChanges;

  Future<void> open() async {
    _changes = _weights.changes.listen((_) => unawaited(_read()));
    _profileChanges = _profile.changes.listen((_) => unawaited(_read()));
    await _read();
  }

  /// Keeps [kilograms] measured [at].
  Future<void> add(double kilograms, DateTime at) async {
    final before = state.latest;
    await _weights.save(WeightContent(at: at.toUtc(), kilograms: kilograms));
    if (before == null || !at.isBefore(before.at)) {
      // Where the profile opens here: one this device can't open stays as
      // it is.
      if (await _profile.read() case final profile?) {
        await _profile.save(profile.withWeight(kilograms));
      }
    }
  }

  Future<void> delete(String id) => _weights.delete(id);

  Future<void> _read() async {
    final all = await _weights.all();
    final profile = await _profile.read();
    if (!isClosed) {
      emit(
        WeightsState(
          loaded: true,
          weights: [
            for (final weight in all)
              if (weight.content != null) weight,
          ],
          unit: profile?.weightUnit,
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    await _changes?.cancel();
    await _profileChanges?.cancel();
    await super.close();
  }
}
