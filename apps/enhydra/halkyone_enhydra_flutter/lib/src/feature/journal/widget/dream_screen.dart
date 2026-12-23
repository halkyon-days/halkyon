import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_enhydra_flutter/l10n/app_localizations.dart';
import 'package:halkyone_enhydra_flutter/src/app/enhydra_dependencies.dart';
import 'package:halkyone_enhydra_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/bloc/journal_cubit.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/model/dream.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/model/journal.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/widget/journal_texts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// How many of the labels used before the editor offers.
const _labelsOffered = 8;

/// A dream, over the tabs (ADR 0038, D14): a new one opens to write,
/// the text first and focused, everything else folded below it, as
/// writing on waking should be quick; a kept one ([dreamId]) opens to
/// read, with Edit and Delete (asked first). Leaving a dream written but
/// not saved asks first. Where the device recognises speech, a microphone
/// under the text dictates into it (D15).
class const DreamScreen({
  /// The dream kept under this ID; none for a new one.
  final String? dreamId,

  /// Whether a new dream opens already listening (Today's *Speak it*,
  /// D15), where the device recognises speech.
  final bool speak = false,
  super.key,
}) extends StatefulWidget {
  @override
  State<DreamScreen> createState() => _DreamScreenState();
}

class _DreamScreenState() extends State<DreamScreen> {
  final _text = TextEditingController();
  final _title = TextEditingController();
  final _label = TextEditingController();
  late bool _editing = widget.dreamId == null;
  late DateTime _night = defaultNight(clock.now());
  var _marks = <DreamMark>{};
  int? _clarity;
  WakingMood? _mood;
  var _labels = <String>[];

  /// What the editor started from, to tell whether anything changed.
  Dream? _started;

  /// What is said, written into the text where the cursor stands (D15).
  Dictation get _dictation => _dictationMade ??= Dictation(
    PersonScope.of<EnhydraPerson>(context).speech,
    _text,
  );
  Dictation? _dictationMade;

