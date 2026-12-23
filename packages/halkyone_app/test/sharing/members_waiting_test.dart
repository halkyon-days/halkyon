import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:material_ui/material_ui.dart';

/// What members of a shared space wait on the person for (Halkyon's ADR
/// 0065, D17): a red dot on each one's face in the item's header and in
/// the Share sheet, where a button at their row's end says how many and
/// opens them; their role an icon beside their name.
void main() {
  late FakeSharedSpaceServer server;
  late String space;
  late Map<String, int> counts;
  late List<String> opened;

  setUp(() async {
    server = FakeSharedSpaceServer(FakeSharedKeysServer())
      ..addPerson('alice', handle: 'alice')
      ..addPerson('bob', handle: 'bob')
      ..addPerson('carol', handle: 'carol');
    space = await server.as('alice').create('studyset');
    await server.as('alice').invite(space, 'bob', SpaceRole.viewer);
    await server.as('alice').invite(space, 'carol', SpaceRole.editor);
    await server.joinAll('bob');
    await server.joinAll('carol');
    counts = {'bob': 2};
    opened = [];
  });

  Sharing sharing({bool withWaiting = true}) {
    final shelf = MemoryDocumentShelf();
    final sync = SyncService(({required onMerge}) async {});
    addTearDown(sync.dispose);
    return Sharing(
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
      texts: (context) => throw UnimplementedError(),
      tops: Stream.empty,
      open: (context, id) {},
      left: (context) {},
      waiting: withWaiting
          ? (
              count: (space) async => counts,
              label: (context, count) => '$count suggestions',
              open: (context, space, handle) async {
                opened.add(handle);
                counts = const {};
              },
            )
          : null,
    );
  }

  Future<void> showMembers(WidgetTester tester, Sharing sharing) async {
    await tester.pumpWidget(
      testApp(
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
                child: SpaceMembers(title: 'Japanese'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder rowOf(String name) =>
      find.ancestor(of: find.text(name), matching: find.byType(ListTile));

  Finder dotIn(Finder row) => find.descendant(
    of: row,
    matching: find.byWidgetPredicate(
      (widget) => widget is Badge && widget.isLabelVisible,
    ),
  );

  testWidgets('a member waiting has a dot and a button saying how many, '
      'which opens theirs; the counts are read again after', (tester) async {
    await showMembers(tester, sharing());

    expect(dotIn(rowOf('@bob')), findsOneWidget);
    expect(dotIn(rowOf('@carol')), findsNothing);
    expect(
      find.descendant(of: rowOf('@bob'), matching: find.text('2 suggestions')),
      findsOneWidget,
    );

    await tester.tap(find.text('2 suggestions'));
    await tester.pumpAndSettle();

    expect(opened, ['bob']);
    expect(find.text('2 suggestions'), findsNothing);
    expect(dotIn(rowOf('@bob')), findsNothing);
  });

  testWidgets('each role is an icon beside the name, named by its tooltip; '
      'an app without anything waiting shows no dots', (tester) async {
    await showMembers(tester, sharing(withWaiting: false));

    expect(find.byTooltip('Owner'), findsOneWidget);
    expect(find.byTooltip('Viewer'), findsOneWidget);
    expect(find.byTooltip('Editor'), findsOneWidget);
    expect(dotIn(rowOf('@bob')), findsNothing);
    expect(find.text('2 suggestions'), findsNothing);
  });
}
