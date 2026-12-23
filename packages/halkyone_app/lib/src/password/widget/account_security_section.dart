import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/app/app_scope.dart';
import 'package:halkyone_app/src/instance/instance_scope.dart';
import 'package:halkyone_app/src/password/bloc/account_security_cubit.dart';
import 'package:halkyone_app/src/password/bloc/account_setup_cubit.dart';
import 'package:halkyone_app/src/password/data/password_repository.dart';
import 'package:halkyone_app/src/password/model/account_authenticator.dart';
import 'package:halkyone_app/src/password/model/account_passkey.dart';
import 'package:halkyone_app/src/password/model/account_security.dart';
import 'package:halkyone_app/src/password/model/password_failed.dart';
import 'package:halkyone_app/src/password/widget/account_setup_sheet.dart';
import 'package:halkyone_app/src/password/widget/password_texts.dart';
import 'package:halkyone_app/src/password/widget/password_widgets.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// What keeps the signed-in person's account (ADR 0017), as an app's
/// account part shows it: setting up a password (for one with an address,
/// which proves them), finishing the setup with an authenticator, and,
/// once set up, changing the password, the authenticators, new recovery
/// codes and a new recovery phrase. Nothing where the instance offers no
/// password sign-in and the person has none.
class const AccountSecuritySection({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        AccountSecurityCubit(AppScope.of(context).passwords)..load(),
    child: const _AccountSecurity(),
  );
}

class const _AccountSecurity() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = context.watch<AccountSecurityCubit>().state;
    final security = state.security;
    if (security == null) {
      return state.failed
          ? ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.passwordSectionFailed),
              trailing: TextButton(
                onPressed: () => context.read<AccountSecurityCubit>().load(),
                child: Text(l10n.tryAgain),
              ),
            )
          : const SizedBox.shrink();
    }
    if (!security.offered && !security.hasPassword) {
      return const SizedBox.shrink();
    }
    final note = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final keysMissing = security.keysHere
        ? null
        : Text(l10n.passwordSectionKeysMissing, style: note);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.passwordSectionTitle, style: theme.textTheme.titleSmall),
        if (security.sessionEndedAt case final ended?)
          _SessionEndedWarning(ended),
        if (security.authenticatorResetAt != null ||
            security.accountResetAt != null)
          _ResetsWaiting(
            authenticatorAt: security.authenticatorResetAt,
            accountAt: security.accountResetAt,
            onCallOff: () =>
                _show(context, (context) => const _CallOffResets()),
          ),
        if (!security.hasPassword) ...[
          // A code mailed to their address proves the person: one without
          // has none to prove (ADR 0020, D36).
          if (security.hasAddress)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(LucideIcons.keyRound),
              title: ExplainedTitle(
                l10n.passwordSectionSetUp,
                help: l10n.passwordSectionSetUpHint,
              ),
              onTap: () => _setUp(context, security),
            ),
        ] else if (!security.finished)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(LucideIcons.smartphone),
            title: Text(l10n.passwordSectionUnfinished),
            subtitle: Text(l10n.passwordSectionUnfinishedHint),
            onTap: () => _addAuthenticator(context, security),
          )
        else ...[
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(LucideIcons.keyRound),
            title: Text(l10n.passwordSectionChange),
            subtitle: keysMissing,
            enabled: security.keysHere,
            onTap: () => _show(context, (context) => const _ChangePassword()),
          ),
          for (final authenticator in security.authenticators)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(LucideIcons.smartphone),
              title: Text(
                authenticator.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: authenticator.confirmed
                  ? null
                  : Text(l10n.passwordSectionNotConfirmed),
              trailing: IconButton(
                tooltip: l10n.passwordSectionRemoveAction,
                icon: const Icon(LucideIcons.trash2),
                onPressed: () => _show(
                  context,
                  (context) => _RemoveAuthenticator(authenticator),
                ),
              ),
            ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(LucideIcons.plus),
            title: Text(l10n.passwordSectionAddAuthenticator),
            onTap: () => _addAuthenticator(context, security),
          ),
          for (final passkey in security.passkeys)
            _PasskeyTile(
              passkey,
              onRemove: () =>
                  _show(context, (context) => _RemovePasskey(passkey)),
            ),
          if (security.passkeysHere)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(LucideIcons.plus),
              title: Text(l10n.passkeysAdd),
              subtitle: keysMissing,
              enabled: security.keysHere,
              onTap: () => _show(context, (context) => const _AddPasskey()),
            ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(LucideIcons.listOrdered),
            title: Text(l10n.passwordSectionRecoveryCodes),
            subtitle: Text(l10n.passwordSectionRecoveryCodesHint),
            onTap: () => _show(context, (context) => const _NewRecoveryCodes()),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(LucideIcons.scrollText),
            title: Text(l10n.passwordSectionNewPhrase),
            subtitle: keysMissing ?? Text(l10n.passwordSectionPhraseHint),
            enabled: security.keysHere,
            onTap: () => _show(context, (context) => const _NewPhrase()),
          ),
        ],
      ],
    );
  }

  /// A password for the signed-in person, then the section anew.
  Future<void> _setUp(BuildContext context, AccountSecurity security) async {
    final cubit = context.read<AccountSecurityCubit>();
    final instance =
        InstanceScope.maybeOf(context)?.choice.current?.name ??
        AppScope.of(context).serverName;
    // The address this device knows the person by, which the code goes to;
    // the setup asks for it where the device doesn't know it.
    final address = await AppScope.of(context).auth.emailAddress();
    if (!context.mounted) {
      return;
    }
    await showAccountSetupSheet(
      context,
      mode: AccountSetupMode.setPassword,
      instance: instance,
      hasHandle: security.hasHandle,
      address: address,
    );
    await cubit.load();
  }

  Future<void> _addAuthenticator(
    BuildContext context,
    AccountSecurity security,
  ) async {
    final address = await AppScope.of(context).auth.emailAddress();
    if (!context.mounted) {
      return;
    }
    await _show(
      context,
      (context) => _AddAuthenticator(
        label: address ?? '',
        needsExistingCode: security.finished,
      ),
    );
  }

  /// [builder]'s sheet over the section, which reads anew once it closes.
  Future<void> _show(BuildContext context, WidgetBuilder builder) async {
    final cubit = context.read<AccountSecurityCubit>();
    await showAdaptiveSheet<void>(
      context,
      swipeable: false,
      builder: builder,
    );
    await cubit.load();
  }
}

