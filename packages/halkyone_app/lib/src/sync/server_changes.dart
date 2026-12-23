import 'package:halkyone_app/src/sync/sync_service.dart';
import 'package:halkyone_base_client/halkyone_base_client.dart' as protocol;

/// The module's stream of changes elsewhere (Halkyon's ADR 0054, D12), as
/// [SyncService] takes it.
ChangeFeed serverChangesOf(protocol.Caller base) =>
    () => base.push.changes().map((notice) => notice.opened);
