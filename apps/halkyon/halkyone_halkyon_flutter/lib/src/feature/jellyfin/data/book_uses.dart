import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/explore_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/published_files.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/jellyfin_books.dart';

/// Where a book is in use: the titles of the person's studysets holding
/// its file, and of the studysets on Explore whose latest release does.
final class const BookUse({
  final List<String> studysets = const [],
  final List<String> onExplore = const [],
}) with Equatable {
  @override
  List<Object?> get props => [studysets, onExplore];
}

/// Which books are in use (Halkyon's ADR 0048, D6): a book is known by its
/// file's SHA-256 once this device downloaded it (Q1: the hash alone), and
/// is in use where one of the person's PDFs, in a studyset not deleted,
/// holds that file, readable or sealed; the instance learns nothing of
/// that. It is on Explore where a latest release holds it (D9), the
/// instance asked by five characters of its hash alone.
class BookUses(
  final JellyfinBooks _books,
  final AssetRepository _assets,
  final PdfSourceRepository _pdfs,
  final StudysetRepository _studysets,

  /// What Explore holds.
  final PublishedFiles _published,
) {
  /// Where each of [books] is in use, by its id; one in none left out.
  Future<Map<String, BookUse>> of(List<JellyfinItem> books) async {
    final hashes = <String, String>{
      for (final book in books)
        if (book.kind == JellyfinItemKind.book)
          book.id: ?await _books.hashOf(book),
    };
    if (hashes.isEmpty) {
      return const {};
    }
    final inStudysets = await _inStudysets(hashes.values.toSet());
    final onExplore = await _onExplore(hashes.values.toSet());
    return {
      for (final MapEntry(key: bookId, value: hash) in hashes.entries)
        if (BookUse(
              studysets: inStudysets[hash] ?? const [],
              onExplore: onExplore[hash] ?? const [],
            )
            case final use
            when use.studysets.isNotEmpty || use.onExplore.isNotEmpty)
          bookId: use,
    };
  }

  /// The titles of the person's studysets holding each of [hashes].
  Future<Map<String, List<String>>> _inStudysets(Set<String> hashes) async {
    final held = await _assets.idsHolding(hashes);
    if (held.isEmpty) {
      return const {};
    }
    final titles = {
      for (final studyset in await _studysets.all())
        studyset.id: studyset.content.title,
    };
    final pdfs = await _pdfs.all();
    return {
      for (final MapEntry(key: hash, value: assetIds) in held.entries)
        hash: {
          for (final pdf in pdfs)
            if (pdf.content.hasFile && assetIds.contains(pdf.content.assetId))
              ?titles[pdf.studysetId],
        }.toList(),
    };
  }

  /// The titles of the studysets on Explore holding each of [hashes]; none
  /// while the instance can't be asked.
  Future<Map<String, List<String>>> _onExplore(Set<String> hashes) async {
    try {
      return {
        for (final MapEntry(key: hash, value: files)
            in (await _published.holding(hashes)).entries)
          hash: {for (final file in files) file.title}.toList(),
      };
    } on InstanceUnreachable {
      return const {};
    } on InstanceFailed {
      return const {};
    }
  }
}
