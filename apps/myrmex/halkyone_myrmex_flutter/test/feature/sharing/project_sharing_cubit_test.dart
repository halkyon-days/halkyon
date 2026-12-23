import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/bloc/project_sharing_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/data/project_sharing.dart';

/// Sharing a project with people (ADR 0052, D17): asked first, as it moves
/// the project; then under way until done with the shared project's ID,
/// or refused or failed with the project as it was.
void main() {
  Future<List<ProjectSharingState>> run(
    Future<String> Function(String id) share,
  ) async {
    final cubit = ProjectSharingCubit(share, 'p1');
    addTearDown(cubit.close);
    final states = <ProjectSharingState>[cubit.state];
    final subscription = cubit.stream.listen(states.add);
    await cubit.confirm();
    await Future<void>.delayed(Duration.zero);
    await subscription.cancel();
    return states;
  }

  test('asks, then shares, and ends with the shared project', () async {
    expect(await run((id) async => 'shared-$id'), const [
      ProjectSharingStateAsking(),
      ProjectSharingStateRunning(),
      ProjectSharingStateDone('shared-p1'),
    ]);
  });

  test('ends refused, with the reason', () async {
    expect(
      await run(
        (id) => throw const ProjectSharingRefused(
          ProjectSharingRefusal.notReached,
        ),
      ),
      const [
        ProjectSharingStateAsking(),
        ProjectSharingStateRunning(),
        ProjectSharingStateFailed(ProjectSharingRefusal.notReached),
      ],
    );
  });

  test(
    'ends failed, without a reason, where something else went wrong',
    () async {
      expect(await run((id) => throw StateError('offline')), const [
        ProjectSharingStateAsking(),
        ProjectSharingStateRunning(),
        ProjectSharingStateFailed(null),
      ]);
    },
  );

  test('shares once, however often it is confirmed', () async {
    var shared = 0;
    final cubit = ProjectSharingCubit((id) async => '${shared++}', 'p1');
    addTearDown(cubit.close);
    await Future.wait([cubit.confirm(), cubit.confirm()]);
    expect(shared, 1);
  });
}
