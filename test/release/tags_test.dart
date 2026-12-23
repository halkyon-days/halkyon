import 'package:test/test.dart';

import '../../tool/src/release/tags.dart';
import '../../tool/src/release/version.dart';
import 'fixtures.dart';

void main() {
  test("an app's tags carry its name", () {
    expect(tagOf(testApp, const Version(0, 19, 0)), 'notes-v0.19.0');
    expect(tagPatterns(testApp), ['notes-v[0-9]*', 'v[0-9]*', 'memo-v[0-9]*']);
  });

  test("the tags of its history count as well as its own, another app's "
      'not', () {
    expect(versionOfTag(testApp, 'notes-v0.19.0'), const Version(0, 19, 0));
    expect(versionOfTag(testApp, 'v0.17.0'), const Version(0, 17, 0));
    // From before the app was renamed (Learn's learn-v0.26.0 is Halkyon's).
    expect(versionOfTag(testApp, 'memo-v0.26.0'), const Version(0, 26, 0));
    expect(versionOfTag(testApp, 'todo-v1.0.0'), isNull);
    expect(versionOfTag(testApp, 'notes-v0.19'), isNull);
  });

  group('a run carrying on with its release commit and tag', () {
    String? refusal({
      String tag = 'notes-v0.19.0',
      Version declared = const Version(0, 19, 0),
      bool originMainIsAncestor = true,
      int aheadOfOriginMain = 1,
      Bump? chosen,
    }) => resumeRefusal(
      app: testApp,
      resumedTag: tag,
      declared: declared,
      originMainIsAncestor: originMainIsAncestor,
      aheadOfOriginMain: aheadOfOriginMain,
      chosen: chosen,
    );

    test('goes on when HEAD is the tag, at most the release commit ahead', () {
      expect(refusal(), isNull);
      expect(refusal(aheadOfOriginMain: 0), isNull);
    });

    test('stops when main and origin/main went apart, or more came', () {
      expect(
        refusal(originMainIsAncestor: false),
        'main and origin/main have gone apart.',
      );
      expect(
        refusal(aheadOfOriginMain: 2),
        'main is more than the release commit ahead of origin/main.',
      );
    });

    test('takes no other version than the tag says', () {
      expect(
        refusal(chosen: Bump.minor),
        'HEAD is notes-v0.19.0 already; carrying on with it takes no argument.',
      );
      expect(
        refusal(declared: const Version(0, 18, 0)),
        'HEAD is notes-v0.19.0, but apps/notes/halkyon_notes_flutter/'
        'pubspec.yaml says 0.18.0.',
      );
    });
  });

  group('a tag that exists already', () {
    test('is refused', () {
      expect(
        existingTagRefusal(testApp, 'notes-v0.19.0', firstHere: false),
        'The tag notes-v0.19.0 exists already.',
      );
    });

    test('on a first release without a bump, names the bump its first '
        'release on GitHub takes, as the history with its tags stayed behind '
        '(ADR 0086, D17)', () {
      expect(
        existingTagRefusal(testApp, 'notes-v0.19.0', firstHere: true),
        'The tag notes-v0.19.0 exists already: released from the history '
        "GitHub hasn't, so name the bump of its first release on GitHub, "
        'as in `notes minor` (ADR 0086, D17).',
      );
    });
  });
}