PasswordRepository _passwordsOf(BuildContext context) =>
    AppScope.of(context).passwords;

String? _problemOf(BuildContext context, SecurityStepState<Object?> state) =>
    switch (state.problem) {
      final failed? => passwordProblemText(context, failed),
      null => null,
    };

/// Changes the password: the current one, the new one twice, and a code.
/// The warning that a session of the account was ended at [_ended] for ten
/// wrong proofs in a row, with a way to dismiss it (the session alone does;
/// changing the password, right below, clears it too).
class const _SessionEndedWarning(final DateTime _ended) extends StatefulWidget {
  @override
  State<_SessionEndedWarning> createState() => _SessionEndedWarningState();
}

class _SessionEndedWarningState() extends State<_SessionEndedWarning> {
  late final _step = SecurityStepCubit<bool>();

  @override
  void dispose() {
    _step.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    return BlocBuilder<SecurityStepCubit<bool>, SecurityStepState<bool>>(
      bloc: _step,
      builder: (context, state) => AlertBox(
        title: l10n.passwordWarningTitle,
        lines: [
          l10n.passwordWarningBody(passwordMoment(context, widget._ended)),
        ],
        problem: switch (state.problem) {
          final failed? => passwordProblemText(context, failed),
          null => null,
        },
        actions: [
          TextButton(
            onPressed: state.busy
                ? null
                : () => _step.run(() async {
                    await AppScope.of(
                      context,
                    ).passwords.dismissSessionEndedWarning();
                    return true;
                  }),
            child: Text(l10n.passwordWarningDismiss),
          ),
        ],
      ),
    );
  }
}

class const _ChangePassword() extends StatefulWidget {
  @override
  State<_ChangePassword> createState() => _ChangePasswordState();
}

