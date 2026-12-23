import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_code_defaults.dart';
import 'package:material_ui/material_ui.dart';

/// A studyset's language of new code blocks, chosen where code is written
/// (Halkyon's ADR 0062, D10, the developer's, 3 Dec 2026).
void main() {
  late StudysetRepository studysets;
  late String go;
  late String tooling;

  setUp(() async {
    studysets = StudysetRepository(FakeStudysetGateway());
    go = await studysets.create(
      StudysetContent.titled('Go').withCodeLanguage('go'),
    );
    tooling = await studysets.create(
      StudysetContent.titled('Tooling'),
      parentId: go,
    );
  });

  Future<CodeDefaults?> around(WidgetTester tester, String id) async {
    final all = await studysets.all();
    CodeDefaults? found;
    await tester.pumpWidget(
      StudysetCodeDefaults(
        studyset: all.singleWhere((each) => each.id == id),
        all: all,
        studysets: studysets,
        child: Builder(
          builder: (context) {
            found = CodeDefaults.maybeOf(context);
            return const SizedBox();
          },
        ),
      ),
    );
    return found;
  }

  Future<String?> keptBy(String id) async => (await studysets.all())
      .singleWhere((each) => each.id == id)
      .content
      .codeLanguage;

  testWidgets("a topic's is its studyset's until it chooses its own, "
      'which it keeps alone', (tester) async {
    final defaults = await around(tester, tooling);
    expect(defaults?.language, 'go');

    defaults!.onChosen('bash');
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));

    expect(await keptBy(tooling), 'bash');
    expect(await keptBy(go), 'go');
    expect((await around(tester, tooling))?.language, 'bash');
  });

  testWidgets('keeps the rest of the studyset as it was', (tester) async {
    final before = (await studysets.all())
        .singleWhere((each) => each.id == go)
        .content;

    (await around(tester, go))!.onChosen('python');
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));

    final Studyset after = (await studysets.all()).singleWhere(
      (each) => each.id == go,
    );
    expect(after.content, before.withCodeLanguage('python'));
  });
}
