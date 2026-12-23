import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:halkyone_base_server/src/auth/code_mail.dart';
import 'package:halkyone_base_server/src/common/network.dart';
import 'package:halkyone_base_server/src/common/short_code.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/halkyone_base.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

// An email address, and the codes mailed to it (Halkyon's ADR 0010).
// The instance keeps only a keyed hash of the address: it can find the
// person and tell whether an address is free from what someone types, and
// it mails only an address someone has just typed. So this is our own, on
// Serverpod's helpers (its code challenges and rate limiter): Serverpod's
// email sign-in keeps the address itself, in three tables. Since ADR 0017 a
// code signs nobody in by itself: it proves the address for a password's
// setup, a sign-up, a setup never finished and the resets.

/// Serverpod's name for email sign-in on session rows.
const emailMethod = 'email';

/// How long a code mailed is valid.
const emailCodeLifetime = Duration(minutes: 15);

/// How this instance mails sign-in codes ([codeMailerFor]): through the
/// SMTP service its operator set up, as the app the host names
/// ([HalkyonBase.appName]), into the log in development without one, and
/// elsewhere not at all. Tests put their own [mailer].
final class EmailCodes {
  EmailCodes._(this.mailer);

  factory EmailCodes.of(Serverpod pod) => _ofPod[pod] ??= EmailCodes._(
    codeMailerFor(
      runMode: pod.runMode,
      smtp: SmtpCodeMailer.fromPasswords(
        pod,
        app: HalkyonBase.of(pod).appName,
      ),
    ),
  );

  static final _ofPod = Expando<EmailCodes>('Email codes');

  /// What mails the codes; none means no email sign-in here.
  CodeMailer? mailer;
}

/// The instance's pepper for addresses and codes (`emailSignInPepper` in
/// the passwords); null without one. It must never change once people sign
/// in with addresses: their hashes would no longer be found.
String? _pepperOf(Serverpod pod) => switch (pod.getPassword(
  'emailSignInPepper',
)) {
  final pepper? when pepper.isNotEmpty => pepper,
  _ => null,
};

/// Whether people can sign in with an email address here: the instance has
/// its pepper and a way to mail codes ([EmailCodes]).
bool emailSignInAvailable(Serverpod pod) =>
    _pepperOf(pod) != null && EmailCodes.of(pod).mailer != null;

/// [typed] as the address it means, trimmed and in lower case; null when it
/// is no address.
String? normalizedAddress(String typed) {
  final address = typed.trim().toLowerCase();
  return address.length <= 254 && _address.hasMatch(address) ? address : null;
}

/// Something, an @, and a domain with a dot: what mail services take, as
/// near as matters; the code mailed proves the rest.
final _address = RegExp(r'^[^@\s]+@[^@\s.]+(\.[^@\s.]+)+$');

/// What the instance keeps of the [address] (as [normalizedAddress] gives
/// it): HMAC-SHA256 keyed with its pepper, in hex. Without the pepper, a
/// database holding it gives no address away.
String addressHash(Serverpod pod, String address) {
  final pepper =
      _pepperOf(pod) ?? (throw StateError('No emailSignInPepper is set.'));
  return Hmac(
    sha256,
    utf8.encode(pepper),
  ).convert(utf8.encode('email-address:$address')).toString();
}

/// How many codes one network asks for one address in an hour. Counted per
/// address and network (the second reading's M3), so whoever knows an
/// address and fills its count from their network holds back no other
/// network, the owner's among them.
final _codesPerAddressAndNetwork = DatabaseRateLimiter(
  RateLimiterConfig(
    domain: 'email_sign_in',
    source: 'codes_per_address_and_network',
    maxAttempts: 3,
    timeframe: const Duration(hours: 1),
  ),
);

/// How many codes are mailed to one address in an hour, from every
/// network: no mailbox is flooded.
final _codesPerAddress = DatabaseRateLimiter(
  RateLimiterConfig(
    domain: 'email_sign_in',
    source: 'codes_per_address',
    maxAttempts: 10,
    timeframe: const Duration(hours: 1),
  ),
);

/// How many codes for one address are valid at once: one asked for later
/// by someone else doesn't void the one its owner is typing, until more
/// than this many follow it within its 15 minutes.
const liveCodesPerAddress = 3;

/// How many codes one network (the visitor's IP address, `networkOf`) asks
/// for in an hour.
final _codesPerNetwork = DatabaseRateLimiter(
  RateLimiterConfig(
    domain: 'email_sign_in',
    source: 'codes_per_network',
    maxAttempts: 10,
    timeframe: const Duration(hours: 1),
  ),
);

