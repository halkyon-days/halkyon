/// An app's release tags: `halkyon-v0.27.0`, its history's `learn-v0.26.0`
/// and `v0.17.0` too.
library;

import 'app_release.dart';
import 'version.dart';

/// The tag a release of [version] of [app] gets.
String tagOf(AppRelease app, Version version) => '${app.tagPrefix}$version';

/// The patterns of [app]'s tags for `git describe --match`, its own and its
/// history's.
List<String> tagPatterns(AppRelease app) => [
  '${app.tagPrefix}[0-9]*',
  for (final legacy in app.legacyTagPrefixes) '$legacy[0-9]*',
];

/// The version [tag] releases of [app], or null when it is none of its tags.
Version? versionOfTag(AppRelease app, String tag) {
  for (final prefix in [app.tagPrefix, ...app.legacyTagPrefixes]) {
    if (tag.startsWith(prefix)) {
      return Version.tryParse(tag.substring(prefix.length));
    }
  }
  return null;
}

/// Why a run can't carry on with the release commit and tag
/// ([resumedTag], HEAD) of a run that stopped, or null when it can: HEAD as
/// pushed or the release commit ahead, no other version asked for, and the
/// pubspec declaring the tag's [declared] version.
String? resumeRefusal({
  required AppRelease app,
  required String resumedTag,
  required Version declared,
  required bool originMainIsAncestor,
  required int aheadOfOriginMain,
  required Bump? chosen,
}) {
  if (!originMainIsAncestor) {
    return 'main and origin/main have gone apart.';
  }
  if (aheadOfOriginMain > 1) {
    return 'main is more than the release commit ahead of origin/main.';
  }
  if (chosen != null) {
    return 'HEAD is $resumedTag already; carrying on with it takes no '
        'argument.';
  }
  if (resumedTag != tagOf(app, declared)) {
    return 'HEAD is $resumedTag, but ${app.pubspec} says $declared.';
  }
  return null;
}
