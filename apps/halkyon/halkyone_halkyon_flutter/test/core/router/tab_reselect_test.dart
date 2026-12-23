import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/auth/widget/profile_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/widget/home_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/library_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/pump_app.dart';
import '../../support/test_dependencies.dart';

/// Choosing the tab already shown scrolls its first screen back to the top
/// (the developer's, 17 Nov 2026), through halkyone_ui's `TabScrollTops`;
/// on a deeper screen it still goes back to the tab's first screen.
void main() {
  late FakeStudysetGateway studysets;

  setUp(() {
    studysets = FakeStudysetGateway();
    for (var i = 0; i < 40; i++) {
      studysets.receiveRemoteChange(
        'set$i',
        encodeStudysetPayload(
          StudysetContent(
            title: 'Studyset $i',
            description: RichContent.empty(),
          ),
        ),
        position: 'a${i.toString().padLeft(2, '0')}',
      );
    }
  });

  /// The app on a phone, or in a window [width] wide.
  Future<void> showApp(WidgetTester tester, {double width = 400}) async {
    tester.view.physicalSize = Size(width, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(studysetGateway: studysets),
    );
  }

  /// How far the vertical views of the screen [screen] finds are scrolled,
  /// the furthest.
  double scrolledIn(WidgetTester tester, Finder screen) {
    var furthest = 0.0;
    for (final scrollable in tester.stateList<ScrollableState>(
      find.descendant(of: screen, matching: find.byType(Scrollable)),
    )) {
      final position = scrollable.position;
      if (position.axis == Axis.vertical && position.pixels > furthest) {
        furthest = position.pixels;
      }
    }
    return furthest;
  }

  /// Scrolls [screen] down by a finger's flick and settles.
  Future<void> scrollDown(WidgetTester tester, Finder screen) async {
    await tester.dragFrom(
      tester.getCenter(screen),
      const Offset(0, -600),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the Library chosen again scrolls its list back to the top, '
      'smoothly', (tester) async {
    await showApp(tester);
    await openTab(tester, 'Library');
    final library = find.byType(LibraryScreen);
    await scrollDown(tester, library);
    expect(scrolledIn(tester, library), greaterThan(100));

    await tester.tap(tab('Library'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(scrolledIn(tester, library), greaterThan(0), reason: 'it glides');
    await tester.pumpAndSettle();

    expect(scrolledIn(tester, library), 0);
    expect(find.byType(LibraryScreen), findsOneWidget);
  });

  testWidgets('Home and Profile chosen again scroll back to the top too', (
    tester,
  ) async {
    await showApp(tester);
    for (final (label, screen) in [
      ('Home', find.byType(HomeScreen)),
      ('Profile', find.byType(ProfileScreen)),
    ]) {
      await openTab(tester, label);
      await scrollDown(tester, screen);
      expect(scrolledIn(tester, screen), greaterThan(0), reason: label);

      await openTab(tester, label);
      expect(scrolledIn(tester, screen), 0, reason: label);
    }
  });

  testWidgets('chosen again on a deeper screen, the Library goes back to its '
      'first screen', (tester) async {
    // The rail stays beside a studyset, where a phone's bar steps aside.
    await showApp(tester, width: 1200);
    await openTab(tester, 'Library');
    await tester.tap(find.textContaining('Studyset ').first);
    await tester.pumpAndSettle();
    expect(find.byType(StudysetScreen), findsOneWidget);

    await openTab(tester, 'Library');
    expect(find.byType(StudysetScreen), findsNothing);
    expect(find.byType(LibraryScreen), findsOneWidget);
  });
}