class _ChangePasswordState() extends State<_ChangePassword> {
  final _old = TextEditingController();
  final _new = TextEditingController();
  final _again = TextEditingController();
  final _code = TextEditingController();
  late final _step = SecurityStepCubit<bool>();

  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    _again.dispose();
    _code.dispose();
    _step.close();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = HalkyonAppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    if (_new.text != _again.text) {
      _step.mismatched();
      return;
    }
    final passwords = _passwordsOf(context);
    if (await _step.run(() async {
      await passwords.changePassword(
        oldPassword: _old.text,
        newPassword: _new.text,
        totpCode: _code.text,
      );
      return true;
    })) {
      navigator.pop();
      messenger.showSnackBar(SnackBar(content: Text(l10n.passwordChanged)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    return BlocBuilder<SecurityStepCubit<bool>, SecurityStepState<bool>>(
      bloc: _step,
      builder: (context, state) => SheetScaffold(
        title: l10n.passwordChangeTitle,
        busy: state.busy,
        body: AutofillGroup(
          child: state.busy
              ? SheetWorking(message: l10n.passwordMakingKeys)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SheetIntro(l10n.passwordChangeIntro),
                    PasswordField(
                      controller: _old,
                      label: l10n.passwordCurrent,
                      autofocus: true,
                    ),
                    const SizedBox(height: 8),
                    PasswordField(
                      controller: _new,
                      label: l10n.passwordNewPassword,
                      showsMinimum: true,
                      isNew: true,
                    ),
                    const SizedBox(height: 8),
                    PasswordField(
                      controller: _again,
                      label: l10n.passwordRepeat,
                      isNew: true,
                      errorText: state.mismatch ? l10n.passwordsDiffer : null,
                    ),
                    const SizedBox(height: 8),
                    CodeField(
                      controller: _code,
                      kind: CodeKind.totp,
                      errorText: _problemOf(context, state),
                      onSubmitted: (_) => _submit(),
                    ),
                  ],
                ),
        ),
        footer: FilledButton(
          onPressed: state.busy ? null : _submit,
          child: Text(l10n.passwordChangeAction),
        ),
      ),
    );
  }
}

/// Removes an authenticator: a confirmed one for the password and a code.
class const _RemoveAuthenticator(final AccountAuthenticator authenticator)
    extends StatefulWidget {
  @override
  State<_RemoveAuthenticator> createState() => _RemoveAuthenticatorState();
}

class _RemoveAuthenticatorState() extends State<_RemoveAuthenticator> {
  final _password = TextEditingController();
  final _code = TextEditingController();
  late final _step = SecurityStepCubit<bool>();

  @override
  void dispose() {
    _password.dispose();
    _code.dispose();
    _step.close();
    super.dispose();
  }

  Future<void> _submit() async {
    final navigator = Navigator.of(context);
    final passwords = _passwordsOf(context);
    final authenticator = widget.authenticator;
    if (await _step.run(() async {
      await passwords.removeAuthenticator(
        authenticator.id,
        password: authenticator.confirmed ? _password.text : null,
        code: authenticator.confirmed ? _code.text : null,
      );
      return true;
    })) {
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    return BlocBuilder<SecurityStepCubit<bool>, SecurityStepState<bool>>(
      bloc: _step,
      builder: (context, state) => SheetScaffold(
        title: l10n.passwordSectionRemove(widget.authenticator.name),
        busy: state.busy,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.authenticator.confirmed) ...[
              SheetIntro(l10n.passwordSectionRemoveIntro),
              PasswordField(
                controller: _password,
                label: l10n.passwordCurrent,
                autofocus: true,
              ),
              const SizedBox(height: 8),
              CodeField(
                controller: _code,
                kind: CodeKind.totp,
                errorText: _problemOf(context, state),
                onSubmitted: (_) => _submit(),
              ),
            ] else if (_problemOf(context, state) case final problem?)
              SheetProblem(problem),
          ],
        ),
        footer: FilledButton(
          onPressed: state.busy ? null : _submit,
          child: state.busy
              ? const ButtonLoadingIndicator()
              : Text(l10n.passwordSectionRemoveAction),
        ),
      ),
    );
  }
}

String _passkeyName(HalkyonAppLocalizations l10n, AccountPasskey passkey) =>
    passkey.provider ?? l10n.passkeysOther;

