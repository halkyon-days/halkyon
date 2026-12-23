import 'package:test/test.dart';

import '../../tool/src/release/relevance.dart';
import '../../tool/src/release/version.dart';
import 'fixtures.dart';

void main() {
  const rootPubspec = '''
name: _
workspace:
  - apps/notes/halkyon_notes_client
  - apps/notes/halkyon_notes_flutter
  - apps/notes/halkyon_notes_server
  - apps/myrmex/halkyone_myrmex_flutter
  - packages/halkyone_app
  - packages/halkyone_base_client
  - packages/halkyone_base_server
  - packages/halkyone_core
  - packages/halkyone_ui
  - packages/halkyone_ui/example
''';
  const pubspecs = {
    'apps/notes/halkyon_notes_client': '''
name: halkyon_notes_client
dependencies:
  halkyone_base_client:
    path: ../../../packages/halkyone_base_client
''',
    'apps/notes/halkyon_notes_flutter': '''
name: halkyon_notes_flutter
dependencies:
  halkyone_app:
    path: ../../../packages/halkyone_app
  halkyon_notes_client:
    path: ../halkyon_notes_client
  intl: ^0.20.2
dev_dependencies:
  halkyone_ui_example:
    path: ../../../packages/halkyone_ui/example
''',
    'apps/notes/halkyon_notes_server': '''
name: halkyon_notes_server
dependencies:
  halkyone_base_server:
    path: ../../../packages/halkyone_base_server
''',
    'apps/myrmex/halkyone_myrmex_flutter': '''
name: halkyone_myrmex_flutter
dependencies:
  halkyone_core:
    path: ../../../packages/halkyone_core
''',
    'packages/halkyone_app': '''
name: halkyone_app
dependencies:
  halkyone_ui:
    path: ../halkyone_ui
  halkyone_base_client:
    path: ../halkyone_base_client
''',
    'packages/halkyone_base_client': 'name: halkyone_base_client\n',
    'packages/halkyone_base_server': 'name: halkyone_base_server\n',
    'packages/halkyone_core': 'name: halkyone_core\n',
    'packages/halkyone_ui': 'name: halkyone_ui\n',
    'packages/halkyone_ui/example': 'name: halkyone_ui_example\n',
  };

  final paths = relevantPaths(
    testApp,
    rootPubspec: rootPubspec,
    pubspecs: pubspecs,
  );

  test("an app's changes are its folder's, those of the shared packages it "
      'uses, the workspace and its release files', () {
    expect(paths, [
      'apps/notes',
      'packages/halkyone_app',
      'packages/halkyone_base_client',
      'packages/halkyone_base_server',
      // Through halkyone_app, by path from there.
      'packages/halkyone_ui',
      'pubspec.yaml',
      'pubspec.lock',
      'tool/release/notes-certificate.sha256',
      'tool/release/fdroid',
      'tool/release/fdroid-index-certificate.sha256',
      'snap',
      // Where its packages were before it moved into its folder.
      'halkyon_notes_flutter',
      'halkyon_notes_server',
      // Where the shared packages it uses were before they were renamed
      // (ADR 0045, step 3).
      'packages/halkyon_app',
      'packages/halkyon_base_client',
      'packages/halkyon_base_server',
      'packages/halkyon_ui',
    ]);
    // Neither another app's packages, nor one only the app's tests use.
    expect(paths, isNot(contains('packages/halkyone_core')));
    expect(paths, isNot(contains('packages/halkyone_ui/example')));
  });

  test('a commit counts when it changes one of them, and says which', () {
    const ours = Commit(
      hash: 'a',
      subject: 'feat(app): x',
      files: [
        'packages/halkyone_ui/lib/src/theme/brand.dart',
        'apps/notes/halkyon_notes_flutter/lib/main.dart',
        'apps/myrmex/halkyone_myrmex_flutter/lib/main.dart',
      ],
    );
    expect(touchedPaths(ours.files, paths), [
      'apps/notes',
      'packages/halkyone_ui',
    ]);

    // A package's name starting like another's isn't that one.
    expect(
      touchedPaths(['packages/halkyone_ui_extras/lib/a.dart'], paths),
      isEmpty,
    );
    expect(touchedPaths(['apps/notes-web/index.html'], paths), isEmpty);
    expect(touchedPaths(['packages/halkyone_core/lib/a.dart'], paths), isEmpty);
    expect(touchedPaths(['pubspec.lock'], paths), ['pubspec.lock']);
    expect(touchedPaths(['snap/snapcraft.yaml'], paths), ['snap']);
    expect(touchedPaths(['README.md', 'CONTRIBUTING.md'], paths), isEmpty);
    // A commit from before the move counts by where the app was then.
    expect(touchedPaths(['halkyon_notes_server/lib/server.dart'], paths), [
      'halkyon_notes_server',
    ]);
    // So does one from before a shared package's rename, by its name then.
    expect(touchedPaths(['packages/halkyon_ui/lib/a.dart'], paths), [
      'packages/halkyon_ui',
    ]);
    expect(touchedPaths(['packages/halkyon_core/lib/a.dart'], paths), isEmpty);
  });
}
