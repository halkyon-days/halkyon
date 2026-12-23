import 'dart:io';

import 'package:test/test.dart';

import '../../apps/enhydra/release.dart';
import '../../apps/halkyon/release.dart';
import '../../apps/myrmex/release.dart';
import '../../apps/taygete/release.dart';
import '../../tool/src/release/app_release.dart';
import '../../tool/src/release/apps.dart';
import '../../tool/src/release/images.dart';
import '../../tool/src/release/version.dart';
import 'fixtures.dart';

// The server images a release builds and pushes (ADR 0057, D1): named on the
// project's Forgejo, tagged with the version alone, their digests in
// images.txt, which SHA256SUMS lists.

void main() {
  const version = Version(0, 32, 0);
  final withImages = testApp.copyWith(
    images: const [
      ServerImage(
        name: 'notes-server',
        dockerfile: 'apps/notes/halkyon_notes_server/Dockerfile',
      ),
    ],
  );

  group('an image', () {
    test("is named on the Forgejo's registry, under the repository's owner, "
        'with the version alone', () {
      expect(
        imageReference(withImages, withImages.images.single, version),
        'code.example.org/halkyon-days/notes-server:0.32.0',
      );
    });

    test('is refused with a name a registry takes not, twice, or a '
        "Dockerfile outside the app's folder", () {
      expect(withImages.problems(), isEmpty);
      expect(
        testApp
            .copyWith(
              images: const [
                ServerImage(
                  name: 'Notes_Server',
                  dockerfile: 'apps/notes/halkyon_notes_server/Dockerfile',
                ),
              ],
            )
            .problems(),
        contains(
          'The image name "Notes_Server" is not lower-case letters, digits '
          'and dashes.',
        ),
      );
      expect(
        testApp
            .copyWith(
              images: const [
                ServerImage(
                  name: 'notes-server',
                  dockerfile: 'apps/notes/halkyon_notes_server/Dockerfile',
                ),
                ServerImage(
                  name: 'notes-server',
                  dockerfile: 'apps/notes/halkyon_notes_curator/Dockerfile',
                ),
              ],
            )
            .problems(),
        contains('The image name "notes-server" is given twice.'),
      );
      expect(
        testApp
            .copyWith(
              images: const [
                ServerImage(
                  name: 'notes-server',
                  dockerfile: 'apps/myrmex/halkyone_myrmex_server/Dockerfile',
                ),
              ],
            )
            .problems(),
        contains(
          "The Dockerfile apps/myrmex/halkyone_myrmex_server/Dockerfile isn't "
          'in apps/notes.',
        ),
      );
    });
  });

  group("an image built outside the app (Halkyon's ADR 0069)", () {
    final goImage = testApp.copyWith(
      images: const [
        ServerImage(
          name: 'notes-server',
          dockerfile: 'server/Dockerfile',
          sources: ['server'],
        ),
        ServerImage(
          name: 'notes-coordinator',
          dockerfile: 'sync/Dockerfile',
          target: 'coordinator',
          sources: ['sync', 'third_party/libc'],
        ),
      ],
    );

    test('has its Dockerfile in one of the folders it is built from', () {
      expect(goImage.problems(), isEmpty);
      expect(
        testApp
            .copyWith(
              images: const [
                ServerImage(
                  name: 'notes-server',
                  dockerfile: 'sync/Dockerfile',
                  sources: ['server'],
                ),
              ],
            )
            .problems(),
        contains("The Dockerfile sync/Dockerfile isn't in apps/notes."),
      );
    });

    test('counts those folders for the next version, each once', () {
      expect(
        goImage.releaseFiles.where(
          (path) => !testApp.releaseFiles.contains(path),
        ),
        ['server', 'sync', 'third_party/libc'],
      );
    });
  });

  group('the digest', () {
    const repository = 'code.example.org/halkyon-days/notes-server';
    const digest =
        'sha256:4f1c2a0b9e8d7c6b5a49382716f5e4d3c2b1a09f8e7d6c5b4a3928170f6e5d4c';

    test("is the pushed repository's, among the image's digests", () {
      expect(
        pushedDigest(
          '["registry.example.org/other@sha256:${'0' * 64}",'
          '"$repository@$digest"]',
          repository,
        ),
        digest,
      );
    });

    test('is none where the push left the repository none', () {
      expect(pushedDigest('[]', repository), isNull);
      expect(pushedDigest('["$repository-old@$digest"]', repository), isNull);
      expect(pushedDigest('not json', repository), isNull);
    });
  });

  test('images.txt names each image by its version and digest, a line '
      'each, as `docker pull` takes them', () {
    expect(
      imagesList({
        'code.example.org/halkyon-days/notes-server:0.32.0':
            'sha256:${'a' * 64}',
        'code.example.org/halkyon-days/notes-dictionaries:0.32.0':
            'sha256:${'b' * 64}',
      }),
      'code.example.org/halkyon-days/notes-server:0.32.0@sha256:${'a' * 64}\n'
      'code.example.org/halkyon-days/notes-dictionaries:0.32.0@sha256:'
      '${'b' * 64}\n',
    );
  });

  group("each released app's images", () {
    for (final (app, names) in [
      (halkyonRelease, ['halkyon-server', 'halkyon-dictionaries']),
      (myrmexRelease, ['myrmex-server']),
      (taygeteRelease, ['taygete-server', 'taygete-maps', 'taygete-routing']),
      (enhydraRelease, ['enhydra-server']),
    ]) {
      test('${app.name}: ${names.join(', ')}, from Dockerfiles that exist, '
          'every one in its folder', () {
        expect([for (final image in app.images) image.name], names);
        for (final image in app.images) {
          expect(
            File(image.dockerfile).existsSync(),
            isTrue,
            reason: image.dockerfile,
          );
          if (image.target case final target?) {
            expect(
              File(image.dockerfile).readAsLinesSync(),
              contains(matches(RegExp('^FROM .* AS $target\$'))),
              reason: '${image.dockerfile} has a stage $target',
            );
          }
        }
        final dockerfiles = Directory(app.directory)
            .listSync(recursive: true)
            .whereType<File>()
            // as the images name them, with / on Windows too
            .map((file) => file.path.replaceAll(Platform.pathSeparator, '/'))
            .where((path) => path.endsWith('/Dockerfile'))
            .where((path) => !path.contains('/build/'))
            .toSet();
        expect(
          {
            for (final image in app.images)
              if (image.dockerfile.startsWith('${app.directory}/'))
                image.dockerfile,
          },
          dockerfiles,
          reason: 'every image the app has is released',
        );
      });
    }
  });

  group('the shared images (ADR 0057, D2a)', () {
    test('are places, from instance/images/, every Dockerfile there one of '
        'them', () {
      expect([for (final image in sharedImages) image.name], ['places']);
      for (final image in sharedImages) {
        expect(
          File(image.dockerfile).existsSync(),
          isTrue,
          reason: image.dockerfile,
        );
      }
      final dockerfiles = Directory(sharedImagesDirectory)
          .listSync(recursive: true)
          .whereType<File>()
          // as the images name them, with / on Windows too
          .map((file) => file.path.replaceAll(Platform.pathSeparator, '/'))
          .where((path) => path.endsWith('/Dockerfile'))
          .toSet();
      expect({for (final image in sharedImages) image.dockerfile}, dockerfiles);
    });

    test("never share a name with each other or with an app's own", () {
      final shared = [for (final image in sharedImages) image.name];
      expect(shared.toSet(), hasLength(shared.length));
      for (final app in releasedApps.values) {
        expect(
          [for (final image in app.images) image.name].where(shared.contains),
          isEmpty,
          reason: app.id,
        );
      }
    });

    test("are refused as an app's own image name", () {
      expect(
        testApp
            .copyWith(
              images: [
                ServerImage(
                  name: sharedImages.first.name,
                  dockerfile: 'apps/notes/places/Dockerfile',
                ),
              ],
            )
            .problems(),
        contains(
          'The image name "${sharedImages.first.name}" is a shared '
          "image's.",
        ),
      );
    });

    test("are pushed by every release after the app's own, under its "
        'registry, owner and version', () {
      expect(imagesToPush(withImages), [...withImages.images, ...sharedImages]);
      expect(imagesToPush(testApp), sharedImages);
      expect(
        [
          for (final image in imagesToPush(withImages))
            imageReference(withImages, image, version),
        ],
        [
          'code.example.org/halkyon-days/notes-server:0.32.0',
          'code.example.org/halkyon-days/places:0.32.0',
        ],
      );
    });
  });
}
