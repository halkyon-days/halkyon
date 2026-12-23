import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/src/auth/model/account_wait.dart';
import 'package:halkyone_app/src/password/bloc/unexpected_failure.dart';
import 'package:halkyone_app/src/password/data/password_repository.dart';
import 'package:halkyone_app/src/password/model/account_authenticator.dart';
import 'package:halkyone_app/src/password/model/mail_code_purpose.dart';
import 'package:halkyone_app/src/password/model/password_failed.dart';

/// Where signing in with a password stands.
enum PasswordSignInStep() {
  /// The address and the password.
  credentials,

  /// A code from the authenticator, or a recovery code.
  secondFactor,

  /// The account was never finished: a code by mail signs in.
  mailCode,

  /// The authenticator is lost: a reset by a code by mail or the recovery
  /// phrase, or signing in without a code once one took effect.
  lostAuthenticator,

  /// A code by mail for the reset of the authenticators.
  resetMailCode,

  /// The recovery phrase for the reset of the authenticators.
  resetPhrase,

  /// The reset was asked for: it takes effect at [PasswordSignInState.resetAt].
  resetRequested,

  /// An authenticator to set up before the sign-in is put in place.
  authenticator,

  /// The recovery codes the first authenticator brought, shown once.
  recoveryCodes,

  /// A session of the account was ended for ten wrong proofs in a row, at
  /// [PasswordSignInState.sessionEndedAt]: read before the sign-in is put
  /// in place, dismissed or kept for later.
  sessionEndedWarning,

  /// Signed in.
  done,
}

/// What [PasswordSignInCubit] shows.
final class const PasswordSignInState({
  final PasswordSignInStep step = PasswordSignInStep.credentials,
  final bool busy = false,
  final PasswordFailed? problem,
  final String address = '',

  /// Whether the second factor is a recovery code rather than a TOTP code.
  final bool recoveryCode = false,
  final AuthenticatorSetup? authenticator,
  final List<String> recoveryCodes = const [],
  final DateTime? resetAt,

  /// When a session of the account was ended for its wrong proofs.
  final DateTime? sessionEndedAt,

  /// Whether a passkey can sign in on this device.
  final bool passkeysHere = false,
}) with Equatable {
  PasswordSignInState copyWith({
    PasswordSignInStep? step,
    bool? busy,
    PasswordFailed? problem,
    bool clearProblem = false,
    String? address,
    bool? recoveryCode,
    AuthenticatorSetup? authenticator,
    List<String>? recoveryCodes,
    DateTime? resetAt,
    DateTime? sessionEndedAt,
    bool? passkeysHere,
  }) => PasswordSignInState(
    step: step ?? this.step,
    busy: busy ?? this.busy,
    problem: clearProblem ? null : problem ?? this.problem,
    address: address ?? this.address,
    recoveryCode: recoveryCode ?? this.recoveryCode,
    authenticator: authenticator ?? this.authenticator,
    recoveryCodes: recoveryCodes ?? this.recoveryCodes,
    resetAt: resetAt ?? this.resetAt,
    sessionEndedAt: sessionEndedAt ?? this.sessionEndedAt,
    passkeysHere: passkeysHere ?? this.passkeysHere,
  );

  @override
  List<Object?> get props => [
    step,
    busy,
    problem,
    address,
    recoveryCode,
    authenticator,
    recoveryCodes,
    resetAt,
    sessionEndedAt,
    passkeysHere,
  ];

  // Never the authenticator's secret, the recovery codes or the address
  // (Equatable's own text lists every field, which a debug build's bloc
  // observer logs).
  @override
  String toString() => 'PasswordSignInState($step, busy: $busy, $problem)';
}

