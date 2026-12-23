import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/app/app_scope.dart';
import 'package:halkyone_app/src/password/bloc/account_recovery_cubit.dart';
import 'package:halkyone_app/src/password/widget/password_texts.dart';
import 'package:halkyone_app/src/password/widget/password_widgets.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// What getting back into an account goes on with once its sheet closed.
sealed class const AccountRecoveryNext();

/// Signed in: the app goes on as the person.
final class const AccountRecovered() extends AccountRecoveryNext;

/// The reset of the account at [address] is to be finished
/// (`showAccountSetupSheet` with `AccountSetupMode.finishReset`), its keys
/// kept by the recovery [phrase] where given.
final class const FinishAccountReset(
  final String address, {
  final String? phrase,
}) extends AccountRecoveryNext;

/// Gets back into an account without its password in a sheet (ADR 0017):
/// with the recovery phrase, or by a reset of the account, asked for now
/// and finished 72 hours later. Null when it closed otherwise.
Future<AccountRecoveryNext?> showAccountRecoverySheet(BuildContext context) {
  final passwords = AppScope.of(context).passwords;
  final language = mailLanguageOf(context);
  return showAdaptiveSheet<AccountRecoveryNext>(
    context,
    swipeable: false,
    builder: (context) => BlocProvider(
      create: (context) => AccountRecoveryCubit(passwords, language: language),
      child: const _AccountRecovery(),
    ),
  );
}

class const _AccountRecovery() extends StatefulWidget {
  @override
  State<_AccountRecovery> createState() => _AccountRecoveryState();
}

class _AccountRecoveryState() extends State<_AccountRecovery> {
  final _address = TextEditingController();
  final _phrase = TextEditingController();
  final _password = TextEditingController();
  final _again = TextEditingController();
  final _code = TextEditingController();
  var _keepsKeys = false;

  @override
  void dispose() {
    _address.dispose();
    _phrase.dispose();
    _password.dispose();
    _again.dispose();
    _code.dispose();
    super.dispose();
  }

  AccountRecoveryCubit get _cubit => context.read<AccountRecoveryCubit>();

  void _submit(AccountRecoveryState state) {
    switch (state.step) {
      case AccountRecoveryStep.withPhrase:
        _cubit.phraseEntered(
          address: _address.text,
          phrase: _phrase.text,
          password: _password.text,
          again: _again.text,
          code: _code.text,
        );
      case AccountRecoveryStep.startAddress:
        _cubit.startAddressEntered(_address.text);
      case AccountRecoveryStep.startCode:
        _cubit.startCodeEntered(_code.text);
      case AccountRecoveryStep.finishAddress:
        Navigator.of(context).pop(
          FinishAccountReset(
            _address.text.trim(),
            phrase: _keepsKeys ? _phrase.text : null,
          ),
        );
      case AccountRecoveryStep.choose || AccountRecoveryStep.started:
        Navigator.of(context).pop();
      case AccountRecoveryStep.done:
        Navigator.of(context).pop(const AccountRecovered());
    }
  }

