import 'dart:io';
import 'dart:typed_data';

import 'package:halkyone_halkyon_agent/src/agent_library.dart';
import 'package:halkyone_halkyon_agent/src/agent_writer.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/data/jellyfin_gateway.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin_book.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:path/path.dart' as p;

/// The books of the agent's own Jellyfin account (Halkyon's ADR 0048, as
/// amended on 20 Dec 2026): found, saved on its machine to be read, and added
/// to studysets it is an Editor of. Books alone, whatever else the account
/// sees, and nothing on Jellyfin is changed.
class AgentBooks({
  required final JellyfinGateway _jellyfin,
  required final JellyfinAccount _account,
  required final AgentWriter _writer,
  required final PdfSourceRepository _pdfs,

  /// Where books are saved, its user's alone; made where it isn't there.
  required final Future<Directory> Function() _folder,

  /// Sends the files that wait to the instance; whether none waits still.
  required final Future<bool> Function() _upload,
}) {
  /// The most books a search lists.
  static const searchMax = 50;

  /// Jellyfin's ids: nothing that leaves a folder or a path of its API.
  static final _id = RegExp(r'^[A-Za-z0-9-]+$');

  /// The books each of whose words [query] has in their title, authors,
  /// publisher or genres, whatever its case; every one for an empty one.
  Future<Map<String, Object?>> search(String query) async {
    final words = query.toLowerCase().split(RegExp(r'\s+'))
      ..removeWhere((word) => word.isEmpty);
    final found = [
      for (final book in await _asked(() => _jellyfin.allBooks(_account)))
        if (_textOf(book) case final text when words.every(text.contains)) book,
    ];
    return {
      'found': found.length,
      'books': [for (final book in found.take(searchMax)) _json(book)],
    };
  }

  /// Saves the book [id] on this machine, whatever its format; where it is.
  Future<Map<String, Object?>> save(String id) async {
    final book = await _book(id);
    final format = book.format ?? '';
    final file = File(
      p.join(
        (await _folder()).path,
        RegExp(r'^[a-z0-9]{1,10}$').hasMatch(format) ? '$id.$format' : id,
      ),
    );
    if (!file.existsSync() || file.lengthSync() != book.size) {
      final download = await _asked(() => _jellyfin.download(_account, id));
      // whole or not at all, so a download cut short isn't taken for a book
      final part = File('${file.path}.part');
      try {
        await download.bytes.pipe(part.openWrite());
        if (download.length case final length?
            when part.lengthSync() != length) {
          throw AgentRefused('${book.name} came cut short: try again.');
        }
        await part.rename(file.path);
      } on Object {
        if (part.existsSync()) {
          await part.delete();
        }
        rethrow;
      }
    }
    return {..._json(book), 'path': file.path, 'bytes': file.lengthSync()};
  }

  /// Adds the book [id] to the files of the studyset [studysetId], which the
  /// agent is an Editor of: a PDF or Markdown, as Halkyon opens no other.
  Future<Map<String, Object?>> add(String studysetId, String id) async {
    await _writer.refuseUnlessEditor(studysetId);
    final book = await _book(id);
    if (bookKindOf(book) == null) {
      throw AgentRefused(
        'Halkyon opens PDF and Markdown, not ${book.format ?? 'this format'}: '
        '${book.name} can be saved and read here, not added.',
      );
    }
    final most = await _pdfs.maxBytesOf(bookKindOf(book)!);
    if (book.size case final size? when size > most) {
      throw _tooLarge(book, most);
    }
    final download = await _asked(() => _jellyfin.download(_account, id));
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in download.bytes) {
      bytes.add(chunk);
      if (bytes.length > most) {
        throw _tooLarge(book, most);
      }
    }
    if (download.length case final length? when bytes.length != length) {
      throw AgentRefused('${book.name} came cut short: try again.');
    }
    final added = await _pdfs.import(
      studysetId,
      bytes: bytes.takeBytes(),
      fileName: bookFileNameOf(book),
    );
    switch (added) {
      case PdfImported(:final id):
        return {'id': id, 'added': true, 'uploaded': await _upload()};
      case PdfAlreadyThere(:final id):
        return {'id': id, 'added': false, 'uploaded': await _upload()};
      case PdfRefused(:final reason):
        throw AgentRefused(
          '${book.name} was not taken (${reason.name}).',
        );
    }
  }

  static AgentRefused _tooLarge(JellyfinItem book, int most) => AgentRefused(
    '${book.name} is larger than the ${most ~/ (1024 * 1024)} MB the '
    'instance takes.',
  );

  /// The book [id] among those the account sees, so nothing but a book is
  /// ever asked for by its id.
  Future<JellyfinItem> _book(String id) async {
    final books = _id.hasMatch(id)
        ? await _asked(() => _jellyfin.allBooks(_account))
        : const <JellyfinItem>[];
    return books.where((book) => book.id == id).firstOrNull ??
        (throw AgentRefused('No book $id on Jellyfin.'));
  }

  static Future<T> _asked<T>(Future<T> Function() ask) async {
    try {
      return await ask();
    } on JellyfinException catch (failure) {
      throw AgentRefused(jellyfinSays(failure.problem));
    }
  }

  static String _textOf(JellyfinItem book) => [
    book.name,
    ...book.authors,
    ...book.publishers,
    ...book.genres,
  ].join('\n').toLowerCase();

  static Map<String, Object?> _json(JellyfinItem book) => {
    'id': book.id,
    'title': book.name,
    if (book.authors.isNotEmpty) 'authors': book.authors,
    if (book.publishers.isNotEmpty) 'publishers': book.publishers,
    'year': ?book.year,
    'format': ?book.format,
    'size': ?book.size,
    'addable': bookKindOf(book) != null,
  };
}

/// What went wrong with Jellyfin, for the model and whoever runs the agent.
String jellyfinSays(JellyfinProblem problem) => switch (problem) {
  JellyfinProblem.unreachable => 'Jellyfin was not reached.',
  JellyfinProblem.notEncrypted =>
    'Jellyfin is reached over HTTPS only, or plain HTTP on this machine: the '
        'password would travel in the clear.',
  JellyfinProblem.notJellyfin => 'What answered there is no Jellyfin server.',
  JellyfinProblem.wrongCredentials => 'Jellyfin refused the name or password.',
  JellyfinProblem.signedOut =>
    "The agent's Jellyfin sign-in ended: whoever runs it signs it in again "
        'with `halkyon-agent jellyfin`.',
  JellyfinProblem.downloadForbidden =>
    "The agent's Jellyfin user may not download: an administrator allows it "
        'there (Allow media downloads).',
  JellyfinProblem.failed => 'Jellyfin refused or failed.',
};
