import 'package:halkyone_halkyon_core/core/citation/model/source.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/video/youtube_videos.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Asks for a source's parts: a new one, or [source] changed. Its kind can be chosen, each asking for what cites it:
/// a book or an article its parts, a website the page's link, title and
/// the site's name, a YouTube video its link, title and channel. Completes
/// with the source as written, or null when the person closes the sheet,
/// which asks first when something was typed.
Future<Source?> showSourceSheet(
  BuildContext context, {
  Source? source,
}) => showAdaptiveSheet<Source>(
  context,
  swipeable: false,
  builder: (context) => _SourceSheet(initial: source),
);

class const _SourceSheet({
  required final Source? initial,
}) extends StatefulWidget {
  @override
  State<_SourceSheet> createState() => _SourceSheetState();
}

class _SourceSheetState() extends State<_SourceSheet> {
  late var _kind = widget.initial?.kind ?? SourceKind.work;
  late final _authors = _controller(widget.initial?.authors);
  late final _year = _controller(widget.initial?.year);
  late final _title = _controller(widget.initial?.title);
  late final _container = _controller(widget.initial?.container);
  late final _publisher = _controller(widget.initial?.publisher);
  late final _isbn = _controller(widget.initial?.isbn);
  late final _url = _controller(widget.initial?.url);

  TextEditingController _controller(String? text) =>
      // The Add or Save button follows what is typed.
      TextEditingController(text: text)..addListener(() => setState(() {}));

