/// What a release makes of an app's server images and the shared ones (ADR
/// 0057, D1, D2a).
library;

import 'dart:convert';

import 'app_release.dart';
import 'version.dart';

/// The name of the release's list of its images, which `SHA256SUMS` lists.
const imagesListFile = 'images.txt';

/// The images a release of [app] builds and pushes, in that order: its own,
/// then the [sharedImages] every release pushes (ADR 0057, D2a).
List<ServerImage> imagesToPush(AppRelease app) => [
  ...app.images,
  ...sharedImages,
];

/// Where [image] of [app]'s [version] is pushed: the registry of the app's
/// Forgejo, under the repository's owner, tagged with the version alone.
String imageReference(AppRelease app, ServerImage image, Version version) =>
    '${imageRepository(app, image)}:$version';

/// [image]'s repository in the registry, without a tag.
String imageRepository(AppRelease app, ServerImage image) =>
    '${Uri.parse(app.forgejo).host}/'
    '${app.repository.split('/').first}/${image.name}';

/// The digest the registry gave [repository]'s image, from `docker image
/// inspect --format '{{json .RepoDigests}}'` ([repoDigests]); null where it
/// names none of [repository]'s.
String? pushedDigest(String repoDigests, String repository) {
  final Object? decoded;
  try {
    decoded = jsonDecode(repoDigests);
  } on FormatException {
    return null;
  }
  if (decoded is! List) {
    return null;
  }
  for (final entry in decoded.whereType<String>()) {
    final at = entry.lastIndexOf('@');
    if (at > 0 && entry.substring(0, at) == repository) {
      return entry.substring(at + 1);
    }
  }
  return null;
}

/// `images.txt`: each pushed image by its reference and digest, a line each,
/// in the order given, as `docker pull` and a compose file take them.
String imagesList(Map<String, String> digestsByReference) => [
  for (final MapEntry(key: reference, value: digest)
      in digestsByReference.entries)
    '$reference@$digest\n',
].join();
