// What the tools download (ADR 0046, D13, D16): each
// file pinned by its SHA-256, downloaded once into the user's cache and unpacked there.
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

/// A file downloaded once, kept by its SHA-256 in the user's cache.
final class const PinnedDownload(
  /// What it is, for messages.
  final String name,
  final String url,
  final String sha256,
);

/// Why a tool stops: said as its last line.
final class const ToolFailure(final String reason) implements Exception;

/// [download] unpacked in [cache], downloaded and checked the first time;
/// its folder. A zip unpacks with Dart's archive package, anything else
/// with tar, which keeps the toolchains' symbolic links and modes.
Future<String> unpackedDownload(
  Directory cache,
  PinnedDownload download,
) async {
  final folder = Directory(p.join(cache.path, download.sha256));
  if (folder.existsSync()) {
    return folder.path;
  }
  stdout.writeln('  ${download.name}, downloaded once: ${download.url}');
  final response = await http.get(Uri.parse(download.url));
  if (response.statusCode != 200) {
    throw ToolFailure(
      '${download.name} not downloaded (${response.statusCode})',
    );
  }
  final digest = '${sha256.convert(response.bodyBytes)}';
  if (digest != download.sha256) {
    throw ToolFailure("${download.name} doesn't match its SHA-256 ($digest)");
  }
  final partial = Directory('${folder.path}.partial');
  if (partial.existsSync()) {
    partial.deleteSync(recursive: true);
  }
  partial.createSync();
  if (download.url.endsWith('.zip')) {
    await extractArchiveToDisk(
      ZipDecoder().decodeBytes(response.bodyBytes),
      partial.path,
    );
  } else {
    final archive = File(
      p.join(cache.path, '${download.sha256}.${p.basename(download.url)}'),
    )..writeAsBytesSync(response.bodyBytes);
    await runQuietly('tar', ['-xf', archive.path, '-C', partial.path]);
    archive.deleteSync();
  }
  partial.renameSync(folder.path);
  return folder.path;
}

/// The one folder an archive unpacked into [folder] holds, or [folder]
/// itself where it holds files.
String onlyFolder(String folder) {
  final entries = Directory(folder).listSync();
  return entries.length == 1 && entries.single is Directory
      ? entries.single.path
      : folder;
}

/// Runs [executable], its output shown only should it fail, which throws a
/// [ToolFailure].
Future<void> runQuietly(
  String executable,
  List<String> arguments, {
  Map<String, String>? environment,
  String? directory,
}) async {
  final result = await Process.run(
    executable,
    arguments,
    environment: environment,
    workingDirectory: directory,
  );
  if (result.exitCode != 0) {
    stderr
      ..writeln('  \$ $executable ${arguments.join(' ')}')
      ..write(result.stdout)
      ..write(result.stderr);
    throw ToolFailure('$executable exited with ${result.exitCode}');
  }
}

/// The user's cache of the web tools, `~/.cache/halkyon-web/`.
Directory webToolsCache() => Directory(
  p.join(
    Platform.environment['XDG_CACHE_HOME'] ??
        p.join(Platform.environment['HOME']!, '.cache'),
    'halkyon-web',
  ),
)..createSync(recursive: true);

/// Where [cache] keeps a build named [name] that came out as its pin
/// [digest] (sodium.js, sqlite3.wasm): a build from pinned sources is the
/// same file each time, so the tools reuse it rather than build it again
/// (`--rebuild` builds anyway), and CI builds each once per pin.
File keptBuild(Directory cache, String name, String digest) =>
    File(p.join(cache.path, 'built', '$digest.$name'));

/// [kept], where it holds [digest] as [digestOf] makes it, written into
/// [output]: whether it did.
bool reuseKeptBuild(
  File kept,
  String digest,
  String Function(List<int> bytes) digestOf,
  File output,
) {
  if (!kept.existsSync() || digestOf(kept.readAsBytesSync()) != digest) {
    return false;
  }
  output.parent.createSync(recursive: true);
  kept.copySync(output.path);
  return true;
}

/// Keeps [built], which came out as its pin, as [kept].
void keepBuild(File built, File kept) {
  kept.parent.createSync(recursive: true);
  built.copySync('${kept.path}.partial');
  File('${kept.path}.partial').renameSync(kept.path);
}