/// One of the account's passkeys: its password manager, the host it signs in
/// on, and when it was added and last used.
class const _PasskeyTile(
  final AccountPasskey passkey, {
  required final VoidCallback onRemove,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    final date = DateFormat.yMMMMd(l10n.localeName);
    final added = date.format(passkey.addedAt.toLocal());
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(LucideIcons.fingerprintPattern),
      title: Text(_passkeyName(l10n, passkey)),
      subtitle: Text(
        l10n.passwordPasskeyOn(
          passkey.host,
          switch (passkey.lastUsedAt) {
            final used? => l10n.passkeysUsed(
              added,
              date.format(used.toLocal()),
            ),
            null => l10n.passkeysAdded(added),
          },
        ),
      ),
      trailing: IconButton(
        tooltip: l10n.passkeysRemove,
        icon: const Icon(LucideIcons.trash2),
        onPressed: onRemove,
      ),
    );
  }
}

/// Removes a passkey, for the password and a code.
class const _RemovePasskey(final AccountPasskey passkey)
    extends StatefulWidget {
  @override
  State<_RemovePasskey> createState() => _RemovePasskeyState();
}

class _RemovePasskeyState() extends State<_RemovePasskey> {
  final _password = TextEditingController();
  final _code = TextEditingController();
  late final _step = SecurityStepCubit<bool>();

  @override
  void dispose() {
    _password.dispose();
    _code.dispose();
    _step.close();
    super.dispose();
  }

  Future<void> _submit() async {
    final navigator = Navigator.of(context);
    final passwords = _passwordsOf(context);
    if (await _step.run(() async {
      await passwords.removePasskey(
        widget.passkey.id,
        password: _password.text,
        code: _code.text,
      );
      return true;
    })) {
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    return BlocBuilder<SecurityStepCubit<bool>, SecurityStepState<bool>>(
      bloc: _step,
      builder: (context, state) => SheetScaffold(
        title: l10n.passwordPasskeyRemoveTitle(
          _passkeyName(l10n, widget.passkey),
        ),
        busy: state.busy,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SheetIntro(l10n.passwordPasskeyRemoveIntro),
            _OwnerFields(
              password: _password,
              code: _code,
              errorText: _problemOf(context, state),
              onSubmitted: _submit,
            ),
          ],
        ),
        footer: FilledButton(
          onPressed: state.busy ? null : _submit,
          child: state.busy
              ? const ButtonLoadingIndicator()
              : Text(l10n.passkeysRemove),
        ),
      ),
    );
  }
}

/// The password and a code from the authenticator, the owner's proof.
class const _OwnerFields({
  required final TextEditingController password,
  required final TextEditingController code,
  required final String? errorText,
  required final VoidCallback onSubmitted,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PasswordField(
        controller: password,
        label: HalkyonAppLocalizations.of(context).passwordCurrent,
        autofocus: true,
      ),
      const SizedBox(height: 8),
      CodeField(
        controller: code,
        kind: CodeKind.totp,
        errorText: errorText,
        onSubmitted: (_) => onSubmitted(),
      ),
    ],
  );
}

/// Adds a passkey (ADR 0084, D15): the device makes it, then the password and
/// a code add it to the account; one made stays while a code is mistyped.
class const _AddPasskey() extends StatefulWidget {
  @override
  State<_AddPasskey> createState() => _AddPasskeyState();
}

class _AddPasskeyState() extends State<_AddPasskey> {
  final _password = TextEditingController();
  final _code = TextEditingController();
  late final _step = SecurityStepCubit<NewPasskey>();

  @override
  void dispose() {
    _password.dispose();
    _code.dispose();
    _step.close();
    super.dispose();
  }

