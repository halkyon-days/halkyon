import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/src/password/bloc/unexpected_failure.dart';
import 'package:halkyone_app/src/password/data/password_repository.dart';
import 'package:halkyone_app/src/password/model/account_authenticator.dart';
import 'package:halkyone_app/src/password/model/account_security.dart';
import 'package:halkyone_app/src/password/model/password_failed.dart';
import 'package:halkyone_app/src/password/model/phrase_check.dart';

/// What the account section shows of what keeps the signed-in person's
/// account: loading, the account's security, or that it couldn't be read.
final class const AccountSecurityState({
  final AccountSecurity? security,
  final bool failed = false,
}) with Equatable {
  @override
  List<Object?> get props => [security, failed];
}

/// Reads what keeps the signed-in person's account, and again after every
/// change the repository makes to it, wherever it was made.
class AccountSecurityCubit(final PasswordRepository _passwords)
    extends Cubit<AccountSecurityState> {
  this : super(const AccountSecurityState()) {
    _changes = _passwords.changes.listen((_) => load());
  }

  late final StreamSubscription<void> _changes;

  @override
  Future<void> close() {
    // Not awaited: a broadcast stream's cancel completes in the root zone,
    // which a widget test's fake clock never reaches.
    unawaited(_changes.cancel());
    return super.close();
  }

  /// Reads it anew.
  Future<void> load() async {
    try {
      final security = await _passwords.security();
      if (!isClosed) {
        emit(AccountSecurityState(security: security));
      }
    } on Object catch (error) {
      if (error is! PasswordFailed) {
        logUnexpected(error);
      }
      if (!isClosed) {
        emit(AccountSecurityState(security: state.security, failed: true));
      }
    }
  }
}

/// What a one-step sheet of the account section shows: busy, a refusal, or
/// its result.
final class const SecurityStepState<T>({
  final bool busy = false,
  final PasswordFailed? problem,
  final T? result,

  /// Whether a field's two entries differ (a new password typed twice).
  final bool mismatch = false,
}) with Equatable {
  @override
  List<Object?> get props => [busy, problem, result, mismatch];

  // Never the result, which may be recovery codes or an authenticator's
  // secret (Equatable's own text lists every field, which a debug build's
  // bloc observer logs).
  @override
  String toString() =>
      'SecurityStepState(busy: $busy, $problem, '
      'result: ${result == null ? 'none' : 'kept'}, mismatch: $mismatch)';
}

/// A step of the account section ([run]), busy meanwhile, its refusal or
/// result shown.
class SecurityStepCubit<T>() extends Cubit<SecurityStepState<T>> {
  this : super(SecurityStepState<T>());

  /// Runs [step]; true once it went through.
  Future<bool> run(Future<T> Function() step) async {
    emit(SecurityStepState<T>(busy: true, result: state.result));
    try {
      final result = await step();
      if (!isClosed) {
        emit(SecurityStepState<T>(result: result));
      }
      return true;
    } on Object catch (error) {
      final failed = asPasswordFailed(error);
      if (!isClosed) {
        emit(SecurityStepState<T>(problem: failed, result: state.result));
      }
      return false;
    }
  }

  /// Says the two entries of a field differ.
  void mismatched() => emit(SecurityStepState<T>(mismatch: true));
}

/// Where adding an authenticator stands.
enum AddAuthenticatorStep() {
  /// Enrolling it.
  enrolling,

  /// Its QR code and its code.
  code,

  /// The recovery codes the account's first brought.
  recoveryCodes,

  /// Added.
  done,
}

/// What [AddAuthenticatorCubit] shows.
final class const AddAuthenticatorState({
  final AddAuthenticatorStep step = AddAuthenticatorStep.enrolling,
  final bool busy = false,
  final PasswordFailed? problem,
  final AuthenticatorSetup? setup,
  final List<String> recoveryCodes = const [],
}) with Equatable {
  @override
  List<Object?> get props => [step, busy, problem, setup, recoveryCodes];

  // Never the authenticator's secret or the recovery codes (Equatable's own
  // text lists every field, which a debug build's bloc observer logs).
  @override
  String toString() => 'AddAuthenticatorState($step, busy: $busy, $problem)';
}

