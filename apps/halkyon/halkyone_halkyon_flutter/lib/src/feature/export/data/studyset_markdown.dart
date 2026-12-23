import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/asset/model/stored_file.dart';
import 'package:halkyone_halkyon_core/core/citation/model/source.dart';
import 'package:halkyone_halkyon_core/core/work/work_progress.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path_step.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/license_link.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/src/core/citation/model/citation.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/rich_content_markdown.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/data/export_file.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/model/export_stage.dart';

/// The words of an export, in the person's language.
typedef StudysetExportTexts = ({
  RichTextMarkdownTexts richText,
  String flashcards,
  String notes,
  String paths,
  String files,
  String bibliography,
  String question,
  String answer,
  String hint,
  String explanation,
  String untitledNote,
  String untitledStep,
  String Function(StepKind kind) stepKind,
  String ifRight,
  String ifWrong,
  String sources,
});

/// A studyset as Markdown: the document, the files it links to, and how
/// many of those this device couldn't have (named in the document instead).
typedef StudysetMarkdown = ({
  String markdown,
  List<ExportFile> files,
  int missingFiles,
});

/// Writes a studyset and everything inside it as one readable Markdown
/// document, to keep or to read elsewhere: it can't be imported again
/// (decided 2026-10-08: the format to re-import comes with the release
/// files of the public tier, so that no format is frozen before).
///
/// Under the studyset's title, its secondary title, description and
/// licence; then a section each for its flashcards (a list, the answers
/// below the questions), notes, learning paths (each step with its kind,
/// its exercise's answers marked as task lists, its feedback and sources),
/// PDFs and bibliography, as far as it has them; then each sub-studyset in
/// the same way, a heading level deeper (Markdown stops at six). The
/// person's files (images, sounds, PDFs) come along under `files/`, which
/// the document links to; [_fileOf] gets each one.
class StudysetMarkdownExporter(
  final StudysetRepository _studysets,
  final CardRepository _cards,
  final NoteRepository _notes,
  final LearningPathRepository _paths,
  final PdfSourceRepository _pdfs,
  final Future<StoredFile?> Function(String assetId) _fileOf,
) {
  /// The studyset [studysetId] and everything inside it, sources cited in
  /// [style].
  ///
  /// Tells [onProgress] how far it got, studyset by studyset; once [abort]
  /// is asked, stops between them with [WorkAborted].
  Future<StudysetMarkdown> export(
    String studysetId, {
    required StudysetExportTexts texts,
    required CitationStyle style,
    ExportProgress? onProgress,
    AbortSignal? abort,
  }) async {
    final all = await _studysets.all();
    final root = all.where((each) => each.id == studysetId).firstOrNull;
    if (root == null) {
      throw ArgumentError.value(studysetId, 'studysetId', 'is no studyset');
    }
    final export = _Export(texts, style, _fileOf);
    final total = subtreeOf(studysetId, all).length;
    final seen = <String>{};
    await _studyset(
      export,
      root,
      all,
      depth: 1,
      seen: seen,
      read: () {
        onProgress?.call(ExportStage.reading, seen.length, total);
        abort?.check();
      },
    );
    onProgress?.call(ExportStage.reading, total, total);
    return (
      markdown: '${export.blocks.join('\n\n')}\n',
      files: export.files,
      missingFiles: export.missing,
    );
  }

  /// [studyset] and everything inside it, once each: two studysets inside
  /// each other (moved so on two devices offline) end the walk, as [seen]
  /// keeps those written.
  Future<void> _studyset(
    _Export out,
    Studyset studyset,
    List<Studyset> all, {
    required int depth,
    required Set<String> seen,
    required void Function() read,
  }) async {
    read();
    if (!seen.add(studyset.id)) {
      return;
    }
    final content = studyset.content;
    out.heading(depth, content.title);
    if (content.secondaryTitle case final secondary?
        when secondary.trim().isNotEmpty) {
      out.add('*${secondary.trim()}*');
    }
    await out.rich(content.description);
    final holder = content.licenseHolder?.trim() ?? '';
    final license = content.license?.trim() ?? '';
    final credit = [
      if (content.licenseYear case final year?) '$year',
      if (holder.isNotEmpty) holder,
    ].join(' ');
    out.add(
      [
        if (credit.isNotEmpty) '© $credit',
        if (license.isNotEmpty)
          switch (licenseUrl(license)) {
            final url? => '[$license]($url)',
            null => license,
          },
      ].join(' · '),
    );

    final cards = await _cards.cardsOf(studyset.id);
    if (cards.isNotEmpty) {
      out.heading(depth + 1, out.texts.flashcards);
      final list = StringBuffer();
      for (final card in cards) {
        await _card(out, list, card);
      }
      out.add(list.toString());
    }

    final notes = await _notes.notesOf(studyset.id);
    if (notes.isNotEmpty) {
      out.heading(depth + 1, out.texts.notes);
      for (final note in notes) {
        out.heading(
          depth + 2,
          note.content.title.trim().isEmpty
              ? out.texts.untitledNote
              : note.content.title.trim(),
        );
        await out.rich(note.content.body);
      }
    }

    final paths = await _paths.pathsOf(studyset.id);
    if (paths.isNotEmpty) {
      out.heading(depth + 1, out.texts.paths);
      for (final path in paths) {
        out.heading(depth + 2, path.content.title);
        if (path.content.secondaryTitle case final secondary?
            when secondary.trim().isNotEmpty) {
          out.add('*${secondary.trim()}*');
        }
        await out.rich(path.content.description);
        for (final (index, step) in (await _paths.stepsOf(path.id)).indexed) {
          await _step(out, step, number: index + 1, depth: depth + 3);
        }
      }
    }

    final pdfs = await _pdfs.sourcesOf(studyset.id);
    if (pdfs.isNotEmpty) {
      out.heading(depth + 1, out.texts.files);
      final list = StringBuffer();
      for (final pdf in pdfs) {
        final title = pdf.content.title;
        list.writeln(switch (await out.link(
          pdf.content.assetId,
          name: pdf.content.fileName,
        )) {
          final link? => '- [$title]($link)',
          null => '- $title *(${out.texts.richText.unavailable})*',
        });
      }
      out.add(list.toString());
    }

    if (content.bibliography.isNotEmpty) {
      out.heading(depth + 1, out.texts.bibliography);
      out.add(out.sourceList(content.bibliography));
    }

    for (final child in childrenOf(studyset.id, all)) {
      await _studyset(
        out,
        child,
        all,
        depth: depth + 1,
        seen: seen,
        read: read,
      );
    }
  }

  /// [card] as an item of the flashcards' list, written to [list]: its
  /// question, and below it its answer (a word's meanings, a character's
  /// meanings and readings, a choice's answers as a task list, a sorting's
  /// targets with their items), its hints and its explanation.
  Future<void> _card(_Export out, StringBuffer list, Card card) async {
    final content = card.content;
    final texts = out.texts;
    final question = await out.rich(content.front, write: false);
    switch (content.type) {
      case CardType.vocabulary:
        final reading = content.reading.trim();
        out.item(
          list,
          0,
          texts.question,
          reading.isEmpty ? question : '$question ($reading)',
        );
        final meanings = content.senses.isEmpty
            ? content.meanings
            : [for (final sense in content.senses) ...sense.glosses];
        out.item(
          list,
          1,
          texts.answer,
          meanings.where((meaning) => meaning.trim().isNotEmpty).join('; '),
        );
      case CardType.character:
        // Its meanings, then its on and kun readings, as a list shows them.
        out
          ..item(list, 0, texts.question, question)
          ..item(list, 1, texts.answer, content.answerPreview);
      case CardType.multipleChoice:
        out.item(list, 0, texts.question, question);
        for (final answer in content.answers) {
          final text = await out.rich(answer.content, write: false);
          final region = answer.region == null ? '' : ' (${answer.region})';
          list.writeln('  - [${answer.correct ? 'x' : ' '}] $text$region');
        }
      case CardType.matching:
        out.item(list, 0, texts.question, question);
        final matching = content.matching;
        for (final (index, target) in matching.targets.indexed) {
          final items = [
            for (final item in matching.items)
              if (item.target == index) item.text,
          ];
          list.writeln('  - **$target:** ${items.join(', ')}');
        }
      case CardType.frontBack:
        out.item(list, 0, texts.question, question);
        out.item(
          list,
          1,
          texts.answer,
          await out.rich(content.back, write: false),
        );
    }
    for (final hint in content.hints) {
      out.item(list, 1, texts.hint, await out.rich(hint, write: false));
    }
    if (content.explanation case final explanation?) {
      out.item(
        list,
        1,
        texts.explanation,
        await out.rich(explanation, write: false),
      );
    }
  }

  /// [step], the [number]th of its path: its title and kind, its text, its
  /// exercise with the right answers marked, its feedback and its sources.
  Future<void> _step(
    _Export out,
    LearningPathStep step, {
    required int number,
    required int depth,
  }) async {
    final content = step.content;
    final texts = out.texts;
    final title = content.title.trim().isEmpty
        ? texts.untitledStep
        : content.title.trim();
    out.heading(depth, '$number. $title (${texts.stepKind(step.kind)})');
    await out.rich(content.body);
    switch (content.exercise) {
      case SingleChoice(:final options, :final correct):
        out.add(
          [
            for (final (index, option) in options.indexed)
              '- [${index == correct ? 'x' : ' '}] $option',
          ].join('\n'),
        );
      case MultipleChoice(:final options, :final correct):
        out.add(
          [
            for (final (index, option) in options.indexed)
              '- [${correct.contains(index) ? 'x' : ' '}] $option',
          ].join('\n'),
        );
      case DragAndDrop(:final targets, :final items):
        out.add(
          [
            for (final (index, target) in targets.indexed)
              '- **$target:** ${[
                for (final item in items)
                  if (item.target == index) item.text,
              ].join(', ')}',
          ].join('\n'),
        );
      case final FillInTheBlank exercise:
        final parts = exercise.parts;
        final passage = StringBuffer(parts.first);
        for (var gap = 1; gap < parts.length; gap++) {
          final blank = gap - 1 < exercise.blanks.length
              ? exercise.blanks[gap - 1]
              : '';
          passage
            ..write('**[$blank]**')
            ..write(parts[gap]);
        }
        out.add(passage.toString());
      case null:
        break;
    }
    for (final (label, feedback) in [
      (texts.ifRight, content.rightFeedback),
      (texts.ifWrong, content.wrongFeedback),
    ]) {
      final written = await out.rich(feedback, write: false);
      if (written.isNotEmpty) {
        out.add(
          written.contains('\n')
              ? '**$label:**\n\n$written'
              : '**$label:** $written',
        );
      }
    }
    if (content.sources.isNotEmpty) {
      out
        ..add('**${texts.sources}:**')
        ..add(out.sourceList(content.sources));
    }
  }
}

