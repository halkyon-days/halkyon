import 'dart:developer';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/src/profile/data/public_profile_repository.dart';
import 'package:halkyone_app/src/profile/model/public_profile.dart';

/// The person's public profile: reading it, saving it as it is written
/// (field by field, decided 2026-10-12), removing it, and having its links
/// checked (ADR 0011): after a save that brought a link not yet checked, and
/// when asked. A save asked for while
/// another is on its way follows it, the latest of those waiting, so none
/// is lost and none overtakes another. A handle chosen holds for every save
/// after it until one with it went through or was refused for it, so a
/// field's save can't take a new handle back.
class PublicProfileBloc(final PublicProfileRepository _profiles)
    extends Bloc<PublicProfileEvent, PublicProfileState> {
  this : super(const PublicProfileStateLoading()) {
    on<PublicProfileEventStarted>(_onStarted);
    on<PublicProfileEventSaved>(_onSaved);
    on<PublicProfileEventRemoved>(_onRemoved);
    on<PublicProfileEventAvatarChosen>(
      (event, emit) => _change(emit, () => _profiles.setAvatar(event.picture)),
    );
    on<PublicProfileEventAvatarRemoved>(
      (event, emit) => _change(emit, _profiles.removeAvatar),
    );
    on<PublicProfileEventLinksChecked>(_onLinksChecked);
  }

  /// The links checked by themselves already, or asked for.
  final _checkedLinks = <String>{};

  Future<void> _onLinksChecked(
    PublicProfileEventLinksChecked event,
    Emitter<PublicProfileState> emit,
  ) async {
    if (state case PublicProfileStateReady(
      :final profile?,
      saving: false,
      checkingLinks: false,
    )) {
      _checkedLinks.addAll(profile.links);
      emit(PublicProfileStateReady(profile: profile, checkingLinks: true));
      try {
        final checked = await _profiles.checkLinks();
        switch (state) {
          case PublicProfileStateReady(checkingLinks: true):
            emit(
              PublicProfileStateReady(
                profile: checked,
                outcome: event.asked ? PublicProfileOutcome.linksChecked : null,
              ),
            );
          // Saved meanwhile: only the checks are new.
          case PublicProfileStateReady(
            profile: final current?,
            :final saving,
            :final problem,
            :final outcome,
          ):
            emit(
              PublicProfileStateReady(
                profile: current.withVerifiedLinks(checked.verifiedLinks),
                saving: saving,
                problem: problem,
                outcome: outcome,
              ),
            );
          case _:
        }
      } on ProfileRefused catch (refused) {
        emit(
          PublicProfileStateReady(profile: profile, problem: refused.problem),
        );
      } on Object catch (error) {
        log('Checking the links failed', name: 'Profile', error: error);
        emit(
          PublicProfileStateReady(
            profile: profile,
            outcome: event.asked ? PublicProfileOutcome.failed : null,
          ),
        );
      }
    }
  }

  /// Changes the profile through [change], as saving it does.
  Future<void> _change(
    Emitter<PublicProfileState> emit,
    Future<PublicProfile> Function() change,
  ) async {
    if (state case PublicProfileStateReady(:final profile?, saving: false)) {
      emit(PublicProfileStateReady(profile: profile, saving: true));
      try {
        emit(
          PublicProfileStateReady(
            profile: await change(),
            outcome: PublicProfileOutcome.saved,
          ),
        );
      } on ProfileRefused catch (refused) {
        emit(
          PublicProfileStateReady(profile: profile, problem: refused.problem),
        );
      } on Object catch (error) {
        log('Changing the avatar failed', name: 'Profile', error: error);
        emit(
          PublicProfileStateReady(
            profile: profile,
            outcome: PublicProfileOutcome.failed,
          ),
        );
      }
    }
  }

  Future<void> _onStarted(
    PublicProfileEventStarted event,
    Emitter<PublicProfileState> emit,
  ) async {
    emit(const PublicProfileStateLoading());
    try {
      emit(PublicProfileStateReady(profile: await _profiles.mine()));
    } on Object catch (error) {
      log('Reading the profile failed', name: 'Profile', error: error);
      emit(const PublicProfileStateUnreachable());
    }
  }

  /// The save asked for while another was on its way, the latest.
  PublicProfileEventSaved? _waiting;

  /// The handle chosen last, until a save with it went through or was
  /// refused for it.
  String? _chosenHandle;

  Future<void> _onSaved(
    PublicProfileEventSaved event,
    Emitter<PublicProfileState> emit,
  ) async {
    if (event.handle case final handle?) {
      _chosenHandle = handle;
    }
    if (state case PublicProfileStateReady(saving: true)) {
      _waiting = event;
      return;
    }
    PublicProfileEventSaved? next = event;
    while (next != null) {
      if (state case PublicProfileStateReady(:final profile, saving: false)) {
        await _save(next, profile, emit);
      }
      next = _waiting;
      _waiting = null;
    }
  }

  Future<void> _save(
    PublicProfileEventSaved event,
    PublicProfile? profile,
    Emitter<PublicProfileState> emit,
  ) async {
    // No profile is made without a handle.
    final handle = _chosenHandle ?? profile?.handle;
    if (handle == null) {
      return;
    }
    emit(PublicProfileStateReady(profile: profile, saving: true));
    try {
      final saved = await _profiles.save(
        handle: handle,
        displayName: event.displayName,
        bio: event.bio,
        links: event.links,
      );
      if (saved.handle.toLowerCase() == _chosenHandle?.toLowerCase()) {
        _chosenHandle = null;
      }
      emit(
        PublicProfileStateReady(
          profile: saved,
          outcome: PublicProfileOutcome.saved,
        ),
      );
      // A link new or changed is checked by itself.
      if (saved.links.any(
        (link) =>
            !saved.verifiedLinks.contains(link) &&
            !_checkedLinks.contains(link),
      )) {
        add(const PublicProfileEventLinksChecked(asked: false));
      }
    } on ProfileRefused catch (refused) {
      if (handle == _chosenHandle &&
          ProfileProblem.handleProblems.contains(refused.problem)) {
        _chosenHandle = null;
      }
      emit(PublicProfileStateReady(profile: profile, problem: refused.problem));
    } on Object catch (error) {
      log('Saving the profile failed', name: 'Profile', error: error);
      emit(
        PublicProfileStateReady(
          profile: profile,
          outcome: PublicProfileOutcome.failed,
        ),
      );
    }
  }

  Future<void> _onRemoved(
    PublicProfileEventRemoved event,
    Emitter<PublicProfileState> emit,
  ) async {
    if (state case PublicProfileStateReady(:final profile?, saving: false)) {
      emit(PublicProfileStateReady(profile: profile, saving: true));
      try {
        final left = await _profiles.remove();
        emit(
          PublicProfileStateReady(
            profile: left,
            outcome: PublicProfileOutcome.removed,
          ),
        );
      } on ProfileRefused catch (refused) {
        emit(
          PublicProfileStateReady(profile: profile, problem: refused.problem),
        );
      } on Object catch (error) {
        log('Removing the profile failed', name: 'Profile', error: error);
        emit(
          PublicProfileStateReady(
            profile: profile,
            outcome: PublicProfileOutcome.failed,
          ),
        );
      }
    }
  }
}

