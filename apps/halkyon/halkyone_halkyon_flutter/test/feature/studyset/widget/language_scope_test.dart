import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/src/core/theme/cjk_fonts.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_language_scope.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('a change of languages keeps what is shown below: the screen '
      'goes on as it was', (tester) async {
    Widget scoped(StudysetLanguages languages) => MaterialApp(
      home: LanguageScope(languages: languages, child: const _Counter()),
    );
    await tester.pumpWidget(scoped((front: 'de', back: 'en')));
    await tester.tap(find.byType(TextButton));
    await tester.pump();
    expect(find.text('1'), findsOneWidget);

    await tester.pumpWidget(scoped((front: 'zh-Hant', back: 'en')));

    expect(find.text('1'), findsOneWidget);
  });

  testWidgets("a studyset's CJK language asks for its font, the front's "
      "first, else the back's; others ask for none (D20)", (tester) async {
    final needed = <String>[];
    Future<void> show(StudysetLanguages languages) => tester.pumpWidget(
      MaterialApp(
        home: CjkFontScope(
          fonts: _Recording(needed),
          child: LanguageScope(languages: languages, child: const Text('')),
        ),
      ),
    );

    await show((front: 'de', back: 'en'));
    expect(needed, isEmpty);

    await show((front: 'ja', back: 'de'));
    await show((front: 'en', back: 'zh-Hant'));
    await show((front: 'ko', back: 'zh'));

    expect(needed, ['Noto Sans JP', 'Noto Sans TC', 'Noto Sans KR']);
  });
}

/// Records each font asked for.
final class const _Recording(final List<String> _needed) implements CjkFonts {
  @override
  void need(String family) => _needed.add(family);
}

/// Counts taps: a state that a rebuilt subtree would lose.
class const _Counter() extends StatefulWidget {
  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState() extends State<_Counter> {
  var _count = 0;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => setState(() => _count++),
    child: Text('$_count'),
  );
}
