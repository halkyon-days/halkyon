import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:material_ui/material_ui.dart';

/// The role the invite dialog suggests (Halkyon's ADR 0044, D10, amended 20
/// Dec 2026): an agent of the person's own is invited as a Viewer unless
/// they choose, anyone else as an Editor.
void main() {
  late FakeSharedSpaceServer server;
  late String space;
  late TestAppDependencies app;

  setUp(() async {
    server = FakeSharedSpaceServer(FakeSharedKeysServer())
      ..addPerson('alice', handle: 'alice')
      ..addPerson('bob', handle: 'bob')
      ..addPerson('bot', handle: 'claude')
      ..agents.add('bot')
      ..agentOwners['bot'] = 'alice';
    space = await server.as('alice').create('studyset');
    app = TestAppDependencies();
    await app.agents.create(name: 'Claude', handle: 'Claude');
  });

  Future<void> open(WidgetTester tester) async {
    final shelf = MemoryDocumentShelf();
    final sync = SyncService(({required onMerge}) async {});
    addTearDown(sync.dispose);
    final sharing = Sharing(
      spaces: server.as('alice'),
      keys: SharedKeys(
        server.keys.as('alice'),
        KeyPins(MemoryKeyPinStore()),
        FakeContentCipher(),
        me: 'alice',
      ),
      faces: SpaceFaces(DocumentSpaceFaceStore(shelf.document('f.json'))),
      owners: SpaceOwners(DocumentSpaceOwnerStore(shelf.document('o.json'))),
      sync: sync,
      texts: (context) => _Texts(),
      tops: Stream.empty,
      open: (context, id) {},
      left: (context) {},
    );
    await tester.pumpWidget(
      testApp(
        dependencies: app,
        SharingScope(
          sharing: sharing,
          child: Scaffold(
            body: BlocProvider(
              create: (context) => SpaceMembersCubit(
                sharing.spaces,
                sharing.keys,
                space,
              )..load(),
              child: const SingleChildScrollView(
                child: SpaceMembers(title: 'Deutsch'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final roles = find.byType(SegmentedButton<SpaceRole>);

  Future<void> invite(WidgetTester tester) async {
    await tester.tap(find.text('Invite'));
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String handle) async {
    await tester.enterText(find.byType(TextField), handle);
    await tester.pumpAndSettle();
  }

  SpaceRole suggested(WidgetTester tester) =>
      tester.widget<SegmentedButton<SpaceRole>>(roles).selected.single;

  Future<void> send(WidgetTester tester) async {
    await tester.tap(find.widgetWithText(FilledButton, 'Invite').last);
    await tester.pumpAndSettle();
  }

  Future<SpaceRole> roleOf(String handle) async =>
      (await server.as('alice').members(space))
          .singleWhere((member) => member.handle == handle)
          .role;

  testWidgets("the person's own agent is suggested as a Viewer, whatever the "
      "handle's case, anyone else as an Editor", (tester) async {
    await open(tester);
    await invite(tester);
    await type(tester, 'bob');
    expect(suggested(tester), SpaceRole.editor);
    await type(tester, '@claude');
    expect(suggested(tester), SpaceRole.viewer);
    await send(tester);
    expect(await roleOf('claude'), SpaceRole.viewer);
  });

  testWidgets('chosen, their agent is an Editor', (tester) async {
    await open(tester);
    await invite(tester);
    await type(tester, 'claude');
    await tester.tap(
      find.descendant(of: roles, matching: find.text('Editor')),
    );
    await tester.pumpAndSettle();
    expect(suggested(tester), SpaceRole.editor);
    await send(tester);
    expect(await roleOf('claude'), SpaceRole.editor);
  });

  testWidgets("where their agents can't be read, anyone can still be "
      'invited', (tester) async {
    app.agentGateway.unreachable = true;
    await open(tester);
    await invite(tester);
    await type(tester, 'bob');
    await send(tester);
    expect(await roleOf('bob'), SpaceRole.editor);
  });
}

final class _Texts() extends Fake implements SharingTexts {
  @override
  String get roleEditorHint => 'Changes it.';

  @override
  String get roleViewerHint => 'Reads it.';
}
