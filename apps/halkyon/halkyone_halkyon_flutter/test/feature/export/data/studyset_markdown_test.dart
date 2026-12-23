import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart'
    show FakeFileServerGateway, MemoryFileCache;
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/core/citation/model/source.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/license_link.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/citation/model/citation.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/data/studyset_markdown.dart';

void main() {
  late FakeStudysetGateway studysetGateway;
  late StudysetRepository studysets;
  late CardRepository cards;
  late NoteRepository notes;
  late LearningPathRepository paths;
  late AssetRepository assets;
  late PdfSourceRepository pdfs;
  late StudysetMarkdownExporter exporter;

  setUp(() {
    studysetGateway = FakeStudysetGateway();
    studysets = StudysetRepository(studysetGateway);
    cards = CardRepository(FakeCardGateway());
    notes = NoteRepository(FakeNoteGateway());
    paths = LearningPathRepository(FakeLearningPathGateway());
    assets = AssetRepository(
      FakeAssetGateway(),
      FakeFileServerGateway(),
      MemoryFileCache(),
      FakeAssetSealing(),
    );
    pdfs = fakePdfSources(FakePdfSourceGateway(), assets);
    exporter = StudysetMarkdownExporter(
      studysets,
      cards,
      notes,
      paths,
      pdfs,
      assets.fileOf,
    );
  });
  tearDown(() async {
    await studysets.dispose();
    await cards.dispose();
    await notes.dispose();
    await paths.dispose();
    await pdfs.dispose();
    await assets.dispose();
  });

  final texts = (
    richText: (
      sound: 'Sound',
      video: 'YouTube video',
      spoiler: 'Spoiler',
      calloutName: (Object? kind) => 'Note',
      unavailable: 'not available on this device',
    ),
    flashcards: 'Flashcards',
    notes: 'Notes',
    paths: 'Learning paths',
    files: 'Files',
    bibliography: 'Bibliography',
    question: 'Q',
    answer: 'A',
    hint: 'Hint',
    explanation: 'Explanation',
    untitledNote: 'Untitled note',
    untitledStep: 'Untitled step',
    stepKind: (StepKind kind) => switch (kind) {
      StepKind.info => 'Info',
      StepKind.singleChoice => 'Single choice',
      _ => kind.value,
    },
    ifRight: 'If right',
    ifWrong: 'If wrong',
    sources: 'Sources',
  );

  Future<StudysetMarkdown> export(String id) =>
      exporter.export(id, texts: texts, style: CitationStyle.apa);

  RichContent blocks(List<Map<String, Object?>> children) => RichContent({
    'document': {'type': 'page', 'children': children},
  });

  test('writes the studyset, then its flashcards, notes, paths and '
      'bibliography, then its sub-studysets a level deeper', () async {
    const source = Source(authors: 'Ana López', year: '2024', title: 'Hola');
    final spanish = await studysets.create(
      StudysetContent(
        title: 'Spanish vocab',
        secondaryTitle: 'A1',
        description: RichContent.plain('Words for a first trip.'),
        license: 'CC-BY-4.0',
        licenseHolder: 'Ana',
        licenseYear: 2026,
        bibliography: const [source],
      ),
    );
    await cards.create(
      spanish,
      CardContent(
        front: RichContent.plain('hola'),
        back: RichContent.plain('hello'),
        hints: [RichContent.plain('starts with h')],
      ),
    );
    await cards.create(
      spanish,
      CardContent(
        type: CardType.multipleChoice,
        front: RichContent.plain('Which means goodbye?'),
        back: RichContent.empty(),
        answers: [
          CardAnswer(content: RichContent.plain('adiós'), correct: true),
          CardAnswer(content: RichContent.plain('hola')),
        ],
      ),
    );
    await notes.create(
      spanish,
      NoteContent(
        title: 'Pronunciation',
        body: RichContent.plain('The h is silent.'),
      ),
    );
    final basics = await paths.createPath(
      spanish,
      LearningPathContent.titled('Basics'),
    );
    await paths.createStep(
      basics,
      StepKind.info,
      StepContent.empty(StepKind.info)
          .withField(StepField.title, 'Saying hello')
          .withField(StepField.body, RichContent.plain('Hola greets.')),
    );
    await paths.createStep(
      basics,
      StepKind.singleChoice,
      StepContent.empty(StepKind.singleChoice)
          .withField(StepField.title, 'Which one means goodbye?')
          .withField(
            StepField.exercise,
            const SingleChoice(options: ['hola', 'adiós'], correct: 1),
          )
          .withField(StepField.rightFeedback, RichContent.plain('¡Sí!')),
    );
    final food = await studysets.create(
      StudysetContent.titled('Food'),
      parentId: spanish,
    );
    await cards.create(
      food,
      CardContent(
        front: RichContent.plain('pan'),
        back: RichContent.plain('bread'),
      ),
    );
    final citation = formatCitation(
      source,
      CitationStyle.apa,
    ).map((run) => run.italic ? '*${run.text}*' : run.text).join();

    final exported = await export(spanish);

    expect(exported.markdown, '''
# Spanish vocab

*A1*

Words for a first trip.

© 2026 Ana · [CC-BY-4.0](${licenseUrl('CC-BY-4.0')})

## Flashcards

- **Q:** hola
  - **A:** hello
  - **Hint:** starts with h
- **Q:** Which means goodbye?
  - [x] adiós
  - [ ] hola

## Notes

### Pronunciation

The h is silent.

## Learning paths

### Basics

#### 1. Saying hello (Info)

Hola greets.

#### 2. Which one means goodbye? (Single choice)

- [ ] hola
- [x] adiós

**If right:** ¡Sí!

## Bibliography

- $citation

## Food

### Flashcards

- **Q:** pan
  - **A:** bread
''');
    expect(exported.files, isEmpty);
    expect(exported.missingFiles, 0);
  });

  test("brings the studyset's files along: its PDFs under their names, the "
      'images in its content by their kind', () async {
    final spanish = await studysets.create(StudysetContent.titled('Spanish'));
    final png = Uint8List.fromList([137, 80, 78, 71, 1, 2, 3]);
    final cat = await assets.add(
      png,
      fileName: 'cat.png',
      mimeType: 'image/png',
      studysetId: null,
    );
    await cards.create(
      spanish,
      CardContent(
        front: blocks([
          {
            'type': 'image',
            'data': {'url': assetUrl(cat)},
          },
        ]),
        back: RichContent.plain('gato'),
      ),
    );
    final kana = Uint8List.fromList(utf8.encode('%PDF-1.7 kana'));
    final hiragana = Uint8List.fromList(utf8.encode('%PDF-1.7 hiragana'));
    await pdfs.import(spanish, bytes: kana, fileName: 'kana.pdf');
    await pdfs.import(spanish, bytes: hiragana, fileName: 'kana.pdf');

    final exported = await export(spanish);

    final image = exported.files.singleWhere(
      (file) => file.path.startsWith('files/images/'),
    );
    expect(image.path, endsWith('.png'));
    expect(image.bytes, png);
    expect(exported.markdown, contains('- **Q:** ![](${image.path})'));
    expect(
      {
        for (final file in exported.files)
          if (file.path.startsWith('files/pdfs/')) file.path: file.bytes,
      },
      {'files/pdfs/kana.pdf': kana, 'files/pdfs/kana-2.pdf': hiragana},
    );
    expect(
      exported.markdown,
      contains(
        '## Files\n\n- [kana](files/pdfs/kana.pdf)\n'
        '- [kana](files/pdfs/kana-2.pdf)\n',
      ),
    );
  });

  test('two studysets inside each other (moved so on two devices offline) '
      'are written once each, and the export ends', () async {
    studysetGateway
      ..receiveRemoteChange(
        'a',
        encodeStudysetPayload(StudysetContent.titled('Grammar')),
        parentId: 'b',
      )
      ..receiveRemoteChange(
        'b',
        encodeStudysetPayload(StudysetContent.titled('Particles')),
        parentId: 'a',
      );

    final exported = await export('a');

    expect('# Grammar'.allMatches(exported.markdown), hasLength(1));
    expect('## Particles'.allMatches(exported.markdown), hasLength(1));
  });

  test("a file's link keeps working whatever its name: what would end a "
      'link is encoded, the file keeps its name', () async {
    final spanish = await studysets.create(StudysetContent.titled('Spanish'));
    final pdf = Uint8List.fromList(utf8.encode('%PDF-1.7 c#'));
    await pdfs.import(spanish, bytes: pdf, fileName: 'C# (100%).pdf');

    final exported = await export(spanish);

    expect(exported.files.single.path, 'files/pdfs/C#_(100%).pdf');
    expect(
      exported.markdown,
      contains('](files/pdfs/C%23_%28100%25%29.pdf)'),
    );
  });

  test("a file this device can't have now is named, and counted", () async {
    final spanish = await studysets.create(StudysetContent.titled('Spanish'));
    await cards.create(
      spanish,
      CardContent(
        front: blocks([
          {
            'type': 'image',
            'data': {'url': assetUrl('gone')},
          },
        ]),
        back: RichContent.plain('gato'),
      ),
    );

    final exported = await export(spanish);

    expect(exported.files, isEmpty);
    expect(exported.missingFiles, 1);
    expect(exported.markdown, contains('(not available on this device)'));
  });
}
