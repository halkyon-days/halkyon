import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/src/auth/model/account_wait.dart';
import 'package:halkyone_app/src/password/bloc/unexpected_failure.dart';
import 'package:halkyone_app/src/password/data/password_repository.dart';
import 'package:halkyone_app/src/password/model/mail_code_purpose.dart';
import 'package:halkyone_app/src/password/model/password_failed.dart';

/// Where getting back into an account stands.
enum AccountRecoveryStep() {
  /// Which way: with the recovery phrase, a reset without it, or finishing
  /// a reset.
  choose,

  /// The address, the phrase, a new password and a code.
  withPhrase,

  /// The address for a reset of the whole account.
  startAddress,

  /// The code mailed for it.
  startCode,

  /// The reset was asked for: it takes effect at `resetAt`.
  started,

  /// The address (and the phrase, if kept) to finish a reset with.
  finishAddress,

  /// Signed in.
  done,
}

/// What [AccountRecoveryCubit] shows.
final class const AccountRecoveryState({
  final AccountRecoveryStep step = AccountRecoveryStep.choose,
  final bool busy = false,
  final PasswordFailed? problem,
  final bool passwordsDiffer = false,
  final bool recoveryCode = false,
  final String address = '',
  final DateTime? resetAt,
}) with Equatable {
  AccountRecoveryState copyWith({
    AccountRecoveryStep? step,
    bool? busy,
    PasswordFailed? problem,
    bool clearProblem = false,
    bool? passwordsDiffer,
    bool? recoveryCode,
    String? address,
    DateTime? resetAt,
  }) => AccountRecoveryState(
    step: step ?? this.step,
    busy: busy ?? this.busy,
    problem: clearProblem ? null : problem ?? this.problem,
    passwordsDiffer: passwordsDiffer ?? this.passwordsDiffer,
    recoveryCode: recoveryCode ?? this.recoveryCode,
    address: address ?? this.address,
    resetAt: resetAt ?? this.resetAt,
  );

  @override
  List<Object?> get props => [
    step,
    busy,
    problem,
    passwordsDiffer,
    recoveryCode,
    address,
    resetAt,
  ];

  // Never the address (Equatable's own text lists every field, which a
  // debug build's bloc observer logs).
  @override
  String toString() => 'AccountRecoveryState($step, busy: $busy, $problem)';
}

/// Getting back into an account without its password (ADR 0017): with the
/// recovery phrase (a new password, the keys staying, and a code from the
/// authenticator or a recovery code), or by a reset of the whole account,
/// asked for with a code by mail and finished 72 hours later (by the
/// account's setup, `AccountSetupMode.finishReset`).
class AccountRecoveryCubit(
  final PasswordRepository _passwords, {
  required final String _language,
}) extends Cubit<AccountRecoveryState> {
  this : super(const AccountRecoveryState());

  String? _request;

  /// The way chosen.
  void chosen(AccountRecoveryStep step) =>
      emit(state.copyWith(step: step, clearProblem: true));

  /// Switches between a code from the authenticator and a recovery code.
  void recoveryCodeChosen({required bool chosen}) =>
      emit(state.copyWith(recoveryCode: chosen, clearProblem: true));

  /// A new password with the recovery phrase: signed in once it's set.
  Future<void> phraseEntered({
    required String address,
    required String phrase,
    required String password,
    required String again,
    required String code,
  }) async {
    if (password != again) {
      emit(state.copyWith(passwordsDiffer: true, clearProblem: true));
      return;
    }
    emit(state.copyWith(passwordsDiffer: false, address: address.trim()));
    await _run(() async {
      final pending = await _passwords.resetPassword(
        address: address,
        phrase: phrase,
        newPassword: password,
        totpCode: state.recoveryCode ? null : code,
        recoveryCode: state.recoveryCode ? code : null,
        language: _language,
      );
      await _passwords.enter(pending);
      if (!isClosed) {
        emit(state.copyWith(step: AccountRecoveryStep.done));
      }
    });
  }

  /// The address to reset the account of: a code is mailed to it.
  Future<void> startAddressEntered(String address) => _run(() async {
    _request = await _passwords.sendCode(
      address,
      language: _language,
      purpose: MailCodePurpose.accountReset,
    );
    emit(
      state.copyWith(
        step: AccountRecoveryStep.startCode,
        address: address.trim(),
      ),
    );
  });

  /// Mails a new code.
  Future<void> mailCodeResent() => _run(() async {
    _request = await _passwords.sendCode(
      state.address,
      language: _language,
      purpose: MailCodePurpose.accountReset,
    );
  });

  /// The code: the reset is asked for.
  Future<void> startCodeEntered(String code) => _run(() async {
    final at = await _passwords.startAccountReset(
      address: state.address,
      language: _language,
      request: _request!,
      code: code,
    );
    emit(state.copyWith(step: AccountRecoveryStep.started, resetAt: at));
  });

  Future<void> _run(Future<void> Function() step) async {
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
