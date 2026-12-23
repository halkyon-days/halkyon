import 'dart:convert';
import 'dart:io';

import 'package:halkyone_base_server/src/admission/admission.dart';
import 'package:halkyone_base_server/src/admission/sign_up_config.dart';
import 'package:halkyone_base_server/src/agent/agents_config.dart';
import 'package:halkyone_base_server/src/assistant/assistant_grants.dart';
import 'package:halkyone_base_server/src/assistant/assistants_config.dart';
import 'package:halkyone_base_server/src/auth/membership.dart';
import 'package:halkyone_base_server/src/common/web_page.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/halkyone_base.dart';
import 'package:halkyone_base_server/src/instance/data_location.dart';
import 'package:halkyone_base_server/src/instance/source_code.dart';
import 'package:halkyone_base_server/src/password/key_proof.dart';
import 'package:serverpod/serverpod.dart';

// The instance's privacy page (Halkyon's ADR 0021, D27 and D39):
// made from its settings, so it says what this instance does, whoever runs
// it, readable before anyone signs up. What the module keeps, then the
// host's words of its app's data ([HalkyonBase.privacyPagePoints]), then the
// assistants. No JavaScript, no cookies, nothing fetched.

/// The page, in the first of English and German [acceptLanguage] names
/// (English otherwise), with where the data and backups are as [locations]
/// says (the operator's `DATA_LOCATION` and `BACKUP_LOCATION` unless given).
String privacyPage(
  Serverpod pod, {
  String? acceptLanguage,
  ({String? data, String? backups})? locations,
}) {
  final german = prefersGerman(acceptLanguage);
  final where = locations ?? (data: dataLocation(), backups: backupLocation());
  final words = german ? _german : _english;
  final host = Uri.parse(publicInstanceUrlOf(pod)).host;
  final assistants = isMember(pod) ? Assistants.none : assistantsOf(pod);
  final points = HalkyonBase.of(pod).privacyPagePoints;
  final page = StringBuffer()
    ..writeln('<!doctype html>')
    ..writeln('<html lang="${german ? 'de' : 'en'}">')
    ..writeln('<head>')
    ..writeln('<meta charset="utf-8">')
    ..writeln(
      '<meta name="viewport" content="width=device-width, initial-scale=1">',
    )
    ..writeln('<title>${_text.convert(words.title(host))}</title>')
    ..writeln('<style>$pageStyle</style>')
    ..writeln('</head>')
    ..writeln('<body>')
    ..writeln('<main>')
    ..writeln('<h1>${_text.convert(words.title(host))}</h1>')
    ..writeln('<p class="address">${words.lead}</p>')
    ..writeln('<h2>${words.signUpHeading}</h2>')
    ..writeln('<p>${words.signUp(signUpModeOf(pod))}</p>')
    ..writeln('<p>${words.agents(agentsOfferedOn(pod))}</p>')
    ..writeln('<h2>${words.whereHeading}</h2>')
    ..writeln('<p>${words.where(_code(where.data), _code(where.backups))}</p>')
    ..writeln('<h2>${words.keptHeading}</h2>')
    ..writeln('<ul>');
  for (final kept in [words.account, words.sessions, words.addresses]) {
    page.writeln('<li>$kept</li>');
  }
  for (final point in points) {
    page.writeln(
      '<li>${_text.convert(german ? point.german : point.english)}</li>',
    );
  }
  page
    ..writeln('<li>${words.log}</li>')
    ..writeln('</ul>')
    ..writeln('<h2>${words.assistantsHeading}</h2>');
  if (assistants.all.isEmpty) {
    page.writeln('<p>${words.noAssistant}</p>');
  } else {
    page
      ..writeln('<p>${words.assistantsOffered}</p>')
      ..writeln('<ul>');
    for (final assistant in assistants.all) {
      page.writeln(
        '<li>${words.assistant(
          name: _text.convert(assistant.name),
          model: _text.convert(assistant.endpoint.model),
          host: _text.convert(assistant.endpoint.host),
          images: assistant.images,
        )}</li>',
      );
    }
    page
      ..writeln('</ul>')
      ..writeln('<p>${words.whatGoes}</p>')
      ..writeln('<p>${words.counted(assistantFiguresMonths)}</p>');
  }
  page
    ..writeln('<p>${assistants.ownKeys ? words.ownKeys : words.noOwnKeys}</p>')
    ..writeln(
      '<p class="app">${words.madeFrom} '
      '<a href="${_attribute.convert(sourceCodeUrl(pod))}">'
      '${_text.convert(sourceCodeUrl(pod))}</a></p>',
    )
    ..writeln(projectFoot(german: german))
    ..writeln('</main>')
    ..writeln('</body>')
    ..writeln('</html>');
  return page.toString();
}

