import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/pump_app.dart';
import '../../support/test_dependencies.dart';

void main() {
  for (final location in [
    RoutePaths.home,
    RoutePaths.library,
    RoutePaths.explore,
    RoutePaths.profile,
    RoutePaths.settings,
  ]) {
    testWidgets('cobalt washes down from the top of $location, behind a '
        'clear app bar', (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpApp(tester, testDependencies(), location: location);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      final gradient = tester.widget<TopGradient>(find.byType(TopGradient));
      expect(gradient.color, Brand.primary);
      expect(
        tester.widget<AppBar>(find.byType(AppBar)).backgroundColor,
        Colors.transparent,
      );
    });
  }
}