  Future<void> _submit() async {
    final passwords = _passwordsOf(context);
    final made = _step.state.result;
    if (made == null) {
      await _step.run(passwords.makePasskey);
      return;
    }
    final navigator = Navigator.of(context);
    if (await _step.run(() async {
      await passwords.keepPasskey(
        made,
        password: _password.text,
        code: _code.text,
      );
      return made;
    })) {
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    return BlocBuilder<
      SecurityStepCubit<NewPasskey>,
      SecurityStepState<NewPasskey>
    >(
      bloc: _step,
      builder: (context, state) {
        final made = state.result != null;
        final problem = _problemOf(context, state);
        return SheetScaffold(
          title: l10n.passwordPasskeyAddTitle,
          busy: state.busy,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SheetIntro(
                made
                    ? l10n.passwordPasskeyConfirmIntro
                    : l10n.passwordPasskeyAddIntro,
              ),
              if (made)
                _OwnerFields(
                  password: _password,
                  code: _code,
                  errorText: problem,
                  onSubmitted: _submit,
                )
              else if (problem != null)
                SheetProblem(problem),
            ],
          ),
          footer: FilledButton(
            onPressed: state.busy ? null : _submit,
            child: state.busy
                ? const ButtonLoadingIndicator()
                : Text(made ? l10n.passkeysAdd : l10n.passwordPasskeyMake),
          ),
        );
      },
    );
  }
}

/// Adds an authenticator: its QR code, its code and, where one is confirmed
/// already, the password and a code from that one; the first one's recovery
/// codes.
class const _AddAuthenticator({
  required final String label,
  required final bool needsExistingCode,
}) extends StatefulWidget {
  @override
  State<_AddAuthenticator> createState() => _AddAuthenticatorState();
}

class _AddAuthenticatorState() extends State<_AddAuthenticator> {
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _existing = TextEditingController();
  late final AddAuthenticatorCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = AddAuthenticatorCubit(
      _passwordsOf(context),
      label: widget.label,
      name: 'Authenticator',
      needsExistingCode: widget.needsExistingCode,
    )..start();
  }

  @override
  void dispose() {
    _code.dispose();
    _password.dispose();
    _existing.dispose();
    _cubit.close();
    super.dispose();
  }

  void _submit(AddAuthenticatorState state) {
    switch (state.step) {
      case AddAuthenticatorStep.code:
        _cubit.codeEntered(
          _code.text,
          password: _password.text,
          existingCode: _existing.text,
        );
      case AddAuthenticatorStep.recoveryCodes ||
          AddAuthenticatorStep.done ||
          AddAuthenticatorStep.enrolling:
        Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    return BlocConsumer<AddAuthenticatorCubit, AddAuthenticatorState>(
      bloc: _cubit,
      listener: (context, state) {
        if (state.step == AddAuthenticatorStep.done) {
          Navigator.of(context).pop();
        }
      },
      builder: (context, state) {
        final problem = switch (state.problem) {
          final failed? => passwordProblemText(context, failed),
          null => null,
        };
        return SheetScaffold(
          title: state.step == AddAuthenticatorStep.recoveryCodes
              ? l10n.passwordRecoveryCodesTitle
              : l10n.passwordAuthenticatorTitle,
          busy: state.busy,
          body: switch (state.step) {
            AddAuthenticatorStep.enrolling => switch (problem) {
              final problem? => SheetProblem(problem),
              null => const SheetWorking(),
            },
            AddAuthenticatorStep.code => AuthenticatorSetupView(
              setup: state.setup!,
              code: _code,
              // The owner's password always: a session alone adds no
              // authenticator, the first included (the fourth reading).
              password: _password,
              existingCode: widget.needsExistingCode ? _existing : null,
              enabled: !state.busy,
              // The new one's own code under it; the owner's proof (the
              // password and the code from another) under that.
              errorText: state.problem?.problem == PasswordProblem.wrongCode
                  ? problem
                  : null,
              existingErrorText:
                  state.problem?.problem == PasswordProblem.wrongCode
                  ? null
                  : problem,
              onDone: () => _submit(state),
            ),
            AddAuthenticatorStep.recoveryCodes => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SheetIntro(l10n.passwordRecoveryCodesIntro),
                RecoveryCodesView(codes: state.recoveryCodes),
              ],
            ),
            AddAuthenticatorStep.done => const SheetWorking(),
          },
          footer: state.step == AddAuthenticatorStep.enrolling
              ? null
              : FilledButton(
                  onPressed: state.busy ? null : () => _submit(state),
                  child: state.busy
                      ? const ButtonLoadingIndicator()
                      : Text(
                          state.step == AddAuthenticatorStep.recoveryCodes
                              ? l10n.passwordCodesKept
                              : l10n.passwordContinue,
                        ),
                ),
        );
      },
    );
  }
}

