import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/asset/widget/studyset_files.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/save_status.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_host.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/conflict_versions.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/studyset_access.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/card_proposals_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/feedback/widget/feedback_actions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/note/bloc/note_editor_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/widget/tag_chip.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/widget/tag_picker_sheet.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A note in the whole window, over the tabs: one card on the tinted
/// ground holding its title, its tags once it exists, a line, and its text,
/// with the format bar while writing; the app bar says only how saving
/// stands. It saves as the person goes, when the app goes to the
/// background, and when they leave (`NoteEditorBloc`). A note devices
/// changed differently shows the versions to keep first.
class const NoteEditorScreen({super.key}) extends StatefulWidget {
  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState() extends State<NoteEditorScreen> {
  final _title = TextEditingController();
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _title.text = context.read<NoteEditorBloc>().state.content.title;
    // Hidden, the app may be ended without a word: save first.
    _lifecycle = AppLifecycleListener(
      onHide: () => context.read<NoteEditorBloc>().add(
        const NoteEditorEventSaveRequested(),
      ),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<NoteEditorBloc, NoteEditorState>(
      // The content replaced from outside the editors: show it there.
      listenWhen: (before, now) =>
          before.revision != now.revision || before.loaded != now.loaded,
      listener: (context, state) {
        if (_title.text != state.content.title) {
          _title.text = state.content.title;
        }
      },
      builder: (context, state) => TopGradient(
        background: Theme.of(context).colorScheme.surfaceContainerLow,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            systemOverlayStyle: TopGradient.overlayStyle(context),
            actions: [
              SaveStatusLabel(status: state.status),
              // Flashcards an assistant proposes from the note (D56).
              if (state.noteId != null &&
                  !state.content.body.isBlank &&
                  proposesCards(context))
                IconButton(
                  tooltip: l10n.proposalsFromNote,
                  icon: const Icon(LucideIcons.sparkles),
                  onPressed: () => proposeCards(
                    context,
                    studysetId:
                        GoRouterState.of(context)
                            .pathParameters['studysetId'] ??
                        '',
                    text: [
                      state.content.title.trim(),
                      state.content.body.plainText.trim(),
                    ].where((part) => part.isNotEmpty).join('\n\n'),
                  ),
                ),
              if (fromRelease(state.content.published))
                IconButton(
                  tooltip: AppLocalizations.of(context).suggestToAuthor,
                  icon: const Icon(LucideIcons.pencilLine),
                  onPressed: () => suggestToAuthor(
                    context,
                    studysetId:
                        GoRouterState.of(context)
                            .pathParameters['studysetId'] ??
                        '',
                    send: (feedback, body) => feedback.suggestNote(
                      state.content.normalized,
                      body: body,
                      itemId: state.noteId,
                    ),
                  ),
                ),
            ],
          ),
          body: switch (state) {
            NoteEditorState(loaded: false) => const Center(
              child: AppLoadingIndicator(),
            ),
            NoteEditorState(gone: true) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(l10n.notFoundGone, textAlign: TextAlign.center),
              ),
            ),
            _ => _Note(state: state, title: _title),
          },
        ),
      ),
    );
  }
}

/// The note itself: the versions to keep while devices disagree, then one
/// card of the title, the tags, a line and the text. A Viewer reads it,
/// or changes it as a suggestion (Halkyon's ADR 0044, D44).
class const _Note({
  required final NoteEditorState state,
  required final TextEditingController title,
}) extends StatefulWidget {
  @override
  State<_Note> createState() => _NoteState();
}

class _NoteState() extends State<_Note> {
  /// Whether a Viewer is suggesting a change, and the note as they would
  /// have it, which goes nowhere until sent. A note a Viewer writes anew
  /// is a suggestion from the start (Halkyon's ADR 0044, D48).
  late var _suggesting = _isNew && StudysetAccess.viewOnlyNow(context);
  NoteContent? _suggested;

  /// Whether the note is a new one, not written yet.
  bool get _isNew => state.noteId == null;

  /// Shows the editor anew as suggesting starts or stops.
  var _round = 0;

  NoteEditorState get state => widget.state;
  TextEditingController get title => widget.title;

