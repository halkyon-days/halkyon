import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:mailer/mailer.dart' as mailer;
import 'package:mailer/smtp_server.dart';
import 'package:serverpod/serverpod.dart';

// The mail that carries an email sign-in code (Halkyon's ADR 0010):
// plain text, the code in its subject so it shows in the notification and
// the system can offer it, no links, no tracking. Sent over SMTP, through any
// service the operator chooses (Proton's, for one). The same service tells
// an account's address of a reset asked for (ADR 0017).

/// Mails sign-in codes, and notices of resets.
abstract interface class CodeMailer {
  /// Mails [code] for [purpose] to [to], worded in [language] (`en` or
  /// `de`): the mail says what the code would do ([codeMail]).
  Future<void> send(
    Session session, {
    required String to,
    required String code,
    required EmailCodePurpose purpose,
    required String language,
  });

  /// Tells [to], worded in [language], that a reset of the account's [kind]
  /// was asked for, taking effect at [takesEffectAt] unless its owner signs
  /// in before ([resetMail]).
  Future<void> sendResetNotice(
    Session session, {
    required String to,
    required AccountResetKind kind,
    required DateTime takesEffectAt,
    required String language,
  });

  /// Tells [to], worded in [language], that so many codes were refused
  /// after the account's password proved right that none is taken until
  /// [until] ([codesWaitMail]): whoever tried knows the password.
  Future<void> sendCodesWaitNotice(
    Session session, {
    required String to,
    required DateTime until,
    required String language,
  });

  /// Mails [to], worded in [language], that [inviter] invites them to
  /// something they share in [app], to be joined by [link] until
  /// [lapsesAt] ([invitationMail]; Halkyon's ADR 0044, D37).
  Future<void> sendInvitation(
    Session session, {
    required String to,
    required String inviter,
    required String app,
    required Uri link,
    required DateTime lapsesAt,
    required String language,
  });
}

/// Writes codes into the server's log, for development, where nobody has a
/// mail service. Never elsewhere: the log would then hold every address
/// asked for.
final class LogCodeMailer implements CodeMailer {
  const LogCodeMailer();

  @override
  Future<void> send(
    Session session, {
    required String to,
    required String code,
    required EmailCodePurpose purpose,
    required String language,
  }) async => session.log('Email code (${purpose.name}) for $to: $code');

  @override
  Future<void> sendResetNotice(
    Session session, {
    required String to,
    required AccountResetKind kind,
    required DateTime takesEffectAt,
    required String language,
  }) async => session.log(
    'Reset notice for $to: ${kind.name}, ${_utc(takesEffectAt)}',
  );

  @override
  Future<void> sendCodesWaitNotice(
    Session session, {
    required String to,
    required DateTime until,
    required String language,
  }) async => session.log('Codes wait for $to until ${_utc(until)}');

  @override
  Future<void> sendInvitation(
    Session session, {
    required String to,
    required String inviter,
    required String app,
    required Uri link,
    required DateTime lapsesAt,
    required String language,
  }) async => session.log('Invitation for $to from $inviter: $link');
}