/// The resets of the account waiting, each with when it takes effect, and
/// a way to call them off (the full reading's H1: an owner held out of
/// signing in by codes made to wait still calls them off here).
class const _ResetsWaiting({
  required final DateTime? authenticatorAt,
  required final DateTime? accountAt,
  required final VoidCallback onCallOff,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    return AlertBox(
      title: l10n.passwordResetsTitle,
      lines: [
        if (authenticatorAt case final at?)
          l10n.passwordResetsAuthenticator(passwordMoment(context, at)),
        if (accountAt case final at?)
          l10n.passwordResetsAccount(passwordMoment(context, at)),
      ],
      actions: [
        TextButton(
          onPressed: onCallOff,
          child: Text(l10n.passwordResetsCallOff),
        ),
      ],
    );
  }
}

/// Calls off every reset waiting, for the password and a code.
class const _CallOffResets() extends StatefulWidget {
  @override
  State<_CallOffResets> createState() => _CallOffResetsState();
}

class _CallOffResetsState() extends State<_CallOffResets> {
  final _password = TextEditingController();
  final _code = TextEditingController();
  late final _step = SecurityStepCubit<bool>();

  @override
  void dispose() {
    _password.dispose();
    _code.dispose();
    _step.close();
    super.dispose();
  }

  Future<void> _submit() async {
    final passwords = _passwordsOf(context);
    final navigator = Navigator.of(context);
    if (await _step.run(() async {
      await passwords.callOffResets(
        password: _password.text,
        code: _code.text,
      );
      return true;
    })) {
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    return BlocBuilder<SecurityStepCubit<bool>, SecurityStepState<bool>>(
      bloc: _step,
      builder: (context, state) => SheetScaffold(
        title: l10n.passwordCallOffTitle,
        busy: state.busy,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SheetIntro(l10n.passwordCallOffIntro),
            PasswordField(
              controller: _password,
              label: l10n.passwordCurrent,
              autofocus: true,
            ),
            const SizedBox(height: 8),
            CodeField(
              controller: _code,
              kind: CodeKind.totp,
              errorText: _problemOf(context, state),
              onSubmitted: (_) => _submit(),
            ),
          ],
        ),
        footer: FilledButton(
          onPressed: state.busy ? null : _submit,
          child: state.busy
              ? const ButtonLoadingIndicator()
              : Text(l10n.passwordResetsCallOff),
        ),
      ),
    );
  }
}

/// New recovery codes for the password and a code: shown once.
class const _NewRecoveryCodes() extends StatefulWidget {
  @override
  State<_NewRecoveryCodes> createState() => _NewRecoveryCodesState();
}

class _NewRecoveryCodesState() extends State<_NewRecoveryCodes> {
  final _password = TextEditingController();
  final _code = TextEditingController();
  late final _step = SecurityStepCubit<List<String>>();

  @override
  void dispose() {
    _password.dispose();
    _code.dispose();
    _step.close();
    super.dispose();
  }

