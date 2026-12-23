import 'dart:convert';
import 'dart:io';

import 'package:halkyone_base_server/src/common/web_page.dart';
import 'package:halkyone_base_server/src/halkyone_base.dart';
import 'package:serverpod/serverpod.dart';

// The passkey page an app on Linux opens, which has no passkeys of its own
// (Halkyon's ADR 0077, D11; ADR 0084, D15): `/passkey`, whose script,
// `/passkey/page.js` (halkyone_passkey_page), asks the browser's passkeys what
// the app handed it in the address's fragment and posts the answer, sealed to
// the app, to the app's loopback port; then `/passkey?done` or
// `/passkey?ended`, where the app sends the browser on. The page holds no
// secret and fetches nothing: its texts, in the visitor's language, are its
// `<main>`'s data attributes, for the script to show.

/// Where the page's script lies in a server's folder, as
/// `tool/passkey_page.dart` and the servers' images build it; the page says so
/// where it wasn't built.
const passkeyPageScriptPath = 'web/passkey/page.js';

/// What the page is asked for.
enum PasskeyPageStep() {
  /// The page the app opens.
  ask,

  /// The app has the answer.
  done,

  /// The app couldn't use the answer.
  ended,
}

const _policy =
    "default-src 'none'; script-src 'self'; style-src 'unsafe-inline'; "
    "form-action http://127.0.0.1:*; base-uri 'none'; frame-ancestors 'none'";

/// The headers of the page: a form to this machine's loopback port alone, and
/// nothing fetched.
const Map<String, List<String>> passkeyPageHeaders = {
  'content-security-policy': [_policy],
  'x-content-type-options': ['nosniff'],
  // The instance's origin alone, never more: the form's post to the app's
  // port carries it as its Origin, which the app checks, where no-referrer
  // makes it `null` (the Fetch standard). An address's fragment, the
  // hand-off, is never sent.
  'referrer-policy': ['origin'],
  HttpHeaders.cacheControlHeader: ['no-store'],
};

/// The page of [app] at [step], in the first of English and German
/// [acceptLanguage] names; [built]: whether its script is there.
String passkeyPage(
  String app, {
  PasskeyPageStep step = PasskeyPageStep.ask,
  String? acceptLanguage,
  required bool built,
}) {
  final german = prefersGerman(acceptLanguage);
  if (step != PasskeyPageStep.ask) {
    final done = step == PasskeyPageStep.done;
    return _page(
      german ? 'Zurück zu $app' : 'Back to $app',
      _paragraph(switch ((german, done)) {
        (true, true) =>
          '$app hat die Antwort deines Passkeys und macht weiter. Du kannst '
              'diesen Tab schließen.',
        (true, false) =>
          '$app konnte diese Antwort nicht verwenden. Versuche es in $app '
              'noch einmal.',
        (false, true) =>
          "$app has your passkey's answer and goes on. You can close this "
              'tab.',
        (false, false) => "$app couldn't use this answer. Try again in $app.",
      }),
      german: german,
    );
  }
  final title = german
      ? 'Mit einem Passkey fortfahren'
      : 'Continue with a passkey';
  if (!built) {
    return _page(
      title,
      _paragraph(
        german
            ? 'Diese Instanz wurde ohne ihre Passkey-Seite gebaut. Melde dich '
                  'in $app mit deinem Passwort an.'
            : 'This instance was built without its passkey page. Sign in to '
                  '$app with your password.',
      ),
      german: german,
    );
  }
  final texts = german
      ? {
          'ready':
              '$app hat dich hierher geschickt. Fahre fort, dann fragt dein '
              'Browser nach deinem Passkey; $app macht danach von selbst '
              'weiter.',
          'working': 'Dein Browser fragt nach deinem Passkey.',
          'sending': 'Wird an $app übergeben …',
          'wrong':
              'Hier gibt es nichts zu tun: Diese Seite öffnet $app, wenn du '
              'dort einen Passkey benutzt.',
        }
      : {
          'ready':
              '$app sent you here. Continue, and your browser asks for your '
              'passkey; $app then goes on by itself.',
          'working': 'Your browser asks for your passkey.',
          'sending': 'Handing it to $app…',
          'wrong':
              'Nothing to do here: $app opens this page when you use a passkey '
              'there.',
        };
  final button = german ? 'Mit Passkey fortfahren' : 'Continue with a passkey';
  final noScript = german
      ? 'Diese Seite braucht JavaScript, um deinen Browser nach dem Passkey zu '
            'fragen.'
      : 'This page needs JavaScript to ask your browser for your passkey.';
  return _page(
    title,
    '<p id="status"></p>\n'
    '<p><button id="go" type="button" hidden>${_text.convert(button)}'
    '</button></p>\n'
    '<noscript>${_paragraph(noScript)}</noscript>\n'
    '<script src="/passkey/page.js" defer></script>\n',
    german: german,
    data: texts,
  );
}