  Widget _phraseField(bool enabled, {String? errorText}) =>
      PhraseField(controller: _phrase, enabled: enabled, errorText: errorText);

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    return BlocConsumer<AccountRecoveryCubit, AccountRecoveryState>(
      listenWhen: (previous, current) => previous.step != current.step,
      listener: (context, state) {
        _code.clear();
        if (state.step == AccountRecoveryStep.done) {
          Navigator.of(context).pop(const AccountRecovered());
        }
      },
      builder: (context, state) {
        final enabled = !state.busy;
        final problem = switch (state.problem) {
          final failed? => passwordProblemText(context, failed),
          null => null,
        };
        Widget choice(String title, String hint, AccountRecoveryStep step) =>
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(title),
              subtitle: Text(hint),
              onTap: () => _cubit.chosen(step),
            );
        return SheetScaffold(
          title: l10n.passwordRecoveryTitle,
          busy: state.busy,
          body: AutofillGroup(
            child: switch (state.step) {
              AccountRecoveryStep.choose => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  choice(
                    l10n.passwordRecoveryWithPhrase,
                    l10n.passwordRecoveryWithPhraseHint,
                    AccountRecoveryStep.withPhrase,
                  ),
                  choice(
                    l10n.passwordRecoveryWithoutPhrase,
                    l10n.passwordRecoveryWithoutPhraseHint,
                    AccountRecoveryStep.startAddress,
                  ),
                  choice(
                    l10n.passwordRecoveryFinish,
                    l10n.passwordRecoveryFinishHint,
                    AccountRecoveryStep.finishAddress,
                  ),
                ],
              ),
              AccountRecoveryStep.withPhrase => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SheetIntro(l10n.passwordRecoveryWithPhraseIntro),
                  AddressField(
                    controller: _address,
                    enabled: enabled,
                    autofocus: true,
                  ),
                  const SizedBox(height: 8),
                  _phraseField(enabled),
                  const SizedBox(height: 8),
                  PasswordField(
                    controller: _password,
                    label: l10n.passwordNewPassword,
                    showsMinimum: true,
                    isNew: true,
                    enabled: enabled,
                  ),
                  const SizedBox(height: 8),
                  PasswordField(
                    controller: _again,
                    label: l10n.passwordRepeat,
                    isNew: true,
                    enabled: enabled,
                    errorText: state.passwordsDiffer
                        ? l10n.passwordsDiffer
                        : null,
                  ),
                  const SizedBox(height: 8),
                  CodeField(
                    controller: _code,
                    kind: state.recoveryCode
                        ? CodeKind.recovery
                        : CodeKind.totp,
                    enabled: enabled,
                    errorText: problem,
                    onSubmitted: (_) => _submit(state),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      onPressed: enabled
                          ? () => _cubit.recoveryCodeChosen(
                              chosen: !state.recoveryCode,
                            )
                          : null,
                      child: Text(
                        state.recoveryCode
                            ? l10n.passwordUseTotpCode
                            : l10n.passwordUseRecoveryCode,
                      ),
                    ),
                  ),
                  Text(
                    l10n.passwordRecoveryNoCodeHint,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              AccountRecoveryStep.startAddress => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SheetIntro(l10n.passwordRecoveryStartIntro),
                  AddressField(
                    controller: _address,
                    enabled: enabled,
                    autofocus: true,
                    errorText: problem,
                    onSubmitted: (_) => _submit(state),
                  ),
                ],
              ),
              AccountRecoveryStep.startCode => Column(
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
              AccountRecoveryStep.started => Text(
                l10n.passwordResetStarted(
                  passwordMoment(context, state.resetAt!),
                ),
              ),
              AccountRecoveryStep.finishAddress => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SheetIntro(l10n.passwordFinishResetIntro),
                  AddressField(
                    controller: _address,
                    enabled: enabled,
                    autofocus: true,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _keepsKeys,
                    onChanged: (value) => setState(() => _keepsKeys = value),
                    title: Text(l10n.passwordFinishResetHavePhrase),
                    subtitle: Text(
                      _keepsKeys
                          ? l10n.passwordFinishResetKeepsKeys
                          : l10n.passwordFinishResetNewKeys,
                    ),
                  ),
                  if (_keepsKeys) _phraseField(enabled),
                ],
              ),
              AccountRecoveryStep.done => const SheetWorking(),
            },
          ),
          footer: switch (state.step) {
            AccountRecoveryStep.choose || AccountRecoveryStep.done => null,
            _ => FilledButton(
              onPressed: enabled ? () => _submit(state) : null,
              child: state.busy
                  ? const ButtonLoadingIndicator()
                  : Text(switch (state.step) {
                      AccountRecoveryStep.withPhrase =>
                        l10n.passwordSignInAction,
                      AccountRecoveryStep.startCode => l10n.passwordResetAction,
                      AccountRecoveryStep.started => l10n.passwordDone,
                      _ => l10n.passwordContinue,
                    }),
            ),
          },
        );
      },
    );
  }
}
