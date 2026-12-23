import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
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

void main() {
  const ref = PublishedRef(
    publication: 'publication-1',
    item: 'item-1',
    version: 3,
  );

  test('every kind of content keeps where a copy of it came from', () {
    final card = CardContent(
      front: RichContent.plain('猫'),
      back: RichContent.plain('cat'),
      published: ref,
    );
    expect(decodeCardPayload(encodeCardPayload(card)), card);
    // Normalising, as saving does, keeps it.
    expect(card.normalized.published, ref);

    final note = NoteContent(body: RichContent.plain('は'), published: ref);
    expect(decodeNotePayload(encodeNotePayload(note)), note);

    final step = StepContent.empty(StepKind.info).withField(
      StepField.published,
      ref,
    );
    expect(decodeStepPayload(encodeStepPayload(step), StepKind.info), step);

    final path = LearningPathContent(
      title: 'Hiragana',
      description: RichContent.empty(),
      published: ref,
    );
    expect(decodeLearningPathPayload(encodeLearningPathPayload(path)), path);
    expect(path.withSecondaryTitle('ひらがな').published, ref);

    const pdf = PdfSourceContent(
      title: 'A book',
      fileName: 'book.pdf',
      assetId: 'asset-1',
      published: ref,
    );
    expect(decodePdfSourcePayload(encodePdfSourcePayload(pdf)), pdf);
    expect(pdf.withTitle('Another').published, ref);
  });

  test("a copy's top studyset keeps where the published one is", () {
    final studyset = StudysetContent(
      title: 'Japanese',
      description: RichContent.empty(),
      published: ref,
      publishedAt: 'halkyon.eu/@ada/japanese',
    );

    expect(decodeStudysetPayload(encodeStudysetPayload(studyset)), studyset);
    expect(
      studyset.copyWith(title: 'Nihongo').publishedAt,
      'halkyon.eu/@ada/japanese',
    );
  });

  test("content of the person's own has no origin", () {
    final card = CardContent(
      front: RichContent.plain('猫'),
      back: RichContent.plain('cat'),
    );

    expect(decodeCardPayload(encodeCardPayload(card)).published, isNull);
  });

  test('a malformed origin is refused', () {
    expect(
      () => publishedRefFromJson({'publication': 'p', 'item': 'i'}),
      throwsFormatException,
    );
    expect(
      () => publishedRefFromJson({
        'publication': 'p',
        'item': 'i',
        'version': 0,
      }),
      throwsFormatException,
    );
  });
}
