import 'dart:async';
import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/file_blocks.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_host.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/card_proposals_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/bloc/card_composer_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/composer/card_draft_editor.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feedback/widget/feedback_actions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/data/pdf_engine.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/model/pdf_chapter.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Where selected text of a PDF goes.
enum PdfClipTarget() {
  /// The question of the card being written.
  question,

  /// Its answer.
  answer,

  /// The note of the page shown.
  note,
}

/// Selected text sent from the pages to the panels; a new [last] each time.
class PdfClips() extends ChangeNotifier {
  ({PdfClipTarget target, String text})? _last;

  /// What was sent last.
  ({PdfClipTarget target, String text})? get last => _last;

  /// Sends [text] to [target].
  void send(PdfClipTarget target, String text) {
    _last = (target: target, text: text);
    notifyListeners();
  }
}

/// [text] as selected in a PDF, its lines joined unless [keepLineBreaks]:
/// a word broken across lines with a hyphen is whole again.
String clippedText(String text, {required bool keepLineBreaks}) =>
    keepLineBreaks
    ? text.trim()
    : text
          .replaceAll(RegExp(r'-\r?\n'), '')
          .replaceAll(RegExp(r'\s*\r?\n\s*'), ' ')
          .trim();

/// The panels beside a PDF's pages: its flashcards, and the note of the page
/// shown. Text sent through [clips] goes where it was sent, the panel
/// showing.
class const PdfReaderPanels({
  required final PdfSource source,

  /// The PDF open, whose pages' text flashcards may be proposed from.
  required final PdfDocumentView document,
  required final PdfReaderController controller,
  required final List<PdfChapter> chapters,
  required final PdfClips clips,
  super.key,
}) extends StatefulWidget {
  @override
  State<PdfReaderPanels> createState() => _PdfReaderPanelsState();
}