/// One export as it is written: the document's blocks, and the files it
/// brings along.
class _Export(
  final StudysetExportTexts texts,
  final CitationStyle _style,
  final Future<StoredFile?> Function(String assetId) _fileOf,
) {
  /// The document's blocks, a blank line between each.
  final blocks = <String>[];

  /// The files linked to, in the order first linked.
  final files = <ExportFile>[];

  /// How many files couldn't be had.
  int missing = 0;

  final _links = <String, String?>{};
  final _paths = <String>{};

  /// Adds [text] as a block, unless it is blank.
  void add(String text) {
    final trimmed = text.trimRight();
    if (trimmed.trim().isNotEmpty) {
      blocks.add(trimmed);
    }
  }

  /// A heading of [level], Markdown's sixth at most.
  void heading(int level, String text) =>
      add('${'#' * level.clamp(1, 6)} ${text.trim()}');

  /// [content] as Markdown, its files brought along; added as a block
  /// unless not to [write].
  Future<String> rich(RichContent content, {bool write = true}) async {
    for (final id in content.assetIds) {
      await link(id);
    }
    final markdown = richContentToMarkdown(
      content,
      texts: texts.richText,
      linkTo: (id) => _links[id],
    );
    if (write) {
      add(markdown);
    }
    return markdown;
  }

  /// An item of a list at [level] (0 at the top, 1 below an item), its
  /// [label] in bold before [markdown]; written below the label, indented,
  /// when it takes more than a line.
  void item(StringBuffer list, int level, String label, String markdown) {
    final indent = '  ' * level;
    if (!markdown.contains('\n')) {
      list.writeln('$indent- **$label:** $markdown'.trimRight());
      return;
    }
    list.writeln('$indent- **$label:**');
    for (final line in markdown.split('\n')) {
      list.writeln(line.isEmpty ? '' : '$indent  $line');
    }
  }

  /// [sources] as a list, cited in the export's style and ordered as a
  /// reference list orders them.
  String sourceList(List<Source> sources) {
    final cited = [
      for (final source in sources)
        formatCitation(
          source,
          _style,
        ).map((run) => run.italic ? '*${run.text}*' : run.text).join(),
    ]..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return [for (final citation in cited) '- $citation'].join('\n');
  }

  /// Where the document links to the file of [assetId], brought along under
  /// `files/`, in a folder by its kind and named [name] or by its id; null,
  /// and counted as missing, when it can't be had now.
  Future<String?> link(String assetId, {String? name}) async {
    if (_links.containsKey(assetId)) {
      return _links[assetId];
    }
    final file = await _fileOf(assetId);
    if (file == null) {
      missing++;
      return _links[assetId] = null;
    }
    final mimeType = file.mimeType;
    final folder = switch (mimeType) {
      'application/pdf' => 'pdfs',
      _ when mimeType.startsWith('image/') => 'images',
      _ when mimeType.startsWith('audio/') => 'sounds',
      _ => 'other',
    };
    final path = _free(
      'files/$folder',
      _safe(name) ??
          '${assetId.substring(0, assetId.length.clamp(0, 8))}'
              '.${_extensionOf(mimeType)}',
    );
    files.add((path: path, bytes: file.bytes));
    return _links[assetId] = _linkTo(path);
  }

  /// [name] in [folder], numbered (`-2`, `-3`…) where a file has it already.
  String _free(String folder, String name) {
    final dot = name.lastIndexOf('.');
    final (stem, extension) = dot > 0
        ? (name.substring(0, dot), name.substring(dot))
        : (name, '');
    var path = '$folder/$name';
    for (var number = 2; !_paths.add(path); number++) {
      path = '$folder/$stem-$number$extension';
    }
    return path;
  }
}

/// [path] as a Markdown link names it: the characters that would end the
/// link or start a fragment there (`#`, `%`, brackets, …) percent-encoded,
/// the rest (Japanese, say) as it is.
String _linkTo(String path) => path.replaceAllMapped(
  RegExp(r'[%#?()\[\]<> ]'),
  (match) =>
      '%${match[0]!.codeUnitAt(0).toRadixString(16).toUpperCase().padLeft(2, '0')}',
);

/// [name] without what file systems refuse in a file's name, and spaces as
/// underscores; null for none left.
String? _safe(String? name) {
  final safe = (name ?? '')
      .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1f]'), '')
      .trim()
      .replaceAll(RegExp(r'\s+'), '_');
  return safe.isEmpty || safe.startsWith('.') ? null : safe;
}

/// The usual extension of a file of [mimeType].
String _extensionOf(String mimeType) => switch (mimeType) {
  'image/png' => 'png',
  'image/jpeg' => 'jpg',
  'image/gif' => 'gif',
  'image/webp' => 'webp',
  'image/bmp' => 'bmp',
  'image/svg+xml' => 'svg',
  'audio/mpeg' => 'mp3',
  'audio/mp4' => 'm4a',
  'audio/aac' => 'aac',
  'audio/ogg' => 'ogg',
  'audio/wav' => 'wav',
  'audio/flac' => 'flac',
  'application/pdf' => 'pdf',
  _ => 'bin',
};
