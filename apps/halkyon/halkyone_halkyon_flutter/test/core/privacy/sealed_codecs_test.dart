import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_payload.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/content_keys.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_step_payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_payload.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_payload.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_payload.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_payload.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/model/person_settings.dart';

import '../../support/fake_content_key_gateway.dart';

/// Every payload codec's content, sealed with a key as a private studyset's
/// rows are (ADR 0019), reads back as it was written; for another row it
/// doesn't open at all.
void main() {
  late PayloadEnvelope envelope;
  late String keyId;

  setUp(() async {
    final keys = ContentKeys(
      FakeContentKeyGateway(),
      FakeContentCipher(),
      () async => FakeAccountCrypto().keysNumbered(1),
    );
    addTearDown(keys.dispose);
    await keys.refresh();
    keyId = await keys.newStudysetKey('studyset-1');
    envelope = PayloadEnvelope(keys.cipher);
  });

  /// [payload] sealed for [table] and row `row-1`, then opened there.
  ByteData roundTrip(String table, ByteData payload) {
    final sealed = envelope.seal(
      payload,
      keyId: keyId,
      table: table,
      id: 'row-1',
    );
    expect(
      Uint8List.sublistView(sealed.payload),
      isNot(Uint8List.sublistView(payload)),
    );
    expect(
      envelope.open(sealed, table: table, id: 'row-2'),
      const Locked(),
      reason: 'a payload moved to another row never opens',
    );
    return switch (envelope.open(sealed, table: table, id: 'row-1')) {
      Readable(:final payload) => payload,
      Locked() => fail('$table did not open'),
    };
  }

  test('a studyset', () {
    final content = StudysetContent.titled('Diary');
    expect(
      decodeStudysetPayload(
        roundTrip('studyset', encodeStudysetPayload(content)),
      ),
      content,
    );
  });

  test('a card', () {
    final content = CardContent.empty();
    expect(
      decodeCardPayload(roundTrip('card_revision', encodeCardPayload(content))),
      content,
    );
  });

  test('a note', () {
    final content = NoteContent(title: 'Secret', body: RichContent.empty());
    expect(
      decodeNotePayload(roundTrip('note_revision', encodeNotePayload(content))),
      content,
    );
  });

  test('a learning path and a step', () {
    final path = LearningPathContent(
      title: 'Hiragana',
      description: RichContent.empty(),
    );
    final step = StepContent(
      body: RichContent.empty(),
      rightFeedback: RichContent.empty(),
      wrongFeedback: RichContent.empty(),
    );
    expect(
      decodeLearningPathPayload(
        roundTrip('learning_path', encodeLearningPathPayload(path)),
      ),
      path,
    );
    expect(
      decodeStepPayload(
        roundTrip('learning_path_step_revision', encodeStepPayload(step)),
        StepKind.info,
      ),
      step,
    );
  });

  test('a PDF', () {
    const content = PdfSourceContent(
      title: 'A book',
      fileName: 'book.pdf',
      assetId: 'asset-1',
    );
    expect(
      decodePdfSourcePayload(
        roundTrip('pdf_source', encodePdfSourcePayload(content)),
      ),
      content,
    );
  });

  test('a tag and the settings, with the personal key', () {
    const TagContent tag = (name: 'あかね噺 S1 E1', colorName: 'blue');
    const settings = PersonSettings();
    expect(
      decodeTagPayload(roundTrip('tag', encodeTagPayload(tag))),
      tag,
    );
    expect(
      decodeSettingsPayload(
        roundTrip('person_settings', encodeSettingsPayload(settings)),
      ),
      settings,
    );
  });

  test("a file's name", () {
    expect(
      decodeAssetPayload(
        roundTrip('asset', encodeAssetPayload(fileName: 'photo.png')),
      ),
      'photo.png',
    );
  });
}
