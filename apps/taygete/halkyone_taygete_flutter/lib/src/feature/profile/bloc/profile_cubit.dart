import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/data/profile_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/model/profile.dart';

/// Where *Your body* stands.
enum ProfilePhase() {
  loading,
  loaded,
  locked,
  saved,
  failed,
}

/// What *Your body* shows (ADR 0030, D33).
final class const ProfileState({
  final ProfilePhase phase = ProfilePhase.loading,
  final ProfileContent profile = const ProfileContent(),
}) with Equatable {
  @override
  List<Object?> get props => [phase, profile];
}

/// Reads the person's profile and keeps what they changed.
class ProfileCubit(final ProfileRepository _profile)
    extends Cubit<ProfileState> {
  this : super(const ProfileState());

  Future<void> open() async {
    final profile = await _profile.read();
    if (!isClosed) {
      emit(
        profile == null
            ? const ProfileState(phase: ProfilePhase.locked)
            : ProfileState(phase: ProfilePhase.loaded, profile: profile),
      );
    }
  }

  Future<void> save(ProfileContent profile) async {
    try {
      await _profile.save(profile);
      emit(ProfileState(phase: ProfilePhase.saved, profile: profile));
    } on Object {
      emit(ProfileState(phase: ProfilePhase.failed, profile: state.profile));
    }
  }
}
