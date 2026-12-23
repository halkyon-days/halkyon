import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/data/publish_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/model/publication.dart';

import '../../support/fake_publish_gateway.dart';
import '../../support/memory_published_store.dart';

void main() {
  const japanese = Publication(
    publicId: 'p',
    slug: 'japanese',
    location: 'halkyon.eu/@ada/japanese',
  );

  test('the studysets out on Explore: as the device remembered, then as the '
      'instance says, which the device remembers', () async {
    final store = MemoryPublishedStore({'kanji'});
    final publishing = PublishRepository(
      FakePublishGateway(publications: {'japanese': japanese}),
      store,
    );
    addTearDown(publishing.dispose);
    final seen = <Set<String>>[];
    final subscription = publishing.watchPublished().listen(seen.add);
    addTearDown(subscription.cancel);
    await pumpEventQueue();

    await publishing.refreshPublished();
    await pumpEventQueue();

    expect(seen, [
      {'kanji'},
      {'japanese'},
    ]);
    expect(store.kept, {'japanese'});
  });

  test('publishing adds the studyset, withdrawing takes it away, and looking '
      'one up brings what the instance says', () async {
    final gateway = FakePublishGateway(publications: {'japanese': japanese});
    final publishing = PublishRepository(gateway, MemoryPublishedStore());
    addTearDown(publishing.dispose);
    final seen = <Set<String>>[];
    final subscription = publishing.watchPublished().listen(seen.add);
    addTearDown(subscription.cancel);
    await pumpEventQueue();

    await publishing.publication('japanese');
    await publishing.publish(
      'kanji',
      slug: 'kanji',
      notes: '',
      tagNamesShown: null,
    );
    await publishing.withdraw('japanese');
    await pumpEventQueue();

    expect(seen, [
      <String>{},
      {'japanese'},
      {'japanese', 'kanji'},
      {'kanji'},
    ]);
  });
}
