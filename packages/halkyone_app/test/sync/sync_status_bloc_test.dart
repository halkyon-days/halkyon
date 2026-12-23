import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Taygete, Myrmex and Enhydra made the bloc without starting it, so their
  // banner on mobile data and the Sync card stayed as they first were while
  // syncs ran (found 1 Dec 2026): it follows the sync from the start.
  test('follows the sync from the start, unasked', () async {
    final sync = SyncService(({required onMerge}) async {});
    addTearDown(sync.dispose);
    final bloc = SyncStatusBloc(sync);
    addTearDown(bloc.close);
    expect(bloc.state.lastSyncedAt, isNull);

    sync.syncNow();
    await pumpEventQueue();

    expect(bloc.state.lastSyncedAt, isNotNull);
  });
}
