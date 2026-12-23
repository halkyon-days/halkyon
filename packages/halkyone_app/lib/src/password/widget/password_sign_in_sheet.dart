import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/app/app_scope.dart';
import 'package:halkyone_app/src/keeping/keep_signed_in_box.dart';
import 'package:halkyone_app/src/password/bloc/password_sign_in_cubit.dart';
import 'package:halkyone_app/src/password/widget/password_texts.dart';
import 'package:halkyone_app/src/password/widget/password_widgets.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// What a sign-in sheet closed with: signed in, or a way to get back in
/// asked for (`showAccountRecoverySheet`).
enum PasswordSignInOutcome() {
  /// Signed in: the app goes on as the person.
  signedIn,

  /// The password is forgotten.
  forgotPassword,
}

/// Signs in with an address, a password and a code from an authenticator
/// (ADR 0017) in a sheet, on the instance [instance] names; also an account
/// never finished, a lost authenticator, and an authenticator to set up
/// before the sign-in is put in place. Null when it closed otherwise.
Future<PasswordSignInOutcome?> showPasswordSignInSheet(
  BuildContext context, {
  required String instance,
}) {
  final passwords = AppScope.of(context).passwords;
  final language = mailLanguageOf(context);
  return withKeepingChoice(
    context,
    () => showAdaptiveSheet<PasswordSignInOutcome>(
      context,
      // A sign-in's steps, or a phrase being typed, mustn't go by a swipe.
      swipeable: false,
      builder: (context) => BlocProvider(
        create: (context) =>
            PasswordSignInCubit(passwords, language: language)
              ..passkeysLooked(),
        child: _PasswordSignIn(instance: instance),
      ),
    ),
    signedIn: (outcome) => outcome == PasswordSignInOutcome.signedIn,
  );
}

class const _PasswordSignIn({required final String instance})
    extends StatefulWidget {
  @override
  State<_PasswordSignIn> createState() => _PasswordSignInState();
}

class _PasswordSignInState() extends State<_PasswordSignIn> {
  final _address = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  final _phrase = TextEditingController();

  /// *Keep me signed in*, unticked at every sign-in (ADR 0046, D14).
  bool _keep = false;

  @override
  void dispose() {
    _address.dispose();
    _password.dispose();
    _code.dispose();
    _phrase.dispose();
    super.dispose();
  }

  PasswordSignInCubit get _cubit => context.read<PasswordSignInCubit>();

