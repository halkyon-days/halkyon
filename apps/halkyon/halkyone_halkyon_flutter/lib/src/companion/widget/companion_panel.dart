import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_companion/sent_passage.dart';
import 'package:halkyone_halkyon_core/core/content/web_passage_ref.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/companion/model/web_source_match.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/bloc/card_composer_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/composer/card_draft_editor.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The passages sent from pages, the last one kept for a panel that isn't
/// there yet (no studyset chosen when it came).
class SentClips() extends ChangeNotifier {
  SentPassage? _last;

  /// The passage sent last; null before any.
  SentPassage? get last => _last;

  /// Takes [passage], sent from a page.
  void add(SentPassage passage) {
    _last = passage;
    notifyListeners();
  }
}

/// What the panel writes: a flashcard or a note.
enum _Mode() {
  card,
  note,
}

/// The reading companion's panel (Halkyon's ADR 0047, D3, D6, step 4a):
/// beside the page text was last sent from (its title and address), the web
/// source it goes to (the one suggested, another, or a new one titled after
/// the page) and a flashcard or a note in [studysetId], the text sent going
/// to its question, answer or body; a card or note made is tied to the
/// passage sent to it last.
class const CompanionPanel({
  required final String studysetId,
  required final SentClips clips,
  super.key,
}) extends StatefulWidget {
  @override
  State<CompanionPanel> createState() => _CompanionPanelState();
}

class _CompanionPanelState() extends State<CompanionPanel> {
  late final CardComposerBloc _bloc;
  late final _noteTitle = TextEditingController();
  late final _noteBody = TextEditingController();

  /// The page text was last sent from.
  SentPassage? _page;

  /// The studyset's web sources, read as text comes.
  var _sources = const <PdfSource>[];

  /// The web source chosen for the page; null for a new one.
  String? _sourceId;

  var _mode = _Mode.card;

  /// The flashcard being written, by its draft's id; null before text came
  /// for one, and once it is made.
  String? _draftId;
  var _nextDraft = 0;
  var _saving = false;

  /// The passage the card or note is tied to: the text sent to it last.
  String? _cardQuote;
  String? _noteQuote;

  /// The passages taken already.
  final _taken = <String>{};

  @override
  void initState() {
    super.initState();
    final person = PersonDependencies.of(context);
    _bloc = CardComposerBloc(person.cards, person.tags, widget.studysetId)
      ..add(const CardComposerEventStarted());
    widget.clips.addListener(_onClip);
    // Text sent before the panel was there (no studyset chosen yet).
    if (widget.clips.last != null) {
      unawaited(Future(_onClip));
    }
  }

  @override
  void dispose() {
    widget.clips.removeListener(_onClip);
    unawaited(_bloc.close());
    _noteTitle.dispose();
    _noteBody.dispose();
    super.dispose();
  }

  Future<void> _onClip() async {
    final passage = widget.clips.last;
    if (passage == null || !_taken.add(passage.id) || !mounted) {
      return;
    }
    final newPage = _page?.address != passage.address;
    final sources = await PersonDependencies.of(
      context,
    ).pdfSources.sourcesOf(widget.studysetId);
    if (!mounted) {
      return;
    }
    setState(() {
      _page = passage;
      _sources = [
        for (final source in sources)
          if (!source.content.hasFile) source,
      ];
      if (newPage || !_sources.any((source) => source.id == _sourceId)) {
        _sourceId = suggestedSource(_sources, passage.address)?.id;
      }
      switch (passage.target) {
        case SentTarget.note:
          _mode = _Mode.note;
          _noteBody.text = [
            if (_noteBody.text.trim().isNotEmpty) _noteBody.text.trimRight(),
            passage.text.trim(),
          ].join('\n\n');
          _noteQuote = passage.text;
        case SentTarget.question || SentTarget.answer:
          _mode = _Mode.card;
          final id = _draftId ??= _newDraft();
          _bloc.add(
            CardComposerEventTextAdded(
              id,
              text: passage.text.trim(),
              toAnswer: passage.target == SentTarget.answer,
            ),
          );
          _cardQuote = passage.text;
      }
    });
  }

  String _newDraft() {
    final id = 'web-${_nextDraft++}';
    _bloc.add(CardComposerEventDraftAdded(id));
    return id;
  }

  /// The web source chosen, made first when it is a new one.
  Future<String> _source(SentPassage page) async {
    if (_sourceId case final id?) {
      return id;
    }
    final pdfs = PersonDependencies.of(context).pdfSources;
    final id = await pdfs.add(
      widget.studysetId,
      PdfSourceContent.web(
        title: page.title ?? Uri.parse(page.address).host,
        address: sourceAddressOf(page.address),
      ),
    );
    final sources = await pdfs.sourcesOf(widget.studysetId);
    if (mounted) {
      setState(() {
        _sourceId = id;
        _sources = [
          for (final source in sources)
            if (!source.content.hasFile) source,
        ];
      });
    }
    return id;
  }

  Future<void> _createCard(CardDraft draft) async {
    final page = _page;
    if (page == null) {
      return;
    }
    setState(() => _saving = true);
    final webId = await _source(page);
    // Set as it is saved: the bloc takes the change before it saves.
    _bloc
      ..add(
        CardComposerEventChanged(
          draft.id,
          draft.content.copyWith(
            web: webPassage(
              webId: webId,
              address: page.address,
              quote: _cardQuote ?? '',
            ),
          ),
        ),
      )
      ..add(CardComposerEventLeft(draft.id));
  }