/// A code's mail, worded in [language] (`en`, else German for `de`): its
/// subject and its body. [app] is the app's name, which the code is typed
/// into, and [instance] the instance's address. The mail says what the code
/// would do ([purpose]: the re-review's seventh finding), so that whoever
/// is asked for it by another than [app] on [instance] sees what they would
/// hand over, and that only there may it be typed; its subject names the
/// purpose too, as a notification shows the subject alone (the third
/// reading).
({String subject, String body}) codeMail({
  required String code,
  required EmailCodePurpose purpose,
  required String language,
  required String app,
  required String instance,
}) => switch (language) {
  'de' => (
    // A compound with the name, hyphenated through: Halkyon-Learn-Code.
    subject:
        '$code: dein ${app.replaceAll(' ', '-')}-Code, ${switch (purpose) {
          EmailCodePurpose.signUp => 'um ein Konto anzulegen oder ihm ein Passwort zu geben',
          EmailCodePurpose.finishSetup => 'um dein Konto fertig einzurichten',
          EmailCodePurpose.authenticatorReset => 'um deine Authenticator-App abzuschalten',
          EmailCodePurpose.accountReset => 'um dein Konto zurückzusetzen',
          EmailCodePurpose.deletion => 'um dein Konto zu löschen',
          EmailCodePurpose.firstPassword => 'um deinem Konto ein Passwort zu geben',
          EmailCodePurpose.joinSpace => 'um einer Einladung zu folgen',
        }}',
    body:
        '$code\n'
        '\n'
        'Gib diesen Code in $app ein, ${switch (purpose) {
          EmailCodePurpose.signUp => 'um dein Konto auf $instance anzulegen (oder, hat '
              'dort schon ein Konto diese Adresse und noch kein Passwort, '
              'ihm eines zu geben)',
          EmailCodePurpose.finishSetup => 'um die Einrichtung deines Kontos auf $instance abzuschließen',
          EmailCodePurpose.authenticatorReset => 'um die Codes deiner Authenticator-App für dein Konto auf '
              '$instance abzuschalten (72 Stunden später)',
          EmailCodePurpose.accountReset => 'um dein Konto auf $instance zurückzusetzen: ein neues Passwort '
              'und neue Schlüssel; was mit den alten verschlüsselt war, ist '
              'dann verloren',
          EmailCodePurpose.deletion => 'um dein Konto auf $instance mit allem darin zu löschen',
          EmailCodePurpose.firstPassword => 'um deinem Konto auf $instance sein erstes Passwort zu geben',
          EmailCodePurpose.joinSpace => 'um mit deinem Konto auf $instance dem beizutreten, wozu '
              'diese Adresse eingeladen wurde',
        }}. Er gilt 15 Minuten.\n'
        '\n'
        'Gib ihn nur in $app auf $instance ein, nirgends sonst, auch wenn '
        'eine Seite oder App in deren Namen danach fragt.\n'
        '\n'
        'Wenn du ihn nicht angefordert hast, ignoriere diese Mail: Ohne den '
        'Code geschieht nichts.\n'
        '\n'
        'Diese Instanz behält nur einen Fingerabdruck deiner Adresse und '
        'schreibt ihr nur, wenn du einen Code anforderst.\n',
  ),
  _ => (
    subject:
        '$code: your $app code to ${switch (purpose) {
          EmailCodePurpose.signUp => 'create an account or give it a password',
          EmailCodePurpose.finishSetup => 'finish setting up your account',
          EmailCodePurpose.authenticatorReset => 'switch off your authenticator',
          EmailCodePurpose.accountReset => 'reset your account',
          EmailCodePurpose.deletion => 'delete your account',
          EmailCodePurpose.firstPassword => 'give your account a password',
          EmailCodePurpose.joinSpace => 'accept an invitation',
        }}',
    body:
        '$code\n'
        '\n'
        'Type this code in $app ${switch (purpose) {
          EmailCodePurpose.signUp => 'to create your account on $instance (or, should an account '
              'there have this address and no password yet, to give it one)',
          EmailCodePurpose.finishSetup => 'to finish setting up your account on $instance',
          EmailCodePurpose.authenticatorReset => "to switch off your authenticator app's codes for your account "
              'on $instance (72 hours later)',
          EmailCodePurpose.accountReset => 'to reset your account on $instance: a new password and new '
              'keys, and what was encrypted with the old ones is lost',
          EmailCodePurpose.deletion => 'to delete your account on $instance with everything in it',
          EmailCodePurpose.firstPassword => 'to give your account on $instance its first password',
          EmailCodePurpose.joinSpace => 'to join, with your account on $instance, what this address '
              'was invited to',
        }}. It is valid for 15 minutes.\n'
        '\n'
        'Type it only in $app on $instance, nowhere else, even if a page or '
        'an app asks for it in their name.\n'
        '\n'
        "If you didn't ask for it, ignore this mail: without the code, "
        'nothing happens.\n'
        '\n'
        'This instance keeps only a fingerprint of your address and writes to '
        'it only when you ask for a code.\n',
  ),
};