  void _submit(PasswordSignInState state) {
    switch (state.step) {
      case PasswordSignInStep.credentials:
        _cubit.credentialsEntered(_address.text, _password.text);
      case PasswordSignInStep.secondFactor:
        _cubit.codeEntered(_code.text);
      case PasswordSignInStep.mailCode:
        _cubit.mailCodeEntered(_code.text);
      case PasswordSignInStep.resetMailCode:
        _cubit.resetMailCodeEntered(_code.text);
      case PasswordSignInStep.resetPhrase:
        _cubit.resetPhraseEntered(_phrase.text);
      case PasswordSignInStep.authenticator:
        _cubit.authenticatorCodeEntered(_code.text);
      case PasswordSignInStep.recoveryCodes:
        _cubit.recoveryCodesKept();
      case PasswordSignInStep.sessionEndedWarning:
        _cubit.warningDismissed();
      case PasswordSignInStep.lostAuthenticator ||
          PasswordSignInStep.resetRequested ||
          PasswordSignInStep.done:
        Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    return BlocConsumer<PasswordSignInCubit, PasswordSignInState>(
      listenWhen: (previous, current) =>
          previous.step != current.step ||
          previous.recoveryCode != current.recoveryCode,
      listener: (context, state) {
        // Each step takes its own code.
        _code.clear();
        if (state.step == PasswordSignInStep.done) {
          Navigator.of(context).pop(PasswordSignInOutcome.signedIn);
        }
      },
      builder: (context, state) {
        final problem = switch (state.problem) {
          final failed? => passwordProblemText(context, failed),
          null => null,
        };
        return SheetScaffold(
          title: switch (state.step) {
            PasswordSignInStep.authenticator => l10n.passwordAuthenticatorTitle,
            PasswordSignInStep.recoveryCodes => l10n.passwordRecoveryCodesTitle,
            PasswordSignInStep.sessionEndedWarning => l10n.passwordWarningTitle,
            PasswordSignInStep.lostAuthenticator ||
            PasswordSignInStep.resetMailCode ||
            PasswordSignInStep.resetPhrase ||
            PasswordSignInStep.resetRequested =>
              l10n.passwordLostAuthenticatorTitle,
            _ => l10n.passwordSignInTitle,
          },
          busy: state.busy,
          body: AutofillGroup(child: _body(context, state, problem)),
          footer: _footer(context, state),
        );
      },
    );
  }

  Widget _body(
    BuildContext context,
    PasswordSignInState state,
    String? problem,
  ) {
    final l10n = HalkyonAppLocalizations.of(context);
    final enabled = !state.busy;
    if (state.busy &&
        state.step == PasswordSignInStep.credentials &&
        problem == null) {
      return SheetWorking(message: l10n.passwordUnlocking);
    }
    return switch (state.step) {
      PasswordSignInStep.credentials => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetIntro(l10n.passwordSignInIntro(widget.instance)),
          if (state.passkeysHere) ...[
            OutlinedButton.icon(
              onPressed: enabled ? _cubit.passkeyChosen : null,
              icon: const Icon(LucideIcons.keyRound),
              label: Text(l10n.passwordPasskeySignIn),
            ),
            const SizedBox(height: 16),
          ],
          AddressField(
            controller: _address,
            enabled: enabled,
            autofocus: true,
          ),
          const SizedBox(height: 8),
          PasswordField(
            controller: _password,
            label: l10n.passwordPassword,
            enabled: enabled,
            errorText: problem,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(state),
          ),
          KeepSignedInBox(
            value: _keep,
            enabled: enabled,
            onChanged: (kept) => setState(() => _keep = kept),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: enabled
                  ? () => Navigator.of(
                      context,
                    ).pop(PasswordSignInOutcome.forgotPassword)
                  : null,
              child: Text(l10n.passwordForgot),
            ),
          ),
        ],
      ),
      PasswordSignInStep.secondFactor => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetIntro(
            state.recoveryCode
                ? l10n.passwordRecoveryCodeIntro
                : l10n.passwordSecondFactorIntro(widget.instance),
          ),
          CodeField(
            controller: _code,
            kind: state.recoveryCode ? CodeKind.recovery : CodeKind.totp,
            enabled: enabled,
            autofocus: true,
            errorText: problem,
            onSubmitted: (_) => _submit(state),
          ),
          Wrap(
            spacing: 8,
            children: [
              TextButton(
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
              TextButton(
                onPressed: enabled ? _cubit.authenticatorLost : null,
                child: Text(l10n.passwordLostAuthenticator),
              ),
              TextButton(
                onPressed: enabled ? _cubit.noAuthenticatorYet : null,
                child: Text(l10n.passwordNoAuthenticatorYet),
              ),
              TextButton(
                onPressed: enabled ? _cubit.backToCredentials : null,
                child: Text(l10n.passwordOtherPassword),
              ),
            ],
          ),
        ],
      ),
      PasswordSignInStep.mailCode || PasswordSignInStep.resetMailCode => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetIntro(
            state.step == PasswordSignInStep.mailCode
                ? l10n.passwordUnfinishedIntro(state.address)
                : l10n.passwordMailCodeSent(state.address),
          ),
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
      PasswordSignInStep.lostAuthenticator => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetIntro(l10n.passwordLostAuthenticatorIntro),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.passwordResetWithMail),
            subtitle: Text(l10n.passwordResetWithMailHint(state.address)),
            onTap: enabled ? _cubit.resetByMailChosen : null,
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.passwordResetWithPhrase),
            subtitle: Text(l10n.passwordResetWithPhraseHint),
            onTap: enabled ? _cubit.resetByPhraseChosen : null,
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.passwordSignInWithoutCode),
            subtitle: Text(l10n.passwordSignInWithoutCodeHint),
            onTap: enabled ? _cubit.withoutCodeChosen : null,
          ),
          if (problem case final problem?) SheetProblem(problem),
        ],
      ),
      PasswordSignInStep.resetPhrase => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetIntro(l10n.passwordPhraseFieldIntro),
          PhraseField(
            controller: _phrase,
            enabled: enabled,
            autofocus: true,
            minLines: 3,
            errorText: problem,
          ),
        ],
      ),
      PasswordSignInStep.resetRequested => Text(
        l10n.passwordAuthenticatorResetAt(
          passwordMoment(context, state.resetAt!),
        ),
      ),
      PasswordSignInStep.authenticator => AuthenticatorSetupView(
        setup: state.authenticator!,
        code: _code,
        enabled: enabled,
        errorText: problem,
        onDone: () => _submit(state),
      ),
      PasswordSignInStep.recoveryCodes => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SheetIntro(l10n.passwordRecoveryCodesIntro),
          RecoveryCodesView(codes: state.recoveryCodes),
          if (problem case final problem?) SheetProblem(problem),
        ],
      ),
      PasswordSignInStep.sessionEndedWarning => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.passwordWarningBody(
              passwordMoment(context, state.sessionEndedAt!),
            ),
          ),
          if (problem case final problem?) SheetProblem(problem),
        ],
      ),
      PasswordSignInStep.done => const SheetWorking(),
    };
  }

  Widget? _footer(BuildContext context, PasswordSignInState state) {
    final l10n = HalkyonAppLocalizations.of(context);
    final label = switch (state.step) {
      PasswordSignInStep.credentials => l10n.passwordContinue,
      PasswordSignInStep.secondFactor ||
      PasswordSignInStep.mailCode => l10n.passwordSignInAction,
      PasswordSignInStep.resetMailCode ||
      PasswordSignInStep.resetPhrase => l10n.passwordResetAction,
      PasswordSignInStep.authenticator => l10n.passwordContinue,
      PasswordSignInStep.recoveryCodes => l10n.passwordCodesKept,
      PasswordSignInStep.resetRequested => l10n.passwordDone,
      PasswordSignInStep.sessionEndedWarning => l10n.passwordWarningDismiss,
      PasswordSignInStep.lostAuthenticator => null,
      PasswordSignInStep.done => null,
    };
    if (label == null) {
      return state.step == PasswordSignInStep.lostAuthenticator
          ? OutlinedButton(
              onPressed: state.busy ? null : _cubit.backToCode,
              child: Text(l10n.passwordBack),
            )
          : null;
    }
    final submit = FilledButton(
      onPressed: state.busy ? null : () => _submit(state),
      child: state.busy ? const ButtonLoadingIndicator() : Text(label),
    );
    if (state.step != PasswordSignInStep.sessionEndedWarning) {
      return submit;
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        submit,
        const SizedBox(height: 8),
        TextButton(
          onPressed: state.busy ? null : _cubit.warningKept,
          child: Text(l10n.passwordWarningLater),
        ),
      ],
    );
  }
}