  void _onState(BuildContext context, CardComposerState state) {
    final draft = state.byId(_draftId);
    if (!_saving || draft == null || draft.status != CardDraftStatus.saved) {
      return;
    }
    setState(() {
      _saving = false;
      _draftId = null;
      _cardQuote = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).readerCardCreated)),
    );
  }

  Future<void> _saveNote() async {
    final page = _page;
    if (page == null) {
      return;
    }
    final l10n = AppLocalizations.of(context);
    final notes = PersonDependencies.of(context).notes;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    final webId = await _source(page);
    await notes.create(
      widget.studysetId,
      NoteContent(
        title: _noteTitle.text,
        body: RichContent.plain(_noteBody.text),
        web: webPassage(
          webId: webId,
          address: page.address,
          quote: _noteQuote ?? '',
        ),
      ),
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _saving = false;
      _noteTitle.clear();
      _noteBody.clear();
      _noteQuote = null;
    });
    messenger.showSnackBar(SnackBar(content: Text(l10n.companionNoteSaved)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final page = _page;
    if (page == null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          l10n.companionSendHint,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }
    return BlocProvider.value(
      value: _bloc,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            leading: const Icon(LucideIcons.globe),
            title: Text(
              page.title ?? page.address,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              page.address.replaceFirst(RegExp('^https?://'), ''),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: _SourceChoice(
              sources: _sources,
              chosen: _sourceId,
              onChosen: (id) => setState(() => _sourceId = id),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: SegmentedButton<_Mode>(
              segments: [
                ButtonSegment(
                  value: _Mode.card,
                  label: Text(l10n.companionModeCard),
                ),
                ButtonSegment(
                  value: _Mode.note,
                  label: Text(l10n.companionModeNote),
                ),
              ],
              selected: {_mode},
              onSelectionChanged: (modes) =>
                  setState(() => _mode = modes.single),
            ),
          ),
          Expanded(
            child: switch (_mode) {
              _Mode.card => _card(context),
              _Mode.note => _note(context),
            },
          ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<CardComposerBloc, CardComposerState>(
      listener: _onState,
      builder: (context, state) {
        final draft = state.byId(_draftId);
        if (draft == null) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: FilledButton.tonalIcon(
                icon: const Icon(LucideIcons.plus),
                label: Text(l10n.readerCreateCard),
                onPressed: () => setState(() => _draftId = _newDraft()),
              ),
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: CardDraftEditor(
                key: ValueKey(draft.id),
                draft: draft,
                pins: state.pins,
                tagging: state.tagging,
                mapRegions: state.mapRegions,
                focusFront: false,
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                onDuplicate: () {},
                onDelete: () {
                  _bloc.add(CardComposerEventDiscarded(draft.id));
                  setState(() => _draftId = null);
                },
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FilledButton(
                  onPressed: draft.canSave && !_saving
                      ? () => unawaited(_createCard(draft))
                      : null,
                  child: _saving
                      ? const ButtonLoadingIndicator()
                      : Text(l10n.readerCreate),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _note(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      children: [
        TextField(
          key: const ValueKey('companion-note-title'),
          controller: _noteTitle,
          maxLength: TextLimits.title,
          buildCounter: nearLimitCounter,
          decoration: InputDecoration(
            labelText: l10n.companionNoteTitle,
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          key: const ValueKey('companion-note-body'),
          controller: _noteBody,
          minLines: 6,
          maxLines: 16,
          decoration: InputDecoration(
            labelText: l10n.companionNoteBody,
            border: const OutlineInputBorder(),
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: ListenableBuilder(
            listenable: _noteBody,
            builder: (context, _) => FilledButton(
              onPressed: _noteBody.text.trim().isEmpty || _saving
                  ? null
                  : () => unawaited(_saveNote()),
              child: _saving
                  ? const ButtonLoadingIndicator()
                  : Text(l10n.companionSaveNote),
            ),
          ),
        ),
      ],
    );
  }
}

/// The web source a page goes to: one of the studyset's [sources], or a new
/// one ([chosen] null).
class const _SourceChoice({
  required final List<PdfSource> sources,
  required final String? chosen,
  required final ValueChanged<String?> onChosen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final current = sources.where((source) => source.id == chosen).firstOrNull;
    return MenuAnchor(
      menuChildren: [
        for (final source in sources)
          MenuItemButton(
            leadingIcon: const Icon(LucideIcons.globe),
            onPressed: () => onChosen(source.id),
            child: Text(source.content.title),
          ),
        MenuItemButton(
          leadingIcon: const Icon(LucideIcons.plus),
          onPressed: () => onChosen(null),
          child: Text(l10n.companionNewWebSource),
        ),
      ],
      builder: (context, menu, _) => Tooltip(
        message: l10n.companionWebSource,
        child: OutlinedButton.icon(
          icon: const Icon(LucideIcons.chevronDown),
          iconAlignment: IconAlignment.end,
          onPressed: () => menu.isOpen ? menu.close() : menu.open(),
          label: Text(
            current?.content.title ?? l10n.companionNewWebSource,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}
