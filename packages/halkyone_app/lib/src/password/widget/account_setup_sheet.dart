import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/app/app_scope.dart';
import 'package:halkyone_app/src/handle/bloc/handle_check_cubit.dart';
import 'package:halkyone_app/src/handle/widget/handle_field.dart';
import 'package:halkyone_app/src/password/bloc/account_setup_cubit.dart';
import 'package:halkyone_app/src/password/widget/password_texts.dart';
import 'package:halkyone_app/src/password/widget/password_widgets.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Sets up an account's password in a sheet (ADR 0017), as [mode] says: a
/// new account on [instance] from a device signed out, a password for the
/// signed-in person, whose address the code goes to ([hasHandle]: whether
/// they have a handle, else they choose one), or the reset of the account
/// at [address] once due ([phrase]: the recovery phrase that keeps its
/// keys, else new ones).
/// True once done; the sheet can't be swiped away, as an account half set
/// up would otherwise be left behind unnoticed.
Future<bool> showAccountSetupSheet(
  BuildContext context, {
  required AccountSetupMode mode,
  required String instance,
  String? address,
  bool hasHandle = false,
  String? phrase,
}) async {
  final passwords = AppScope.of(context).passwords;
  final language = mailLanguageOf(context);
  return await showAdaptiveSheet<bool>(
        context,
        swipeable: false,
        builder: (context) => MultiBlocProvider(
          providers: [
            BlocProvider(
              create: (context) => AccountSetupCubit(
                passwords,
                mode: mode,
                language: language,
                address: address,
                hasHandle: hasHandle,
                phrase: phrase,
              ),
            ),
            BlocProvider(
              create: (context) => HandleCheckCubit(
                context.read<AccountSetupCubit>().checkHandle,
              ),
            ),
          ],
          child: _AccountSetup(
            mode: mode,
            instance: instance,
            keepsKeys: phrase != null,
          ),
        ),
      ) ??
      false;
}

class const _AccountSetup({
  required final AccountSetupMode mode,
  required final String instance,
  required final bool keepsKeys,
}) extends StatefulWidget {
  @override
  State<_AccountSetup> createState() => _AccountSetupState();
}

class _AccountSetupState() extends State<_AccountSetup> {
  final _address = TextEditingController();
  final _handle = TextEditingController();
  final _password = TextEditingController();
  final _again = TextEditingController();
  final _code = TextEditingController();
  final _words = [for (var i = 0; i < 3; i++) TextEditingController()];

  @override
  void initState() {
    super.initState();
    // Asked of the instance as it is typed (ADR 0020, D26 and D30).
    _handle.addListener(
      () => context.read<HandleCheckCubit>().typed(_handle.text),
    );
  }

  @override
  void dispose() {
    _address.dispose();
    _handle.dispose();
    _password.dispose();
    _again.dispose();
    _code.dispose();
    for (final word in _words) {
      word.dispose();
    }
    super.dispose();
  }

  AccountSetupCubit get _cubit => context.read<AccountSetupCubit>();

