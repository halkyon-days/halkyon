import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';

void main() {
  const list =
      'aa  index.html\n'
      'bb  main.dart.wasm\n';
  final hash = sha256.convert(utf8.encode(list)).toString();

  testWidgets("shows the SHA-256 of the build's list of files, which its "
      "release's notes publish (ADR 0046, D2)", (tester) async {
    await tester.pumpWidget(
      testApp(
        RunningBuildHash(readList: () async => list),
        dependencies: TestAppDependencies(),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text("This build's hash, as its release publishes it:"),
      findsOneWidget,
    );
    expect(find.text(hash), findsOneWidget);
  });

  testWidgets('shows nothing without a list: on a device, or a build of '
      'no release', (tester) async {
    await tester.pumpWidget(
      testApp(
        RunningBuildHash(readList: () async => null),
        dependencies: TestAppDependencies(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('hash'), findsNothing);
  });

  testWidgets("shows nothing where the list can't be read", (tester) async {
    await tester.pumpWidget(
      testApp(
        RunningBuildHash(readList: () => Future.error(Exception('offline'))),
        dependencies: TestAppDependencies(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('hash'), findsNothing);
  });

  test('a device has no list', () async {
    expect(await readBuildList(), isNull);
  });
}
