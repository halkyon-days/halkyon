import 'dart:typed_data';

import 'package:halkyone_practice_link/halkyone_practice_link.dart';

/// What a port answered: the bytes where it took the request, and whether it
/// is a Halkyon that refused it.
typedef PortAnswer = ({Uint8List? bytes, bool refused});

/// Posts to this machine's own ports.
abstract interface class LinkTransport() {
  /// Posts [body] to [port]'s [practiceLinkPath] on 127.0.0.1; null where
  /// nothing answers.
  Future<PortAnswer?> post(int port, Uint8List body);
}

/// Why Halkyon didn't answer.
enum LinkProblem() {
  /// It doesn't run, or nobody is signed in.
  unreachable,

  /// It runs, but this editor isn't paired with it, or no longer.
  unpaired,

  /// What was asked for isn't there any more.
  gone,

  /// It doesn't know the ask: one of the two needs an update.
  unknown,

  /// It failed; asking again may work.
  failed,
}

/// Halkyon not answering what was asked.
class const LinkException(final LinkProblem problem) implements Exception {
  @override
  String toString() => 'LinkException(${problem.name})';
}

/// Asks Halkyon (ADR 0082, D7) as the editor [_code] paired.
class HalkyonClient(final LinkTransport _transport, final PairingCode _code) {
  /// The port that answered last, tried first.
  int? _port;

  /// Whether Halkyon is there; pairs [editor] the first time.
  Future<HelloAnswer> hello(String editor) =>
      _ask(AskHello(editor), HelloAnswer.of);

  /// The studysets with practice left today.
  Future<List<StudysetToday>> today() async =>
      (await _ask(const AskToday(), TodayAnswer.of)).studysets;

  /// The next scenario of [studysetId], without those [done].
  Future<NextAnswer> next(
    String studysetId, {
    Set<String> done = const {},
    String? environmentId,
  }) => _ask(
    AskNext(studysetId, done: done, environmentId: environmentId),
    NextAnswer.of,
  );

  /// The way to solve [scenarioId], which rates it Again.
  Future<String?> way(
    String scenarioId, {
    required DateTime at,
    required Duration took,
  }) async =>
      (await _ask(AskWay(scenarioId, at: at, took: took), WayAnswer.of)).way;

  /// Rates [scenarioId].
  Future<void> rate(
    String scenarioId,
    SolvedRating rating, {
    required DateTime at,
    required Duration took,
  }) => _ask(AskRate(scenarioId, rating, at: at, took: took), DoneAnswer.of);

  /// Takes back the rating of [scenarioId] made [at] that moment.
  Future<void> undo(String scenarioId, {required DateTime at}) =>
      _ask(AskUndo(scenarioId, at: at), DoneAnswer.of);

  /// Every environment there is, by id.
  Future<Map<String, String>> environments() async =>
      (await _ask(const AskEnvironments(), EnvironmentsAnswer.of)).titles;

  Future<T> _ask<T>(
    PracticeAsk ask,
    T? Function(Map<String, Object?> json) read,
  ) async {
    var refused = false;
    for (final port in {?_port, ...practiceLinkPorts}) {
      // each port its own request, as one is answered once
      final request = await RequestSeal.seal(
        ask.toJson(),
        key: _code.key,
        id: _code.id,
      );
      final answer = await _transport.post(port, request.bytes);
      final bytes = answer?.bytes;
      if (bytes == null) {
        refused = refused || (answer?.refused ?? false);
        continue;
      }
      final json = await AnswerSeal.open(
        bytes,
        key: _code.key,
        request: request.nonce,
      );
      if (json == null) {
        // another program there, which can't seal as Halkyon does
        continue;
      }
      _port = port;
      if (RefusedAnswer.of(json) case RefusedAnswer(:final reason)) {
        throw LinkException(switch (reason) {
          LinkRefusal.gone => LinkProblem.gone,
          LinkRefusal.unknown => LinkProblem.unknown,
          LinkRefusal.failed => LinkProblem.failed,
        });
      }
      return read(json) ?? (throw const LinkException(LinkProblem.unknown));
    }
    _port = null;
    throw LinkException(
      refused ? LinkProblem.unpaired : LinkProblem.unreachable,
    );
  }
}
