import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';

// MeCab's IPADIC for the app's devices (ADR 0012): the app cuts Japanese into
// words on the device, with MeCab, and downloads the dictionary it needs from
// its instance once. The curator packs the dictionary MeCab compiled into one
// archive beside the dictionary files, which the server serves as it is.

/// The packed dictionary's name in the dictionaries' folder; the server
/// loads only dictionary files (`.jsonl`, `.jsonl.gz`), so it leaves it be.
const ipadicFile = 'mecab-ipadic.tar.gz';

/// Where Ubuntu's `mecab-ipadic-utf8` package compiles IPADIC as it is
/// installed (MeCab 0.996, the dictionary format the app's MeCab reads), as
/// the curator's image installs it (its Dockerfile).
const systemIpadic = '/var/lib/mecab/dic/ipadic-utf8';

/// Where that package keeps IPADIC's licence.
const systemIpadicLicence = '/usr/share/doc/mecab-ipadic/copyright';

/// The files of a compiled MeCab dictionary that MeCab reads.
const _dictionaryFiles = [
  'char.bin',
  'dicrc',
  'matrix.bin',
  'sys.dic',
  'unk.dic',
];

/// Packs the compiled dictionary in [compiled] into [into] as [ipadicFile]:
/// the files MeCab reads, IPADIC's [licence] as `COPYING` where it is given,
/// and an empty `mecabrc` (the app's MeCab asks for one), as a gzipped tar.
/// The same dictionary always packs to the same bytes (files in one order,
/// no times), and a pack already there with the same content is left as it
/// is, so devices download it again only when it changed. Returns the file
/// written; null when it was there already. Throws a [FileSystemException]
/// when a file MeCab reads is missing.
Future<File?> packIpadic(
  Directory compiled,
  Directory into, {
  File? licence,
}) async {
  final archive = Archive();
  void add(String name, Uint8List bytes) => archive.add(
    ArchiveFile.bytes(name, bytes)
      ..lastModTime = 0
      ..mode = 420, // rw-r--r--
  );
  for (final name in _dictionaryFiles) {
    add(name, await File('${compiled.path}/$name').readAsBytes());
  }
  if (licence != null && licence.existsSync()) {
    add('COPYING', await licence.readAsBytes());
  }
  add('mecabrc', Uint8List(0));

  final tar = TarEncoder().encodeBytes(archive);
  final digest = sha256.convert(tar).toString();
  final mark = File('${into.path}/.$ipadicFile.sha256');
  final target = File('${into.path}/$ipadicFile');
  if (target.existsSync() &&
      mark.existsSync() &&
      (await mark.readAsString()).trim() == digest) {
    return null;
  }
  await into.create(recursive: true);
  // Beside its place first, then renamed over it: the server never serves
  // half of one.
  final part = File('${into.path}/.$ipadicFile.part');
  await part.writeAsBytes(const GZipEncoder().encodeBytes(tar));
  await part.rename(target.path);
  await mark.writeAsString(digest);
  return target;
}