  void _submit(AccountSetupState state) {
    switch (state.step) {
      case AccountSetupStep.address:
        _cubit.addressEntered(_address.text);
      case AccountSetupStep.password:
        _cubit.passwordEntered(_password.text, _again.text);
      case AccountSetupStep.phrase:
        _cubit.phraseWrittenDown();
      case AccountSetupStep.phraseCheck:
        _cubit.phraseChecked([for (final word in _words) word.text]);
      case AccountSetupStep.handle:
        // One the instance refused as it was typed goes nowhere: the field
        // says why.
        if (!context.read<HandleCheckCubit>().state.refuses(_handle.text)) {
          _cubit.handleEntered(_handle.text);
        }
      case AccountSetupStep.mailCode:
        _cubit.mailCodeEntered(_code.text);
      case AccountSetupStep.authenticator:
        _cubit.authenticatorCodeEntered(_code.text);
      case AccountSetupStep.recoveryCodes:
        _cubit.recoveryCodesKept();
      case AccountSetupStep.done:
        Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    return BlocConsumer<AccountSetupCubit, AccountSetupState>(
      listenWhen: (previous, current) => previous.step != current.step,
      listener: (context, state) {
        _code.clear();
        if (state.step == AccountSetupStep.phraseCheck) {
          for (final word in _words) {
            word.clear();
          }
        }
        if (state.step == AccountSetupStep.done) {
          Navigator.of(context).pop(true);
        }
      },
      builder: (context, state) {
        final problem = switch (state.problem) {
          final failed? => passwordProblemText(context, failed),
          null => null,
        };
        return SheetScaffold(
          title: switch (state.step) {
            AccountSetupStep.phrase => l10n.passwordPhraseTitle,
            AccountSetupStep.phraseCheck => l10n.passwordPhraseCheckTitle,
            AccountSetupStep.authenticator => l10n.passwordAuthenticatorTitle,
            AccountSetupStep.recoveryCodes => l10n.passwordRecoveryCodesTitle,
            _ => switch (widget.mode) {
              AccountSetupMode.signUp => l10n.passwordCreateTitle,
              AccountSetupMode.setPassword => l10n.passwordSetUpTitle,
              AccountSetupMode.finishReset => l10n.passwordFinishResetTitle,
            },
          },
          busy: state.busy,
          body: AutofillGroup(child: _body(context, state, problem)),
          footer: state.step == AccountSetupStep.done
              ? null
              : FilledButton(
                  onPressed: state.busy ? null : () => _submit(state),
                  child: state.busy
                      ? const ButtonLoadingIndicator()
                      : Text(switch (state.step) {
                          AccountSetupStep.phrase =>
                            l10n.passwordPhraseWrittenDown,
                          AccountSetupStep.recoveryCodes =>
                            l10n.passwordCodesKept,
                          _ => l10n.passwordContinue,
                        }),
                ),
        );
      },
    );
  }

  Widget _body(
    BuildContext context,
    AccountSetupState state,
    String? problem,
  ) {
    final l10n = HalkyonAppLocalizations.of(context);
    final enabled = !state.busy;
    return switch (state.step) {
      AccountSetupStep.address => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetIntro(switch (widget.mode) {
            AccountSetupMode.signUp => l10n.passwordCreateIntro(
              widget.instance,
            ),
            AccountSetupMode.setPassword => l10n.passwordSetUpIntro,
            AccountSetupMode.finishReset => l10n.passwordFinishResetIntro,
          }),
          AddressField(
            controller: _address,
            enabled: enabled,
            autofocus: true,
            errorText: problem,
            onSubmitted: (_) => _submit(state),
          ),
        ],
      ),
      AccountSetupStep.password =>
        state.busy && problem == null
            ? SheetWorking(message: l10n.passwordMakingKeys)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SheetIntro(switch (widget.mode) {
                    AccountSetupMode.finishReset when widget.keepsKeys =>
                      l10n.passwordFinishResetKeepsKeys,
                    AccountSetupMode.finishReset =>
                      l10n.passwordFinishResetNewKeys,
                    _ => l10n.passwordChooseIntro,
                  }),
                  PasswordField(
                    controller: _password,
                    label: l10n.passwordNewPassword,
                    showsMinimum: true,
                    isNew: true,
                    enabled: enabled,
                    autofocus: true,
                  ),
                  const SizedBox(height: 8),
                  PasswordField(
                    controller: _again,
                    label: l10n.passwordRepeat,
                    isNew: true,
                    enabled: enabled,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(state),
                    errorText: state.passwordsDiffer
                        ? l10n.passwordsDiffer
                        : problem,
                  ),
                ],
              ),
      AccountSetupStep.phrase => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetIntro(l10n.passwordPhraseIntro),
          RecoveryPhraseView(phrase: state.phrase),
        ],
      ),
      AccountSetupStep.phraseCheck => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetIntro(l10n.passwordPhraseCheckIntro),
          PhraseCheckFields(
            positions: state.checked,
            controllers: _words,
            enabled: enabled,
            errorText: state.phraseWrong ? l10n.passwordPhraseWrong : problem,
            onDone: () => _submit(state),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: enabled ? _cubit.phraseShownAgain : null,
              child: Text(l10n.passwordPhraseShowAgain),
            ),
          ),
        ],
      ),
      AccountSetupStep.handle => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetIntro(l10n.passwordHandleIntro(state.address)),
          BlocBuilder<HandleCheckCubit, HandleCheckState>(
            builder: (context, checked) => HandleField(
              controller: _handle,
              checked: checked,
              enabled: enabled,
              autofocus: true,
              errorText: problem,
              errorFor: state.handle,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(state),
            ),
          ),
        ],
      ),
      AccountSetupStep.mailCode => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetIntro(l10n.passwordMailCodeSent(state.address)),
          CodeField(
            controller: _code,
            kind: CodeKind.mail,
            enabled: enabled,
            autofocus: true,
            errorText: problem,
            onSubmitted: (_) => _submit(state),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: enabled ? _cubit.mailCodeResent : null,
              child: Text(l10n.passwordResendCode),
            ),
          ),
        ],
      ),
      AccountSetupStep.authenticator => AuthenticatorSetupView(
        setup: state.authenticator!,
        code: _code,
        enabled: enabled,
        errorText: problem,
        onDone: () => _submit(state),
      ),
      AccountSetupStep.recoveryCodes => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetIntro(l10n.passwordRecoveryCodesIntro),
          RecoveryCodesView(codes: state.recoveryCodes),
          if (problem case final problem?) SheetProblem(problem),
        ],
      ),
      AccountSetupStep.done => const SheetWorking(),
    };
  }
}
