import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/src/auth/model/account_wait.dart';
import 'package:halkyone_app/src/handle/model/handle_problem.dart';
import 'package:halkyone_app/src/password/bloc/unexpected_failure.dart';
import 'package:halkyone_app/src/password/data/account_crypto.dart';
import 'package:halkyone_app/src/password/data/password_repository.dart';
import 'package:halkyone_app/src/password/model/account_authenticator.dart';
import 'package:halkyone_app/src/password/model/mail_code_purpose.dart';
import 'package:halkyone_app/src/password/model/password_failed.dart';
import 'package:halkyone_app/src/password/model/phrase_check.dart';

/// What an account's setup is for.
enum AccountSetupMode() {
  /// A new account, from a device signed out (or an account with an address
  /// and no password yet): put in place once its authenticator is set up.
  signUp,

  /// A password for the signed-in person, who has an address: they keep
  /// everything. A session alone sets none: the address takes a code mailed
  /// to it.
  setPassword,

  /// The reset of a whole account, once due: a new password, and new keys
  /// unless the recovery phrase keeps the old.
  finishReset,
}

/// Where an account's setup stands.
enum AccountSetupStep() {
  /// The email address.
  address,

  /// The password, twice.
  password,

  /// The recovery phrase, to write down.
  phrase,

  /// Three of its words typed back.
  phraseCheck,

  /// The handle, while the code mailed travels (ADR 0020, D29): a new
  /// account's, or the first of a signed-in person without one (D28).
  handle,

  /// The code mailed to the address.
  mailCode,

  /// The authenticator.
  authenticator,

  /// The recovery codes it brought.
  recoveryCodes,

  /// Done.
  done,
}

/// What [AccountSetupCubit] shows.
final class const AccountSetupState({
  required final AccountSetupStep step,
  final bool busy = false,
  final PasswordFailed? problem,
  final bool passwordsDiffer = false,
  final bool phraseWrong = false,
  final String address = '',

  /// The handle typed last, as it was given.
  final String handle = '',
  final String phrase = '',
  final List<int> checked = const [],
  final AuthenticatorSetup? authenticator,
  final List<String> recoveryCodes = const [],
}) with Equatable {
  AccountSetupState copyWith({
    AccountSetupStep? step,
    bool? busy,
    PasswordFailed? problem,
    bool clearProblem = false,
    bool? passwordsDiffer,
    bool? phraseWrong,
    String? address,
    String? handle,
    String? phrase,
    List<int>? checked,
    AuthenticatorSetup? authenticator,
    List<String>? recoveryCodes,
  }) => AccountSetupState(
    step: step ?? this.step,
    busy: busy ?? this.busy,
    problem: clearProblem ? null : problem ?? this.problem,
    passwordsDiffer: passwordsDiffer ?? this.passwordsDiffer,
    phraseWrong: phraseWrong ?? this.phraseWrong,
    address: address ?? this.address,
    handle: handle ?? this.handle,
    phrase: phrase ?? this.phrase,
    checked: checked ?? this.checked,
    authenticator: authenticator ?? this.authenticator,
    recoveryCodes: recoveryCodes ?? this.recoveryCodes,
  );

  /// Never the phrase.
  @override
  String toString() => 'AccountSetupState($step, busy: $busy, $problem)';

  @override
  List<Object?> get props => [
    step,
    busy,
    problem,
    passwordsDiffer,
    phraseWrong,
    address,
    handle,
    phrase,
    checked,
    authenticator,
    recoveryCodes,
  ];
}