  Future<void> _submit() async {
    final passwords = _passwordsOf(context);
    await _step.run(
      () => passwords.newRecoveryCodes(
        password: _password.text,
        code: _code.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    return BlocBuilder<
      SecurityStepCubit<List<String>>,
      SecurityStepState<List<String>>
    >(
      bloc: _step,
      builder: (context, state) {
        final codes = state.result;
        return SheetScaffold(
          title: l10n.passwordRecoveryCodesTitle,
          busy: state.busy,
          body: codes == null
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SheetIntro(l10n.passwordNewCodesIntro),
                    PasswordField(
                      controller: _password,
                      label: l10n.passwordCurrent,
                      autofocus: true,
                    ),
                    const SizedBox(height: 8),
                    CodeField(
                      controller: _code,
                      kind: CodeKind.totp,
                      errorText: _problemOf(context, state),
                      onSubmitted: (_) => _submit(),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SheetIntro(l10n.passwordRecoveryCodesIntro),
                    RecoveryCodesView(codes: codes),
                  ],
                ),
          footer: FilledButton(
            onPressed: state.busy
                ? null
                : codes == null
                ? _submit
                : () => Navigator.of(context).pop(),
            child: state.busy
                ? const ButtonLoadingIndicator()
                : Text(
                    codes == null
                        ? l10n.passwordContinue
                        : l10n.passwordCodesKept,
                  ),
          ),
        );
      },
    );
  }
}

/// A new recovery phrase: made, shown, three of its words typed back, then
/// kept for a code.
class const _NewPhrase() extends StatefulWidget {
  @override
  State<_NewPhrase> createState() => _NewPhraseState();
}

class _NewPhraseState() extends State<_NewPhrase> {
  final _words = [for (var i = 0; i < 3; i++) TextEditingController()];
  final _password = TextEditingController();
  final _code = TextEditingController();
  late final NewPhraseCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = NewPhraseCubit(_passwordsOf(context))..start();
  }

  @override
  void dispose() {
    for (final word in _words) {
      word.dispose();
    }
    _password.dispose();
    _code.dispose();
    _cubit.close();
    super.dispose();
  }

  void _submit(NewPhraseState state) {
    switch (state.step) {
      case NewPhraseStep.shown:
        _cubit.writtenDown();
      case NewPhraseStep.check:
        _cubit.checked(
          [for (final word in _words) word.text],
          password: _password.text,
          code: _code.text,
        );
      case NewPhraseStep.making || NewPhraseStep.done:
        Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    return BlocConsumer<NewPhraseCubit, NewPhraseState>(
      bloc: _cubit,
      listenWhen: (previous, current) => previous.step != current.step,
      listener: (context, state) {
        if (state.step == NewPhraseStep.check) {
          for (final word in _words) {
            word.clear();
          }
          _password.clear();
          _code.clear();
        }
        if (state.step == NewPhraseStep.done) {
          final messenger = ScaffoldMessenger.of(context);
          Navigator.of(context).pop();
          messenger.showSnackBar(
            SnackBar(content: Text(l10n.passwordPhraseKept)),
          );
        }
      },
      builder: (context, state) {
        final problem = switch (state.problem) {
          final failed? => passwordProblemText(context, failed),
          null => null,
        };
        return SheetScaffold(
          title: l10n.passwordSectionNewPhrase,
          busy: state.busy,
          body: switch (state.step) {
            NewPhraseStep.making => switch (problem) {
              final problem? => SheetProblem(problem),
              null => const SheetWorking(),
            },
            NewPhraseStep.shown => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SheetIntro(l10n.passwordNewPhraseIntro),
                RecoveryPhraseView(phrase: state.phrase),
              ],
            ),
            NewPhraseStep.check => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SheetIntro(l10n.passwordPhraseCheckIntro),
                PhraseCheckFields(
                  positions: state.checked,
                  controllers: _words,
                  enabled: !state.busy,
                  errorText: state.phraseWrong
                      ? l10n.passwordPhraseWrong
                      : null,
                ),
                // The password too, as changing it takes: a phone signed in
                // with its authenticator must not set a phrase of its own.
                PasswordField(
                  controller: _password,
                  label: l10n.passwordCurrent,
                  enabled: !state.busy,
                ),
                const SizedBox(height: 8),
                CodeField(
                  controller: _code,
                  kind: CodeKind.totp,
                  enabled: !state.busy,
                  errorText: problem,
                  onSubmitted: (_) => _submit(state),
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                    onPressed: state.busy ? null : _cubit.shownAgain,
                    child: Text(l10n.passwordPhraseShowAgain),
                  ),
                ),
              ],
            ),
            NewPhraseStep.done => const SheetWorking(),
          },
          footer: state.step == NewPhraseStep.making
              ? null
              : FilledButton(
                  onPressed: state.busy ? null : () => _submit(state),
                  child: state.busy
                      ? const ButtonLoadingIndicator()
                      : Text(
                          state.step == NewPhraseStep.shown
                              ? l10n.passwordPhraseWrittenDown
                              : l10n.passwordContinue,
                        ),
                ),
        );
      },
    );
  }
}
