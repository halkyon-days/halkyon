import 'dart:convert';
import 'dart:io';

import 'package:halkyone_base_server/src/common/web_page.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/halkyone_base.dart';
import 'package:halkyone_base_server/src/instance/web_app_origin.dart';
import 'package:halkyone_base_server/src/shared_space/shared_spaces.dart';
import 'package:serverpod/serverpod.dart';

// The page a link to join a shared space opens (ADR 0044, D39): a mailed
// invitation's or a space's own. It says who invites, as whom, and how to
// go on in the app: on Android the app opens such links itself where it
// may (App Links), and elsewhere the person pastes the link into the app,
// or opens it in the instance's web app, where it serves one (Halkyon's
// ADR 0046).
// It names nothing of what is shared, which is sealed. No JavaScript, no
// cookies, nothing fetched.

/// The page for the link [token], in the first of English and German
/// [acceptLanguage] names (English otherwise): what it invites to, or that
/// it holds no more (404), alike for a token that never was. Where the
/// instance serves a web app at the origin [webApp], the page links to the
/// link's place in it, the token in the fragment, which no server is sent.
Future<({int status, String html})> joinPage(
  Session session,
  String token, {
  String? acceptLanguage,
  String? webApp,
}) async {
  final german = prefersGerman(acceptLanguage);
  final app = HalkyonBase.of(session.serverpod).appName;
  final preview = await joinPreview(session, token);
  if (preview == null) {
    return (
      status: 404,
      html: _page(
        german ? 'Diese Einladung gilt nicht mehr' : 'This invitation is over',
        [
          switch (german) {
            true =>
              'Sie wurde zurückgenommen, ist abgelaufen oder wurde schon '
                  'angenommen. Bitte um eine neue, wenn du beitreten '
                  'möchtest.',
            false =>
              'It was taken back, has lapsed, or was accepted already. Ask '
                  'for a new one if you would like to join.',
          },
        ],
        german: german,
      ),
    );
  }
  final inviter = switch ((preview.inviterName, preview.inviterHandle)) {
    ('', final handle?) => '@$handle',
    (final name, final handle?) => '$name (@$handle)',
    (final name, null) when name.isNotEmpty => name,
    _ => german ? 'Jemand' : 'Someone',
  };
  final role = switch ((preview.role, german)) {
    (SharedSpaceRole.editor, true) => 'siehst und änderst du, was geteilt ist',
    (SharedSpaceRole.editor, false) => 'you see and change what is shared',
    (_, true) => 'siehst du, was geteilt ist',
    (_, false) => 'you see what is shared',
  };
  final lapsesAt = switch (preview.lapsesAt) {
    final time? => _utc(time),
    null => '',
  };
  return (
    status: 200,
    html: _page(
      german
          ? '$inviter möchte in $app etwas mit dir teilen'
          : '$inviter wants to share something with you in $app',
      [
        if (german) 'Dort $role.' else 'There, $role.',
        switch (german) {
          true =>
            'Hast du $app auf Android, öffnet dieser Link es direkt. Sonst '
                'öffne $app und füge die Adresse dieser Seite dort ein, wo es '
                'anbietet, mit einem Link beizutreten.',
          false =>
            'If you have $app on Android, this link opens it directly. '
                "Otherwise open $app and paste this page's address where it "
                'offers to join with a link.',
        },
        if (preview.byEmail)
          switch (german) {
            true =>
              'Die App fragt nach der Adresse, an die die Einladung ging, und '
                  'schickt einen Code dorthin. Die Einladung gilt bis '
                  '$lapsesAt.',
            false =>
              'The app asks for the address the invitation went to and mails '
                  'a code there. The invitation holds until $lapsesAt.',
          },
      ],
      german: german,
      link: switch (webApp) {
        final origin? => (
          href: '$origin/#/join/${Uri.encodeComponent(token)}',
          text: german ? '$app im Browser öffnen' : 'Open $app in the browser',
        ),
        null => null,
      },
    ),
  );
}

/// Serves the pages of links to join at `/join/<token>` on [pod]'s web
/// server, before the profile pages' route. Caddy forwards `/join/…` to it
/// (the host's `deploy/Caddyfile`).
void addJoinPageRoute(Serverpod pod) {
  if (pod.config.webServer == null) {
    return;
  }
  pod.webServer.addRoute(
    _JoinPageRoute(webAppOrigin()),
    '/join/*',
  );
}

class _JoinPageRoute(
  /// The instance's web app's origin, if it serves one.
  final String? _webApp,
) extends Route {
  this : super(methods: {Method.get, Method.head});

  @override
  Future<Result> handleCall(Session session, Request request) async {
    final segments = request.url.pathSegments;
    final page = await joinPage(
      session,
      segments.length == 2 ? segments.last : '',
      acceptLanguage: request.headers[HttpHeaders.acceptLanguageHeader]?.join(
        ',',
      ),
      webApp: _webApp,
    );
    return Response(
      page.status,
      body: Body.fromString(page.html, mimeType: MimeType.html),
      headers: Headers.fromMap({
        // Nothing runs, and nothing is fetched.
        'content-security-policy': [
          "default-src 'none'; style-src 'unsafe-inline'",
        ],
        'x-content-type-options': ['nosniff'],
        // The page's address is the token: no page it links to learns it.
        'referrer-policy': ['no-referrer'],
        // Nor does any cache keep it: switched off, a link says so at once.
        HttpHeaders.cacheControlHeader: ['no-store'],
      }),
    );
  }
}

const _text = HtmlEscape(HtmlEscapeMode.element);
const _attribute = HtmlEscape(HtmlEscapeMode.attribute);

String _page(
  String title,
  List<String> paragraphs, {
  required bool german,
  ({String href, String text})? link,
}) {
  final page = StringBuffer()
    ..writeln('<!doctype html>')
    ..writeln('<html lang="${german ? 'de' : 'en'}">')
    ..writeln('<head>')
    ..writeln('<meta charset="utf-8">')
    ..writeln(
      '<meta name="viewport" content="width=device-width, initial-scale=1">',
    )
    // An invitation is for whoever it was given to, not for search engines.
    ..writeln('<meta name="robots" content="noindex">')
    ..writeln('<title>${_text.convert(title)}</title>')
    ..writeln('<style>$pageStyle</style>')
    ..writeln('</head>')
    ..writeln('<body>')
    ..writeln('<main>')
    ..writeln('<h1>${_text.convert(title)}</h1>');
  for (final paragraph in paragraphs) {
    page.writeln('<p>${_text.convert(paragraph)}</p>');
  }
  if (link != null) {
    page.writeln(
      '<p><a href="${_attribute.convert(link.href)}">'
      '${_text.convert(link.text)}</a></p>',
    );
  }
  page
    ..writeln(projectFoot(german: german))
    ..writeln('</main>')
    ..writeln('</body>')
    ..writeln('</html>');
  return page.toString();
}

/// [time] to the minute, in UTC, as the mails name it.
String _utc(DateTime time) {
  final utc = time.toUtc();
  String two(int value) => value.toString().padLeft(2, '0');
  return '${utc.year}-${two(utc.month)}-${two(utc.day)} '
      '${two(utc.hour)}:${two(utc.minute)} UTC';
}
