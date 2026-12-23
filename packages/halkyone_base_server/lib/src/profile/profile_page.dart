import 'dart:convert';
import 'dart:io';

import 'package:halkyone_base_server/src/common/web_page.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:halkyone_base_server/src/halkyone_base.dart';
import 'package:halkyone_base_server/src/profile/profile_rules.dart';
import 'package:halkyone_base_server/src/register/account_register.dart';
import 'package:serverpod/serverpod.dart';

// A person's profile on the web (Halkyon's ADR 0011, decided 2026-10-15;
// ADR 0016): the page their
// other pages link back to with `rel="me"`, at the root of the account domain
// (`https://halkyon.eu/@ada`), so the address belongs to the
// identity rather than to one service, and stays when the identity is served
// from elsewhere. It shows what the app's profile sheet shows; no JavaScript,
// no cookies, nothing fetched but the avatar.

/// The page asked for at [segment] (the path's one segment, `@handle`) on
/// [host]: the profile, in the first of English and German [acceptLanguage]
/// names (English otherwise); a redirection (`location`) to its own address
/// when asked for on another host; not found for anything else.
Future<({int status, String html, String? location})> profilePage(
  Session session,
  String segment, {
  required String host,
  String? acceptLanguage,
}) async {
  final german = prefersGerman(acceptLanguage);
  final handle = segment.startsWith('@') ? segment.substring(1) : null;
  final profile = handle == null || !isHandle(handle)
      ? null
      : await AccountRegister.of(
          session.serverpod,
        ).profileByHandle(session, handle);
  if (profile == null) {
    return (
      status: 404,
      html: _notFound(german: german),
      location: null,
    );
  }
  // The register's own address for it: a member's server sends the page's
  // visitors there (ADR 0016).
  final own =
      Uri.tryParse(profile.pageUrl ?? '') ??
      profilePageUrl(session.serverpod, profile.handle);
  if (host.split(':').first.toLowerCase() != own.host.toLowerCase()) {
    return (status: 308, html: '', location: '$own');
  }
  return (
    status: 200,
    html: _page(
      profile,
      german: german,
      note: HalkyonBase.of(session.serverpod).profilePageNote,
    ),
    location: null,
  );
}

/// Serves profile pages on [pod]'s web server, at `/@handle`: one path
/// segment, which a host's literal routes come before (Halkyon Learn: the
/// register's calls). Caddy forwards `/@…` to it (the host's
/// `deploy/Caddyfile`).
void addProfilePageRoute(Serverpod pod) {
  if (pod.config.webServer == null) {
    return;
  }
  pod.webServer.addRoute(_ProfilePageRoute(), '/*');
}

class _ProfilePageRoute() extends Route {
  this : super(methods: {Method.get, Method.head});

  @override
  Future<Result> handleCall(Session session, Request request) async {
    final segments = request.url.pathSegments;
    final page = await profilePage(
      session,
      segments.length == 1 ? segments.single : '',
      host: request.headers.host?.host ?? '',
      acceptLanguage: request.headers[HttpHeaders.acceptLanguageHeader]?.join(
        ',',
      ),
    );
    if (page.location case final location?) {
      return Response(
        page.status,
        headers: Headers.fromMap({
          HttpHeaders.locationHeader: [location],
        }),
      );
    }
    return Response(
      page.status,
      body: Body.fromString(page.html, mimeType: MimeType.html),
      headers: Headers.fromMap({
        // Nothing runs, and only the avatar's picture is fetched.
        'content-security-policy': [
          "default-src 'none'; img-src https: http:; style-src 'unsafe-inline'",
        ],
        'x-content-type-options': ['nosniff'],
        'referrer-policy': ['no-referrer'],
        HttpHeaders.cacheControlHeader: ['public, max-age=300'],
      }),
    );
  }
}

const _text = HtmlEscape(HtmlEscapeMode.element);
const _attribute = HtmlEscape(HtmlEscapeMode.attribute);

String _page(
  Profile profile, {
  required bool german,
  required ProfilePageNote? note,
}) {
  final name = profile.displayName.isEmpty
      ? '@${profile.address}'
      : profile.displayName;
  final verified = {...?profile.verifiedLinks};
  final page = StringBuffer()
    ..writeln('<!doctype html>')
    ..writeln('<html lang="${german ? 'de' : 'en'}">')
    ..writeln('<head>')
    ..writeln('<meta charset="utf-8">')
    ..writeln(
      '<meta name="viewport" content="width=device-width, initial-scale=1">',
    )
    // People choose to be found in the app, not by search engines.
    ..writeln('<meta name="robots" content="noindex">')
    ..writeln(
      '<title>${_text.convert(name)} (@${_text.convert(profile.address)})'
      '</title>',
    );
  for (final link in profile.links) {
    page.writeln('<link rel="me" href="${_attribute.convert(link)}">');
  }
  page
    ..writeln('<style>$pageStyle</style>')
    ..writeln('</head>')
    ..writeln('<body>')
    ..writeln('<main>');
  if (profile.avatarUrl case final avatar?) {
    page.writeln(
      '<img class="avatar" src="${_attribute.convert(avatar)}" alt="" '
      'width="96" height="96">',
    );
  }
  page
    ..writeln('<h1>${_text.convert(name)}</h1>')
    ..writeln('<p class="address">@${_text.convert(profile.address)}</p>');
  if (profile.bio.isNotEmpty) {
    page.writeln(
      '<p class="bio">'
      '${_text.convert(profile.bio).replaceAll('\n', '<br>')}</p>',
    );
  }
  if (profile.links.isNotEmpty) {
    page.writeln('<ul class="links">');
    for (final link in profile.links) {
      page.writeln(
        '<li><a rel="me noopener" href="${_attribute.convert(link)}">'
        '${_text.convert(_shown(link))}</a>'
        '${verified.contains(link) ? ' <span class="verified">✓ '
                  '${german ? 'geprüft' : 'verified'}</span>' : ''}'
        '</li>',
      );
    }
    page.writeln('</ul>');
  }
  if (note != null) {
    page.writeln(
      '<p class="app">${_text.convert(german ? note.german : note.english)} '
      '<a href="${_attribute.convert('${note.link}')}">'
      '${_text.convert(_shown('${note.link}'))}</a></p>',
    );
  }
  page
    ..writeln(projectFoot(german: german))
    ..writeln('</main>')
    ..writeln('</body>')
    ..writeln('</html>');
  return page.toString();
}

/// [link] as a person reads it: without its scheme and a trailing slash.
String _shown(String link) =>
    link.replaceFirst(RegExp('^https?://'), '').replaceFirst(RegExp(r'/$'), '');

String _notFound({required bool german}) =>
    '<!doctype html>\n<html lang="${german ? 'de' : 'en'}">\n<head>\n'
    '<meta charset="utf-8">\n<meta name="robots" content="noindex">\n'
    '<title>${german ? 'Nicht gefunden' : 'Not found'}</title>\n'
    '<style>$pageStyle</style>\n</head>\n<body>\n<main>\n'
    '<h1>${german ? 'Dieses Profil gibt es nicht.' : "This profile doesn't exist."}'
    '</h1>\n</main>\n</body>\n</html>\n';