/// What saving or removing came to, said once.
enum PublicProfileOutcome() {
  /// Saved.
  saved,

  /// Removed.
  removed,

  /// The instance couldn't be reached; nothing changed.
  failed,

  /// The links were checked, as asked.
  linksChecked,
}

/// Where the person's public profile stands.
sealed class const PublicProfileState() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// Being read.
final class const PublicProfileStateLoading() extends PublicProfileState;

/// The instance can't be reached.
final class const PublicProfileStateUnreachable() extends PublicProfileState;

/// Read: the [profile] (null while there is none), whether a change is on
/// its way, whether its links are being checked, why the last change was
/// refused ([problem]), and what the last one came to ([outcome]); the last
/// two cleared by the next state.
final class const PublicProfileStateReady({
  final PublicProfile? profile,
  final bool saving = false,
  final bool checkingLinks = false,
  final ProfileProblem? problem,
  final PublicProfileOutcome? outcome,
}) extends PublicProfileState {
  @override
  List<Object?> get props => [profile, saving, checkingLinks, problem, outcome];
}

/// What happens to the person's public profile.
sealed class const PublicProfileEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// The profile shows: read it.
final class const PublicProfileEventStarted() extends PublicProfileEvent;

/// The person saves their profile as written: a field they left, or a
/// [handle] they chose (null keeps the one chosen last, or the profile's).
final class const PublicProfileEventSaved({
  required final String displayName,
  required final String bio,
  required final List<String> links,
  final String? handle,
}) extends PublicProfileEvent {
  @override
  List<Object?> get props => [handle, displayName, bio, links];
}

/// The person removes their profile.
final class const PublicProfileEventRemoved() extends PublicProfileEvent;

/// The person chose [picture] as their avatar.
final class const PublicProfileEventAvatarChosen(final Uint8List picture)
    extends PublicProfileEvent {
  @override
  List<Object?> get props => [picture];
}

/// The person removes their avatar.
final class const PublicProfileEventAvatarRemoved() extends PublicProfileEvent;

/// Check which links' pages link back to the profile page: [asked] by the
/// person, or by itself after a save that brought a link not yet checked.
final class const PublicProfileEventLinksChecked({final bool asked = true})
    extends PublicProfileEvent {
  @override
  List<Object?> get props => [asked];
}