class _PdfReaderPanelsState()
    extends State<PdfReaderPanels>
    with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 2, vsync: this);

  @override
  void initState() {
    super.initState();
    widget.clips.addListener(_onClip);
  }

  @override
  void dispose() {
    widget.clips.removeListener(_onClip);
    _tabs.dispose();
    super.dispose();
  }

  void _onClip() {
    if (widget.clips.last case (:final target, text: _)) {
      _tabs.animateTo(target == PdfClipTarget.note ? 1 : 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        TabBar(
          controller: _tabs,
          tabs: [
            Tab(text: l10n.readerTabFlashcards),
            Tab(text: l10n.readerTabNotes),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: [
              _CardsPanel(
                source: widget.source,
                document: widget.document,
                controller: widget.controller,
                chapters: widget.chapters,
                clips: widget.clips,
              ),
              _NotePanel(
                source: widget.source,
                controller: widget.controller,
                clips: widget.clips,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The PDF's flashcards, by page or by chapter; a tap on one shows its page.
/// "Create flashcard" writes one in the composer's own editor, every kind
/// of card with its tags, hints and explanation, tied to the page shown and
/// tagged with its chapter; text sent from the pages goes into the card
/// being written, or a new one.
class const _CardsPanel({
  required final PdfSource source,
  required final PdfDocumentView document,
  required final PdfReaderController controller,
  required final List<PdfChapter> chapters,
  required final PdfClips clips,
}) extends StatefulWidget {
  @override
  State<_CardsPanel> createState() => _CardsPanelState();
}

class _CardsPanelState()
    extends State<_CardsPanel>
    with AutomaticKeepAliveClientMixin {
  /// Whether places are shares of a Markdown file rather than pages.
  bool get _shares => widget.source.content.kind == FileKind.markdown;

  late final CardComposerBloc _bloc;

  /// The card being written, by its draft's id; null while the list shows.
  String? _open;

  /// The card whose saving is awaited, to go on once it is saved, and
  /// whether it is a new one.
  ({String id, bool isNew})? _saving;
  var _nextDraft = 0;
  var _focusFront = false;
  var _keepOpen = false;
  var _byChapter = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final person = PersonDependencies.of(context);
    _bloc = CardComposerBloc(
      person.cards,
      person.tags,
      widget.source.studysetId,
    )..add(const CardComposerEventStarted());
    widget.clips.addListener(_onClip);
  }

  @override
  void dispose() {
    widget.clips.removeListener(_onClip);
    unawaited(_bloc.close());
    super.dispose();
  }

  /// Opens a new card, tied to the page shown and tagged with its chapter
  /// (a chapter whose title is blank names no tag), after the one written
  /// before, whose kind it takes.
  String _add({required bool focus}) {
    final page = widget.controller.page;
    final id = 'pdf-${_nextDraft++}';
    _bloc.add(
      CardComposerEventDraftAdded(
        id,
        after: _open,
        source: (pdfId: widget.source.id, page: page),
        tagNames: [
          if (chapterOf(widget.chapters, page)?.title.trim() case final title?
              when title.isNotEmpty)
            title,
        ],
      ),
    );
    setState(() {
      _open = id;
      _focusFront = focus;
    });
    return id;
  }

  void _onClip() {
    final clip = widget.clips.last;
    if (clip == null || clip.target == PdfClipTarget.note) {
      return;
    }
    final id = _open ?? _add(focus: false);
    _bloc.add(
      CardComposerEventTextAdded(
        id,
        text: clip.text,
        toAnswer: clip.target == PdfClipTarget.answer,
      ),
    );
  }

  /// Back to the list, asking first when that discards something written.
  Future<void> _back(CardDraft draft) async {
    final l10n = AppLocalizations.of(context);
    final nothingToLose = draft.cardId == null
        ? draft.content.isBlank
        : !draft.isDirty;
    if (!nothingToLose &&
        !await confirmDestructiveAction(
          context,
          title: l10n.composerDiscardTitle(1),
          message: l10n.composerDiscardMessage(1),
          confirmLabel: l10n.composerDiscardConfirm,
        )) {
      return;
    }
    _bloc.add(CardComposerEventDiscarded(draft.id));
    if (mounted) {
      setState(() => _open = null);
    }
  }

  void _save(CardDraft draft) {
    setState(() => _saving = (id: draft.id, isNew: draft.cardId == null));
    _bloc.add(CardComposerEventLeft(draft.id));
  }

  /// Once the card awaited is saved: a new one says so, and the next opens
  /// while creation stays open; else the list shows again.
  void _onState(BuildContext context, CardComposerState state) {
    final saving = _saving;
    final draft = state.byId(saving?.id);
    if (saving == null ||
        draft == null ||
        draft.status != CardDraftStatus.saved) {
      return;
    }
    final created = saving.isNew;
    _saving = null;
    if (created) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).readerCardCreated)),
      );
    }
    if (_keepOpen && created) {
      _add(focus: true);
    } else {
      setState(() => _open = null);
    }
  }

  Future<void> _delete(CardDraft draft) async {
    final l10n = AppLocalizations.of(context);
    // A new card with nothing in it has nothing to lose.
    if (!(draft.cardId == null && draft.content.isBlank) &&
        !await confirmDestructiveAction(
          context,
          title: l10n.readerCardDeleteTitle,
          message: l10n.readerCardDeleteMessage,
          confirmLabel: l10n.readerCardDeleteConfirm,
        )) {
      return;
    }
    _bloc.add(CardComposerEventDeleted(draft.id));
    if (mounted && _open == draft.id) {
      setState(() => _open = null);
    }
  }

  void _duplicate(CardDraft draft) {
    final id = 'pdf-${_nextDraft++}';
    _bloc.add(CardComposerEventDuplicated(draft.id, id));
    setState(() {
      _open = id;
      _focusFront = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return BlocProvider.value(
      value: _bloc,
      child: BlocConsumer<CardComposerBloc, CardComposerState>(
        listener: _onState,
        builder: (context, state) => switch (state.byId(_open)) {
          final draft? => _editor(context, state, draft),
          null => _list(context, state),
        },
      ),
    );
  }

  Widget _list(BuildContext context, CardComposerState state) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final sections = <String, List<CardDraft>>{};
    for (final draft
        in [
          for (final draft in state.items)
            if (draft.cardId != null &&
                draft.saved.source?.pdfId == widget.source.id)
              draft,
        ]..sort(
          (a, b) => a.saved.source!.page.compareTo(b.saved.source!.page),
        )) {
      final page = draft.saved.source!.page;
      final heading = _byChapter
          ? chapterOf(widget.chapters, page)?.title ?? l10n.readerFrontMatter
          : _shares
          ? l10n.markdownAt(markdownShareOf(page))
          : l10n.readerPage(page);
      (sections[heading] ??= []).add(draft);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.chapters.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: false,
                  label: Text(_shares ? l10n.readerByPlace : l10n.readerByPage),
                ),
                ButtonSegment(value: true, label: Text(l10n.readerByChapter)),
              ],
              selected: {_byChapter},
              onSelectionChanged: (selected) =>
                  setState(() => _byChapter = selected.single),
            ),
          ),
        Expanded(
          child: sections.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Text(
                        l10n.readerCardsEmpty,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.readerCardsEmptyHint,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView(
                  children: [
                    for (final MapEntry(key: heading, value: drafts)
                        in sections.entries) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: Text(
                          '$heading · ${drafts.length}',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ),
                      for (final draft in drafts)
                        _CardTile(
                          content: draft.saved,
                          onTap: () => widget.controller.goToPage(
                            draft.saved.source!.page,
                          ),
                          onEdit: () => setState(() {
                            _open = draft.id;
                            _focusFront = false;
                          }),
                          onDelete: () => unawaited(_delete(draft)),
                        ),
                    ],
                  ],
                ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                icon: const Icon(LucideIcons.plus),
                label: Text(l10n.readerCreateCard),
                onPressed: () => _add(focus: true),
              ),
              // Flashcards an assistant proposes from the text selected,
              // else the page shown (D56).
              if (proposesCards(context))
                ListenableBuilder(
                  listenable: widget.controller,
                  builder: (context, _) => TextButton.icon(
                    icon: const Icon(LucideIcons.sparkles),
                    label: Text(
                      widget.controller.selectedText.trim().isEmpty
                          ? _shares
                                ? l10n.proposalsFromPart
                                : l10n.proposalsFromPage
                          : l10n.proposalsFromSelection,
                    ),
                    onPressed: () => unawaited(_propose()),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// Has flashcards proposed from the text selected, else the page shown,
  /// tied to that page.
  Future<void> _propose() async {
    final page = widget.controller.page;
    final selected = widget.controller.selectedText.trim();
    final text = selected.isEmpty
        ? await widget.document.pageText(page)
        : selected;
    if (mounted) {
      await proposeCards(
        context,
        studysetId: widget.source.studysetId,
        text: text,
        source: (pdfId: widget.source.id, page: page),
      );
    }
  }

  Widget _editor(
    BuildContext context,
    CardComposerState state,
    CardDraft draft,
  ) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final isNew = draft.cardId == null;
    final page = draft.content.source?.page;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 12, 0),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(LucideIcons.arrowLeft),
                tooltip: l10n.readerBackToCards,
                onPressed: () => unawaited(_back(draft)),
              ),
              Expanded(
                child: CutText(
                  isNew ? l10n.readerCreateCard : l10n.readerEditCard,
                  style: theme.textTheme.titleMedium,
                  maxLines: 1,
                ),
              ),
            ],
          ),
        ),
        if (page != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 12, 0),
            child: ListenableBuilder(
              listenable: widget.controller,
              builder: (context, _) => Row(
                children: [
                  Expanded(
                    child: Text(
                      _shares
                          ? l10n.readerReferencedShare(markdownShareOf(page))
                          : l10n.readerReferencedPage(page),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  if (widget.controller.page != page)
                    TextButton(
                      onPressed: () => _bloc.add(
                        CardComposerEventChanged(
                          draft.id,
                          draft.content.copyWith(
                            source: (
                              pdfId: widget.source.id,
                              page: widget.controller.page,
                            ),
                          ),
                        ),
                      ),
                      child: Text(
                        _shares
                            ? l10n.readerUseCurrentShare(
                                markdownShareOf(widget.controller.page),
                              )
                            : l10n.readerUseCurrentPage(widget.controller.page),
                      ),
                    ),
                ],
              ),
            ),
          ),
        Expanded(
          child: CardDraftEditor(
            key: ValueKey(draft.id),
            draft: draft,
            pins: state.pins,
            tagging: state.tagging,
            mapRegions: state.mapRegions,
            focusFront: _focusFront,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            onDuplicate: () => _duplicate(draft),
            onDelete: () => unawaited(_delete(draft)),
            onSuggest: fromRelease(draft.content.published)
                ? () => suggestToAuthor(
                    context,
                    studysetId: widget.source.studysetId,
                    send: (feedback, body) => feedback.suggestCard(
                      draft.content.normalized,
                      body: body,
                      itemId: draft.cardId,
                    ),
                  )
                : null,
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 12, 8),
          child: Row(
            children: [
              if (isNew)
                Expanded(
                  child: CheckboxListTile(
                    contentPadding: const EdgeInsets.only(left: 4),
                    dense: true,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: _keepOpen,
                    onChanged: (value) =>
                        setState(() => _keepOpen = value ?? false),
                    title: Text(l10n.readerKeepOpen),
                  ),
                )
              else
                const Spacer(),
              const SizedBox(width: 8),
              FilledButton(
                onPressed:
                    draft.canSave && draft.status != CardDraftStatus.saving
                    ? () => _save(draft)
                    : null,
                child: draft.status == CardDraftStatus.saving
                    ? const ButtonLoadingIndicator()
                    : Text(isNew ? l10n.readerCreate : l10n.commonSave),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class const _CardTile({
  required final CardContent content,
  required final VoidCallback onTap,
  required final VoidCallback onEdit,
  required final VoidCallback onDelete,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final error = Theme.of(context).colorScheme.error;
    final front = previewOf(content.front, l10n);
    final answer = content.answerPreview;
    return MenuAnchor(
      menuChildren: [
        MenuItemButton(
          leadingIcon: const Icon(LucideIcons.pencil),
          onPressed: onEdit,
          child: Text(l10n.readerEditCard),
        ),
        MenuItemButton(
          leadingIcon: Icon(LucideIcons.trash2, color: error),
          onPressed: onDelete,
          child: Text(l10n.pdfDelete, style: TextStyle(color: error)),
        ),
      ],
      builder: (context, menu, _) => ListTile(
        dense: true,
        title: CutText(
          front.isEmpty ? l10n.readerUntitledCard : front,
          maxLines: 2,
        ),
        subtitle: answer.isEmpty ? null : CutText(answer, maxLines: 1),
        onTap: onTap,
        onLongPress: menu.open,
        trailing: IconButton(
          icon: const Icon(LucideIcons.ellipsis),
          tooltip: l10n.readerCardOptions,
          onPressed: () => menu.isOpen ? menu.close() : menu.open(),
        ),
      ),
    );
  }
}

/// The chapter [page] is in: the last of [chapters] starting at it or
/// before; null before the first.
PdfChapter? chapterOf(List<PdfChapter> chapters, int page) {
  PdfChapter? found;
  for (final chapter in chapters) {
    if (chapter.page <= page) {
      found = chapter;
    }
  }
  return found;
}

/// Where saving the page's note stands.
enum _NoteStatus() {
  saved,
  editing,
  saving,
  failed,
}

/// The note of the page shown: a note of the studyset tied to the page,
/// made once something is written, saved a second after typing stops, when
/// the page changes and when leaving.
class const _NotePanel({
  required final PdfSource source,
  required final PdfReaderController controller,
  required final PdfClips clips,
}) extends StatefulWidget {
  @override
  State<_NotePanel> createState() => _NotePanelState();
}

class _NotePanelState()
    extends State<_NotePanel>
    with AutomaticKeepAliveClientMixin {
  late var _page = widget.controller.page;
  Note? _note;
  RichContent? _body;
  RichContent? _unsaved;
  var _version = 0;
  var _status = _NoteStatus.saved;
  var _loaded = false;
  Timer? _idle;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onPage);
    widget.clips.addListener(_onClip);
    unawaited(_load());
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onPage);
    widget.clips.removeListener(_onClip);
    _idle?.cancel();
    unawaited(_save());
    super.dispose();
  }

  late final _notes = PersonDependencies.of(context).notes;

  Future<void> _load() async {
    final page = _page;
    final notes = await _notes.notesOf(widget.source.studysetId);
    if (!mounted || page != _page) {
      return;
    }
    final note = notes
        .where(
          (note) =>
              note.content.source?.pdfId == widget.source.id &&
              note.content.source?.page == page,
        )
        .firstOrNull;
    setState(() {
      _note = note;
      _body = note?.content.body ?? RichContent.empty();
      _version++;
      _loaded = true;
      _status = _NoteStatus.saved;
    });
  }

  void _onPage() {
    if (widget.controller.page == _page) {
      return;
    }
    _idle?.cancel();
    unawaited(_save());
    setState(() {
      _page = widget.controller.page;
      _loaded = false;
    });
    unawaited(_load());
  }

  void _onClip() {
    final clip = widget.clips.last;
    if (clip == null || clip.target != PdfClipTarget.note || !_loaded) {
      return;
    }
    final body = (_unsaved ?? _body ?? RichContent.empty()).withParagraphs(
      clip.text,
    );
    setState(() {
      _body = body;
      _unsaved = body;
      _version++;
    });
    unawaited(_save());
  }

  void _changed(RichContent body) {
    _unsaved = body;
    setState(() => _status = _NoteStatus.editing);
    _idle?.cancel();
    _idle = Timer(const Duration(seconds: 1), () => unawaited(_save()));
  }

  Future<void> _save() async {
    final body = _unsaved;
    if (body == null) {
      return;
    }
    _unsaved = null;
    final note = _note;
    final source = (pdfId: widget.source.id, page: _page);
    if (mounted) {
      setState(() => _status = _NoteStatus.saving);
    }
    try {
      if (note == null) {
        if (body.isBlank) {
          return;
        }
        final ids = await _notes.create(
          widget.source.studysetId,
          NoteContent(body: body, source: source),
        );
        _note = Note(
          id: ids.noteId,
          position: '',
          content: NoteContent(body: body, source: source),
          heads: {ids.revisionId},
        );
      } else {
        final revision = await _notes.saveEdit(
          note.id,
          NoteContent(title: note.content.title, body: body, source: source),
          basedOn: note.heads,
        );
        _note = Note(
          id: note.id,
          position: note.position,
          content: NoteContent(
            title: note.content.title,
            body: body,
            source: source,
          ),
          heads: {revision},
        );
      }
      if (mounted) {
        setState(() => _status = _NoteStatus.saved);
      }
    } on Object catch (error) {
      log('Saving a page note failed', name: 'PDFs', error: error);
      if (mounted) {
        setState(() => _status = _NoteStatus.failed);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Text(
                widget.source.content.kind == FileKind.markdown
                    ? l10n.markdownAt(markdownShareOf(_page))
                    : l10n.readerPage(_page),
                style: theme.textTheme.titleSmall,
              ),
              const Spacer(),
              Text(
                switch (_status) {
                  _NoteStatus.saved => l10n.readerNoteSaved,
                  _NoteStatus.editing => l10n.readerNoteEditing,
                  _NoteStatus.saving => l10n.readerNoteSaving,
                  _NoteStatus.failed => l10n.readerNoteFailed,
                },
                style: theme.textTheme.bodySmall?.copyWith(
                  color: _status == _NoteStatus.failed
                      ? theme.colorScheme.error
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: !_loaded
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: HalkyonContentEditor(
                    key: ValueKey((_page, _version)),
                    initialContent: _body ?? RichContent.empty(),
                    onChanged: _changed,
                    formatBar: true,
                    grammar: GrammarLanguage.recognised,
                  ),
                ),
        ),
      ],
    );
  }
}
