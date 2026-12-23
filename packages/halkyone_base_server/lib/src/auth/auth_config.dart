import 'package:serverpod_auth_idp_server/core.dart';

// How people authenticate. The server and its tests use this same
// configuration, so the tests check what production runs. People sign in
// with a password and TOTP or a code by mail, the module's own ways
// (`passwords.dart`, `email.dart`), and with no identity provider of
// Serverpod's: SimpleLogin's went (ADR 0055, D1), and there are no
// anonymous accounts (ADR 0020, D25).

/// Server-side sessions: revocable immediately, scopes live on the session
/// row. No absolute lifetime, only 90 days unused.
final List<TokenManagerBuilder> tokenManagerBuilders = [
  ServerSideSessionsConfigFromPasswords(
    defaultSessionInactivityTimeout: const Duration(days: 90),
  ),
];