/// A reset's notice (ADR 0017), worded in [language] (`en`, else German for
/// `de`): its subject and its body. [kind] says what goes at [takesEffectAt]
/// (shown in UTC), [app] and [instance] as in [codeMail]. It names no code
/// and no link: whoever asked must not be helped by it, and the owner needs
/// none to call it off, only to sign in.
({String subject, String body}) resetMail({
  required AccountResetKind kind,
  required DateTime takesEffectAt,
  required String language,
  required String app,
  required String instance,
}) {
  final when = _utc(takesEffectAt);
  return switch ((language, kind)) {
    ('de', AccountResetKind.authenticator) => (
      subject: 'Die Anmeldecodes deines $app-Kontos werden abgeschaltet',
      body:
          'Jemand hat mit deinem Passwort angefragt, die Codes deiner '
          'Authenticator-App für dein Konto auf $instance abzuschalten. Das '
          'geschieht am $when, außer du meldest dich vorher mit deinem '
          'Passwort und einem Code deiner Authenticator-App an: Das bricht es '
          'ab.\n'
          '\n'
          'Warst du es, meldest du dich danach mit deinem Passwort allein an '
          'und richtest wieder eine Authenticator-App ein.\n'
          '\n'
          'Warst du es nicht, melde dich jetzt an: Wer gefragt hat, kennt dein '
          'Passwort.\n',
    ),
    ('de', AccountResetKind.account) => (
      subject: 'Dein $app-Konto wird zurückgesetzt',
      body:
          'Jemand hat mit einem Code an diese Adresse angefragt, dein Konto '
          'auf $instance zurückzusetzen: ein neues Passwort und neue '
          'Schlüssel. Was mit den alten Schlüsseln verschlüsselt ist, kann '
          'danach niemand mehr lesen. Das geschieht frühestens am $when, außer '
          'du meldest dich vorher mit deinem Passwort an: Das bricht es ab.\n'
          '\n'
          'Warst du es nicht, melde dich jetzt an.\n',
    ),
    (_, AccountResetKind.authenticator) => (
      subject: 'The sign-in codes of your $app account will be turned off',
      body:
          'Someone asked, with your password, to turn off the codes from your '
          'authenticator app for your account on $instance. This happens on '
          '$when, unless you sign in with your password and a code from your '
          'authenticator app before then: that calls it off.\n'
          '\n'
          'If it was you, sign in with your password alone after that, and '
          'set up an authenticator app again.\n'
          '\n'
          "If it wasn't you, sign in now: whoever asked knows your password.\n",
    ),
    (_, AccountResetKind.account) => (
      subject: 'Your $app account will be reset',
      body:
          'Someone asked, with a code mailed to this address, to reset your '
          'account on $instance: a new password and new keys. What was '
          'encrypted with the old keys can no longer be read by anyone. This '
          'happens on $when at the earliest, unless you sign in with your '
          'password before then: that calls it off.\n'
          '\n'
          "If it wasn't you, sign in now.\n",
    ),
  };
}

/// The notice that codes wait (ADR 0017; the second reading's M4), worded
/// in [language] (`en`, else German for `de`): its subject and its body.
/// Codes were refused one after another after the account's password
/// proved right, so whoever tried knows it; no code is taken until [until]
/// (shown in UTC). [app] and [instance] as in [codeMail].
({String subject, String body}) codesWaitMail({
  required DateTime until,
  required String language,
  required String app,
  required String instance,
}) {
  final when = _utc(until);
  return switch (language) {
    'de' => (
      subject: 'Jemand kennt das Passwort deines $app-Kontos',
      body:
          'Bei der Anmeldung in dein Konto auf $instance wurde dein Passwort '
          'richtig eingegeben, danach aber ein falscher Code nach dem '
          'anderen. Bis $when nimmt die Instanz keinen Code an.\n'
          '\n'
          'Warst du es nicht, kennt jemand dein Passwort: Melde dich danach an '
          'und ändere es.\n',
    ),
    _ => (
      subject: 'Someone knows the password of your $app account',
      body:
          'Signing in to your account on $instance, your password was typed '
          'right, but then one wrong code after another. Until $when the '
          'instance takes no code.\n'
          '\n'
          "If it wasn't you, someone knows your password: sign in after "
          'that, and change it.\n',
    ),
  };
}

/// An invitation to a shared space (Halkyon's ADR 0044, D37), worded in
/// [language] (`en`, else German for `de`): its subject and its body.
/// [inviter] names who invites (`Alice (@alice)`), [app] the app it is
/// shared in, [link] the page that opens it, which holds until [lapsesAt]
/// (shown in UTC). It names nothing of what is shared, which is sealed,
/// and says that joining takes a code mailed here, so a link forwarded
/// admits nobody else.
({String subject, String body}) invitationMail({
  required String inviter,
  required String app,
  required Uri link,
  required DateTime lapsesAt,
  required String language,
}) {
  final when = _utc(lapsesAt);
  final host = link.host;
  return switch (language) {
    'de' => (
      subject: '$inviter lädt dich in $app ein',
      body:
          '$inviter möchte in $app etwas mit dir teilen, auf der Instanz '
          '$host.\n'
          '\n'
          'Öffne diesen Link, um beizutreten, auf einem Gerät mit $app: '
          '$link\n'
          '\n'
          'Die App fragt nach dieser Adresse und schickt einen Code an sie: '
          'Nur wer dieses Postfach liest, kann beitreten. Die Einladung gilt '
          'bis $when.\n'
          '\n'
          'Kennst du sie nicht, ignoriere diese Mail: Ohne dich geschieht '
          'nichts.\n'
          '\n'
          'Diese Instanz behält nur einen Fingerabdruck deiner Adresse.\n',
    ),
    _ => (
      subject: '$inviter invites you to $app',
      body:
          '$inviter wants to share something with you in $app, on the '
          'instance $host.\n'
          '\n'
          'Open this link to join, on a device with $app: $link\n'
          '\n'
          'The app asks for this address and mails a code to it: only whoever '
          'reads this mailbox can join. The invitation holds until $when.\n'
          '\n'
          "If you don't know them, ignore this mail: nothing happens without "
          'you.\n'
          '\n'
          'This instance keeps only a fingerprint of your address.\n',
    ),
  };
}