/// Serves [privacyPage] on [pod]'s web server, at `/privacy`, which Caddy
/// forwards there (the host's `deploy/Caddyfile`). Before
/// `addProfilePageRoute`, whose one segment would take it otherwise.
void addPrivacyPageRoute(Serverpod pod) {
  if (pod.config.webServer == null) {
    return;
  }
  pod.webServer.addRoute(_PrivacyPageRoute(), '/privacy');
}

class _PrivacyPageRoute() extends Route {
  this : super(methods: {Method.get, Method.head});

  @override
  Future<Result> handleCall(Session session, Request request) async =>
      Response.ok(
        body: Body.fromString(
          privacyPage(
            session.serverpod,
            acceptLanguage: request.headers[HttpHeaders.acceptLanguageHeader]
                ?.join(','),
          ),
          mimeType: MimeType.html,
        ),
        headers: Headers.fromMap({
          // Nothing runs, and nothing is fetched.
          'content-security-policy': [
            "default-src 'none'; style-src 'unsafe-inline'",
          ],
          'x-content-type-options': ['nosniff'],
          'referrer-policy': ['no-referrer'],
          HttpHeaders.cacheControlHeader: ['public, max-age=300'],
        }),
      );
}

const _text = HtmlEscape(HtmlEscapeMode.element);
const _attribute = HtmlEscape(HtmlEscapeMode.attribute);

/// A location's code in bold; null stays null.
String? _code(String? code) =>
    code == null ? null : '<b>${_text.convert(code)}</b>';

/// The page's words in one language, whole sentences each (HTML, the
/// operator's values escaped before they are put in).
final class _Words {
  const _Words({
    required this.title,
    required this.lead,
    required this.signUpHeading,
    required this.signUp,
    required this.agents,
    required this.whereHeading,
    required this.where,
    required this.keptHeading,
    required this.account,
    required this.sessions,
    required this.addresses,
    required this.log,
    required this.assistantsHeading,
    required this.noAssistant,
    required this.assistantsOffered,
    required this.assistant,
    required this.whatGoes,
    required this.counted,
    required this.ownKeys,
    required this.noOwnKeys,
    required this.madeFrom,
  });

  final String Function(String host) title;
  final String lead;
  final String signUpHeading;
  final String Function(SignUpMode mode) signUp;

  /// Whether people may make agents here (Halkyon's ADR 0044, D45), and
  /// what one is.
  final String Function(bool offered) agents;
  final String whereHeading;
  final String Function(String? data, String? backups) where;
  final String keptHeading;
  final String account;
  final String sessions;
  final String addresses;
  final String log;
  final String assistantsHeading;
  final String noAssistant;
  final String assistantsOffered;
  final String Function({
    required String name,
    required String model,
    required String host,
    required bool images,
  })
  assistant;
  final String whatGoes;
  final String Function(int months) counted;
  final String ownKeys;
  final String noOwnKeys;
  final String madeFrom;
}

