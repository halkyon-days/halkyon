import 'dart:async';

import 'package:clock/clock.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/jellyfin_client.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/music_library.dart';
import 'package:halkyone_taygete_flutter/src/feature/music/data/music_store.dart';

/// Where signing in to Jellyfin stands (ADR 0030, D47).
enum MusicStep() {
  /// Reading what the phone keeps.
  opening,

  /// Asking for the server's address.
  address,

  /// Asking the server what it is.
  finding,

  /// Showing a Quick Connect code until it is approved.
  quickConnect,

  /// Asking for the user name and password.
  password,

  /// Signing in.
  signingIn,

  /// Signed in: the playlists.
  signedIn,
}

/// Why something on the music screen failed: Jellyfin's failures, and
/// Taygete's own.
enum MusicFailure() {
  badAddress,

  /// http to another machine than the phone (D47).
  inClear,
  unreachable,
  notJellyfin,
  refused,
  expired,
  failed;

  static MusicFailure of(JellyfinException error) => switch (error.failure) {
    JellyfinFailure.unreachable => unreachable,
    JellyfinFailure.notJellyfin => notJellyfin,
    JellyfinFailure.refused => refused,
    JellyfinFailure.quickConnectOff || JellyfinFailure.failed => failed,
  };
}

/// What the music screen shows.
final class const MusicState({
  required final MusicSettings settings,
  final MusicStep step = MusicStep.opening,

  /// The server being signed in to.
  final JellyfinServer? server,

  /// The Quick Connect code to approve.
  final String? code,

  /// What just failed.
  final MusicFailure? failure,

  /// The person's playlists of music; null until read.
  final List<JellyfinPlaylist>? playlists,
}) with Equatable {
  MusicState copyWith({
    MusicSettings? settings,
    MusicStep? step,
    JellyfinServer? Function()? server,
    String? Function()? code,
    MusicFailure? Function()? failure,
    List<JellyfinPlaylist>? Function()? playlists,
  }) => MusicState(
    settings: settings ?? this.settings,
    step: step ?? this.step,
    server: server == null ? this.server : server(),
    code: code == null ? this.code : code(),
    failure: failure == null ? this.failure : failure(),
    playlists: playlists == null ? this.playlists : playlists(),
  );

  @override
  List<Object?> get props => [settings, step, server, code, failure, playlists];
}

