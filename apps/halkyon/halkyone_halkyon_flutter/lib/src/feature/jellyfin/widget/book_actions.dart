import 'dart:async';
import 'dart:typed_data';

import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/data/jellyfin_gateway.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin_book.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/jellyfin_connect.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_picker.dart';
import 'package:material_ui/material_ui.dart';

/// [book]'s file, from the device's cache or downloaded (D4), a book over
/// 20 MB asking first on mobile data (D10) and the download showing how far
/// it has come; null when the person declined, or the download failed, which
/// is said.
Future<Uint8List?> fetchBook(BuildContext context, JellyfinItem book) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final books = PersonDependencies.of(context).jellyfinBooks;
  // Not disposed: the dialog showing it may still be closing as the
  // download ends; nothing else listens.
  final progress = ValueNotifier<double?>(null);
  var showing = false;
  // The dialog goes on this navigator, pushed at once, so popping it there
  // closes the dialog and nothing else.
  final navigator = Navigator.of(context);
  try {
    return await books.fileOf(
      book,
      askOnMobileData: (bytes) async =>
          await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              content: Text(l10n.booksMobileData((bytes / 1e6).round())),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(
                    MaterialLocalizations.of(context).cancelButtonLabel,
                  ),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  child: Text(l10n.booksDownload),
                ),
              ],
            ),
          ) ??
          false,
      onProgress: (received, total) {
        if (!showing && context.mounted) {
          showing = true;
          // Closed below once the download ends.
          showDialog<void>(
            context: context,
            useRootNavigator: false,
            barrierDismissible: false,
            builder: (context) => PopScope(
              canPop: false,
              child: AlertDialog(
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l10n.booksDownloading),
                    const SizedBox(height: 16),
                    ValueListenableBuilder(
                      valueListenable: progress,
                      builder: (context, value, _) =>
                          LinearProgressIndicator(value: value),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        progress.value = total == null || total <= 0 ? null : received / total;
      },
    );
  } on JellyfinException catch (error) {
    messenger.showSnackBar(
      SnackBar(content: Text(jellyfinProblemText(l10n, error.problem))),
    );
    return null;
  } finally {
    if (showing) {
      navigator.pop();
    }
  }
}

/// Adds [book] to the studyset [studysetId], or to one the person picks
/// where none is given (Halkyon's ADR 0048, D5): its file ([bytes] where
/// already read, else fetched) imported as a file of the studyset is, under
/// every rule of an import (the instance's size limit, a PDF's first bytes,
/// sealing, a book there already), the page reached while reading it alone
/// becoming where its reading stands. Says how it went.
Future<void> addBookToStudyset(
  BuildContext context,
  JellyfinItem book, {
  String? studysetId,
  Uint8List? bytes,
}) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final person = PersonDependencies.of(context);
  final into =
      studysetId ??
      await pickStudyset(
        context,
        title: AppLocalizations.of(context).booksPickStudyset,
      );
  if (into == null || !context.mounted) {
    return;
  }
  final file = bytes ?? await fetchBook(context, book);
  if (file == null) {
    return;
  }
  final result = await person.pdfSources.import(
    into,
    bytes: file,
    fileName: bookFileNameOf(book),
  );
  void tell(String message) =>
      messenger.showSnackBar(SnackBar(content: Text(message)));
  switch (result) {
    case PdfImported(:final id):
      if (await person.jellyfinBooks.pageOf(book) case final page?) {
        await person.pdfSources.reached(id, page);
      }
      tell(l10n.pdfAdded(book.name));
    case PdfAlreadyThere():
      tell(l10n.booksAlreadyThere);
    case PdfRefused(reason: PdfRefusal.notPdf):
      tell(l10n.pdfNotPdf);
    case PdfRefused(reason: PdfRefusal.tooLarge, :final maxBytes):
      tell(
        l10n.pdfTooLarge(
          (maxBytes ?? AssetRepository.defaultMaxPdfBytes) ~/ (1024 * 1024),
        ),
      );
    case PdfRefused(reason: PdfRefusal.notText):
      tell(l10n.markdownNotText);
    case PdfRefused(reason: PdfRefusal.textTooLarge, :final maxBytes):
      tell(
        l10n.markdownTooLarge(
          (maxBytes ?? AssetRepository.maxBytes) ~/ (1024 * 1024),
        ),
      );
  }
}
