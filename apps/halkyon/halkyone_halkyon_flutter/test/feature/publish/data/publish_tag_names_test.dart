import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/data/publish_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/model/publication.dart';

import '../../../support/fake_publish_gateway.dart';
import '../../../support/memory_published_store.dart';

/// The instance can't read the person's tags (ADR 0019, D2): publishing
/// names them as this device reads them, exactly as the sheet showed them.
void main() {
  test('publishing sends the names of the tags the release carries, as this '
      'device reads them, and no others', () async {
    final gateway = FakePublishGateway();
    final asked = <String>[];
    final publishing = PublishRepository(
      gateway,
      MemoryPublishedStore(),
      tagNames: (studysetId) async {
        asked.add(studysetId);
        return {'tag-1': 'JLPT-N5'};
      },
    );
    addTearDown(publishing.dispose);

    await publishing.publish(
      'studyset-1',
      slug: 'japanese',
      notes: '',
      tagNamesShown: {'tag-1': 'JLPT-N5'},
    );

    expect(gateway.lastTagNames, {'tag-1': 'JLPT-N5'});
    expect(asked, ['studyset-1']);
  });

  test('without names to give, none are sent', () async {
    final gateway = FakePublishGateway();
    final publishing = PublishRepository(gateway, MemoryPublishedStore());
    addTearDown(publishing.dispose);

    await publishing.publish(
      'studyset-1',
      slug: 'japanese',
      notes: '',
      tagNamesShown: null,
    );

    expect(gateway.lastTagNames, isNull);
  });

  test('names that changed since the sheet showed them (a sync merged a tag '
      'in) are never sent: publishing is refused here', () async {
    final gateway = FakePublishGateway();
    var names = {'tag-1': 'JLPT-N5'};
    final publishing = PublishRepository(
      gateway,
      MemoryPublishedStore(),
      tagNames: (studysetId) async => names,
    );
    addTearDown(publishing.dispose);
    final shown = await publishing.tagNamesOf('studyset-1');

    // The sync before publishing brings a link to a private tag.
    names = {'tag-1': 'JLPT-N5', 'tag-2': 'あかね噺 S1 E1'};

    await expectLater(
      publishing.publish(
        'studyset-1',
        slug: 'japanese',
        notes: '',
        tagNamesShown: shown,
      ),
      throwsA(
        isA<PublishRefused>().having(
          (e) => e.problem,
          'problem',
          PublishProblem.tagNamesChanged,
        ),
      ),
    );
    expect(gateway.lastTagNames, isNull, reason: 'nothing went out');
  });

  test('names never shown are never sent', () async {
    final gateway = FakePublishGateway();
    final publishing = PublishRepository(
      gateway,
      MemoryPublishedStore(),
      tagNames: (studysetId) async => {'tag-1': 'JLPT-N5'},
    );
    addTearDown(publishing.dispose);

    await expectLater(
      publishing.publish(
        'studyset-1',
        slug: 'japanese',
        notes: '',
        tagNamesShown: null,
      ),
      throwsA(isA<PublishRefused>()),
    );
    expect(gateway.lastTagNames, isNull);
  });
}
