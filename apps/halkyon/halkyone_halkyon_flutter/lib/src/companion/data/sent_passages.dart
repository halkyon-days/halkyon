import 'package:halkyone_halkyon_companion/sent_passage.dart';

/// The passages the right-click menu sends from pages (Halkyon's ADR 0047,
/// D6, step 4a), each once: in the browser, from its session storage
/// (`ExtensionSentPassages`); in tests, as a test sends them.
abstract interface class SentPassages() {
  /// The passage waiting as it is first listened to, if any, then each one
  /// sent.
  Stream<SentPassage> get sent;
}