/// Setting up an account's password (ADR 0017): the address (where it is
/// needed), the password twice, the recovery phrase shown once with three
/// of its words typed back, the code mailed to the address (with the
/// handle, where the account takes one, chosen while it travels: ADR 0020,
/// D26, D28 and D29), then the authenticator and the recovery codes it
/// brings. Nothing reaches the instance before the code: the phrase is
/// checked first, so no account exists whose phrase was never written
/// down. [_mode] says what for; a reset that keeps the keys takes the
/// recovery phrase [_phrase], and shows none.
class AccountSetupCubit(
  final PasswordRepository _passwords, {
  required final AccountSetupMode _mode,
  required final String _language,

  /// The address, where it is known already (a reset's, or the signed-in
  /// person's own); null where the setup asks for it.
  final String? address,

  /// Whether the signed-in person has a handle already
  /// ([AccountSetupMode.setPassword]); one without takes one with their
  /// first password (ADR 0020, D28).
  final bool _hasHandle = false,
  final String? _phrase,
}) extends Cubit<AccountSetupState> {
  this
    : super(
        AccountSetupState(
          step: address == null
              ? AccountSetupStep.address
              : AccountSetupStep.password,
          address: address ?? '',
        ),
      );

  NewAccountMaterial? _material;
  String? _request;
  PendingSignIn? _pending;

  /// The password typed: the first authenticator takes it (the fourth
  /// reading).
  String? _password;

  /// Whether the steps end in a session to put in place.
  bool get _entersSession => _mode != AccountSetupMode.setPassword;

  /// Whether the setup gives the account its handle.
  bool get _givesHandle => switch (_mode) {
    AccountSetupMode.signUp => true,
    AccountSetupMode.setPassword => !_hasHandle,
    AccountSetupMode.finishReset => false,
  };

  /// The address to set up the account with.
  void addressEntered(String address) {
    final typed = address.trim();
    if (!typed.contains('@')) {
      emit(
        state.copyWith(
          problem: const PasswordFailed(PasswordProblem.notAnAddress),
        ),
      );
      return;
    }
    emit(
      state.copyWith(
        step: AccountSetupStep.password,
        address: typed,
        clearProblem: true,
      ),
    );
  }

  /// The password, typed twice: made into keys and a recovery phrase on the
  /// device (or, keeping the keys, wrapped with the phrase given).
  Future<void> passwordEntered(String password, String again) async {
    if (password != again) {
      emit(state.copyWith(passwordsDiffer: true, clearProblem: true));
      return;
    }
    emit(state.copyWith(passwordsDiffer: false));
    _password = password;
    await _run(() async {
      final phrase = _phrase;
      final material = phrase == null
          ? await _passwords.makePassword(password)
          : await _passwords.keepKeys(
              address: state.address,
              phrase: phrase,
              newPassword: password,
            );
      _material = material;
      if (phrase == null) {
        emit(
          state.copyWith(
            step: AccountSetupStep.phrase,
            phrase: material.phrase,
            clearProblem: true,
          ),
        );
      } else {
        await _toCode();
      }
    });
  }

  /// The phrase is written down: three of its words to type back.
  void phraseWrittenDown() => emit(
    state.copyWith(
      step: AccountSetupStep.phraseCheck,
      checked: wordsToCheck(wordsOf(state.phrase).length),
      phraseWrong: false,
    ),
  );

  /// Back to the phrase.
  void phraseShownAgain() => emit(
    state.copyWith(step: AccountSetupStep.phrase, phraseWrong: false),
  );

  /// The words typed back.
  Future<void> phraseChecked(List<String> words) async {
    if (state.busy) {
      return;
    }
    if (!checksPhrase(state.phrase, state.checked, words)) {
      emit(state.copyWith(phraseWrong: true));
      return;
    }
    emit(state.copyWith(phraseWrong: false));
    await _run(_toCode);
  }

  /// The code mailed to the address: nothing goes to the instance without
  /// it. The handle is chosen while it travels.
  Future<void> _toCode() async {
    _request = await _passwords.sendCode(
      state.address,
      language: _language,
      purpose: _codePurpose,
    );
    emit(
      state.copyWith(
        step: _givesHandle
            ? AccountSetupStep.handle
            : AccountSetupStep.mailCode,
        clearProblem: true,
      ),
    );
  }

  /// Whether the instance would give the account [handle], asked while it
  /// is typed: a new account's, with the code mailed for it (D29); the
  /// signed-in person's first, as theirs.
  Future<HandleProblem?> checkHandle(String handle) => switch (_mode) {
    AccountSetupMode.signUp => _passwords.checkSignUpHandle(
      request: _request!,
      handle: handle,
    ),
    _ => _passwords.checkHandle(handle),
  };

  /// The handle typed: the code mailed next.
  void handleEntered(String typed) {
    final handle = handleOf(typed);
    emit(
      handle.isEmpty
          ? state.copyWith(
              handle: handle,
              problem: const PasswordFailed(PasswordProblem.handleInvalid),
            )
          : state.copyWith(
              step: AccountSetupStep.mailCode,
              handle: handle,
              clearProblem: true,
            ),
    );
  }

  /// What the codes mailed here are for.
  MailCodePurpose get _codePurpose => switch (_mode) {
    AccountSetupMode.finishReset => MailCodePurpose.accountReset,
    // The signed-in person's own address, the code their proof of it.
    AccountSetupMode.setPassword => MailCodePurpose.firstPassword,
    AccountSetupMode.signUp => MailCodePurpose.signUp,
  };

  /// Mails a new code.
  Future<void> mailCodeResent() => _run(() async {
    _request = await _passwords.sendCode(
      state.address,
      language: _language,
      purpose: _codePurpose,
    );
  });

  /// The code mailed: the setup goes to the instance.
  Future<void> mailCodeEntered(String code) => _run(() => _submit(code));

  Future<void> _submit([String? code]) async {
    final material = _material!;
    switch (_mode) {
      case AccountSetupMode.signUp:
        _pending = await _passwords.signUp(
          material,
          address: state.address,
          request: _request!,
          code: code!,
          handle: state.handle,
        );
      case AccountSetupMode.finishReset:
        _pending = await _passwords.completeAccountReset(
          material,
          address: state.address,
          request: _request!,
          code: code!,
        );
      case AccountSetupMode.setPassword:
        await _passwords.setPassword(
          material,
          address: state.address,
          request: _request,
          code: code,
          handle: _givesHandle ? state.handle : null,
        );
    }
    final setup = await _passwords.enrol(
      name: _authenticatorName,
      label: state.address,
      pending: _pending,
    );
    emit(
      state.copyWith(
        step: AccountSetupStep.authenticator,
        authenticator: setup,
        clearProblem: true,
      ),
    );
  }

  static const _authenticatorName = 'Authenticator';

  /// Confirms the authenticator with its [code].
  Future<void> authenticatorCodeEntered(String code) => _run(() async {
    final codes = await _passwords.confirm(
      state.authenticator!.id,
      code,
      password: _password,
      pending: _pending,
    );
    emit(
      state.copyWith(
        step: AccountSetupStep.recoveryCodes,
        recoveryCodes: codes,
        clearProblem: true,
      ),
    );
  });

  /// The recovery codes are kept: done, and signed in where the setup
  /// signs in.
  Future<void> recoveryCodesKept() => _run(() async {
    if (_entersSession) {
      await _passwords.enter(_pending!);
    }
    if (!isClosed) {
      emit(state.copyWith(step: AccountSetupStep.done));
    }
  });

  /// Runs [step], busy meanwhile; ignored while another runs, as Enter in a
  /// field and the button may both start one (22 Nov 2026: a code mailed
  /// twice). A refusal is shown on the step it came from, or, for the
  /// address's own refusals, on the address, and for the handle's, on the
  /// handle (the code still unused).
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
      if (isClosed) {
        return;
      }
      final mendAt = switch (failed.problem) {
        PasswordProblem.notAnAddress ||
        PasswordProblem.addressTaken ||
        PasswordProblem.passwordExists ||
        PasswordProblem.otherAddressLinked
            when _mode != AccountSetupMode.finishReset =>
          AccountSetupStep.address,
        PasswordProblem.handleInvalid ||
        PasswordProblem.handleReserved ||
        PasswordProblem.handleTaken ||
        PasswordProblem.tooManyHandleChecks => AccountSetupStep.handle,
        _ => null,
      };
      emit(state.copyWith(busy: false, problem: failed, step: mendAt));
    }
  }
}
