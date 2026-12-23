import 'package:halkyone_practice_link/halkyone_practice_link.dart';
import 'package:halkyone_vscode/src/halkyon_client.dart';
import 'package:halkyone_vscode/src/markdown_html.dart';
import 'package:halkyone_vscode/src/multipass.dart';
import 'package:halkyone_vscode/src/practice_panel.dart';
import 'package:halkyone_vscode/src/practice_session.dart';
import 'package:halkyone_vscode/src/scenario_runner.dart';
import 'package:halkyone_vscode/src/texts.dart';
import 'package:halkyone_vscode/src/vm_keeper.dart';

/// The panel's content for [state]. A button names what it does in
/// `data-do`, which `media/panel.js` sends back ([PracticePanel.act]).
///
/// [vm] is the VM the window is open in, whose work folder it needn't offer.
String panelHtml(PanelState state, Texts texts, {String? vm}) =>
    switch (state) {
      PanelLoading() => _busy(texts.loading),
      PanelUnpaired(:final ended) => [
        if (ended) _p(texts.unpaired),
        _p(texts.pairHow),
        _button('pair', texts.pair),
      ].join(),
      PanelToday(:final studysets) => [
        '<h2>${escaped(texts.today)}</h2>',
        if (studysets.isEmpty) _p(texts.todayNone),
        for (final studyset in studysets) _row(studyset, texts),
        _link('today', texts.refresh),
      ].join(),
      PanelElsewhere(:final scenario) => [
        _p(texts.elsewhere(scenario)),
        _button('open', texts.elsewhereOpen),
        _link('stop', texts.stop),
      ].join(),
      PanelTrouble(:final error) => [
        _trouble(error, texts),
        _button('today', texts.again, plain: _missing(error)),
        if (error case LinkException(problem: LinkProblem.unreachable))
          _button('pair', texts.pair, plain: true),
      ].join(),
      PanelSession(:final session) => _session(session, texts, vm),
    };

String _session(SessionState state, Texts texts, String? vm) => switch (state) {
  SessionLoading() => _busy(texts.loading),
  SessionAsks(:final scenario, :final plan) => _asks(
    scenario.environment,
    plan,
    texts,
  ),
  SessionPreparing(:final scenario, :final stage) => [
    '<h2>${escaped(scenario.title)}</h2>',
    _busy(texts.stage(stage)),
    if (stage == VmStage.launching || stage == VmStage.installing)
      _p(texts.patience, quiet: true),
  ].join(),
  final SessionWorking working => _working(working, texts, vm),
  SessionSolved(:final scenario, :final check) => [
    '<h2>${escaped(scenario.title)}</h2>',
    '<p class="good">${escaped(texts.solved)} ${escaped(texts.howWasIt)}</p>',
    '<div class="ratings">',
    for (final rating in SolvedRating.values)
      _button('rate', texts.rating(rating), argument: rating.name),
    '</div>',
    _output(check.said, texts),
  ].join(),
  SessionRated(:final scenario, rating: final rating?) => [
    '<h2>${escaped(scenario.title)}</h2>',
    _p(texts.rated(rating)),
    _button('next', texts.next),
    _button('undo', texts.undo, plain: true),
    _link('stop', texts.stop),
  ].join(),
  SessionRated(:final scenario, :final way) => [
    '<h2>${escaped(scenario.title)}</h2>',
    if (way == null) _p(texts.noWay) else '<div>${markdownHtml(way)}</div>',
    _p(texts.wayRated, quiet: true),
    _button('next', texts.next),
    _link('stop', texts.stop),
  ].join(),
  SessionDone() => [_p(texts.done), _button('stop', texts.finish)].join(),
  SessionSetupFailed(:final scenario, :final run) => [
    '<h2>${escaped(scenario.title)}</h2>',
    '<p class="bad" role="alert">${escaped(texts.setupFailed)}</p>',
    _output(run.said, texts, open: true),
    _button('next', texts.skip),
    _button('reset', texts.again, plain: true),
    _link('stop', texts.stop),
  ].join(),
  SessionTrouble(:final error, :final back) => [
    _trouble(error, texts),
    _button('retry', texts.again, plain: _missing(error)),
    if (back != null) _button('back', texts.back, plain: true),
    _link('stop', texts.stop),
  ].join(),
};