/// Signing in with an address, a password and a code from an authenticator
/// (ADR 0017), from a device signed out: also an account never finished
/// (a code by mail, then an authenticator), a lost authenticator (asking
/// for its reset, signing in once it took effect), and an authenticator
/// to set up before the sign-in is put in place.
class PasswordSignInCubit(
  final PasswordRepository _passwords, {
  required final String _language,
}) extends Cubit<PasswordSignInState> {
  this : super(const PasswordSignInState());

  PasswordUnlocked? _unlocked;
  PendingSignIn? _pending;
  String? _request;

  /// Unlocks [password] for [address]: Argon2id, about a second. The
  /// instance answers alike for an address nobody has, so nothing is known
  /// until the code.
  Future<void> credentialsEntered(String address, String password) =>
      _run(() async {
        final previous = _unlocked;
        _unlocked = await _passwords.unlock(address, password);
        previous?.forget();
        emit(
          state.copyWith(
            step: PasswordSignInStep.secondFactor,
            address: address.trim(),
            clearProblem: true,
          ),
        );
      });

  /// Whether a passkey can sign in on this device (ADR 0084, D15).
  Future<void> passkeysLooked() async {
    final here = await _passwords.passkeysHere();
    if (!isClosed) {
      emit(state.copyWith(passkeysHere: here));
    }
  }

  /// Signs in with a passkey the person picks, in place of an address, a
  /// password and a code. An account whose authenticators a reset took is
  /// signed in all the same: setting one up takes the password, which the
  /// account section asks for.
  Future<void> passkeyChosen() => _run(() async {
    _pending = await _passwords.signInWithPasskey();
    await _enter();
  });

  /// Switches between a code from the authenticator and a recovery code.
  void recoveryCodeChosen({required bool chosen}) =>
      emit(state.copyWith(recoveryCode: chosen, clearProblem: true));

  /// Signs in with [code], a TOTP code or a recovery code as chosen.
  Future<void> codeEntered(String code) => _signIn(
    totpCode: state.recoveryCode ? null : code,
    recoveryCode: state.recoveryCode ? code : null,
  );

  /// Signs in without a code, for an account whose authenticator was never
  /// set up (as those that waited for the operator before 22 Nov 2026):
  /// the instance, the password proved, mails a code that goes on to one
  /// ([PasswordProblem.setupIncomplete]); an account with one is refused
  /// it as a wrong code, which tells nothing a code wouldn't.
  Future<void> noAuthenticatorYet() => _signIn();

  /// Signs in with a code by mail, for an account never finished.
  Future<void> mailCodeEntered(String code) =>
      _signIn(request: _request, code: code);

  /// Mails a new code for the step shown.
  Future<void> mailCodeResent() => _run(() async {
    _request = await _passwords.sendCode(
      state.address,
      language: _language,
      purpose: state.step == PasswordSignInStep.resetMailCode
          ? MailCodePurpose.authenticatorReset
          : MailCodePurpose.finishSetup,
    );
    emit(state.copyWith(clearProblem: true));
  });

  /// Back to the address and password.
  void backToCredentials() => emit(
    state.copyWith(step: PasswordSignInStep.credentials, clearProblem: true),
  );

  /// The authenticator is lost.
  void authenticatorLost() => emit(
    state.copyWith(
      step: PasswordSignInStep.lostAuthenticator,
      clearProblem: true,
    ),
  );

  /// Back to the code.
  void backToCode() => emit(
    state.copyWith(step: PasswordSignInStep.secondFactor, clearProblem: true),
  );

  /// Asks for the reset of the authenticators with a code by mail: the code
  /// first.
  Future<void> resetByMailChosen() => _run(() async {
    _request = await _passwords.sendCode(
      state.address,
      language: _language,
      purpose: MailCodePurpose.authenticatorReset,
    );
    emit(
      state.copyWith(
        step: PasswordSignInStep.resetMailCode,
        clearProblem: true,
      ),
    );
  });

  /// Asks for it with the recovery phrase.
  void resetByPhraseChosen() => emit(
    state.copyWith(step: PasswordSignInStep.resetPhrase, clearProblem: true),
  );

  /// The reset asked for with [code] by mail.
  Future<void> resetMailCodeEntered(String code) => _run(() async {
    final at = await _passwords.resetAuthenticator(
      _unlocked!,
      language: _language,
      request: _request,
      code: code,
    );
    emit(
      state.copyWith(
        step: PasswordSignInStep.resetRequested,
        resetAt: at,
        clearProblem: true,
      ),
    );
  });

  /// The reset asked for with the recovery [phrase].
  Future<void> resetPhraseEntered(String phrase) => _run(() async {
    final at = await _passwords.resetAuthenticator(
      _unlocked!,
      language: _language,
      phrase: phrase,
    );
    emit(
      state.copyWith(
        step: PasswordSignInStep.resetRequested,
        resetAt: at,
        clearProblem: true,
      ),
    );
  });

  /// Signs in without a code: once a reset of the authenticators took
  /// effect, the password alone does, until one is set up.
  Future<void> withoutCodeChosen() => _signIn();

  /// Confirms the new authenticator with its [code].
  Future<void> authenticatorCodeEntered(String code) => _run(() async {
    final codes = await _passwords.confirm(
      state.authenticator!.id,
      code,
      // The first takes the password too (the fourth reading).
      unlocked: _unlocked,
      pending: _pending,
    );
    if (codes.isEmpty) {
      await _enter();
    } else {
      emit(
        state.copyWith(
          step: PasswordSignInStep.recoveryCodes,
          recoveryCodes: codes,
          clearProblem: true,
        ),
      );
    }
  });

  /// The recovery codes are kept: signed in.
  Future<void> recoveryCodesKept() => _run(_enter);

  /// The warning that a session was ended for its wrong proofs is read and
  /// dismissed: signed in.
  Future<void> warningDismissed() => _run(() async {
    await _passwords.dismissSessionEndedWarning(pending: _pending);
    await _putInPlace();
  });

  /// The warning is kept for later (the account section shows it, and the
  /// next sign-in again): signed in.
  Future<void> warningKept() => _run(_putInPlace);

  Future<void> _signIn({
    String? totpCode,
    String? recoveryCode,
    String? request,
    String? code,
  }) => _run(() async {
    final PendingSignIn pending;
    try {
      pending = await _passwords.signIn(
        _unlocked!,
        totpCode: totpCode,
        recoveryCode: recoveryCode,
        request: request,
        code: code,
        language: _language,
      );
    } on PasswordFailed catch (failed) {
      if (failed.problem != PasswordProblem.setupIncomplete) {
        rethrow;
      }
      // The password is right, but the account was never finished: a
      // code by mail signs in.
      _request = await _passwords.sendCode(
        state.address,
        language: _language,
        purpose: MailCodePurpose.finishSetup,
      );
      emit(
        state.copyWith(step: PasswordSignInStep.mailCode, clearProblem: true),
      );
      return;
    }
    _pending = pending;
    if (!pending.needsAuthenticator) {
      await _enter();
      return;
    }
    final setup = await _passwords.enrol(
      name: _authenticatorName,
      label: pending.address ?? state.address,
      pending: pending,
    );
    emit(
      state.copyWith(
        step: PasswordSignInStep.authenticator,
        authenticator: setup,
        clearProblem: true,
      ),
    );
  });

  /// What a new authenticator is called until its owner renames it.
  static const _authenticatorName = 'Authenticator';

  /// Signs in, once the warning of a session ended for its wrong proofs,
  /// should the account have one, was read.
  Future<void> _enter() async {
    if (_pending!.sessionEndedAt case final ended?) {
      emit(
        state.copyWith(
          step: PasswordSignInStep.sessionEndedWarning,
          sessionEndedAt: ended,
          clearProblem: true,
        ),
      );
      return;
    }
    await _putInPlace();
  }

  Future<void> _putInPlace() async {
    await _passwords.enter(_pending!);
    // Done with what the password unlocked (the reading of the fixes).
    _unlocked?.forget();
    _unlocked = null;
    if (!isClosed) {
      emit(state.copyWith(step: PasswordSignInStep.done, clearProblem: true));
    }
  }

  /// Wipes what the password unlocked, whatever step it closes on.
  @override
  Future<void> close() {
    _unlocked?.forget();
    _unlocked = null;
    return super.close();
  }

  /// Runs [step], busy meanwhile; ignored while another runs, as Enter in a
  /// field and a button may both start one (22 Nov 2026: a code mailed
  /// twice). A refusal is shown on the step it came from.
  Future<void> _run(Future<void> Function() step) async {
    if (state.busy) {
      return;
    }
    emit(state.copyWith(busy: true, clearProblem: true));
    try {
      await step();
      if (!isClosed) {
        emit(state.copyWith(busy: false));
      }
    } on AccountWaits {
      // No session but a wait for the instance's operator (Halkyon's
      // ADR 0021, D31): its wait screen takes the sheet's place.
      return;
    } on Object catch (error) {
      final failed = asPasswordFailed(error);
      if (!isClosed) {
        emit(state.copyWith(busy: false, problem: failed));
      }
    }
  }
}
