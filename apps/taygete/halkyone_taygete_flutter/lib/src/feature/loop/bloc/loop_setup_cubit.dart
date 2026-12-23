import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/data/loop_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/data/polar_loop.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/model/loop_figures.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/data/profile_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/model/profile.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorder_platform.dart';

/// Where a Loop's setup stands.
enum LoopSetupPhase() {
  /// Asking for nearby devices.
  asking,

  /// Nearby devices refused.
  refused,

  /// Looking: the Loops found so far.
  searching,

  /// The profile lacks what the band needs: [LoopSetupState.missing].
  form,

  /// The profile doesn't open on this device.
  locked,

  /// Connecting and setting up the band chosen.
  settingUp,

  done,

  /// The band didn't connect or refused; the search goes on.
  failed,
}

/// Setting up a Loop (ADR 0030, D34): Loops nearby, the nearest first, once
/// nearby devices are allowed; the one chosen set up with the profile, what
/// it lacks asked for first and kept in it.
class LoopSetupCubit(
  final PolarLoop _loop,
  final ProfileRepository _profile, {

  /// Today, for the age the defaults take.
  final DateTime Function() today = DateTime.now,
}) extends Cubit<LoopSetupState> {
  this : super(const LoopSetupState());

  StreamSubscription<FoundDevice>? _search;

  Future<void> open() async {
    final allowed = await _loop.platform.askBluetooth();
    if (isClosed) {
      return;
    }
    if (!allowed) {
      emit(const LoopSetupState(phase: LoopSetupPhase.refused));
      return;
    }
    emit(const LoopSetupState(phase: LoopSetupPhase.searching));
    _search = _loop.platform.search().listen(_seen, onError: (Object _) {});
  }

  void _seen(FoundDevice device) {
    final before = [
      for (final found in state.found)
        if (found.address == device.address) found,
    ].firstOrNull;
    emit(
      _with(
        found: [
          for (final found in state.found)
            if (found.address != device.address) found,
          FoundDevice(
            address: device.address,
            name: device.name ?? before?.name,
            rssi: device.rssi,
          ),
        ]..sort((a, b) => b.rssi.compareTo(a.rssi)),
      ),
    );
  }

  /// Sets up [device], asking first for what the profile lacks.
  Future<void> choose(FoundDevice device) async {
    final profile = await _profile.read();
    if (isClosed) {
      return;
    }
    if (profile == null) {
      emit(_with(phase: LoopSetupPhase.locked));
      return;
    }
    final missing = loopMissing(profile);
    if (missing.isNotEmpty) {
      emit(
        _with(
          phase: LoopSetupPhase.form,
          chosen: device,
          profile: profile,
          missing: missing,
        ),
      );
      return;
    }
    await _setUp(device, profile);
  }

  /// Keeps what the form gave in the profile, and sets up the band chosen.
  Future<void> completeProfile(ProfileContent profile) async {
    final device = state.chosen;
    if (device == null) {
      return;
    }
    await _profile.save(profile);
    await _setUp(device, profile);
  }

  /// Back to the search, the form left without its figures.
  void formLeft() => emit(_with(phase: LoopSetupPhase.searching));

  Future<void> _setUp(FoundDevice device, ProfileContent profile) async {
    final figures = loopFiguresOf(profile, today());
    if (figures == null) {
      return;
    }
    emit(_with(phase: LoopSetupPhase.settingUp, chosen: device));
    // The search stops while the band connects, as scanning slows that.
    await _search?.cancel();
    _search = null;
    try {
      await _loop.setUp(device, figures);
      if (!isClosed) {
        emit(_with(phase: LoopSetupPhase.done));
      }
    } on LoopFailed {
      if (!isClosed) {
        emit(_with(phase: LoopSetupPhase.failed));
        _search = _loop.platform.search().listen(
          _seen,
          onError: (Object _) {},
        );
      }
    }
  }

  LoopSetupState _with({
    LoopSetupPhase? phase,
    List<FoundDevice>? found,
    FoundDevice? chosen,
    ProfileContent? profile,
    Set<ProfileField> missing = const {},
  }) => LoopSetupState(
    phase: phase ?? state.phase,
    found: found ?? state.found,
    chosen: chosen ?? state.chosen,
    profile: profile ?? state.profile,
    missing: missing,
  );

  @override
  Future<void> close() async {
    await _search?.cancel();
    await super.close();
  }
}

final class const LoopSetupState({
  final LoopSetupPhase phase = LoopSetupPhase.asking,

  /// The Loops seen, the nearest first.
  final List<FoundDevice> found = const [],

  /// The band chosen.
  final FoundDevice? chosen,

  /// The profile as it was read, and what of it the band still needs.
  final ProfileContent profile = const ProfileContent(),
  final Set<ProfileField> missing = const {},
}) with Equatable {
  @override
  List<Object?> get props => [phase, found, chosen, profile, missing];
}
