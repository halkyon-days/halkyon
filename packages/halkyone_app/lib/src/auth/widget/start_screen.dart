import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/app/app_frame.dart';
import 'package:halkyone_app/src/app/app_scope.dart';
import 'package:halkyone_app/src/auth/model/sign_ups.dart';
import 'package:halkyone_app/src/instance/instance_scope.dart';
import 'package:halkyone_app/src/instance/widget/account_switcher_sheet.dart';
import 'package:halkyone_app/src/password/bloc/account_setup_cubit.dart';
import 'package:halkyone_app/src/password/model/password_failed.dart';
import 'package:halkyone_app/src/password/widget/account_recovery_sheet.dart';
import 'package:halkyone_app/src/password/widget/account_setup_sheet.dart';
import 'package:halkyone_app/src/password/widget/password_sign_in_sheet.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// How to start while nobody is signed in: on the instance in use, signing
/// in with a password or creating an account where it offers password
/// sign-in (ADR 0017), the only way in (Halkyon's ADR 0055); or on another
/// instance. There is no starting without an account (ADR 0020,
/// D4): an instance offering no way to create one says so, and one out of
/// reach is asked again. Nothing is made until the person chooses. Where
/// new accounts wait for the operator's approval, or none are made
/// (Halkyon's ADR 0021, D19), it says so first.
class const StartScreen({super.key}) extends StatefulWidget {
  @override
  State<StartScreen> createState() => _StartScreenState();
}

typedef _Offers = ({bool reached, bool password, SignUps signUps});

class _StartScreenState() extends State<StartScreen> {
  late Future<_Offers> _offers = _ask();

  /// What the instance offers, each asked on its own: one that fails offers
  /// nothing, and an instance whose password sign-in didn't answer is out
  /// of reach.
  Future<_Offers> _ask() async {
    final dependencies = AppScope.of(context);
    Future<bool?> passwords() async {
      try {
        return await dependencies.passwords.offers();
      } on PasswordFailed {
        return null;
      }
    }

    // Unknown, as from an instance out of reach: the instance refuses what
    // it doesn't take all the same.
    Future<SignUps> signUps() async {
      try {
        return await dependencies.auth.signUps();
      } on Exception {
        return SignUps.open;
      }
    }

    final (passwordOffered, signUpsTaken) = await (passwords(), signUps()).wait;
    return (
      reached: passwordOffered != null,
      password: passwordOffered ?? false,
      signUps: signUpsTaken,
    );
  }

  /// Signs in with a password; a forgotten one leads to getting back in,
  /// and a reset to finish to the account's setup. Signed in, the person's
  /// app takes this screen's place.
  Future<void> _signIn(String instance) async {
    final outcome = await showPasswordSignInSheet(context, instance: instance);
    if (outcome != PasswordSignInOutcome.forgotPassword || !mounted) {
      return;
    }
    final next = await showAccountRecoverySheet(context);
    if (next case FinishAccountReset(:final address, :final phrase)
        when mounted) {
      await showAccountSetupSheet(
        context,
        mode: AccountSetupMode.finishReset,
        instance: instance,
        address: address,
        phrase: phrase,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    final instance =
        InstanceScope.maybeOf(context)?.choice.current?.name ??
        AppScope.of(context).serverName;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: FutureBuilder(
                future: _offers,
                builder: (context, offers) {
                  final heading = [
                    Text(
                      AppFrameScope.of(context).name(context),
                      style: theme.textTheme.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(l10n.startOn(instance), textAlign: TextAlign.center),
                    const SizedBox(height: 24),
                  ];
                  final otherInstance = [
                    if (InstanceScope.maybeOf(context)?.choice.switchable ??
                        false) ...[
                      const SizedBox(height: 24),
                      TextButton(
                        onPressed: () => showAccountSwitcher(context),
                        child: Text(l10n.startOtherInstance),
                      ),
                    ],
                  ];
                  final asked = offers.data;
                  if (asked == null) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ...heading,
                        const Center(child: AppLoadingIndicator()),
                      ],
                    );
                  }
                  final (:reached, :password, :signUps) = asked;
                  if (!reached) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ...heading,
                        Text(
                          l10n.sessionUnreachable,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () => setState(() {
                            _offers = _ask();
                          }),
                          child: Text(l10n.tryAgain),
                        ),
                        ...otherInstance,
                      ],
                    );
                  }
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ...heading,
                      if (!password) ...[
                        Text(
                          l10n.startNoWay(instance),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                      ] else if (switch (signUps) {
                            SignUps.approval => l10n.startSignUpsApproved(
                              instance,
                            ),
                            SignUps.closed => l10n.startSignUpsClosed(instance),
                            SignUps.open => null,
                          }
                          case final signUpsNote?) ...[
                        Text(signUpsNote, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                      ],
                      if (password) ...[
                        FilledButton(
                          onPressed: () => _signIn(instance),
                          child: Text(l10n.startSignIn),
                        ),
                        const SizedBox(height: 8),
                        if (signUps != SignUps.closed) ...[
                          OutlinedButton(
                            onPressed: () => showAccountSetupSheet(
                              context,
                              mode: AccountSetupMode.signUp,
                              instance: instance,
                            ),
                            child: Text(l10n.startCreateAccount),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ],
                      ...otherInstance,
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