/// [time] as a reset's notice names it: to the minute, in UTC.
String _utc(DateTime time) {
  final utc = time.toUtc();
  String two(int value) => value.toString().padLeft(2, '0');
  return '${utc.year}-${two(utc.month)}-${two(utc.day)} '
      '${two(utc.hour)}:${two(utc.minute)} UTC';
}

/// Mails codes through an SMTP service, over TLS only: directly on port
/// 465, upgraded with STARTTLS elsewhere (Proton's: `smtp.protonmail.ch`,
/// 587). It logs nothing of a mail, neither its address nor its code.
final class SmtpCodeMailer implements CodeMailer {
  SmtpCodeMailer({
    required this._server,
    required this._from,
    required this._app,
    required this._instance,
  });

  final SmtpServer _server;
  final mailer.Address _from;
  final String _app;
  final String _instance;

  /// The mailer [pod]'s passwords set up: `emailSmtpHost`,
  /// `emailSmtpPort` (587 unless set), `emailSmtpUser`,
  /// `emailSmtpPassword` and `emailFrom`, the address mails come from (for
  /// Proton the address the token belongs to), the [app]'s name as their
  /// sender; null unless all but the port are set. Empty values count as
  /// unset: Compose passes unset variables on as empty strings.
  static SmtpCodeMailer? fromPasswords(
    Serverpod pod, {
    required String app,
  }) {
    String? password(String name) => switch (pod.getPassword(name)) {
      final value? when value.trim().isNotEmpty => value.trim(),
      _ => null,
    };
    final host = password('emailSmtpHost');
    final user = password('emailSmtpUser');
    final secret = password('emailSmtpPassword');
    final from = password('emailFrom');
    if (host == null || user == null || secret == null || from == null) {
      return null;
    }
    final port = int.tryParse(password('emailSmtpPort') ?? '') ?? 587;
    return SmtpCodeMailer(
      server: SmtpServer(
        host,
        port: port,
        ssl: port == 465,
        username: user,
        password: secret,
      ),
      from: mailer.Address(from, app),
      app: app,
      instance: pod.config.apiServer.publicHost,
    );
  }

  @override
  Future<void> send(
    Session session, {
    required String to,
    required String code,
    required EmailCodePurpose purpose,
    required String language,
  }) => mail(to: to, code: code, purpose: purpose, language: language);

  @override
  Future<void> sendResetNotice(
    Session session, {
    required String to,
    required AccountResetKind kind,
    required DateTime takesEffectAt,
    required String language,
  }) => _deliver(
    to,
    resetMail(
      kind: kind,
      takesEffectAt: takesEffectAt,
      language: language,
      app: _app,
      instance: _instance,
    ),
  );

  @override
  Future<void> sendCodesWaitNotice(
    Session session, {
    required String to,
    required DateTime until,
    required String language,
  }) => _deliver(
    to,
    codesWaitMail(
      until: until,
      language: language,
      app: _app,
      instance: _instance,
    ),
  );

  @override
  Future<void> sendInvitation(
    Session session, {
    required String to,
    required String inviter,
    required String app,
    required Uri link,
    required DateTime lapsesAt,
    required String language,
  }) => _deliver(
    to,
    invitationMail(
      inviter: inviter,
      app: app,
      link: link,
      lapsesAt: lapsesAt,
      language: language,
    ),
  );

  /// Mails [code] for [purpose] to [to], worded in [language]; throws what
  /// the service answered when it took no mail.
  Future<void> mail({
    required String to,
    required String code,
    required EmailCodePurpose purpose,
    required String language,
  }) => _deliver(
    to,
    codeMail(
      code: code,
      purpose: purpose,
      language: language,
      app: _app,
      instance: _instance,
    ),
  );

  Future<void> _deliver(
    String to,
    ({String subject, String body}) mail,
  ) async {
    await mailer.send(
      mailer.Message()
        ..from = _from
        ..recipients.add(to)
        ..subject = mail.subject
        ..text = mail.body,
      _server,
      timeout: const Duration(seconds: 20),
    );
  }
}

/// How codes are mailed on an instance in [runMode]: through [smtp] where
/// its operator set one up, into the log in development otherwise, and not
/// at all elsewhere (no email sign-in).
CodeMailer? codeMailerFor({
  required String runMode,
  required CodeMailer? smtp,
}) =>
    smtp ??
    (runMode == ServerpodRunMode.development ? const LogCodeMailer() : null);
