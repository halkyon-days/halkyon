import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/src/app/halkyon_frame.dart';
import 'package:halkyone_halkyon_flutter/src/app/halkyon_sessions.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/bloc/content_tab_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_parts.dart';
import 'package:material_ui/material_ui.dart';

/// Pumps the whole app as a person starts it, on [dependencies] (usually
/// `testDependencies(...)`): signed in as the auth fake's person unless it
/// says otherwise, and opened at [location]. Settles, so that the person's data is
/// open and the first screen shows; the app's spinner animates without end,
/// so settling needs the fakes to have answered.
///
/// Every person's app opens at [location], also after a change of person.
/// Without [settle], it pumps frames for a second instead, for a screen
/// that is to show still loading (a skeleton shimmers without end too).
Future<void> pumpApp(
  WidgetTester tester,
  Dependencies dependencies, {
  String location = RoutePaths.home,
  bool settle = true,
}) async {
  await tester.pumpWidget(
    AppFrameScope(
      frame: halkyonFrame,
      child: AppScope(
        dependencies: dependencies,
        child: HalkyonSessions(initialLocation: location),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    for (var frame = 0; frame < 10; frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
}

/// The tab labelled [label] in the app's navigation, rail or bar. Its label
/// alone could also be a screen's title.
Finder tab(String label) => find.descendant(
  of: find.byWidgetPredicate(
    (widget) => widget is NavigationRail || widget is NavigationBar,
  ),
  matching: find.text(label),
);

/// Chooses the tab labelled [label] and settles.
Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(tab(label));
  await tester.pumpAndSettle();
}

/// The part of the studyset screen shown.
StudysetPart shownPart(WidgetTester tester) =>
    tester.widget<StudysetPartSwitch>(find.byType(StudysetPartSwitch)).current;

/// Shows the studyset screen's part [label] ("Material", "Study plan") and
/// settles.
Future<void> openPart(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(
      of: find.byType(StudysetPartSwitch),
      matching: find.text(label),
    ),
  );
  await tester.pumpAndSettle();
}
