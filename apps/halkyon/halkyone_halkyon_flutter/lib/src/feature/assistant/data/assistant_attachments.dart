import 'dart:convert';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/assistant_files.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_topic.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/data/pdf_engine.dart';
import 'package:halkyone_llm/halkyone_llm.dart';
import 'package:path/path.dart' as p;

/// Why a file picked to go with a question can't go (D67).
enum AttachmentRefusal() {
  /// It is no image, PDF or text the app reads.
  notRead,

  /// An image larger than a provider takes.
  tooLarge,

  /// An image, for an assistant that reads none.
  noImages,
}

/// A file read to go with a question: the part it goes as, or why it
/// can't.
typedef AttachmentRead = ({AssistantPart? part, AttachmentRefusal? refused});

/// Reads the files a person attaches to a question with + (D67), on the
/// device: an image as itself, a PDF's text as PDFium reads it page by
/// page, a text file as its text; nothing is uploaded anywhere but to the
/// assistant asked, with the question.
class AssistantAttachments(final PdfEngine _engine) {
  /// The images every provider reads, by their extensions.
  static const imageTypes = {
    'png': 'image/png',
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'gif': 'image/gif',
    'webp': 'image/webp',
  };

  /// The text files read as they are.
  static const textExtensions = {
    'txt',
    'md',
    'markdown',
    'csv',
    'tsv',
    'json',
    'xml',
    'html',
    'htm',
    'srt',
    'vtt',
    'yaml',
    'yml',
    'tex',
  };

  /// Every extension the picker offers: the images only where [images].
  static List<String> extensionsFor({required bool images}) => [
    if (images) ...imageTypes.keys,
    'pdf',
    ...textExtensions,
  ];

  /// [file] as the part it goes with a question as, an image only where
  /// the assistant reads [images].
  Future<AttachmentRead> read(PickedFile file, {required bool images}) async {
    final extension = p
        .extension(file.name)
        .replaceFirst('.', '')
        .toLowerCase();
    if (imageTypes[extension] case final mediaType?) {
      if (!images) {
        return refused(AttachmentRefusal.noImages);
      }
      if (file.bytes.lengthInBytes > DeviceAssistantFiles.maxImageBytes) {
        return refused(AttachmentRefusal.tooLarge);
      }
      return attached(
        AssistantPart(
          kind: AssistantPartKind.file,
          text: '',
          name: file.name,
          image: LlmImage(mediaType: mediaType, bytes: file.bytes),
        ),
      );
    }
    final String? text;
    if (extension == 'pdf') {
      text = await _pdfText(file);
    } else if (textExtensions.contains(extension)) {
      text = _plainText(file);
    } else {
      text = null;
    }
    if (text == null) {
      return refused(AttachmentRefusal.notRead);
    }
    return attached(
      AssistantPart(kind: AssistantPartKind.file, text: text, name: file.name),
    );
  }

  /// A read file going as [part].
  static AttachmentRead attached(AssistantPart part) =>
      (part: part, refused: null);

  /// A file refused for [refusal].
  static AttachmentRead refused(AttachmentRefusal refusal) =>
      (part: null, refused: refusal);

  /// [file]'s text, where it is UTF-8 text rather than something binary
  /// named as text.
  String? _plainText(PickedFile file) {
    final text = utf8.decode(file.bytes, allowMalformed: true);
    return text.contains('\u0000') ? null : text;
  }

  /// The text of [file]'s pages, a blank line between them, read only as
  /// far as is sent; null where it is no PDF PDFium opens.
  Future<String?> _pdfText(PickedFile file) async {
    final PdfDocumentView document;
    try {
      document = await _engine.open(file.bytes);
    } on FormatException {
      return null;
    }
    try {
      final pages = StringBuffer();
      for (var page = 1; page <= document.pageCount; page++) {
        if (pages.length > AssistantPart.maxFileLength) {
          break;
        }
        final text = (await document.pageText(page)).trim();
        if (text.isNotEmpty) {
          if (pages.isNotEmpty) {
            pages.write('\n\n');
          }
          pages.write(text);
        }
      }
      return pages.toString();
    } finally {
      await document.dispose();
    }
  }
}
