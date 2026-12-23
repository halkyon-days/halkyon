import 'package:halkyone_base_server/src/auth/email.dart';
import 'package:halkyone_base_server/src/common/network.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/register/account_register.dart';
import 'package:serverpod/serverpod.dart';

/// Codes by mail (ADR 0017): what proves an address for a password's setup,
/// a sign-up, a setup never finished and the resets. A code signs nobody in
/// by itself. Without a session, as signing up and getting back in have
/// none. The instance's register mails the codes and keeps the addresses'
/// hashes (ADR 0016), this server's own database when it holds the
/// register.
class EmailCodeEndpoint extends Endpoint {
  /// Mails a code for [purpose] to [address], worded in [language] (`en`,
  /// `de`), and returns the request it answers; only [purpose] takes it.
  /// Refusals as in [sendSignInCode].
  Future<UuidValue> sendCode(
    Session session, {
    required String address,
    required String language,
    required EmailCodePurpose purpose,
  }) => AccountRegister.of(session.serverpod).sendSignInCode(
    session,
    address: address,
    language: language,
    purpose: purpose,
    network: networkOf(session),
  );
}