/// Mails a new code for [purpose] to [address] (its mail says what the
/// code would do, `codeMail`) and returns the request it answers, in the
/// same way whether anybody has the address or not. Up to
/// [liveCodesPerAddress] codes for the address are valid at once; the
/// oldest beyond them stops being valid. Refused for no address, too many
/// codes, or a mail that couldn't be sent, leaving no request behind
/// ([EmailSignInRefusedException]). The codes a network asks for are counted
/// by the address the request came from, or [network] where a member of the
/// instance asks for its device (ADR 0016).
Future<UuidValue> sendSignInCode(
  Session session, {
  required String address,
  required String language,
  required EmailCodePurpose purpose,
  String? network,
}) async {
  final pod = session.serverpod;
  final mailer = EmailCodes.of(pod).mailer;
  if (mailer == null || !emailSignInAvailable(pod)) {
    throw EmailSignInRefusedException(reason: EmailSignInRefusal.unavailable);
  }
  final to = normalizedAddress(address);
  if (to == null) {
    throw EmailSignInRefusedException(reason: EmailSignInRefusal.notAnAddress);
  }
  final hash = addressHash(pod, to);
  final from = network ?? networkOf(session);
  // The address first: a code it can't have takes nothing of the network's.
  if (!await _codesPerAddressAndNetwork.tryRecordAttempt(
        session,
        key: '$hash|$from',
      ) ||
      !await _codesPerAddress.tryRecordAttempt(session, key: hash) ||
      !await _codesPerNetwork.tryRecordAttempt(session, key: from)) {
    throw EmailSignInRefusedException(reason: EmailSignInRefusal.tooManyCodes);
  }

  final code = newShortCode();
  return await session.db.transaction((transaction) async {
    // The oldest beyond the codes left valid with this one go:
    // SELECT * FROM "email_code_request" WHERE "addressHash" = $1
    //   ORDER BY "createdAt" DESC, "id" DESC OFFSET $2
    // DELETE FROM "serverpod_auth_idp_secret_challenge" WHERE "id" IN (…);
    // their requests go with them (ON DELETE CASCADE)
    await _forget(
      session,
      await EmailCodeRequest.db.find(
        session,
        where: (t) => t.addressHash.equals(hash),
        orderByList: (t) => [t.createdAt.desc(), t.id.desc()],
        offset: liveCodesPerAddress - 1,
        transaction: transaction,
      ),
      transaction: transaction,
    );
    final challenge = await _challengesOf(pod).createChallenge(
      session,
      verificationCode: normalizeShortCode(code),
      transaction: transaction,
    );
    // INSERT INTO "email_code_request" ("addressHash", "challengeId",
    //   "createdAt") VALUES ($1, $2, $3)
    final request = await EmailCodeRequest.db.insertRow(
      session,
      EmailCodeRequest(
        addressHash: hash,
        challengeId: challenge.id!,
        purpose: purpose,
        createdAt: clock.now(),
      ),
      transaction: transaction,
    );
    try {
      await mailer.send(
        session,
        to: to,
        code: code,
        purpose: purpose,
        language: language == 'de' ? 'de' : 'en',
      );
    } on Exception catch (error) {
      // Its type only: what the mail service answered may name the address.
      session.log(
        'Mailing a sign-in code failed: ${error.runtimeType}',
        level: LogLevel.warning,
      );
      throw EmailSignInRefusedException(
        reason: EmailSignInRefusal.mailFailed,
      );
    }
    return request.id!;
  });
}

