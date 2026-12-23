import 'package:halkyone_base_server/base.dart';
import 'package:serverpod/serverpod.dart';
import 'package:test/test.dart';

import '../support/fixtures.dart';
import '../test_tools/serverpod_test_tools.dart';

// The instance's `/privacy` (Halkyon's ADR 0021, D27 and D39): made
// from its settings, in English or German, readable before signing up: who
// may sign up, where the data and backups are, what is kept, the host's own
// words of its app, each assistant with what goes where, and personal keys.

final _claude = {
  'ASSISTANTS': 'claude',
  'ASSISTANT_ID_KEY': 'k' * assistantIdKeyMinLength,
  'ASSISTANT_CLAUDE_NAME': 'Claude Sonnet',
  'ASSISTANT_CLAUDE_PROTOCOL': 'anthropic',
  'ASSISTANT_CLAUDE_MODEL': 'claude-sonnet-5-5',
  'ASSISTANT_CLAUDE_KEY': 'sk-ant-secret',
  'ASSISTANT_CLAUDE_IMAGES': 'on',
};

void main() {
  withServerpod('The privacy page', (sessionBuilder, endpoints) {
    late Serverpod pod;

    setUp(() {
      useBase(
        sessionBuilder,
        privacyPagePoints: [
          (
            english: 'Your studysets are kept to sync them.',
            german: 'Deine Lernsets werden zum Abgleich aufbewahrt.',
          ),
        ],
      );
      pod = sessionBuilder.build().serverpod;
    });
    tearDown(() {
      useSignUpMode(pod, null);
      useAssistants(pod, null);
      useAgents(pod, null);
    });

    String page({
      String? acceptLanguage,
      ({String? data, String? backups}) locations = (data: null, backups: null),
    }) =>
        privacyPage(pod, acceptLanguage: acceptLanguage, locations: locations);

    test('says who may sign up, as the operator set it', () {
      useSignUpMode(pod, SignUpMode.open);
      expect(page(), contains('Anyone may make an account here.'));
      useSignUpMode(pod, SignUpMode.approval);
      expect(page(), contains('An operator approves each new account'));
      useSignUpMode(pod, SignUpMode.closed);
      expect(page(), contains('Nobody can make an account here now.'));
    });

    test("says whether people may make agents (Halkyon's ADR 0044, D45), and "
        'what one may do', () {
      expect(page(), contains('People may make agents here'));
      expect(
        page(acceptLanguage: 'de'),
        contains('Hier kann man Agenten anlegen'),
      );
      useAgents(pod, false);
      expect(page(), contains('Nobody can make agents here.'));
      expect(
        page(acceptLanguage: 'de'),
        contains('Hier kann niemand Agenten anlegen.'),
      );
    });

    test('says where the data and the backups are, or that the operator '
        "doesn't say", () {
      expect(
        page(locations: (data: 'DE', backups: 'EU')),
        allOf(contains('<b>DE</b>'), contains('<b>EU</b>')),
      );
      expect(
        page(locations: (data: 'DE', backups: noBackups)),
        contains('keeps no backups'),
      );
      expect(page(), contains("The operator doesn't say where"));
    });

    test('says what the instance keeps of a person, and the host its own '
        "words of its app's data", () {
      final text = page();
      expect(text, contains('never your address'));
      expect(text, contains('no IP address'));
      // SimpleLogin went (ADR 0055, D6): an address and a password alone.
      expect(text, isNot(contains('SimpleLogin')));
      expect(text, contains('Your studysets are kept to sync them.'));
    });

    test('names each assistant with its provider and model, what goes, and '
        'what is counted, never its key (D27)', () {
      useAssistants(pod, assistantsFrom(_claude.get));
      final text = page();
      expect(text, contains('Claude Sonnet'));
      expect(text, contains('claude-sonnet-5-5'));
      expect(text, contains('api.anthropic.com'));
      expect(text, contains('reads images'));
      expect(text, contains('keeps none of it'));
      expect(text, contains('never what was asked'));
      expect(text, isNot(contains('sk-ant-secret')));
      expect(text, contains('Assistants with your own key are not offered'));
    });

    test('says when there is no assistant, and when personal keys are '
        'allowed (D5, D6)', () {
      expect(page(), contains('This instance offers no assistant.'));
      useAssistants(pod, assistantsFrom({'ASSISTANT_OWN_KEYS': 'on'}.get));
      expect(page(), contains('you may add assistants with your own key'));
    });

    test('in German, where the visitor reads German first', () {
      useAssistants(pod, assistantsFrom(_claude.get));
      final text = page(acceptLanguage: 'de-DE,de;q=0.9,en;q=0.8');
      expect(text, contains('<html lang="de">'));
      expect(text, contains('Datenschutz'));
      expect(text, contains('Deine Lernsets werden zum Abgleich'));
      expect(text, contains('Claude Sonnet'));
      expect(text, contains('<p class="project">Teil von Halkyon Days</p>'));
      expect(page(), contains('<html lang="en">'));
      // The project every app is part of (Halkyon Days' ADR 0045, D1).
      expect(
        page(),
        contains('<p class="project">Part of Halkyon Days</p>'),
      );
    });

    test("escapes what the operator's settings hold", () {
      useAssistants(
        pod,
        assistantsFrom(
          {..._claude, 'ASSISTANT_CLAUDE_NAME': '<script>x</script>'}.get,
        ),
      );
      expect(page(), isNot(contains('<script>')));
    });

    test('on a member, names no assistant (D43)', () {
      useBase(
        sessionBuilder,
        app: 'myrmex',
        accounts: MemberOfRegister(Uri.parse('http://learn.test:8082')),
      );
      useAssistants(pod, assistantsFrom(_claude.get));
      expect(page(), contains('This instance offers no assistant.'));
    });
  });
}

extension on Map<String, String> {
  String? get(String name) => this[name];
}
