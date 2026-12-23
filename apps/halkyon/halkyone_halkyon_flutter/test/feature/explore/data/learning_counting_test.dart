import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/learning_counting.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';

import '../../../support/fake_learning_count_gateway.dart';
import '../../../support/fake_settings_gateway.dart';

void main() {
  late FakeLearningCountGateway instance;
  late FakeStudysetGateway studysetRows;
  late SettingsRepository settings;
  late LearningCounting counting;

  setUp(() {
    instance = FakeLearningCountGateway();
    studysetRows = FakeStudysetGateway();
    settings = SettingsRepository(FakeSettingsGateway());
    final studysets = StudysetRepository(studysetRows);
    counting = LearningCounting(instance, settings, studysets);
    addTearDown(() async {
      await counting.dispose();
      await studysets.dispose();
      await settings.dispose();
    });
  });

  /// A studyset copied from [publication] (or the person's own without),
  /// inside [parent].
  void studyset(String id, {String? publication, String? parent}) =>
      studysetRows.receiveRemoteChange(
        id,
        encodeStudysetPayload(
          StudysetContent(
            title: id,
            description: RichContent.empty(),
            published: publication == null
                ? null
                : PublishedRef(publication: publication, item: id, version: 1),
          ),
        ),
        parentId: parent,
      );

  test('while the person chose to be counted, the instance counts them and '
      'learns which publications their copies come from', () async {
    studyset('japanese', publication: 'pub-ja');
    studyset('kanji', publication: 'pub-ja', parent: 'japanese');
    studyset('greek', publication: 'pub-el');
    studyset('mine');
    await settings.update(
      (settings) => settings.copyWith(countLearning: true),
    );

    await counting.report();

    expect(instance.isCounted, isTrue);
    expect(instance.reported, {
      'pub-ja': {'japanese', 'kanji'},
      'pub-el': {'greek'},
    });
  });

  test('without the choice, nothing about copies reaches the instance, and '
      'a choice taken back forgets them there', () async {
    studyset('japanese', publication: 'pub-ja');

    await counting.report();
    expect(instance.isCounted, isFalse);
    expect(instance.reported, isNull);

    await settings.update(
      (settings) => settings.copyWith(countLearning: true),
    );
    await counting.report();
    expect(instance.reported, isNotNull);

    await settings.update(
      (settings) => settings.copyWith(countLearning: false),
    );
    await counting.report();
    expect(instance.isCounted, isFalse);
    expect(instance.reported, isNull);
  });
}