/// Mails an invitation to a shared space to [address] (Halkyon's ADR 0044,
/// D37: [inviter] invites to something shared in [app], joined by [link]
/// until [lapsesAt]) and returns the address's keyed hash, which alone the
/// invitation keeps (D38). Counted with the codes mailed to the address and
/// asked for from [network], so invitations flood no mailbox. Refused as
/// [sendSignInCode] is: no address, too many mails, or a mail that couldn't
/// be sent ([EmailSignInRefusedException]).
Future<String> sendSpaceInvitation(
  Session session, {
  required String address,
  required String language,
  required String inviter,
  required String app,
  required Uri link,
  required DateTime lapsesAt,
  required String network,
}) async {
  final pod = session.serverpod;
  final mailer = EmailCodes.of(pod).mailer;
  if (mailer == null || !emailSignInAvailable(pod)) {
    throw EmailSignInRefusedException(reason: EmailSignInRefusal.unavailable);
  }
  final to = normalizedAddress(address);
  if (to == null) {
    throw EmailSignInRefusedException(reason: EmailSignInRefusal.notAnAddress);
  }
  final hash = addressHash(pod, to);
  if (!await _codesPerAddress.tryRecordAttempt(session, key: hash) ||
      !await _codesPerNetwork.tryRecordAttempt(session, key: network)) {
    throw EmailSignInRefusedException(reason: EmailSignInRefusal.tooManyCodes);
  }
  try {
    await mailer.sendInvitation(
      session,
      to: to,
      inviter: inviter,
      app: app,
      link: link,
      lapsesAt: lapsesAt,
      language: language == 'de' ? 'de' : 'en',
    );
  } on Exception catch (error) {
    // Its type only: what the mail service answered may name the address.
    session.log(
      'Mailing an invitation failed: ${error.runtimeType}',
      level: LogLevel.warning,
    );
    throw EmailSignInRefusedException(reason: EmailSignInRefusal.mailFailed);
  }
  return hash;
}

/// The keyed hash of the address [code] proves for [request], once: the
/// request goes as it is accepted. A code by mail signs nobody in (ADR
/// 0017): it proves an address for a password's setup, a sign-up, a setup
/// never finished, the resets and deletion, whose register compares the
/// hash with the account's. Only a code asked for [purpose] proves anything
/// (the re-review's seventh finding: a code asked for one thing, typed into
/// a hostile instance, would otherwise serve another). Refused for a wrong
/// code, too many tries, a code no longer valid, or one asked for something
/// else ([EmailSignInRefusal.codeExpired], leaving it as it is)
/// ([EmailSignInRefusedException]).
Future<String> proveAddressCode(
  Session session, {
  required UuidValue request,
  required String code,
  required EmailCodePurpose purpose,
}) async {
  final pod = session.serverpod;
  if (!emailSignInAvailable(pod)) {
    throw EmailSignInRefusedException(reason: EmailSignInRefusal.unavailable);
  }
  return await session.db.transaction((transaction) async {
    // A code asked for something else does nothing here, and stays as it
    // is (no try counted): it is no code for this.
    final asked = await _requestById(
      session,
      request,
      transaction: transaction,
    );
    if (asked == null || asked.purpose != purpose) {
      throw EmailSignInRefusedException(
        reason: EmailSignInRefusal.codeExpired,
      );
    }
    await _refusingAsEmail(
      () => _challengesOf(pod).verifyChallenge(
        session,
        requestId: request,
        verificationCode: normalizeShortCode(code),
        transaction: transaction,
      ),
    );
    final proven = (await _requestById(
      session,
      request,
      transaction: transaction,
    ))!;
    await _forget(session, [proven], transaction: transaction);
    return proven.addressHash;
  });
}

/// Whether a code mailed for [request], asked for [purpose], still waits to
/// be typed: neither used nor past its time. It proves nothing, as no code
/// is given: for what may be done while the code is on its way, as checking
/// a sign-up's handle (Halkyon's ADR 0020, D29).
Future<bool> codeWaits(
  Session session, {
  required UuidValue request,
  required EmailCodePurpose purpose,
}) async {
  final asked = await _requestById(session, request, transaction: null);
  return asked != null && asked.purpose == purpose && !_isExpired(asked);
}

/// Deletes the code requests past their time at [now], and returns how many:
/// hourly, with the rate limit's notes (`PruningFutureCall`).
Future<int> forgetExpiredEmailCodes(
  Session session, {
  required DateTime now,
}) async {
  // SELECT * FROM "email_code_request" WHERE "createdAt" < $1
  final expired = await EmailCodeRequest.db.find(
    session,
    where: (t) => t.createdAt < now.subtract(emailCodeLifetime),
  );
  await _forget(session, expired);
  return expired.length;
}

/// Deletes [requests] with their challenges; deleting a challenge deletes
/// its request (`ON DELETE CASCADE`).
Future<void> _forget(
  Session session,
  List<EmailCodeRequest> requests, {
  Transaction? transaction,
}) async {
  final challenges = {
    for (final request in requests) ...[
      request.challengeId,
      ?request.switchChallengeId,
    ],
  };
  if (challenges.isNotEmpty) {
    // DELETE FROM "serverpod_auth_idp_secret_challenge" WHERE "id" IN (…)
    await SecretChallenge.db.deleteWhere(
      session,
      where: (t) => t.id.inSet(challenges),
      transaction: transaction,
    );
  }
}