/// Adds an authenticator to the signed-in person's account: enrolled as it
/// opens, confirmed with its code and the owner's proof (the password, and
/// once one is confirmed a code from one of those, [needsExistingCode]),
/// the first one's recovery codes shown.
class AddAuthenticatorCubit(
  final PasswordRepository _passwords, {
  required final String _label,
  required final String _name,
  required final bool needsExistingCode,
}) extends Cubit<AddAuthenticatorState> {
  this : super(const AddAuthenticatorState());

  /// Enrols it.
  Future<void> start() async {
    emit(const AddAuthenticatorState(busy: true));
    try {
      final setup = await _passwords.enrol(name: _name, label: _label);
      if (!isClosed) {
        emit(
          AddAuthenticatorState(step: AddAuthenticatorStep.code, setup: setup),
        );
      }
    } on Object catch (error) {
      final failed = asPasswordFailed(error);
      if (!isClosed) {
        emit(AddAuthenticatorState(problem: failed));
      }
    }
  }

  /// Confirms it with its [code], the [password] and, where needed,
  /// [existingCode].
  Future<void> codeEntered(
    String code, {
    String? password,
    String? existingCode,
  }) async {
    final setup = state.setup!;
    emit(
      AddAuthenticatorState(
        step: AddAuthenticatorStep.code,
        busy: true,
        setup: setup,
      ),
    );
    try {
      final codes = await _passwords.confirm(
        setup.id,
        code,
        password: password,
        existingCode: needsExistingCode ? existingCode : null,
      );
      if (!isClosed) {
        emit(
          AddAuthenticatorState(
            step: codes.isEmpty
                ? AddAuthenticatorStep.done
                : AddAuthenticatorStep.recoveryCodes,
            setup: setup,
            recoveryCodes: codes,
          ),
        );
      }
    } on Object catch (error) {
      final failed = asPasswordFailed(error);
      if (!isClosed) {
        emit(
          AddAuthenticatorState(
            step: AddAuthenticatorStep.code,
            setup: setup,
            problem: failed,
          ),
        );
      }
    }
  }
}

/// Where making a new recovery phrase stands.
enum NewPhraseStep() {
  /// Making it.
  making,

  /// Shown, to write down.
  shown,

  /// Three words typed back, the password and a code.
  check,

  /// Kept: the old one opens nothing any more.
  done,
}

/// What [NewPhraseCubit] shows.
final class const NewPhraseState({
  final NewPhraseStep step = NewPhraseStep.making,
  final bool busy = false,
  final PasswordFailed? problem,
  final bool phraseWrong = false,
  final String phrase = '',
  final List<int> checked = const [],
}) with Equatable {
  /// Never the phrase.
  @override
  String toString() => 'NewPhraseState($step, busy: $busy, $problem)';

  @override
  List<Object?> get props => [
    step,
    busy,
    problem,
    phraseWrong,
    phrase,
    checked,
  ];
}

/// A new recovery phrase for the signed-in person's keys (on this device):
/// made, shown, three of its words typed back, then kept by the instance
/// for the password and a code from the authenticator.
class NewPhraseCubit(final PasswordRepository _passwords)
    extends Cubit<NewPhraseState> {
  this : super(const NewPhraseState());

  NewPhrase? _made;

  /// Makes it.
  Future<void> start() async {
    emit(const NewPhraseState(busy: true));
    try {
      final made = _made = await _passwords.newPhrase();
      if (!isClosed) {
        emit(NewPhraseState(step: NewPhraseStep.shown, phrase: made.phrase));
      }
    } on Object catch (error) {
      final failed = asPasswordFailed(error);
      if (!isClosed) {
        emit(NewPhraseState(problem: failed));
      }
    }
  }

  /// Written down: three words to type back.
  void writtenDown() => emit(
    NewPhraseState(
      step: NewPhraseStep.check,
      phrase: state.phrase,
      checked: wordsToCheck(wordsOf(state.phrase).length),
    ),
  );

  /// Back to the phrase.
  void shownAgain() =>
      emit(NewPhraseState(step: NewPhraseStep.shown, phrase: state.phrase));

  /// The words typed back, the [password] and a [code]: the instance keeps
  /// it.
  Future<void> checked(
    List<String> words, {
    required String password,
    required String code,
  }) async {
    if (!checksPhrase(state.phrase, state.checked, words)) {
      emit(_again(phraseWrong: true));
      return;
    }
    emit(_again(busy: true));
    try {
      await _passwords.keepPhrase(_made!, password: password, code: code);
      if (!isClosed) {
        emit(NewPhraseState(step: NewPhraseStep.done, phrase: state.phrase));
      }
    } on Object catch (error) {
      final failed = asPasswordFailed(error);
      if (!isClosed) {
        emit(_again(problem: failed));
      }
    }
  }

  NewPhraseState _again({
    bool busy = false,
    bool phraseWrong = false,
    PasswordFailed? problem,
  }) => NewPhraseState(
    step: NewPhraseStep.check,
    busy: busy,
    problem: problem,
    phraseWrong: phraseWrong,
    phrase: state.phrase,
    checked: state.checked,
  );
}