/// Serves the passkey page and its script on [pod]'s web server, before the
/// profile pages' route, whose one segment would take it. Caddy forwards
/// `/passkey` and `/passkey/page.js` to it.
void addPasskeyPageRoute(Serverpod pod) {
  if (pod.config.webServer == null) {
    return;
  }
  final file = File(passkeyPageScriptPath);
  final script = file.existsSync() ? file.readAsStringSync() : null;
  pod.webServer
    ..addRoute(_PasskeyPageRoute(built: script != null), '/passkey')
    ..addRoute(_PasskeyScriptRoute(script), '/passkey/page.js');
}

class _PasskeyPageRoute({required final bool _built}) extends Route {
  this : super(methods: {Method.get, Method.head});

  @override
  Future<Result> handleCall(Session session, Request request) async {
    final query = request.url.queryParameters;
    return Response.ok(
      body: Body.fromString(
        passkeyPage(
          HalkyonBase.of(session.serverpod).appName,
          step: query.containsKey('done')
              ? PasskeyPageStep.done
              : query.containsKey('ended')
              ? PasskeyPageStep.ended
              : PasskeyPageStep.ask,
          acceptLanguage: request.headers[HttpHeaders.acceptLanguageHeader]
              ?.join(','),
          built: _built,
        ),
        mimeType: MimeType.html,
      ),
      headers: Headers.fromMap(passkeyPageHeaders),
    );
  }
}

class _PasskeyScriptRoute(final String? _script) extends Route {
  this : super(methods: {Method.get, Method.head});

  @override
  Future<Result> handleCall(Session session, Request request) async =>
      switch (_script) {
        null => Response.notFound(),
        final script => Response.ok(
          body: Body.fromString(script, mimeType: MimeType.javascript),
          headers: Headers.fromMap({
            'x-content-type-options': ['nosniff'],
            // A new release's script at the next sign-in.
            HttpHeaders.cacheControlHeader: ['no-cache'],
          }),
        ),
      };
}

const _text = HtmlEscape(HtmlEscapeMode.element);
const _attribute = HtmlEscape(HtmlEscapeMode.attribute);

String _paragraph(String text) => '<p>${_text.convert(text)}</p>';

String _page(
  String title,
  String body, {
  required bool german,
  Map<String, String> data = const {},
}) => [
  '<!doctype html>',
  '<html lang="${german ? 'de' : 'en'}">',
  '<head>',
  '<meta charset="utf-8">',
  '<meta name="viewport" content="width=device-width, initial-scale=1">',
  '<meta name="robots" content="noindex">',
  '<title>${_text.convert(title)}</title>',
  '<style>$pageStyle</style>',
  '</head>',
  '<body>',
  '<main${[
    for (final MapEntry(:key, :value) in data.entries) ' data-$key="${_attribute.convert(value)}"',
  ].join()}>',
  '<h1>${_text.convert(title)}</h1>',
  body,
  projectFoot(german: german),
  '</main>',
  '</body>',
  '</html>',
  '',
].join('\n');
