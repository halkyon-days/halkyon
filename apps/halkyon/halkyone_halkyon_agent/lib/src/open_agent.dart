import 'package:halkyone_halkyon_agent/src/agent_drafts.dart';
import 'package:halkyone_halkyon_agent/src/agent_library.dart';
import 'package:halkyone_halkyon_agent/src/agent_sync.dart';

/// The agent signed in on its instance with its data open (Halkyon's ADR
/// 0044, D7, D43, D49): its library, its sync, and what closes them.
final class const OpenAgent({
  /// What its tools read and suggest through.
  required final AgentLibrary library,

  /// Its drafts, kept in its home (Halkyon's ADR 0065, D9).
  required final AgentDrafts drafts,

  /// Sends the files that wait to the instance; whether none waits still.
  required final Future<bool> Function() uploadFiles,

  /// Its sync.
  required final AgentSync sync,

  /// Closes its data and its connection.
  required final Future<void> Function() close,
});
