import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:halkyone_base_server/src/srp/srp_math.dart'
    show constantTimeEquals;
import 'package:halkyone_base_server/src/totp/base32.dart';

/// TOTP (RFC 6238, on HOTP, RFC 4226), the second factor every identified
/// account has (ADR 0017): codes of [totpDigits] digits from HMAC-SHA1 over
/// [totpPeriod]-long steps of Unix time, as authenticator apps make them.
/// The register keeps the secret (encrypted with the instance's `totpKey`),
/// and the last step it accepted, so no code is accepted twice.

/// How many digits a code has.
const totpDigits = 6;

/// How long one step lasts.
const totpPeriod = Duration(seconds: 30);

/// How many steps either side of now a code may be from: clocks and people
/// take a moment.
const totpWindow = 1;

/// How many random bits a new secret has: SHA-1's block (RFC 4226 asks for
/// at least 128, recommends 160).
const totpSecretBits = 160;

/// The HMAC a TOTP is made with: SHA-1 as authenticator apps use it; SHA-256
/// and SHA-512 for RFC 6238's other vectors.
enum TotpHash {
  sha1('SHA1'),
  sha256('SHA256'),
  sha512('SHA512');

  TotpHash(this.name);

  /// Its name in an `otpauth://` URI.
  final String name;

  crypto.Hash get _hash => switch (this) {
    TotpHash.sha1 => crypto.sha1,
    TotpHash.sha256 => crypto.sha256,
    TotpHash.sha512 => crypto.sha512,
  };
}

/// A new secret of [totpSecretBits] random bits.
Uint8List newTotpSecret({Random? random}) {
  final source = random ?? Random.secure();
  return Uint8List.fromList([
    for (var i = 0; i < totpSecretBits ~/ 8; i++) source.nextInt(256),
  ]);
}

/// The step [time] falls in: whole [totpPeriod]s since 1970 (UTC).
int totpStepAt(DateTime time) =>
    time.toUtc().millisecondsSinceEpoch ~/ totpPeriod.inMilliseconds;

/// The code for [step] (RFC 4226's dynamic truncation), [digits] long with
/// leading zeros.
String totpCode(
  List<int> secret, {
  required int step,
  int digits = totpDigits,
  TotpHash hash = TotpHash.sha1,
}) {
  final counter = ByteData(8)..setInt64(0, step);
  final mac = crypto.Hmac(
    hash._hash,
    secret,
  ).convert(counter.buffer.asUint8List()).bytes;
  final offset = mac.last & 0x0f;
  final binary =
      ((mac[offset] & 0x7f) << 24) |
      (mac[offset + 1] << 16) |
      (mac[offset + 2] << 8) |
      mac[offset + 3];
  return (binary % pow(10, digits).toInt()).toString().padLeft(digits, '0');
}

/// Checks [code] against the account's [secret] at [now]. [lastAcceptedStep]
/// is the step of the last code the account's register accepted (null for
/// none yet): a code of that step or before is refused, so a code seen over
/// someone's shoulder can't be used again. Accepted, the result names the
/// step to keep as the new last one; keep it before answering.
TotpCheck checkTotp({
  required List<int> secret,
  required String code,
  required DateTime now,
  required int? lastAcceptedStep,
}) {
  final typed = code.replaceAll(RegExp(r'\s'), '');
  if (!RegExp('^[0-9]{$totpDigits}\$').hasMatch(typed)) {
    return const TotpRefused(TotpRefusal.malformed);
  }
  final current = totpStepAt(now);
  // Every step of the window is computed and compared, so how long it takes
  // says nothing of which (if any) matched. A code may match two steps (one
  // chance in a million): the earliest not yet used counts.
  int? fresh;
  var matchedAny = false;
  for (var step = current - totpWindow; step <= current + totpWindow; step++) {
    final matches = constantTimeEquals(
      totpCode(secret, step: step).codeUnits,
      typed.codeUnits,
    );
    matchedAny |= matches;
    if (matches &&
        fresh == null &&
        (lastAcceptedStep == null || step > lastAcceptedStep)) {
      fresh = step;
    }
  }
  return switch ((fresh, matchedAny)) {
    (final int step, _) => TotpAccepted(step),
    (null, true) => const TotpRefused(TotpRefusal.reused),
    (null, false) => const TotpRefused(TotpRefusal.wrong),
  };
}

/// The `otpauth://totp/…` URI an authenticator app reads from a QR code:
/// the [account] at the [issuer] (the instance, `halkyon.li`), each
/// escaped (a space as `%20`, which authenticators read, never `+`), with
/// the secret in base 32 and how codes are made.
Uri otpauthUri({
  required String issuer,
  required String account,
  required List<int> secret,
}) => Uri.parse(
  'otpauth://totp/'
  '${Uri.encodeComponent(issuer)}:${Uri.encodeComponent(account)}'
  '?secret=${base32Encode(secret, padding: false)}'
  '&issuer=${Uri.encodeComponent(issuer)}'
  '&algorithm=${TotpHash.sha1.name}'
  '&digits=$totpDigits'
  '&period=${totpPeriod.inSeconds}',
);

/// What a code turned out to be.
sealed class TotpCheck {
  const TotpCheck();
}

/// The code was right: [step] is now the account's last accepted one.
final class TotpAccepted extends TotpCheck {
  const TotpAccepted(this.step);

  /// The step to keep as the last accepted.
  final int step;
}

/// The code wasn't accepted.
final class TotpRefused extends TotpCheck {
  const TotpRefused(this.reason);

  /// Why.
  final TotpRefusal reason;
}

/// Why a code wasn't accepted.
enum TotpRefusal {
  /// Not six digits.
  malformed,

  /// No step of the window makes it.
  wrong,

  /// Its step was accepted before.
  reused,
}