/// The music screen: signing in to Jellyfin and marking playlists.
class MusicCubit(
  final MusicLibrary _library, {

  /// How often a Quick Connect code is asked about.
  final Duration poll = const Duration(seconds: 3),

  /// How long a code is waited for: Jellyfin forgets requests after ten
  /// minutes.
  final Duration expiry = const Duration(minutes: 9),
}) extends Cubit<MusicState> {
  this : super(MusicState(settings: _library.settings.value));

  Timer? _polling;
  String? _secret;
  DateTime? _since;
  bool _asking = false;

  Future<void> open() async {
    _library.settings.addListener(_settingsChanged);
    await _library.open();
    if (isClosed) {
      return;
    }
    if (_library.settings.value.signedIn) {
      emit(state.copyWith(step: MusicStep.signedIn));
      await loadPlaylists();
    } else {
      emit(state.copyWith(step: MusicStep.address));
    }
  }

  /// Finds the server at [typed], then signs in with Quick Connect where
  /// it has it, else asks for the password.
  Future<void> find(String typed) async {
    final address = jellyfinAddress(typed);
    if (address == null) {
      emit(state.copyWith(failure: () => MusicFailure.badAddress));
      return;
    }
    if (jellyfinInClear(address)) {
      emit(state.copyWith(failure: () => MusicFailure.inClear));
      return;
    }
    emit(state.copyWith(step: MusicStep.finding, failure: () => null));
    try {
      final server = await _library.find(address);
      if (isClosed) {
        return;
      }
      emit(state.copyWith(server: () => server));
      if (server.quickConnect) {
        await newCode();
      } else {
        emit(state.copyWith(step: MusicStep.password));
      }
    } on JellyfinException catch (error) {
      if (!isClosed) {
        emit(
          state.copyWith(
            step: MusicStep.address,
            failure: () => MusicFailure.of(error),
          ),
        );
      }
    }
  }

  /// Asks the server for a Quick Connect code and waits for its approval;
  /// a server that refuses asks for the password.
  Future<void> newCode() async {
    final server = state.server!;
    _stopPolling();
    emit(
      state.copyWith(
        step: MusicStep.finding,
        failure: () => null,
        code: () => null,
      ),
    );
    try {
      final code = await _library.jellyfin.initiateQuickConnect(
        server.address,
      );
      if (isClosed) {
        return;
      }
      _secret = code.secret;
      _since = clock.now();
      emit(state.copyWith(step: MusicStep.quickConnect, code: () => code.code));
      _polling = Timer.periodic(poll, (_) => unawaited(_ask()));
    } on JellyfinException catch (error) {
      if (!isClosed) {
        emit(
          error.failure == JellyfinFailure.quickConnectOff
              ? state.copyWith(step: MusicStep.password)
              : state.copyWith(
                  step: MusicStep.address,
                  failure: () => MusicFailure.of(error),
                ),
        );
      }
    }
  }

  /// Signs in with a password instead of the code.
  void usePassword() {
    _stopPolling();
    emit(state.copyWith(step: MusicStep.password, failure: () => null));
  }

  /// Back to the address.
  void back() {
    _stopPolling();
    emit(
      state.copyWith(
        step: MusicStep.address,
        server: () => null,
        code: () => null,
        failure: () => null,
      ),
    );
  }

  Future<void> signIn(String name, String password) async {
    emit(state.copyWith(step: MusicStep.signingIn, failure: () => null));
    try {
      await _library.signInWithPassword(state.server!, name, password);
      await _signedIn();
    } on JellyfinException catch (error) {
      if (!isClosed) {
        emit(
          state.copyWith(
            step: MusicStep.password,
            failure: () => MusicFailure.of(error),
          ),
        );
      }
    }
  }

  /// Reads the person's playlists again.
  Future<void> loadPlaylists() async {
    emit(state.copyWith(failure: () => null));
    try {
      final playlists = await _library.playlists();
      if (!isClosed) {
        emit(state.copyWith(playlists: () => playlists));
      }
    } on JellyfinException catch (error) {
      if (isClosed) {
        return;
      }
      emit(
        _library.settings.value.signedIn
            ? state.copyWith(failure: () => MusicFailure.of(error))
            : MusicState(
                settings: _library.settings.value,
                step: MusicStep.address,
                failure: MusicFailure.of(error),
              ),
      );
    }
  }

  void mark(JellyfinPlaylist playlist, {required bool on}) =>
      _library.mark(playlist, on: on);

  /// Keeps smaller copies of large files, or the files as they are (D52).
  void keepSmaller({required bool on}) => _library.keepSmaller(on: on);

  /// Unmarks every playlist, which deletes their music on this phone.
  void unmarkAll() => _library.unmarkAll();

  Future<void> signOut() async {
    await _library.signOut();
    if (!isClosed) {
      emit(
        MusicState(settings: _library.settings.value, step: MusicStep.address),
      );
    }
  }

  Future<void> _ask() async {
    final server = state.server;
    final secret = _secret;
    if (server == null || secret == null || _asking) {
      return;
    }
    if (clock.now().difference(_since!) > expiry) {
      _stopPolling();
      emit(
        state.copyWith(code: () => null, failure: () => MusicFailure.expired),
      );
      return;
    }
    try {
      _asking = true;
      final approved = await _library.jellyfin.quickConnectApproved(
        server.address,
        secret,
      );
      if (!approved || _secret != secret || isClosed) {
        return;
      }
      _stopPolling();
      emit(state.copyWith(step: MusicStep.signingIn));
      await _library.signInWithQuickConnect(server, secret);
      await _signedIn();
    } on JellyfinException catch (error) {
      // A request the server forgot can't be approved any more; a failure to
      // reach it is asked again at the next tick.
      if (!isClosed && error.failure != JellyfinFailure.unreachable) {
        _stopPolling();
        emit(
          state.copyWith(
            step: MusicStep.quickConnect,
            code: () => null,
            failure: () => MusicFailure.of(error),
          ),
        );
      }
    } finally {
      _asking = false;
    }
  }

  Future<void> _signedIn() async {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(
        step: MusicStep.signedIn,
        code: () => null,
        playlists: () => null,
      ),
    );
    await loadPlaylists();
  }

  void _settingsChanged() {
    if (!isClosed) {
      emit(state.copyWith(settings: _library.settings.value));
    }
  }

  void _stopPolling() {
    _polling?.cancel();
    _polling = null;
    _secret = null;
  }

  @override
  Future<void> close() {
    _stopPolling();
    _library.settings.removeListener(_settingsChanged);
    return super.close();
  }
}
