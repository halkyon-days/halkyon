import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/app/app_scope.dart';
import 'package:halkyone_app/src/password/bloc/account_security_cubit.dart';
import 'package:halkyone_app/src/password/widget/password_texts.dart';
import 'package:halkyone_app/src/password/widget/password_widgets.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Deletes the signed-in person's account, which has a password: the
/// password and a code from an authenticator, as changing the password
/// takes (ADR 0017; the second reading), or [byMail], where no second
/// factor works (a setup never finished, or the authenticators' reset taken
/// effect: `AccountSecurity.secondFactorWorks`, as the instance tells it),
/// the password and a code by mail asked for deleting, to the address this
/// device signed in with, or one typed where it doesn't know it (the third
/// reading). Once deleted, the person is signed out here, and the app asks
/// how to start.
Future<void> showDeleteAccountWithPassword(
  BuildContext context, {
  bool byMail = false,
}) => showAdaptiveSheet<void>(
  context,
  swipeable: false,
  builder: (context) => _DeleteAccount(byMail: byMail),
);

class const _DeleteAccount({required final bool byMail})
    extends StatefulWidget {
  @override
  State<_DeleteAccount> createState() => _DeleteAccountState();
}

class _DeleteAccountState() extends State<_DeleteAccount> {
  final _password = TextEditingController();
  final _code = TextEditingController();
  final _address = TextEditingController();
  late final _step = SecurityStepCubit<bool>();

  /// Whether this device knows the account's address; null until read.
  bool? _addressKnown;

  @override
  void initState() {
    super.initState();
    if (widget.byMail) {
      unawaited(
        AppScope.of(context).passwords.addressHere().then((address) {
          if (mounted) {
            setState(() => _addressKnown = address != null);
          }
        }),
      );
    }
  }

  /// The code mailed for deleting, once asked for: its address and request.
  ({String address, String request})? _mailed;

  @override
  void dispose() {
    _password.dispose();
    _code.dispose();
    _address.dispose();
    _step.close();
    super.dispose();
  }

  Future<void> _submit() async {
    final passwords = AppScope.of(context).passwords;
    final language = mailLanguageOf(context);
    final mailed = _mailed;
    if (widget.byMail && mailed == null) {
      // The code first; the password goes with it.
      await _step.run(() async {
        final asked = await passwords.mailDeletionCode(
          language: language,
          address: (_addressKnown ?? false) ? null : _address.text,
        );
        setState(() => _mailed = asked);
        return false;
      });
      return;
    }
    await _step.run(() async {
      await passwords.deleteAccount(
        password: _password.text,
        totpCode: widget.byMail ? null : _code.text,
        request: mailed?.request,
        code: widget.byMail ? _code.text : null,
      );
      return true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return BlocBuilder<SecurityStepCubit<bool>, SecurityStepState<bool>>(
      bloc: _step,
      builder: (context, state) => SheetScaffold(
        title: l10n.accountDeleteTitle,
        busy: state.busy,
        body: AutofillGroup(
          child: state.busy
              ? const SheetWorking()
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SheetIntro(
                      widget.byMail
                          ? l10n.passwordDeleteIntroByMail
                          : l10n.passwordDeleteIntro,
                    ),
                    PasswordField(
                      controller: _password,
                      label: l10n.passwordCurrent,
                      autofocus: true,
                    ),
                    const SizedBox(height: 8),
                    if (widget.byMail &&
                        _mailed == null &&
                        _addressKnown == false) ...[
                      AddressField(controller: _address),
                      const SizedBox(height: 8),
                    ],
                    if (widget.byMail && _mailed == null)
                      if (state.problem case final failed?)
                        Text(
                          passwordProblemText(context, failed),
                          style: TextStyle(color: colors.error),
                        )
                      else
                        const SizedBox.shrink()
                    else ...[
                      if (_mailed case (:final address, request: _))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(l10n.passwordMailCodeSent(address)),
                        ),
                      CodeField(
                        controller: _code,
                        kind: widget.byMail ? CodeKind.mail : CodeKind.totp,
                        errorText: switch (state.problem) {
                          final failed? => passwordProblemText(context, failed),
                          null => null,
                        },
                        onSubmitted: (_) => _submit(),
                      ),
                    ],
                  ],
                ),
        ),
        footer: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: colors.error,
            foregroundColor: colors.onError,
          ),
          onPressed: state.busy ? null : _submit,
          child: Text(
            widget.byMail && _mailed == null
                ? l10n.passwordDeleteSendCode
                : l10n.accountDelete,
          ),
        ),
      ),
    );
  }
}
