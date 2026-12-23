import 'dart:typed_data';

import 'package:halkyone_halkyon_flutter/src/feature/practice/data/loopback_host.dart';
import 'package:halkyone_practice_link/halkyone_practice_link.dart';

/// A [LoopbackHost] without a port: a test asks through it as the extension
/// does. [taken], it can't listen.
class FakeLoopbackHost({final bool taken = false}) implements LoopbackHost {
  AnswerRequest? _answer;

  /// Whether the app listens.
  bool get listening => _answer != null;

  @override
  Future<bool> open(AnswerRequest answer) async {
    if (!taken) {
      _answer = answer;
    }
    return !taken;
  }

  @override
  Future<void> close() async => _answer = null;

  /// What [request]'s bytes are answered with.
  Future<Uint8List?> send(Uint8List request) async =>
      await _answer?.call(request);

  /// Asks as the extension paired by [code]; null where it isn't answered.
  Future<Map<String, Object?>?> ask(PairingCode code, PracticeAsk ask) async {
    final request = await RequestSeal.seal(
      ask.toJson(),
      key: code.key,
      id: code.id,
    );
    final answer = await send(request.bytes);
    return answer == null
        ? null
        : await AnswerSeal.open(
            answer,
            key: code.key,
            request: request.nonce,
          );
  }
}