final _english = _Words(
  title: (host) => 'Privacy on $host',
  lead:
      'What this instance keeps, where, and what goes elsewhere, as its '
      'settings say. Its operator runs it, and may say more.',
  signUpHeading: 'Who may sign up',
  signUp: (mode) => switch (mode) {
    SignUpMode.open => 'Anyone may make an account here.',
    SignUpMode.approval =>
      'An operator approves each new account. Until then it waits, with '
          'access to nothing; one not approved within '
          '${unapprovedSignUpLifetime.inDays} days is deleted with all it '
          'holds.',
    SignUpMode.closed => 'Nobody can make an account here now.',
  },
  agents: (offered) => offered
      ? 'People may make agents here: accounts of their own that a program, '
            'such as an AI assistant, signs in to with a token. An agent sees '
            'only what it is invited to, as a Viewer, and changes nothing '
            'itself: it suggests.'
      : 'Nobody can make agents here.',
  whereHeading: 'Where',
  where: (data, backups) => switch ((data, backups)) {
    (null, _) => "The operator doesn't say where people's data is kept.",
    (final data?, '<b>$noBackups</b>') =>
      "People's data is kept in $data (an ISO 3166 code, EU for the European "
          'Union: where the disks are); the instance keeps no backups.',
    (final data?, null) =>
      "People's data is kept in $data (an ISO 3166 code, EU for the European "
          'Union: where the disks are).',
    (final data?, final backups?) =>
      "People's data is kept in $data, its backups in $backups (ISO 3166 "
          'codes, EU for the European Union: where the disks are).',
  },
  keptHeading: 'What the instance keeps',
  account:
      '<b>Your account:</b> a random ID, your handle, when it was made, and '
      'how you sign in: of your email address, only a keyed fingerprint '
      '(HMAC-SHA256), never your address; of your password, what proves '
      'you know it (SRP), never the password, and your account’s keys, '
      'encrypted on your devices. Your profile (your handle, and the name, '
      'bio, links and picture you give it) anyone can see, on its page.',
  sessions:
      '<b>Sessions:</b> for each device you are signed in on, when it signed '
      'in, when it was last used and when it ends; no device name, no IP '
      'address.',
  addresses:
      '<b>IP addresses:</b> only to limit how many sign-ins and codes one '
      'network may ask for, for the hour such a limit counts, and deleted '
      'within the hour after.',
  log:
      '<b>The server’s log:</b> for each call, your account’s ID, what was '
      'called and how long it took; no IP address, nothing you sent. The '
      'operator’s system keeps it as long as it keeps its logs.',
  assistantsHeading: 'Assistants',
  noAssistant: 'This instance offers no assistant.',
  assistantsOffered:
      'The operator offers these assistants, each only to the people they '
      'grant it to, with limits:',
  assistant:
      ({required name, required model, required host, required images}) =>
          '<b>$name</b>: the model $model at $host'
          '${images ? ', which reads images you add' : ''}.',
  whatGoes:
      'Only what you send from the app goes, once you agreed to it there: '
      'your question, what you pick of what it is about, and what the '
      'assistant looks up where you let it. It passes through '
      'the instance on its way to the provider; the instance keeps none of '
      'it, and the provider’s own terms apply to it. Each request carries an '
      'ID the instance makes for you, which tells the provider nothing of who '
      'you are.',
  counted: (months) =>
      'The instance counts, per person, assistant and day, the requests, the '
      'tokens and what they cost; the operator sees them, never what was '
      'asked. They are kept for this month and the ${months - 1} before it, '
      'and deleted with your account.',
  ownKeys:
      'In the app you may add assistants with your own key: the app then asks '
      'your provider directly, and the instance sees neither the key nor the '
      'question.',
  noOwnKeys: 'Assistants with your own key are not offered here.',
  madeFrom: 'Made from the instance’s settings. What it runs:',
);

