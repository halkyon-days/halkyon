import 'dart:async';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/data/jellyfin_gateway.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// What [problem] means, for the person.
String jellyfinProblemText(AppLocalizations l10n, JellyfinProblem problem) =>
    switch (problem) {
      JellyfinProblem.unreachable => l10n.jellyfinUnreachable,
      JellyfinProblem.notEncrypted => l10n.jellyfinNotEncrypted,
      JellyfinProblem.notJellyfin => l10n.jellyfinNotJellyfin,
      JellyfinProblem.wrongCredentials => l10n.jellyfinWrongCredentials,
      JellyfinProblem.signedOut => l10n.jellyfinSignedOut,
      JellyfinProblem.downloadForbidden => l10n.jellyfinDownloadForbidden,
      JellyfinProblem.failed => l10n.jellyfinFailed,
    };

/// Connecting the device to a Jellyfin server: its address first, then the
/// person's name and password there, or a code to approve in another of
/// their Jellyfin apps (Quick Connect), where the server allows it. Signed
/// in, the repository's state says so, and whatever shows this form shows
/// the account instead.
///
/// A server the instance suggests is filled in and found at once, and the
/// people a server shows on its login screen are listed (decided
/// 2026-10-13): a tap names one in the form, which asks for the password,
/// left empty for an account without one, as a demo's. Jellyfin's own
/// apps do the same since the server stopped saying which accounts have
/// one (v10.11; decided 2026-10-14).
class const JellyfinConnectForm({super.key}) extends StatefulWidget {
  @override
  State<JellyfinConnectForm> createState() => _JellyfinConnectFormState();
}

class _JellyfinConnectFormState() extends State<JellyfinConnectForm> {
  final _address = TextEditingController();
  final _user = TextEditingController();
  final _password = TextEditingController();

  /// Whether the password is shown as typed.
  var _passwordShown = false;
  final _passwordFocus = FocusNode();
  JellyfinServer? _server;
  List<JellyfinPublicUser> _publicUsers = const [];
  bool _quickConnectEnabled = false;
  ({String code, String secret})? _quickConnect;
  Timer? _polling;
  var _busy = false;
  JellyfinProblem? _problem;

  @override
  void initState() {
    super.initState();
    final suggestion = Dependencies.of(context).jellyfinSuggestion;
    unawaited(
      suggestion.look().then((_) {
        final suggested = suggestion.server.value;
        if (mounted &&
            suggested != null &&
            _server == null &&
            _address.text.isEmpty) {
          _address.text = '$suggested';
          unawaited(_find());
        }
      }),
    );
  }