  void _stopSuggesting() {
    // A new note suggested, or not after all, leaves nothing to show.
    if (_isNew) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _suggesting = false;
      _suggested = null;
      title.text = state.content.title;
      _round++;
    });
  }

  Future<void> _sendSuggestion() async {
    final content = _suggested ?? state.content;
    final studysetId =
        GoRouterState.of(context).pathParameters['studysetId'] ?? '';
    if (await suggestInSpace(
      context,
      send: (feedback, body) => feedback.suggestNoteInSpace(
        content.normalized,
        studysetId: studysetId,
        noteId: state.noteId,
        body: body,
      ),
    )) {
      if (mounted) {
        _stopSuggesting();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final conflicted = state.unresolved.isNotEmpty;
    // A Viewer reads it as a conflict leaves it, unchanged (Halkyon's ADR
    // 0044, D35), unless suggesting a change.
    final viewOnly = StudysetAccess.of(context).viewOnly;
    final readOnly = conflicted || (viewOnly && !_suggesting);
    final shown = _suggested ?? state.content;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: readableContentMaxWidth,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (conflicted) _Conflicts(state: state),
              if (viewOnly)
                SuggestBar(
                  suggesting: _suggesting,
                  isNew: _isNew,
                  onStart: () => setState(() {
                    _suggesting = true;
                    _round++;
                  }),
                  onCancel: _stopSuggesting,
                  onSend: () => unawaited(_sendSuggestion()),
                ),
              Expanded(
                child: SectionCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        // In line with the body's text, a page's (the
                        // developer's, 19 Dec 2026).
                        padding:
                            const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 8) +
                            RichContentEditor.pageInset(),
                        child: TextField(
                          maxLength: TextLimits.title,
                          buildCounter: nearLimitCounter,
                          controller: title,
                          readOnly: readOnly,
                          style: theme.textTheme.headlineSmall,
                          decoration: InputDecoration(
                            hintText: l10n.noteTitleHint,
                            border: InputBorder.none,
                          ),
                          textInputAction: TextInputAction.next,
                          onChanged: (text) => _suggesting
                              ? _suggested = (_suggested ?? state.content)
                                    .withField(
                                      NoteField.title,
                                      text,
                                    )
                              : context.read<NoteEditorBloc>().add(
                                  NoteEditorEventTitleChanged(text),
                                ),
                        ),
                      ),
                      if (state.noteId != null) _Tags(state: state),
                      const Divider(height: 1),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                          child: readOnly
                              ? SingleChildScrollView(
                                  padding: RichContentEditor.pageInset(),
                                  child: HalkyonContentView(
                                    content: state.content.body,
                                  ),
                                )
                              // A Viewer suggesting writes as an editor
                              // would, into the suggestion alone, the
                              // files they add their own until it takes
                              // them along (ADR 0071, A43).
                              : suggestionFiles(
                                  context,
                                  viewOnly: StudysetAccess.of(context).viewOnly,
                                  child: StudysetAccess(
                                    shared: StudysetAccess.of(context).shared,
                                    viewOnly: false,
                                    child: HalkyonContentEditor(
                                      // Shown anew whenever the text is
                                      // replaced from outside: the editor
                                      // reads its content once.
                                      key: ValueKey((state.revision, _round)),
                                      initialContent: shown.body,
                                      onChanged: (body) => _suggesting
                                          ? _suggested =
                                                (_suggested ?? state.content)
                                                    .withField(
                                                      NoteField.body,
                                                      body,
                                                    )
                                          : context.read<NoteEditorBloc>().add(
                                              NoteEditorEventBodyChanged(body),
                                            ),
                                      autofocus: state.noteId == null,
                                      formatBar: true,
                                      // A page of its own, as Notion's (the
                                      // developer's, 19 Dec 2026).
                                      page: true,
                                      grammar: GrammarLanguage.recognised,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The note's tags as chips, and a chip to choose them.
class const _Tags({required final NoteEditorState state})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final chosen = [
      for (final tag in state.tagging.all)
        if (state.tagIds.contains(tag.id)) tag,
    ];
    return Padding(
      padding:
          const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8) +
          RichContentEditor.pageInset(),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final tag in chosen) TagChip(tag: tag),
          ActionChip(
            avatar: const Icon(LucideIcons.pencil, size: 16),
            label: Text(chosen.isEmpty ? l10n.noteAddTags : l10n.noteEditTags),
            onPressed: () => showTagPicker(
              context,
              selected: state.tagIds,
              onChanged: (tagIds) => context.read<NoteEditorBloc>().add(
                NoteEditorEventTagsChanged(tagIds),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The fields devices changed differently, each with every version and a
/// way to keep one; writing goes on once every field has one.
class const _Conflicts({required final NoteEditorState state})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: theme.colorScheme.errorContainer,
      child: ConstrainedBox(
        // Long versions scroll here, so the note stays in view below.
        constraints: const BoxConstraints(maxHeight: 360),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(12),
          children: [
            Text(
              l10n.noteConflict,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onErrorContainer,
              ),
            ),
            ConflictVersions<NoteField>(
              versions: {
                for (final field in state.unresolved)
                  field: state.conflicts[field]!,
              },
              nameOf: (field) => switch (field) {
                NoteField.title => l10n.noteFieldTitle,
                NoteField.body => l10n.noteFieldBody,
                NoteField.source => l10n.pdfPageField,
                NoteField.web => l10n.webPassageField,
                NoteField.published => l10n.publishedField,
              },
              show: (version) => switch (version) {
                final RichContent body => HalkyonContentView(content: body),
                (pdfId: _, page: final int page) => Text(
                  l10n.pdfPageShort(page),
                ),
                PublishedRef(:final version) => Text(
                  l10n.publishedVersion(version),
                ),
                (webId: _, address: _, quote: final String quote) => Text(
                  quote,
                ),
                _ => Text('${version ?? ''}'),
              },
              onKept: (field, version) => context.read<NoteEditorBloc>().add(
                NoteEditorEventVersionChosen(field, version),
              ),
              keepLabel: l10n.noteKeepThis,
            ),
          ],
        ),
      ),
    );
  }
}