/// What [action] gives; a challenge's refusal as email sign-in's.
Future<T> _refusingAsEmail<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on SecretChallengeException catch (refusal) {
    throw EmailSignInRefusedException(
      reason: switch (refusal) {
        ChallengeInvalidVerificationCodeException() =>
          EmailSignInRefusal.wrongCode,
        ChallengeRateLimitExceededException() =>
          EmailSignInRefusal.tooManyTries,
        ChallengeRequestNotFoundException() ||
        ChallengeAlreadyUsedException() ||
        ChallengeExpiredException() ||
        ChallengeNotVerifiedException() ||
        ChallengeInvalidCompletionTokenException() =>
          EmailSignInRefusal.codeExpired,
      },
    );
  }
}

/// The request [id] with its challenges; null when it's gone.
Future<EmailCodeRequest?> _requestById(
  Session session,
  UuidValue id, {
  required Transaction? transaction,
}) =>
    // SELECT * FROM "email_code_request" WHERE "id" = $1, with its
    //   challenges
    EmailCodeRequest.db.findById(
      session,
      id,
      transaction: transaction,
      include: EmailCodeRequest.include(
        challenge: SecretChallenge.include(),
        switchChallenge: SecretChallenge.include(),
      ),
    );

bool _isExpired(EmailCodeRequest request) =>
    request.createdAt.add(emailCodeLifetime).isBefore(clock.now());

/// The code challenges of [pod]'s email sign-in, with its pepper.
SecretChallengeUtil<EmailCodeRequest> _challengesOf(Serverpod pod) =>
    _challenges[pod] ??= _newChallenges(_pepperOf(pod)!);

final _challenges = Expando<SecretChallengeUtil<EmailCodeRequest>>(
  'Email code challenges',
);

SecretChallengeUtil<EmailCodeRequest> _newChallenges(String pepper) {
  Future<void> forgetOne(Session session, EmailCodeRequest request) =>
      // Outside the caller's transaction, so it isn't rolled back.
      _forget(session, [request]);
  return SecretChallengeUtil(
    // Codes are short: Argon2id at its usual cost.
    hashUtil: Argon2HashUtil(hashPepper: pepper, hashSaltLength: 16),
    // Serverpod's challenges hand out a completion token for every code
    // accepted; nothing takes it since codes sign nobody in (ADR 0017), and
    // it goes with its request (`switchChallengeId`, kept as the column the
    // util links, and as older servers read it during a deploy).
    completionTokenHash: Argon2HashUtil.forRandomSecrets(
      hashPepper: pepper,
      hashSaltLength: 16,
    ),
    verificationConfig: SecretChallengeVerificationConfig(
      // Three tries for each code; then it goes, unless it was accepted.
      rateLimiter: DatabaseRateLimiter(
        RateLimiterConfig(
          domain: 'email_sign_in',
          source: 'code_tries',
          maxAttempts: 3,
          onRateLimitExceeded: (session, key) async {
            // DELETE FROM "serverpod_auth_idp_secret_challenge" WHERE "id"
            //   = (the request's) AND the request has no switch challenge
            final request = await _requestById(
              session,
              UuidValue.withValidation(key),
              transaction: null,
            );
            if (request != null && request.switchChallengeId == null) {
              await forgetOne(session, request);
            }
          },
        ),
      ),
      getRequest: _requestById,
      isAlreadyUsed: (request) => request.switchChallengeId != null,
      getChallenge: (request) => request.challenge!,
      isExpired: _isExpired,
      onExpired: forgetOne,
      linkCompletionToken: (session, request, challenge, {transaction}) async {
        // UPDATE "email_code_request" SET "switchChallengeId" = $1
        //   WHERE "id" = $2 AND "switchChallengeId" IS NULL
        final linked = await EmailCodeRequest.db.updateWhere(
          session,
          columnValues: (t) => [t.switchChallengeId(challenge.id)],
          where: (t) =>
              t.id.equals(request.id) & t.switchChallengeId.equals(null),
          transaction: transaction,
        );
        if (linked.isEmpty) {
          throw ChallengeAlreadyUsedException();
        }
      },
    ),
    completionConfig: SecretChallengeCompletionConfig(
      // Never completed any more (above); counted all the same.
      rateLimiter: DatabaseRateLimiter(
        RateLimiterConfig(
          domain: 'email_sign_in',
          source: 'switch_tries',
          maxAttempts: 3,
        ),
      ),
      getRequest: _requestById,
      getCompletionChallenge: (request) => request.switchChallenge,
      isExpired: _isExpired,
      onExpired: forgetOne,
    ),
  );
}