  @override
  void initState() {
    super.initState();
    _text.addListener(_changed);
    _title.addListener(_changed);
    if (_editing) {
      _started = _draft();
    }
    if (widget.speak) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _dictation.supported) {
          unawaited(_dictate());
        }
      });
    }
  }

  @override
  void dispose() {
    _dictationMade?.dispose();
    _text.dispose();
    _title.dispose();
    _label.dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  /// Listens in the app's language (the device's own where it has none of
  /// it), saying so where the device can't.
  Future<void> _dictate() async {
    final l10n = AppLocalizations.of(context);
    final words = HalkyonAppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final problem = switch (await _dictation.start(
      language: Localizations.localeOf(context).toLanguageTag(),
      // Shown by the voice input app, where it shows a prompt (D18).
      prompt: l10n.dreamTextHint,
    )) {
      // Listening in line, or the voice input app has listened.
      SpeechStart.listening || SpeechStart.finished => null,
      // A phone without Google's services has no recogniser to listen with.
      SpeechStart.noRecognizer => words.speechNoRecognizer,
      SpeechStart.unavailable => l10n.dreamSpeechUnavailable,
    };
    if (problem != null) {
      messenger.showSnackBar(SnackBar(content: Text(problem)));
    }
  }

  /// The dream as the editor holds it, written at [writtenAt] (the first
  /// writing's, for one kept).
  Dream _draft({DateTime? writtenAt}) => Dream(
    night: _night,
    title: _title.text.trim(),
    text: _text.text.trim(),
    marks: _marks,
    clarity: _clarity,
    mood: _mood,
    labels: withLabel(_labels, _label.text),
    writtenAt: writtenAt ?? _started?.writtenAt ?? DateTime.utc(0),
  );

  bool get _unsaved => _editing && _draft() != _started;

  /// Starts editing [dream].
  void _edit(Dream dream) => setState(() {
    _night = dream.night;
    _title.text = dream.title;
    _text.text = dream.text;
    _marks = {...dream.marks};
    _clarity = dream.clarity;
    _mood = dream.mood;
    _labels = [...dream.labels];
    _label.clear();
    _started = dream;
    _editing = true;
  });

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final journal = context.read<JournalCubit>();
    // What was heard stays; nothing more is written into what is saved.
    await _dictationMade?.stop();
    try {
      if (widget.dreamId case final id?) {
        await journal.update(id, _draft());
        if (mounted) {
          setState(() => _editing = false);
        }
      } else {
        await journal.add(_draft(writtenAt: clock.now().toUtc()));
        // Popped as asked, past the question about leaving unsaved.
        if (mounted) {
          context.pop();
        }
      }
    } on KeysMissing {
      messenger.showSnackBar(SnackBar(content: Text(l10n.keysMissing)));
    }
  }

  Future<void> _delete(String id) async {
    final l10n = AppLocalizations.of(context);
    final journal = context.read<JournalCubit>();
    if (await confirmDestructiveAction(
      context,
      title: l10n.dreamDeleteTitle,
      message: l10n.dreamDeleteMessage,
      confirmLabel: l10n.dreamDelete,
    )) {
      await journal.delete(id);
      if (mounted) {
        context.pop();
      }
    }
  }

  /// Leaving with a dream not saved asks first.
  Future<void> _leave() async {
    final l10n = AppLocalizations.of(context);
    if (await confirmDestructiveAction(
          context,
          title: l10n.dreamDiscardTitle,
          message: l10n.dreamDiscardMessage,
          confirmLabel: l10n.dreamDiscard,
        ) &&
        mounted) {
      if (widget.dreamId != null) {
        setState(() => _editing = false);
      } else {
        context.pop();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final journal = context.watch<JournalCubit>().state;
    final kept = switch (widget.dreamId) {
      final id? => journal.dreamOf(id),
      null => null,
    };
    final id = widget.dreamId;
    return PopScope(
      canPop: !_unsaved,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          unawaited(_leave());
        }
      },
      child: TopGradient(
        background: theme.colorScheme.surface,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            systemOverlayStyle: TopGradient.overlayStyle(context),
            title: Text(
              id == null
                  ? l10n.dreamNew
                  : nightText(context, _shownNight(kept)),
            ),
            actions: [
              if (_editing)
                TextButton(
                  onPressed: _text.text.trim().isEmpty ? null : _save,
                  child: Text(l10n.dreamSave),
                )
              else if (kept != null && id != null) ...[
                IconButton(
                  tooltip: l10n.dreamEdit,
                  icon: const Icon(LucideIcons.pencil),
                  onPressed: () => _edit(kept),
                ),
                IconButton(
                  tooltip: l10n.dreamDelete,
                  icon: const Icon(LucideIcons.trash2),
                  onPressed: () => _delete(id),
                ),
              ],
              const SizedBox(width: 4),
            ],
          ),
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: readableContentMaxWidth,
              ),
              child: _editing
                  ? _editor(context, journal)
                  : switch (kept) {
                      final dream? => _DreamReading(dream),
                      // Not read yet, or gone (deleted on another device).
                      null => const SizedBox.shrink(),
                    },
            ),
          ),
        ),
      ),
    );
  }

  DateTime _shownNight(Dream? kept) =>
      _editing ? _night : kept?.night ?? _night;

  Widget _editor(BuildContext context, JournalState journal) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final offered = [
      for (final label in labelsUsed([
        for (final stored in journal.dreams) stored.dream,
      ]))
        if (!_labels.any((own) => own.toLowerCase() == label.toLowerCase()))
          label,
    ].take(_labelsOffered);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        TextField(
          controller: _text,
          autofocus: widget.dreamId == null,
          minLines: 6,
          maxLines: null,
          maxLength: TextLimits.passage,
          buildCounter: nearLimitCounter,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: l10n.dreamTextHint,
            border: const OutlineInputBorder(),
          ),
        ),
        // Where the device recognises speech alone, as Learn's field.
        if (_dictation.supported) _DictationRow(_dictation, onStart: _dictate),
        const SizedBox(height: 8),
        // Folded for a new dream: the text is what matters on waking.
        ExpansionTile(
          initiallyExpanded: widget.dreamId != null,
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.only(bottom: 8),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          title: Text(l10n.dreamMore),
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(LucideIcons.moon),
              title: Text(l10n.dreamNightLabel),
              subtitle: Text(nightText(context, _night)),
              onTap: _pickNight,
            ),
            TextField(
              controller: _title,
              maxLength: TextLimits.title,
              buildCounter: nearLimitCounter,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.dreamTitleLabel,
                border: const OutlineInputBorder(),
              ),
            ),
            _Heading(l10n.dreamMarksLabel),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final mark in DreamMark.values)
                  FilterChip(
                    showCheckmark: false,
                    avatar: Icon(markIcon(mark)),
                    label: Text(markText(l10n, mark)),
                    selected: _marks.contains(mark),
                    onSelected: (on) => setState(
                      () => _marks = on
                          ? {..._marks, mark}
                          : ({..._marks}..remove(mark)),
                    ),
                  ),
              ],
            ),
            _Heading(l10n.dreamClarityLabel),
            Text(
              l10n.dreamClarityHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (var clarity = 1; clarity <= maxClarity; clarity++)
                  ChoiceChip(
                    label: Text('$clarity'),
                    selected: _clarity == clarity,
                    // Chosen again, it lets go.
                    onSelected: (_) => setState(
                      () => _clarity = _clarity == clarity ? null : clarity,
                    ),
                  ),
              ],
            ),
            _Heading(l10n.dreamMoodLabel),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final mood in WakingMood.values)
                  ChoiceChip(
                    label: Text(moodText(l10n, mood)),
                    selected: _mood == mood,
                    onSelected: (_) =>
                        setState(() => _mood = _mood == mood ? null : mood),
                  ),
              ],
            ),
            _Heading(l10n.dreamLabelsLabel),
            if (_labels.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final label in _labels)
                      InputChip(
                        label: Text(label),
                        onDeleted: () => setState(
                          () => _labels = [
                            for (final own in _labels)
                              if (own != label) own,
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            TextField(
              controller: _label,
              maxLength: TextLimits.name,
              buildCounter: nearLimitCounter,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                hintText: l10n.dreamLabelsHint,
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  tooltip: l10n.dreamLabelAdd,
                  icon: const Icon(LucideIcons.plus),
                  onPressed: _addLabel,
                ),
              ),
              onSubmitted: (_) => _addLabel(),
            ),
            if (offered.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final label in offered)
                    ActionChip(
                      avatar: const Icon(LucideIcons.tag),
                      label: Text(label),
                      onPressed: () =>
                          setState(() => _labels = withLabel(_labels, label)),
                    ),
                ],
              ),
          ],
        ),
      ],
    );
  }

  void _addLabel() => setState(() {
    _labels = withLabel(_labels, _label.text);
    _label.clear();
  });

  Future<void> _pickNight() async {
    final today = defaultNight(clock.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(_night.year, _night.month, _night.day),
      firstDate: DateTime(1900),
      lastDate: DateTime(today.year, today.month, today.day),
    );
    if (picked != null && mounted) {
      setState(
        () => _night = DateTime.utc(picked.year, picked.month, picked.day),
      );
    }
  }
}

