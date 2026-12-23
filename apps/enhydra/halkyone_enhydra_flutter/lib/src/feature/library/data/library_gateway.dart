import 'dart:convert';
import 'dart:io';

import 'package:halkyone_enhydra_flutter/src/feature/library/model/library_catalogue.dart';
import 'package:http/http.dart' as http;

/// Where the instance's library comes from (ADR 0038, D16): its server.
abstract interface class LibraryGateway() {
  /// The catalogue, with an access to the files; throws where the instance
  /// can't be reached.
  Future<LibraryCatalogue> catalogue();
}

/// The last catalogue the device got, kept so that Explore and what the
/// person kept on the device still show offline.
abstract interface class CatalogueStore() {
  Future<LibraryCatalogue?> read();

  Future<void> write(LibraryCatalogue catalogue);
}

/// [CatalogueStore] in a file of the person's folder.
class const FileCatalogueStore(final File _file) implements CatalogueStore {
  @override
  Future<LibraryCatalogue?> read() async {
    try {
      if (!_file.existsSync()) {
        return null;
      }
      return LibraryCatalogue.fromJson(
        jsonDecode(await _file.readAsString()) as Map<String, dynamic>,
      );
    } on Object {
      // A copy that doesn't read is no copy: the next catalogue replaces it.
      return null;
    }
  }

  @override
  Future<void> write(LibraryCatalogue catalogue) async {
    await _file.parent.create(recursive: true);
    await _file.writeAsString(jsonEncode(catalogue.toJson()));
  }
}

/// The recordings the person keeps on the device, by their served names
/// (ADR 0038, D16): fetched on their asking, deleted on their asking or with
/// their folder.
abstract interface class LibraryDownloads() {
  /// The served names kept.
  Future<Set<String>> kept();

  /// Where [served] is kept on the device; null where it isn't.
  Future<String?> pathOf(String served);

  /// Fetches [url] and keeps it as [served]; throws where it can't.
  Future<void> keep(String served, Uri url);

  /// Deletes [served] from the device.
  Future<void> delete(String served);
}

/// [LibraryDownloads] in a folder of the person's own.
class FileLibraryDownloads(
  final Directory _folder, {
  final http.Client? _httpClient,
}) implements LibraryDownloads {
  late final _client = _httpClient ?? http.Client();

  @override
  Future<Set<String>> kept() async {
    if (!_folder.existsSync()) {
      return {};
    }
    return {
      for (final entity in _folder.listSync())
        if (entity is File && !entity.path.endsWith('.part'))
          entity.uri.pathSegments.last,
    };
  }

  @override
  Future<String?> pathOf(String served) async {
    final file = File('${_folder.path}/$served');
    return file.existsSync() ? file.path : null;
  }

  @override
  Future<void> keep(String served, Uri url) async {
    await _folder.create(recursive: true);
    final part = File('${_folder.path}/$served.part');
    final response = await _client.send(http.Request('GET', url));
    if (response.statusCode != HttpStatus.ok) {
      await response.stream.drain<void>();
      throw HttpException('${response.statusCode}', uri: url);
    }
    final sink = part.openWrite();
    try {
      await response.stream.pipe(sink);
    } on Object {
      if (part.existsSync()) {
        await part.delete();
      }
      rethrow;
    }
    // Whole, or not at all.
    await part.rename('${_folder.path}/$served');
  }

  @override
  Future<void> delete(String served) async {
    final file = File('${_folder.path}/$served');
    if (file.existsSync()) {
      await file.delete();
    }
  }
}