final _german = _Words(
  title: (host) => 'Datenschutz auf $host',
  lead:
      'Was diese Instanz aufbewahrt, wo, und was woandershin geht, wie ihre '
      'Einstellungen es sagen. Wer sie betreibt, kann mehr dazu sagen.',
  signUpHeading: 'Wer ein Konto anlegen kann',
  signUp: (mode) => switch (mode) {
    SignUpMode.open => 'Hier kann jeder ein Konto anlegen.',
    SignUpMode.approval =>
      'Ein Admin gibt jedes neue Konto frei. Bis dahin wartet es, ohne '
          'Zugriff auf irgendetwas; eines, das nicht binnen '
          '${unapprovedSignUpLifetime.inDays} Tagen freigegeben wird, wird mit '
          'allem gelöscht, was es enthält.',
    SignUpMode.closed => 'Hier kann gerade niemand ein Konto anlegen.',
  },
  agents: (offered) => offered
      ? 'Hier kann man Agenten anlegen: eigene Konten, mit denen sich ein '
            'Programm, etwa ein KI-Assistent, über einen Token anmeldet. Ein '
            'Agent sieht nur, wozu er eingeladen wird, als Betrachter, und '
            'ändert selbst nichts: Er schlägt vor.'
      : 'Hier kann niemand Agenten anlegen.',
  whereHeading: 'Wo',
  where: (data, backups) => switch ((data, backups)) {
    (null, _) => 'Wer die Instanz betreibt, sagt nicht, wo die Daten liegen.',
    (final data?, '<b>$noBackups</b>') =>
      'Die Daten liegen in $data (ein Code nach ISO 3166, EU für die '
          'Europäische Union: dort, wo die Festplatten stehen); Sicherungen '
          'bewahrt die Instanz keine auf.',
    (final data?, null) =>
      'Die Daten liegen in $data (ein Code nach ISO 3166, EU für die '
          'Europäische Union: dort, wo die Festplatten stehen).',
    (final data?, final backups?) =>
      'Die Daten liegen in $data, ihre Sicherungen in $backups (Codes nach '
          'ISO 3166, EU für die Europäische Union: dort, wo die Festplatten '
          'stehen).',
  },
  keptHeading: 'Was die Instanz aufbewahrt',
  account:
      '<b>Dein Konto:</b> eine zufällige ID, dein Handle, wann es angelegt '
      'wurde, und wie du dich anmeldest: von deiner E-Mail-Adresse nur ein mit '
      'einem Schlüssel gebildeter Fingerabdruck (HMAC-SHA256), nie deine '
      'Adresse; von deinem Passwort, was beweist, dass du es kennst (SRP), '
      'nie das Passwort, und die Schlüssel deines Kontos, '
      'auf deinen Geräten verschlüsselt. Dein Profil (dein Handle und der '
      'Name, das „Über dich“, die Links und das Bild, die du ihm gibst) kann '
      'jeder sehen, auf seiner Seite.',
  sessions:
      '<b>Sitzungen:</b> für jedes Gerät, auf dem du angemeldet bist, wann es '
      'sich angemeldet hat, wann es zuletzt genutzt wurde und wann die '
      'Sitzung endet; kein Gerätename, keine IP-Adresse.',
  addresses:
      '<b>IP-Adressen:</b> nur, um zu begrenzen, wie viele Anmeldungen und '
      'Codes ein Netz anfragen kann, für die Stunde, die eine solche Grenze '
      'zählt, und in der Stunde danach gelöscht.',
  log:
      '<b>Das Protokoll des Servers:</b> für jeden Aufruf die ID deines '
      'Kontos, was aufgerufen wurde und wie lange es dauerte; keine '
      'IP-Adresse, nichts, was du gesendet hast. Das System, auf dem die '
      'Instanz läuft, bewahrt es so lange auf wie seine Protokolle.',
  assistantsHeading: 'Assistenten',
  noAssistant: 'Diese Instanz bietet keinen Assistenten an.',
  assistantsOffered:
      'Wer die Instanz betreibt, bietet diese Assistenten an, jeden nur '
      'denen, denen er freigegeben ist, mit Grenzen:',
  assistant:
      ({required name, required model, required host, required images}) =>
          '<b>$name</b>: das Modell $model bei $host'
          '${images ? ', das Bilder liest, die du hinzufügst' : ''}.',
  whatGoes:
      'Es geht nur, was du aus der App sendest, nachdem du dort zugestimmt '
      'hast: deine Frage, was du davon auswählst, worum es geht, und was der '
      'Assistent nachschlägt, wo du es lässt. Es geht '
      'auf dem Weg zum Anbieter durch die Instanz; die Instanz bewahrt nichts '
      'davon auf, und für den Anbieter gelten seine eigenen Bedingungen. Jede '
      'Anfrage trägt eine ID, die die Instanz für dich bildet und die dem '
      'Anbieter nichts darüber sagt, wer du bist.',
  counted: (months) =>
      'Die Instanz zählt je Person, Assistent und Tag die Anfragen, die '
      'Tokens und was sie kosten; wer die Instanz betreibt, sieht sie, nie, '
      'was gefragt wurde. Sie werden für diesen Monat und die ${months - 1} davor '
      'aufbewahrt und mit deinem Konto gelöscht.',
  ownKeys:
      'In der App kannst du Assistenten mit deinem eigenen Schlüssel '
      'hinzufügen: Die App fragt dann direkt deinen Anbieter, und die Instanz '
      'sieht weder den Schlüssel noch die Frage.',
  noOwnKeys: 'Assistenten mit eigenem Schlüssel werden hier nicht angeboten.',
  madeFrom: 'Aus den Einstellungen der Instanz erstellt. Was sie ausführt:',
);
