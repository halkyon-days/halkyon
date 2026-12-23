import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:halkyone_halkyon_core/core/content/pdf_page_ref.dart';
import 'package:halkyone_halkyon_core/core/content/web_passage_ref.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/widget/file_kind_icon.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// The PDF [source] something was made from, small: a document and the
/// PDF's title, cut short (the tooltip has it whole); a tap opens the PDF at
/// the page. Nothing shows for a PDF that is gone.
class const PdfPageChip({required final PdfPageRef source, super.key})
    extends StatefulWidget {
  @override
  State<PdfPageChip> createState() => _PdfPageChipState();
}

class _PdfPageChipState() extends State<PdfPageChip> {
  late final Future<PdfSource?> _pdf = PersonDependencies.of(
    context,
  ).pdfSources.byId(widget.source.pdfId);

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _pdf,
    builder: (context, snapshot) => switch (snapshot.data) {
      final pdf? => _SourceChip(
        kind: pdf.content.kind,
        title: pdf.content.title,
        onTap: () => context.push(
          RoutePaths.pdf(pdf.id, page: widget.source.page),
        ),
      ),
      null => const SizedBox.shrink(),
    },
  );
}

/// The passage of a web source something was made from, as [PdfPageChip]
/// shows a PDF's page: a globe and the source's title; a tap opens the page
/// in the browser, scrolled to the passage and marked (`passageLink`;
/// Halkyon's ADR 0047, D3). Nothing shows for a web source that is gone.
class const WebPassageChip({required final WebPassageRef passage, super.key})
    extends StatefulWidget {
  @override
  State<WebPassageChip> createState() => _WebPassageChipState();
}

class _WebPassageChipState() extends State<WebPassageChip> {
  late final Future<PdfSource?> _web = PersonDependencies.of(
    context,
  ).pdfSources.byId(widget.passage.webId);

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _web,
    builder: (context, snapshot) => switch (snapshot.data) {
      final web? => _SourceChip(
        kind: web.content.kind,
        title: web.content.title,
        onTap: () => unawaited(
          launchUrl(
            Uri.parse(passageLink(widget.passage)),
            mode: LaunchMode.externalApplication,
          ),
        ),
      ),
      null => const SizedBox.shrink(),
    },
  );
}

/// A source's chip: its kind's icon and its [title], cut short (the tooltip
/// has it whole).
class const _SourceChip({
  required final FileKind kind,
  required final String title,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Tooltip(
      message: title,
      waitDuration: const Duration(milliseconds: 300),
      child: Material(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(fileKindIcon(kind), size: 14, color: muted),
                const SizedBox(width: 4),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 140),
                  child: CutText(
                    title,
                    maxLines: 1,
                    style: theme.textTheme.labelSmall?.copyWith(color: muted),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