  @override
  void dispose() {
    for (final controller in [
      _authors,
      _year,
      _title,
      _container,
      _publisher,
      _isbn,
      _url,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  /// The source as the sheet holds it, of the parts its kind asks for. The
  /// citation it was imported as goes once there is something to cite
  /// instead.
  Source get _source {
    final work = _kind == SourceKind.work;
    final source = Source(
      kind: _kind,
      authors: _authors.text,
      year: _year.text,
      title: _title.text,
      container: _kind == SourceKind.video ? '' : _container.text,
      publisher: work ? _publisher.text : '',
      isbn: work ? _isbn.text : '',
      url: _url.text,
    ).trimmed();
    final cited =
        source.authors.isNotEmpty ||
        source.title.isNotEmpty ||
        source.container.isNotEmpty ||
        source.publisher.isNotEmpty;
    return cited
        ? source
        : Source(
            kind: source.kind,
            authors: source.authors,
            year: source.year,
            title: source.title,
            container: source.container,
            publisher: source.publisher,
            isbn: source.isbn,
            url: source.url,
            raw: widget.initial?.raw.trim() ?? '',
          );
  }

  bool get _hasChanges =>
      _source != (widget.initial?.trimmed() ?? const Source());

  /// Whether the link a website or a video is cited by is missing.
  bool get _linkMissing => _kind != SourceKind.work && _url.text.trim().isEmpty;

  /// Whether a video's link is not one of a YouTube video.
  bool get _notAVideo =>
      _kind == SourceKind.video &&
      !_linkMissing &&
      parseYoutubeLink(_url.text.trim()) == null;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final adding = widget.initial == null;
    final raw = widget.initial?.raw.trim() ?? '';
    Widget field(
      TextEditingController controller,
      String label,
      String hint, {
      String? helper,
      String? error,
      TextInputType? keyboardType,
      TextCapitalization capitalization = TextCapitalization.sentences,
      bool multiline = false,
      bool? missing,
    }) {
      final decoration = InputDecoration(
        labelText: label,
        hintText: hint,
        helperText: helper,
        helperMaxLines: 2,
        errorText: error,
        border: const OutlineInputBorder(),
      );
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: TextField(
          maxLength: TextLimits.reference,
          buildCounter: nearLimitCounter,
          controller: controller,
          keyboardType: multiline ? TextInputType.multiline : keyboardType,
          minLines: 1,
          maxLines: multiline ? 4 : 1,
          textCapitalization: capitalization,
          decoration: missing == null
              ? decoration
              : requiredDecoration(context, decoration, missing: missing),
        ),
      );
    }

    Widget link(String label) => field(
      _url,
      label,
      _kind == SourceKind.video ? 'https://youtu.be/…' : l10n.sourceUrlHint,
      keyboardType: TextInputType.url,
      capitalization: TextCapitalization.none,
      missing: _linkMissing,
      error: _notAVideo ? l10n.sourceVideoLinkInvalid : null,
    );
    Widget year() => field(
      _year,
      l10n.sourceYear,
      l10n.sourceYearHint,
      keyboardType: TextInputType.number,
      capitalization: TextCapitalization.none,
    );
    return PopScope<Source>(
      canPop: !_hasChanges,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) {
          return;
        }
        final navigator = Navigator.of(context);
        if (await confirmDestructiveAction(
          context,
          title: l10n.sourceDiscardTitle,
          message: l10n.sourceDiscardMessage,
          confirmLabel: l10n.sourceDiscardConfirm,
        )) {
          navigator.pop();
        }
      },
      child: SheetScaffold(
        title: adding ? l10n.sourceAdd : l10n.sourceEdit,
        // A long form whose helper lines shouldn't make it jump.
        heightFactor: 0.85,
        footer: FilledButton(
          onPressed:
              _source.isEmpty || !_hasChanges || _linkMissing || _notAVideo
              ? null
              : () => Navigator.of(context).pop(_source),
          child: Text(adding ? l10n.sourceSheetAdd : l10n.commonSave),
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (raw.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: SelectableText(
                      l10n.sourceImportedAs(raw),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Semantics(
                label: l10n.sourceKind,
                child: SegmentedButton<SourceKind>(
                  showSelectedIcon: false,
                  segments: [
                    for (final (kind, icon, name) in [
                      (
                        SourceKind.work,
                        LucideIcons.bookOpen,
                        l10n.sourceKindWork,
                      ),
                      (
                        SourceKind.website,
                        LucideIcons.globe,
                        l10n.sourceKindWebsite,
                      ),
                      (
                        SourceKind.video,
                        LucideIcons.circlePlay,
                        l10n.sourceKindVideo,
                      ),
                    ])
                      ButtonSegment(
                        value: kind,
                        icon: Icon(icon),
                        label: Text(name, textAlign: TextAlign.center),
                      ),
                  ],
                  selected: {_kind},
                  onSelectionChanged: (kinds) =>
                      setState(() => _kind = kinds.single),
                ),
              ),
            ),
            ...switch (_kind) {
              SourceKind.work => [
                field(
                  _authors,
                  l10n.sourceAuthors,
                  l10n.sourceAuthorsHint,
                  capitalization: TextCapitalization.words,
                  multiline: true,
                ),
                year(),
                field(_title, l10n.sourceTitle, l10n.sourceTitleHint),
                field(
                  _container,
                  l10n.sourceContainer,
                  l10n.sourceContainerHint,
                  helper: l10n.sourceContainerHelper,
                ),
                field(
                  _publisher,
                  l10n.sourcePublisher,
                  l10n.sourcePublisherHint,
                ),
                field(
                  _isbn,
                  l10n.sourceIsbn,
                  l10n.sourceIsbnHint,
                  capitalization: TextCapitalization.none,
                ),
                field(
                  _url,
                  l10n.sourceUrl,
                  l10n.sourceUrlHint,
                  keyboardType: TextInputType.url,
                  capitalization: TextCapitalization.none,
                ),
              ],
              SourceKind.website => [
                link(l10n.sourceUrl),
                field(_title, l10n.sourceTitle, l10n.sourcePageTitleHint),
                field(
                  _container,
                  l10n.sourceWebsiteName,
                  l10n.sourceWebsiteNameHint,
                ),
                field(
                  _authors,
                  l10n.sourceAuthors,
                  l10n.sourceAuthorsHint,
                  capitalization: TextCapitalization.words,
                  multiline: true,
                ),
                year(),
              ],
              SourceKind.video => [
                link(l10n.sourceVideoLink),
                field(_title, l10n.sourceTitle, l10n.sourceVideoTitleHint),
                field(
                  _authors,
                  l10n.sourceChannel,
                  l10n.sourceChannelHint,
                  capitalization: TextCapitalization.words,
                ),
                year(),
              ],
            },
          ],
        ),
      ),
    );
  }
}
