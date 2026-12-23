import 'dart:async';

import 'package:expressive_loading_indicator/expressive_loading_indicator.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets("pulled down, it refreshes with the app's spinner, Material 3 "
      "Expressive's, not Flutter's older one", (tester) async {
    final refreshing = Completer<void>();
    var refreshes = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(Brightness.light),
        home: Scaffold(
          body: AppRefreshIndicator(
            onRefresh: () {
              refreshes++;
              return refreshing.future;
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [Text('Japanese')],
            ),
          ),
        ),
      ),
    );
    expect(find.byType(ExpressiveLoadingIndicator), findsNothing);

    await tester.fling(find.text('Japanese'), const Offset(0, 400), 1000);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(refreshes, 1);
    expect(find.byType(ExpressiveLoadingIndicator), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    refreshing.complete();
    await tester.pumpAndSettle();
    expect(find.byType(ExpressiveLoadingIndicator), findsNothing);
  });

  group('a light tick', () {
    Future<List<Object?>> pulled(WidgetTester tester, double by) async {
      final haptics = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            haptics.add(call.arguments);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(Brightness.light),
          home: Scaffold(
            body: AppRefreshIndicator(
              onRefresh: () async {},
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [Text('Japanese')],
              ),
            ),
          ),
        ),
      );
      await tester.fling(find.text('Japanese'), Offset(0, by), 1000);
      await tester.pumpAndSettle();
      return haptics;
    }

    testWidgets('as a pull far enough refreshes, once', (tester) async {
      expect(await pulled(tester, 400), ['HapticFeedbackType.selectionClick']);
    });

    testWidgets('but none for a pull let go too early', (tester) async {
      expect(await pulled(tester, 20), isEmpty);
    });
  });
}
