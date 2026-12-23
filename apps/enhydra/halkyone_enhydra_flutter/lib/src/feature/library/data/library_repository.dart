import 'dart:developer';

import 'package:clock/clock.dart';
import 'package:halkyone_enhydra_flutter/src/core/sound/guide_player.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/data/library_gateway.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/model/library_catalogue.dart';

/// The instance's library as the device has it (ADR 0038, D16): the
/// catalogue its server gives, the copy kept of the last one for offline,
/// and the recordings the person kept on the device. A recording plays from
/// the device where it is kept, else from the instance with the access the
/// catalogue brought, which is asked for again shortly before it ends.
class LibraryRepository(
  final LibraryGateway _gateway, {
  required final CatalogueStore store,
  required final LibraryDownloads downloads,
}) {
  /// How long before its access ends a catalogue is asked for again.
  static const renewBefore = Duration(minutes: 30);

  LibraryCatalogue? _catalogue;

  /// The catalogue: the instance's where it answers, kept for offline;
  /// else the copy kept, else an empty one.
  Future<LibraryCatalogue> read() async {
    try {
      final catalogue = await _gateway.catalogue();
      _catalogue = catalogue;
      await store.write(catalogue);
      return catalogue;
    } on Object catch (error) {
      log('The library not fetched: $error', name: 'Library');
      return _catalogue ??= await store.read() ?? _empty;
    }
  }

  static const _empty = LibraryCatalogue(
    items: [],
    courses: [],
    categories: [],
  );

  /// Where the file [served] is on the instance, with an access that holds
  /// a while yet; null where the instance gives none.
  Future<Uri?> urlOf(String served) async {
    var catalogue = _catalogue;
    final until = catalogue?.accessUntil;
    if (catalogue == null ||
        until == null ||
        until.difference(clock.now()) < renewBefore) {
      catalogue = await read();
    }
    final (base, access) = (catalogue.filesUrl, catalogue.access);
    if (base == null || access == null) {
      return null;
    }
    return Uri.parse(
      '$base/$served',
    ).replace(queryParameters: {'access': access});
  }

  /// Where the recording [served] plays from: the device where it is kept,
  /// else the instance; null where neither has it.
  Future<GuideSource?> sourceOf(String served) async {
    if (await downloads.pathOf(served) case final path?) {
      return GuideFile(path);
    }
    return switch (await urlOf(served)) {
      final url? => GuideUrl(url),
      null => null,
    };
  }

  /// The recordings kept on the device.
  Future<Set<String>> kept() => downloads.kept();

  /// Keeps the recording [served] on the device; throws where it can't be
  /// fetched.
  Future<void> keep(String served) async {
    final url = await urlOf(served);
    if (url == null) {
      throw StateError('The instance gives no access to $served');
    }
    await downloads.keep(served, url);
  }

  /// Deletes the recording [served] from the device.
  Future<void> delete(String served) => downloads.delete(served);
}
