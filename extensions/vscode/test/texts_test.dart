import 'package:halkyone_practice_link/halkyone_practice_link.dart';
import 'package:halkyone_vscode/halkyone_vscode.dart';
import 'package:test/test.dart';

import 'support/fake_halkyon.dart';

/// The panel's words, in the editor's language.
void main() {
  test("follow the editor's language, American English else", () {
    expect(Texts.of('de').next, 'Weiter');
    expect(Texts.of('en').todayNone, contains('practice'));
    expect(Texts.of('en-gb').todayNone, contains('practise'));
    expect(Texts.of('fr').todayNone, contains('practice'));
  });

  test('every state says something in every language, what others wrote '
      'escaped', () {
    final evil = scenario(
      '"><script>',
      inside: environment('1', cloudInit: '</pre><script>', title: '<b>'),
    );
    const run = ScriptRun(ScriptOutcome.failed, '</pre><script>x');
    final working = SessionWorking(
      scenario: evil,
      vm: 'vm',
      left: 2,
      hints: 1,
      lastCheck: run,
    );
    const error = SetUpFailed('<script>');
    final states = <PanelState>[
      const PanelLoading(),
      const PanelUnpaired(ended: true),
      const PanelToday([]),
      const PanelToday([StudysetToday(id: '"<', title: '<script>', count: 1)]),
      const PanelElsewhere('<script>'),
      const PanelTrouble(error),
      for (final session in <SessionState>[
        const SessionLoading(),
        SessionAsks(
          evil,
          const VmLaunch(
            replaces: true,
            deletes: [
              KeptVm(name: 'a', state: VmState.stopped, title: '<script>'),
            ],
          ),
        ),
        for (final stage in [null, ...VmStage.values])
          SessionPreparing(evil, stage),
        working,
        SessionSolved(evil, run),
        SessionRated(evil),
        SessionRated(evil, way: '<script>'),
        const SessionDone(),
        SessionSetupFailed(evil, run),
        SessionTrouble(error, back: working),
      ])
        PanelSession(session),
    ];
    for (final language in ['de', 'en', 'en-gb']) {
      for (final state in states) {
        final html = panelHtml(state, Texts.of(language));
        expect(html, isNotEmpty);
        expect(html, isNot(contains('<script')), reason: '$state');
        expect(html, isNot(contains('data-arg=""')), reason: '$state');
      }
    }
  });
}