/// A kept dream, to read.
class const _DreamReading(final Dream dream) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final details = [
      if (dream.clarity case final clarity?) l10n.dreamClarityValue(clarity),
      if (dream.mood case final mood?) moodText(l10n, mood),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        if (dream.title.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(dream.title, style: theme.textTheme.headlineSmall),
          ),
        if (dream.marks.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final mark in DreamMark.values)
                  if (dream.has(mark))
                    Chip(
                      avatar: Icon(markIcon(mark)),
                      label: Text(markText(l10n, mark)),
                    ),
              ],
            ),
          ),
        if (details.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              details.join(' · '),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        SelectableText(dream.text, style: theme.textTheme.bodyLarge),
        if (dream.labels.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final label in dream.labels)
                  Chip(
                    avatar: const Icon(LucideIcons.tag),
                    label: Text(label),
                  ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Text(
            l10n.dreamWritten(
              DateFormat.yMMMd(
                locale,
              ).add_Hm().format(dream.writtenAt.toLocal()),
            ),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

/// The microphone under a dream's text (D15): tapped, it listens, and says
/// so with the words heard so far; tapped again, it stops. A pause doesn't
/// stop it: [Dictation] listens again while it is on.
class const _DictationRow(
  final Dictation dictation, {
  required final VoidCallback onStart,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: dictation,
      builder: (context, _) {
        final listening = dictation.listening;
        return Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(
            children: [
              if (listening)
                IconButton.filled(
                  style: filledIconButtonStyle(context),
                  tooltip: l10n.dreamStopDictating,
                  icon: const Icon(LucideIcons.square),
                  onPressed: () => unawaited(dictation.stop()),
                )
              else
                IconButton.filledTonal(
                  tooltip: l10n.dreamDictate,
                  icon: const Icon(LucideIcons.mic),
                  onPressed: onStart,
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  listening
                      ? [
                          l10n.dreamListening,
                          if (dictation.heard.isNotEmpty) dictation.heard,
                        ].join(' ')
                      : l10n.dreamDictate,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: listening
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                    fontStyle: listening ? FontStyle.italic : null,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A part of the editor's heading.
class const _Heading(final String text) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Text(text, style: Theme.of(context).textTheme.titleSmall),
  );
}
