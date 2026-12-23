import 'dart:async';

import 'package:halkyone_halkyon_companion/sent_passage.dart';
import 'package:halkyone_halkyon_flutter/src/companion/data/sent_passages.dart';

/// Passages sent from a page as the test sends them, in place of the
/// browser's session storage.
class FakeSentPassages() implements SentPassages {
  final _controller = StreamController<SentPassage>.broadcast();

  /// How many were sent.
  int count = 0;

  /// Sends [passage], as the right-click menu would.
  void send(SentPassage passage) {
    count++;
    _controller.add(passage);
  }

  @override
  Stream<SentPassage> get sent => _controller.stream;
}