String _asks(LinkEnvironment environment, VmLaunch plan, Texts texts) => [
  '<h2>${escaped(texts.launchTitle(environment.title))}</h2>',
  _p(texts.launchSays(replaces: plan.replaces)),
  _p(texts.size(environment), quiet: true),
  if (plan.deletes.isNotEmpty) _deletes(plan.deletes, texts),
  // content others wrote: what runs is shown before it does (D8)
  '<details><summary>${escaped(texts.whatItSetsUp)}</summary>',
  if (environment.cloudInit.trim().isEmpty)
    _p(texts.nothingToSetUp)
  else
    '<pre>${escaped(environment.cloudInit)}</pre>',
  '</details>',
  _button('launch', texts.launch),
  _link('stop', texts.stop),
].join();

String _working(SessionWorking state, Texts texts, String? vm) {
  final SessionWorking(:scenario, :hints, :checking, :lastCheck) = state;
  return [
    '<small>${escaped(texts.left(state.left))}</small>',
    '<h2>${escaped(scenario.title)}</h2>',
    '<div>${markdownHtml(scenario.task)}</div>',
    for (final (index, hint) in scenario.hints.take(hints).indexed)
      _hint(index + 1, hint, texts),
    if (checking)
      _busy(texts.checking)
    else ...[
      if (lastCheck != null) ...[
        '<p class="bad" role="status">',
        escaped(
          lastCheck.outcome == ScriptOutcome.timedOut
              ? texts.timedOut
              : texts.notYet,
        ),
        '</p>',
        _output(lastCheck.said, texts, open: true),
      ],
      _button('check', texts.check),
      if (hints < scenario.hints.length)
        _button('hint', texts.hintShow(hints + 1), plain: true),
      if (state.vm != vm) _link('open', texts.openFolder),
      if (scenario.hasWay) _link('way', texts.way),
      _link('reset', texts.reset),
      _link('stop', texts.stop),
    ],
  ].join();
}

String _row(StudysetToday studyset, Texts texts) =>
    '<button class="row" data-do="studyset" '
    'data-arg="${escaped(studyset.id)}">'
    '<span>${escaped(studyset.title)}</span>'
    '<small>${escaped(texts.scenarios(studyset.count))}</small></button>';

String _deletes(List<KeptVm> vms, Texts texts) {
  final names = [for (final vm in vms) vm.title ?? vm.name].join(', ');
  return '<p class="bad">${escaped(texts.launchDeletes(names))}</p>';
}

String _hint(int number, String hint, Texts texts) =>
    '<section class="hint"><small>${escaped(texts.hint(number))}</small>'
    '${markdownHtml(hint)}</section>';

String _trouble(Object error, Texts texts) => [
  '<p class="bad" role="alert">${escaped(problemText(error, texts))}</p>',
  _output(problemDetail(error), texts),
  if (_missing(error)) _button('multipass', texts.multipassGet),
].join();

bool _missing(Object error) =>
    error is MultipassException &&
    (error.problem == MultipassProblem.missing ||
        error.problem == MultipassProblem.tooOld);

String _output(String said, Texts texts, {bool open = false}) =>
    said.trim().isEmpty
    ? ''
    : '<details${open ? ' open' : ''}>'
          '<summary>${escaped(texts.said)}</summary>'
          '<pre>${escaped(said)}</pre></details>';

String _busy(String text) =>
    '<p class="busy" role="status"><span class="spinner"></span>'
    '${escaped(text)}</p>';

String _p(String text, {bool quiet = false}) =>
    '<p${quiet ? ' class="quiet"' : ''}>${escaped(text)}</p>';

String _button(
  String action,
  String label, {
  String? argument,
  bool plain = false,
}) =>
    '<button class="${plain ? 'plain' : 'main'}" data-do="$action"'
    '${argument == null ? '' : ' data-arg="${escaped(argument)}"'}>'
    '${escaped(label)}</button>';

String _link(String action, String label) =>
    '<button class="link" data-do="$action">${escaped(label)}</button>';