  @override
  void dispose() {
    _polling?.cancel();
    _address.dispose();
    _user.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() step) async {
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      await step();
    } on JellyfinException catch (error) {
      if (mounted) {
        setState(() => _problem = error.problem);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _find() => _run(() async {
    final jellyfin = Dependencies.of(context).jellyfin;
    final server = await jellyfin.find(_address.text);
    final quickConnect = await jellyfin.quickConnectEnabled(server);
    final publicUsers = await jellyfin.publicUsers(server);
    if (mounted) {
      setState(() {
        _server = server;
        _quickConnectEnabled = quickConnect;
        _publicUsers = publicUsers;
      });
    }
  });

  Future<void> _signIn() => _run(
    () => Dependencies.of(
      context,
    ).jellyfin.signIn(_server!, _user.text.trim(), _password.text),
  );

  /// One of the people the server shows, named in the form, which asks
  /// for the password.
  void _choose(JellyfinPublicUser user) {
    _user.text = user.name;
    _password.clear();
    _passwordFocus.requestFocus();
  }

  Future<void> _startQuickConnect() => _run(() async {
    final jellyfin = Dependencies.of(context).jellyfin;
    final server = _server!;
    final code = await jellyfin.startQuickConnect(server);
    if (!mounted) {
      return;
    }
    setState(() => _quickConnect = code);
    _polling?.cancel();
    _polling = Timer.periodic(const Duration(seconds: 3), (_) async {
      try {
        if (await jellyfin.finishQuickConnect(server, code.secret)) {
          _polling?.cancel();
        }
      } on JellyfinException catch (error) {
        _polling?.cancel();
        if (mounted) {
          setState(() {
            _quickConnect = null;
            _problem = error.problem;
          });
        }
      }
    });
  });

  void _otherServer() {
    _polling?.cancel();
    setState(() {
      _server = null;
      _publicUsers = const [];
      _quickConnect = null;
      _problem = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final server = _server;
    final quickConnect = _quickConnect;
    final problem = _problem;
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (server == null) ...[
            TextField(
              controller: _address,
              maxLength: TextLimits.address,
              buildCounter: nearLimitCounter,
              keyboardType: TextInputType.url,
              autocorrect: false,
              textInputAction: TextInputAction.go,
              decoration: InputDecoration(
                labelText: l10n.jellyfinAddress,
                hintText: l10n.jellyfinAddressHint,
                prefixIcon: const Icon(LucideIcons.server),
                border: const OutlineInputBorder(),
              ),
              onSubmitted: _busy ? null : (_) => _find(),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FilledButton(
                onPressed: _busy ? null : _find,
                child: _busy
                    ? const ButtonLoadingIndicator()
                    : Text(l10n.jellyfinFind),
              ),
            ),
          ] else ...[
            Row(
              children: [
                const Icon(LucideIcons.server),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CutText(
                        server.name,
                        maxLines: 1,
                        style: theme.textTheme.titleMedium,
                      ),
                      CutText(
                        '${server.address.authority} · Jellyfin ${server.version}',
                        maxLines: 1,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _otherServer,
                  child: Text(l10n.jellyfinOtherServer),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (quickConnect != null) ...[
              Text(l10n.jellyfinQuickConnectCode),
              const SizedBox(height: 12),
              SelectableText(
                quickConnect.code,
                textAlign: TextAlign.center,
                style: theme.textTheme.displaySmall?.copyWith(
                  letterSpacing: 6,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const AppLoadingIndicator(size: 20),
                  const SizedBox(width: 12),
                  Flexible(child: Text(l10n.jellyfinQuickConnectWaiting)),
                ],
              ),
            ] else ...[
              if (_publicUsers.isNotEmpty) ...[
                Text(
                  l10n.jellyfinPublicUsers,
                  style: theme.textTheme.titleSmall,
                ),
                for (final user in _publicUsers)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      child: Text(user.name.characters.first.toUpperCase()),
                    ),
                    title: CutText(
                      user.name,
                      maxLines: 1,
                    ),
                    enabled: !_busy,
                    onTap: () => _choose(user),
                  ),
                const SizedBox(height: 8),
              ],
              TextField(
                controller: _user,
                maxLength: TextLimits.name,
                buildCounter: nearLimitCounter,
                autocorrect: false,
                autofillHints: const [AutofillHints.username],
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: l10n.jellyfinUser,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _password,
                focusNode: _passwordFocus,
                maxLength: TextLimits.phrase,
                buildCounter: nearLimitCounter,
                obscureText: !_passwordShown,
                autocorrect: false,
                enableSuggestions: false,
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.go,
                decoration: InputDecoration(
                  labelText: l10n.jellyfinPassword,
                  helperText: l10n.jellyfinPasswordNone,
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    tooltip: _passwordShown
                        ? HalkyonAppLocalizations.of(context).passwordHide
                        : HalkyonAppLocalizations.of(context).passwordShow,
                    icon: Icon(
                      _passwordShown ? LucideIcons.eyeOff : LucideIcons.eye,
                    ),
                    onPressed: () =>
                        setState(() => _passwordShown = !_passwordShown),
                  ),
                ),
                onSubmitted: _busy ? null : (_) => _signIn(),
              ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (_quickConnectEnabled)
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _startQuickConnect,
                      icon: const Icon(LucideIcons.keyRound),
                      label: Text(l10n.jellyfinQuickConnect),
                    ),
                  FilledButton(
                    onPressed: _busy ? null : _signIn,
                    child: _busy
                        ? const ButtonLoadingIndicator()
                        : Text(l10n.jellyfinSignIn),
                  ),
                ],
              ),
            ],
          ],
          if (problem != null) ...[
            const SizedBox(height: 8),
            Text(
              jellyfinProblemText(l10n, problem),
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ],
        ],
      ),
    );
  }
}

/// The device's Jellyfin account: who is signed in on which server, and a
/// way out; the form to connect while signed out. What the device keeps is
/// read as it first shows (from the system's keyring), not as the app
/// starts.
class const JellyfinAccountView({super.key}) extends StatefulWidget {
  @override
  State<JellyfinAccountView> createState() => _JellyfinAccountViewState();
}

class _JellyfinAccountViewState() extends State<JellyfinAccountView> {
  @override
  void initState() {
    super.initState();
    unawaited(Dependencies.of(context).jellyfin.open());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final jellyfin = Dependencies.of(context).jellyfin;
    return ValueListenableBuilder(
      valueListenable: jellyfin.state,
      builder: (context, state, _) {
        if (state == null) {
          return const Center(child: AppLoadingIndicator());
        }
        final account = state.account;
        if (account == null) {
          return const JellyfinConnectForm();
        }
        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(LucideIcons.squarePlay),
          title: Text(
            l10n.jellyfinSignedInAs(account.userName, account.server.name),
          ),
          subtitle: Text('${account.server.address}'),
          trailing: IconButton(
            tooltip: l10n.jellyfinSignOut,
            icon: const Icon(LucideIcons.logOut),
            // Asked first: signing in again takes the password or a code
            // (the developer's, 27 Nov 2026).
            onPressed: () async {
              if (await confirmDestructiveAction(
                context,
                title: l10n.jellyfinSignOutTitle(account.server.name),
                message: l10n.jellyfinSignOutMessage,
                confirmLabel: l10n.jellyfinSignOutConfirm,
              )) {
                await jellyfin.signOut();
              }
            },
          ),
        );
      },
    );
  }
}
