/// The kit an instance runs (ADR 0057, D2a): every app's release packs the
/// tag's `instance/` as an archive of its own, listed in `SHA256SUMS`.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import 'app_release.dart';
import 'version.dart';

/// The kit's folder in the repository.
const instanceKitDirectory = 'instance';

/// The archive's single top folder.
const instanceKitTop = 'halkyone-instance';

/// The kit's archive in a release of [version] of whichever app.
String instanceKitFile(Version version) => '$instanceKitTop-$version.tar.gz';

/// What the kit's archive holds of [tracked], the files a tag tracks (`git
/// ls-tree -r --name-only`): the files in [instanceKitDirectory] but for the
/// image sources ([sharedImagesDirectory]), with the folders holding them,
/// sorted, each folder before what it holds. Empty where the tag has no kit.
List<String> instanceKitMembers(Iterable<String> tracked) {
  final members = <String>{};
  for (final path in tracked) {
    if (!p.posix.isWithin(instanceKitDirectory, path) ||
        p.posix.isWithin(sharedImagesDirectory, path)) {
      continue;
    }
    members.add(path);
    for (
      var folder = p.posix.dirname(path);
      folder != '.';
      folder = p.posix.dirname(folder)
    ) {
      members.add(folder);
    }
  }
  return members.toList()..sort();
}

/// Packs [members] (from [instanceKitMembers]) as they are in [checkout] into
/// [archive], a gzipped tar under [instanceKitTop]: in the order given, at
/// [mtime] (seconds since the epoch, the tag's commit time), owned by 0:0
/// without names, the modes but for the executable bit as Git keeps them, so
/// that the same tag makes the same bytes. GNU tar writes the tar; gzip's
/// header holds no time.
Future<void> packInstanceKit({
  required String checkout,
  required List<String> members,
  required int mtime,
  required String archive,
}) async {
  final tar = await Process.start('tar', [
    '--create',
    '--format=gnu',
    '--file=-',
    '--directory=$checkout',
    '--no-recursion',
    '--null',
    '--verbatim-files-from',
    '--files-from=-',
    '--mtime=@$mtime',
    '--owner=0',
    '--group=0',
    '--numeric-owner',
    '--mode=u=rwX,go=rX',
    '--transform=flags=r;s,^$instanceKitDirectory,$instanceKitTop,',
  ]);
  final bytes = tar.stdout.fold(BytesBuilder(copy: false), (builder, chunk) {
    builder.add(chunk);
    return builder;
  });
  final errors = tar.stderr.transform(utf8.decoder).join();
  tar.stdin.add([
    for (final member in members) ...[...utf8.encode(member), 0],
  ]);
  await tar.stdin.close();
  if (await tar.exitCode != 0) {
    throw ProcessException('tar', const ['--create'], (await errors).trim());
  }
  File(archive)
      .writeAsBytesSync(GZipCodec(level: 9).encode((await bytes).takeBytes()));
}
