import 'dart:async';

import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/asset/widget/stored_file_image.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/bloc/device_settings_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/bloc/assistant_pane_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/bloc/composer_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/bloc/conversation_dock_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_conversation.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/assistant_topic.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/model/search_engine.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/answerers.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/asking.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/assistant_pane.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/assistant_words.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/composer.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/conversation_history.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/conversation_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/model/person_settings.dart';
import 'package:halkyone_llm/halkyone_llm.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Whether the field shows on this device: the person turned on searching
/// the web from the app here (Settings › Web search), or the instance
/// offers them an assistant (ADR 0021).
bool assistantOn(BuildContext context) {
  final web = context.select<DeviceSettingsBloc, bool>(
    (bloc) => bloc.state.assistant,
  );
  final assistants = context.select<AssistantsCubit, bool>(
    (cubit) => assistantChoicesOf(cubit.state).isNotEmpty,
  );
  return web || assistants;
}

/// Whether the field is unfolded from its button (D69): the screen
/// hosting it then keeps its size as the keyboard comes, the field lifting
/// itself above it ([AssistantButton]), and keeps it in view while its
/// content scrolls.
bool composerOpen(BuildContext context) {
  final open = context.select<ComposerCubit, bool>(
    (composer) => composer.state.open,
  );
  return open && assistantOn(context);
}

/// Who may answer the field's questions here: the web search where it is
/// on, then the assistants offered.
List<Answerer> answerersOf(BuildContext context) {
  final web = context.select<DeviceSettingsBloc, bool>(
    (bloc) => bloc.state.assistant,
  );
  final assistants = context.watch<AssistantsCubit>().state;
  return [
    if (web) const WebAnswerer(),
    for (final choice in assistantChoicesOf(assistants))
      AssistantAnswerer(choice),
  ];
}

IconData _iconOf(Answerer answerer) => switch (answerer) {
  WebAnswerer() => LucideIcons.globe,
  AssistantAnswerer(choice: PersonalAssistant()) => LucideIcons.keyRound,
  AssistantAnswerer() => LucideIcons.sparkles,
};

/// Searches the web for [question] with the parts [chosen] of what it is
/// about, with the device's chosen engine. Says so if nothing could open
/// it.
Future<void> sendQuestion(
  BuildContext context, {
  required String question,
  required List<AssistantPart> chosen,
}) async {
  final settings = context.read<DeviceSettingsBloc>().state;
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final opened = await Dependencies.of(context).webSearch.search(
    searchQuery(question, chosen),
    engine: SearchEngine.byName(settings.searchEngine),
    customUrl: settings.customSearchUrl,
  );
  if (!opened) {
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.assistantSearchFailed)),
    );
  }
}

/// The ring around the search's field and button: cyan through blue to
/// violet, palette colours, so it reads as one thing wherever it shows.
const assistantRing = LinearGradient(
  colors: [Color(0xFF179FD9), Color(0xFF415DF0), Color(0xFF8080FF)],
);

/// How thick [assistantRing] is.
const assistantRingWidth = 2.0;

/// A field to ask about [topic], in [assistantRing], laid out as Claude's apps lay
/// theirs (decided 2026-11-02, ADR 0021, D67; its row D69): the files
/// attached; the question; and below it, × and + at the start (+ attaching
/// files and leading to what goes along: how far an assistant may look,
/// D49 and D50, and the parts of the topic chosen, none at first, so only
/// what matters goes, decided 2026-10-10), who answers centred (the web
/// search, or an assistant the instance offers, ADR 0021, by its model's
/// name in its provider's colour, with how much it thinks, D63), and the
/// conversations kept (D48) and the microphone dictating at the end, until
/// something could be sent, then the button sending. Empty again once sent.
///
/// With [onClose], a close button leads its last row, as where the field
/// unfolded from a button.
class const AssistantField({
  /// What questions here are about.
  required final AssistantTopic topic,

  /// Whether the field takes the keyboard at once.
  final bool autofocus = false,

  /// Folds the field away; none where it stays.
  final VoidCallback? onClose,

  /// Called once a question was sent.
  final VoidCallback? onAsked,
  super.key,
}) extends StatefulWidget {
  @override
  State<AssistantField> createState() => _AssistantFieldState();
}

class _AssistantFieldState() extends State<AssistantField> {
  /// The question, the parts chosen and the files attached, one draft for
  /// every screen (D69).
  late final ComposerCubit _composer = context.read<ComposerCubit>();

  late final TextEditingController _question;

  /// The text this field last wrote into the draft.
  late String _written;

  @override
  void initState() {
    super.initState();
    _written = _composer.state.text;
    _question = TextEditingController(text: _written)
      ..addListener(() {
        // Only what is written goes into the draft: a field losing the
        // focus moves its cursor, not its text.
        if (_question.text != _written) {
          _written = _question.text;
          _composer.write(_written);
        }
      });
  }

  /// The parts chosen to go along.
  Set<AssistantPart> get _chosen => _composer.state.chosen;

  /// The files attached, in the order attached (D67).
  List<AssistantPart> get _attached => _composer.state.attached;

  /// How far an assistant may look: only what is chosen until the person
  /// widens it (D50), and private studysets only where switched on (D8).
  var _reach = AssistantReach.ticked;
  var _includePrivate = false;

  /// Whether the topic's studyset sits inside another, so that its tree
  /// reaches further than it; null until read.
  bool? _nested;
  var _nestedRead = false;

  /// Whether the person has a private studyset this device can open, so
  /// that the scope offers to include private ones (decided 2026-11-01);
  /// false until read.
  var _hasPrivate = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_nestedRead) {
      _nestedRead = true;
      unawaited(_readStudysets(PersonDependencies.of(context).studysets));
    }
  }

  /// Reads, from the studysets the repository keeps, whether any is
  /// private, and for a topic's studyset whether it is nested.
  Future<void> _readStudysets(StudysetRepository studysets) async {
    final id = widget.topic.studysetId;
    final all = await studysets.all();
    final hasPrivate = all.any(
      (studyset) => studyset.isPrivate && !studyset.isLocked,
    );
    final nested =
        id != null &&
        all.where((studyset) => studyset.id == id).firstOrNull?.parentId !=
            null;
    if (mounted) {
      setState(() {
        _hasPrivate = hasPrivate;
        _nested = id == null ? null : nested;
      });
    }
  }

  @override
  void dispose() {
    _question.dispose();
    super.dispose();
  }

  /// The parts [answerer] can take, in the topic's order: a web search
  /// only those a search takes, an assistant all of them, the card's
  /// images only where it reads images (D12).
  List<AssistantPart> _offered(Answerer? answerer) => [
    for (final part in widget.topic.parts)
      if (switch (answerer) {
        AssistantAnswerer(:final choice) =>
          part.kind != AssistantPartKind.image || choice.images,
        _ => part.searchable,
      })
        part,
  ];

  /// The files attached that [answerer] takes: none for a web search, an
  /// image only for an assistant that reads images.
  List<AssistantPart> _attachedFor(Answerer answerer) => switch (answerer) {
    AssistantAnswerer(:final choice) => [
      for (final file in _attached)
        if (file.image == null || choice.images) file,
    ],
    _ => const [],
  };

  /// How far an assistant's scope may reach here, as the sheet offers.
  List<AssistantReach> get _reaches => [
    AssistantReach.ticked,
    if (widget.topic.studysetId != null) AssistantReach.studyset,
    if (widget.topic.studysetId != null && _nested == true) AssistantReach.tree,
    AssistantReach.library,
  ];

  void _clear() {
    _question.clear();
    _composer.sent();
    setState(() {
      _reach = AssistantReach.ticked;
      _includePrivate = false;
    });
  }

  /// Asks [answerer] the question written, with the parts chosen and the
  /// files attached.
  Future<void> _send(Answerer answerer) async {
    final chosen = [
      for (final part in _offered(answerer))
        if (_chosen.contains(part)) part,
    ];
    final question = _question.text;
    final attached = _attachedFor(answerer);
    if (question.trim().isEmpty && chosen.isEmpty && attached.isEmpty) {
      return;
    }
    lowerKeyboardAfterSending();
    switch (answerer) {
      case WebAnswerer():
        context.read<DeviceSettingsBloc>().add(
          DeviceSettingsEventAskedWith(answerer.key),
        );
        _clear();
        await sendQuestion(context, question: question, chosen: chosen);
      case AssistantAnswerer(:final choice):
        // Agreed to once, before the first question (D40), and a private
        // studyset's content only once agreed to go (D9, D17); otherwise
        // the question stays in the field.
        if (!await askAssistant(
              context,
              choice: choice,
              scope: AssistantScope(
                reach: _reach,
                studysetId: widget.topic.studysetId,
                includePrivate:
                    _reach != AssistantReach.ticked && _includePrivate,
                partsFrom: widget.topic.partsFrom(chosen),
              ),
              question: question,
              chosen: [...chosen, ...attached],
              effort: effortFor(
                choice,
                context.read<DeviceSettingsBloc>().state.askEfforts,
              ),
            ) ||
            !mounted) {
          return;
        }
        _clear();
    }
    widget.onAsked?.call();
  }

  /// Opens the sheet choosing what goes along with [answerer]'s question.
  Future<void> _openContext(Answerer answerer) => showAdaptiveSheet<void>(
    context,
    builder: (sheet) => _ContextSheet(
      reaches: answerer is AssistantAnswerer ? _reaches : const [],
      reach: _reach,
      offersPrivate: _hasPrivate,
      includePrivate: _includePrivate,
      parts: _offered(answerer),
      chosen: _chosen,
      onReach: (reach) => setState(() => _reach = reach),
      onIncludePrivate: (on) => setState(() => _includePrivate = on),
      onToggle: _composer.toggle,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    // What is chosen and attached, as the draft holds it.
    context.select<ComposerCubit, (Set<AssistantPart>, List<AssistantPart>)>(
      (composer) => (composer.state.chosen, composer.state.attached),
    );
    final answerers = answerersOf(context);
    final answerer = currentAnswerer(
      answerers,
      askWith: context.select<DeviceSettingsBloc, String?>(
        (bloc) => bloc.state.askWith,
      ),
    );
    if (answerer == null) {
      return const SizedBox.shrink();
    }
    final asksAssistant = answerer is AssistantAnswerer;
    final askEfforts = context
        .select<DeviceSettingsBloc, Map<String, LlmEffort>>(
          (bloc) => bloc.state.askEfforts,
        );
    final offered = _offered(answerer);
    final attached = _attachedFor(answerer);
    final chosen = offered.where(_chosen.contains).length;
    const shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(24)),
    );
    const gap = SizedBox(width: 6);
    // How far it looks and what goes along, as Claude's sheet has
    // Permission (the developer's review of 3 Nov 2026), behind + alone
    // since 4 Nov (D69), the web search's too.
    final goesAlong = [
      if (asksAssistant)
        scopeText(
          l10n,
          AssistantScope(reach: _reach, includePrivate: _includePrivate),
        ),
      if (chosen > 0) l10n.assistantContextChosen(chosen),
    ];
    final contextRow = (
      icon: LucideIcons.scanSearch,
      title: l10n.assistantContext,
      value: goesAlong.isEmpty ? null : goesAlong.join(' · '),
      onTap: () => unawaited(_openContext(answerer)),
    );
    // [x, +] at the start, who answers in the middle, [history, mic or
    // send] at the end (D69), each group where it is whatever the name in
    // the middle (the developer's review of 3 Nov 2026: they shifted as it
    // changed).
    final start = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.onClose case final close?) ...[
          IconButton(
            tooltip: l10n.assistantClose,
            style: boxedButtonStyle(context),
            icon: const Icon(LucideIcons.x, size: 20),
            onPressed: close,
          ),
          gap,
        ],
        switch (answerer) {
          AssistantAnswerer(:final choice) => AttachButton(
            images: choice.images,
            assistant: choice.name,
            onAttached: _composer.attach,
            rows: [contextRow],
          ),
          // A search takes no files, only the parts chosen.
          WebAnswerer() when offered.isNotEmpty => AttachButton(
            files: false,
            images: false,
            assistant: l10n.assistantWebSearch,
            onAttached: (_) {},
            rows: [contextRow],
          ),
          WebAnswerer() => const SizedBox.shrink(),
        },
      ],
    );
    final end = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (answerers.any((each) => each is AssistantAnswerer)) ...[
          IconButton(
            tooltip: l10n.assistantHistory,
            style: boxedButtonStyle(context),
            icon: const Icon(LucideIcons.history, size: 20),
            onPressed: () => unawaited(
              showConversationHistory(
                context,
                studysetId: widget.topic.studysetId,
              ),
            ),
          ),
          gap,
        ],
        SpeakOrSend(
          controller: _question,
          canSend: () =>
              _question.text.trim().isNotEmpty ||
              offered.any(_chosen.contains) ||
              attached.isNotEmpty,
          onSend: () => unawaited(_send(answerer)),
          sendTooltip: asksAssistant
              ? l10n.assistantSendAsk
              : l10n.assistantSendWeb,
          sendIcon: asksAssistant ? LucideIcons.arrowUp : LucideIcons.search,
        ),
      ],
    );
    final controls = LayoutBuilder(
      builder: (context, constraints) {
        // Room for two buttons on either side (each taking a tap target of
        // 48), so the middle stays centred.
        const side = 2 * 48.0 + 6;
        return Row(
          children: [
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: start,
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: (constraints.maxWidth - 2 * side).clamp(
                  0,
                  double.infinity,
                ),
              ),
              child: _Picker(
                answerers: answerers,
                current: answerer,
                effort: switch (answerer) {
                  AssistantAnswerer(:final choice)
                      when choice.efforts.isNotEmpty && choice.effort != null =>
                    (
                      efforts: choice.efforts,
                      standard: choice.effort!,
                      chosen: effortFor(choice, askEfforts),
                    ),
                  _ => null,
                },
                // Kept at once, so the sidebar's field, the rail's button
                // and every other field name it too (the developer's
                // review, 17 Nov 2026); nothing is sent, and one not agreed
                // to asks for agreement once a question goes.
                onPicked: (picked) => context.read<DeviceSettingsBloc>().add(
                  DeviceSettingsEventAskedWith(picked.key),
                ),
                onEffort: (effort) => context.read<DeviceSettingsBloc>().add(
                  DeviceSettingsEventEffortChosen(answerer.key, effort),
                ),
              ),
            ),
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: end,
              ),
            ),
          ],
        );
      },
    );
    return DecoratedBox(
      decoration: const ShapeDecoration(shape: shape, gradient: assistantRing),
      child: Padding(
        padding: const EdgeInsets.all(assistantRingWidth),
        child: Material(
          shape: shape,
          color: theme.colorScheme.surfaceContainerHigh,
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 4, 6, 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (attached.isNotEmpty)
                  AttachedFiles(
                    files: attached,
                    onRemove: _composer.detach,
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 8, 0),
                  child: SendKeys(
                    controller: _question,
                    onSend: () => unawaited(_send(answerer)),
                    child: TextField(
                      maxLength: TextLimits.message,
                      buildCounter: nearLimitCounter,
                      controller: _question,
                      autofocus: widget.autofocus,
                      minLines: 1,
                      maxLines: 6,
                      textInputAction: writesOnDesktop
                          ? TextInputAction.newline
                          : asksAssistant
                          ? TextInputAction.send
                          : TextInputAction.search,
                      textCapitalization: TextCapitalization.sentences,
                      onSubmitted: (_) => unawaited(_send(answerer)),
                      decoration: InputDecoration(
                        hintText: switch (answerer) {
                          WebAnswerer() => l10n.assistantHintWeb,
                          AssistantAnswerer(:final choice) =>
                            l10n.assistantHintAsk(choice.name),
                        },
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        isDense: true,
                      ),
                    ),
                  ),
                ),
                controls,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The sheet choosing what goes along (D67): how far an assistant may
/// look among the [reaches] offered here (none for a web search, D49),
/// with the switch for private studysets where there are some (D8), which
/// only a wider reach than what is chosen has; then the [parts] to send
/// along, as chips. Each change is told as it is made, as a sheet swiped
/// away has no result.
class const _ContextSheet({
  required final List<AssistantReach> reaches,
  required final AssistantReach reach,
  required final bool offersPrivate,
  required final bool includePrivate,
  required final List<AssistantPart> parts,
  required final Set<AssistantPart> chosen,
  required final ValueChanged<AssistantReach> onReach,
  required final ValueChanged<bool> onIncludePrivate,
  required final ValueChanged<AssistantPart> onToggle,
}) extends StatefulWidget {
  @override
  State<_ContextSheet> createState() => _ContextSheetState();
}

class _ContextSheetState() extends State<_ContextSheet> {
  late var _reach = widget.reach;
  late var _includePrivate = widget.includePrivate;
  late final _chosen = {...widget.chosen};

  void _setPrivate(bool on) {
    setState(() => _includePrivate = on);
    widget.onIncludePrivate(on);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final heading = theme.textTheme.titleSmall;
    return SheetScaffold(
      title: l10n.assistantContext,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Rows in rounded groups, as Claude's Permission, rather than
          // radio buttons and chips (the developer's review of 3 Nov 2026).
          if (widget.reaches.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
              child: Text(l10n.assistantContextReach, style: heading),
            ),
            RoundedGroup(
              children: [
                for (final each in widget.reaches)
                  RoundedRow(
                    icon: switch (each) {
                      AssistantReach.ticked => LucideIcons.listChecks,
                      AssistantReach.studyset => LucideIcons.bookOpen,
                      AssistantReach.tree => LucideIcons.folderTree,
                      AssistantReach.library => LucideIcons.libraryBig,
                    },
                    title: reachLongText(l10n, each),
                    trailing: _Check(on: each == _reach),
                    onTap: () {
                      setState(() => _reach = each);
                      widget.onReach(each);
                    },
                  ),
                if (widget.offersPrivate)
                  RoundedRow(
                    icon: LucideIcons.lock,
                    title: l10n.assistantScopePrivate,
                    trailing: Switch(
                      value: _includePrivate && _reach != AssistantReach.ticked,
                      onChanged: _reach == AssistantReach.ticked
                          ? null
                          : _setPrivate,
                    ),
                    onTap: _reach == AssistantReach.ticked
                        ? null
                        : () => _setPrivate(!_includePrivate),
                  ),
              ],
            ),
          ],
          if (widget.parts.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
              child: Text(l10n.assistantContextParts, style: heading),
            ),
            RoundedGroup(
              children: [
                for (final part in widget.parts)
                  Tooltip(
                    // An image's text is its asset row's id.
                    message: part.kind == AssistantPartKind.image
                        ? partText(l10n, part)
                        : part.sent,
                    waitDuration: const Duration(milliseconds: 400),
                    child: RoundedRow(
                      icon: LucideIcons.textQuote,
                      leading: part.kind == AssistantPartKind.image
                          ? SizedBox.square(
                              dimension: 40,
                              child: _Thumbnail(assetId: part.text),
                            )
                          : null,
                      title: partText(l10n, part),
                      trailing: _Check(on: _chosen.contains(part)),
                      onTap: () {
                        setState(
                          () => _chosen.contains(part)
                              ? _chosen.remove(part)
                              : _chosen.add(part),
                        );
                        widget.onToggle(part);
                      },
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
        ],
      ),
      footer: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.assistantContextDone),
        ),
      ),
    );
  }
}

/// How much an assistant thinks: the efforts its operator allows, its
/// own (`standard`), and the one this device asks it at (`chosen`, null
/// for its own; D63).
/// How tall a menu item is in [theme]: Material 3's 48 dp, less on the
/// desktop's denser layout.
double _menuItemHeight(ThemeData theme) =>
    48 + theme.visualDensity.baseSizeAdjustment.dy;

typedef _Efforts = ({
  List<LlmEffort> efforts,
  LlmEffort standard,
  LlmEffort? chosen,
});

/// Who answers, as a chip below the field (D67): its sign and its model's
/// name, outlined in its provider's colour (D60), which names the provider
/// so the model's name goes without it (D69: 'Haiku 4.5'); and a menu of
/// [answerers] under their providers, by their full names, where there is
/// more than one, ending with how much it thinks where its [effort] can be
/// chosen (D63); the chip alone where there is nothing to choose.
class const _Picker({
  required final List<Answerer> answerers,
  required final Answerer current,
  required final _Efforts? effort,
  required final ValueChanged<Answerer> onPicked,
  required final ValueChanged<LlmEffort> onEffort,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final words = HalkyonAppLocalizations.of(context);
    final theme = Theme.of(context);
    final (name, outline) = switch (current) {
      WebAnswerer() => (
        l10n.assistantWebSearch,
        theme.colorScheme.outlineVariant,
      ),
      AssistantAnswerer(:final choice) => (
        AssistantProvider.of(choice.host).modelName(choice.name),
        providerColorIn(context, AssistantProvider.of(choice.host)),
      ),
    };
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: outline, width: 1.5),
    );
    final label = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(_iconOf(current), size: 16, color: theme.colorScheme.primary),
        const SizedBox(width: 6),
        Flexible(
          child: CutText(
            name,
            style: theme.textTheme.labelLarge,
            maxLines: 1,
          ),
        ),
      ],
    );
    final efforts = effort;
    if (answerers.length < 2 && efforts == null) {
      return Tooltip(
        message: _fullName(l10n, current),
        child: Material(
          color: theme.colorScheme.surfaceContainerHighest,
          shape: shape,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: label,
          ),
        ),
      );
    }
    // Whether any shows bars, so every row keeps the tick's room after
    // them and they stand in one column.
    final barred = answerers.any(
      (answerer) =>
          answerer is AssistantAnswerer && answerer.choice.strength != null,
    );
    MenuItemButton item(Answerer answerer, {Color? color}) => MenuItemButton(
      leadingIcon: Icon(_iconOf(answerer), color: color),
      // How strong the model is beside the others, before the tick (D71).
      trailingIcon: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (answerer case AssistantAnswerer(:final choice)
              when choice.strength != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 16),
              child: ModelStrengthBars(choice.strength),
            ),
          if (answerer.key == current.key)
            const Padding(
              padding: EdgeInsetsDirectional.only(start: 8),
              child: Icon(LucideIcons.check),
            )
          else if (barred)
            const SizedBox(width: 32),
        ],
      ),
      onPressed: () => onPicked(answerer),
      child: _AnswererLabel(answerer: answerer),
    );
    return MenuAnchor(
      menuChildren: [
        if (answerers.length > 1) ...[
          for (final answerer in answerers.whereType<WebAnswerer>())
            item(answerer),
          // The assistants under their providers' names, in their colours
          // (D60), so where a question goes shows before it goes.
          for (final (provider, group) in byProvider(
            answerers.whereType<AssistantAnswerer>(),
            (answerer) => answerer.choice.host,
          )) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
              child: ProviderLabel(provider),
            ),
            for (final answerer in group)
              item(answerer, color: providerColorIn(context, provider)),
          ],
        ],
        if (efforts != null) ...[
          if (answerers.length > 1) const Divider(height: 1),
          SubmenuButton(
            leadingIcon: const Icon(LucideIcons.brain),
            // Grows up from its own row (the developer's, 17 Nov 2026): the
            // field sits low in the window, and a submenu hanging down from
            // the row ran off the window's foot, which Flutter answers by
            // moving the whole submenu above the row, to the menu's top.
            // Every line of it is a menu item's height, so it is lifted by
            // the lines above the last, which stands beside the row.
            alignmentOffset: Offset(
              0,
              -efforts.efforts.length * _menuItemHeight(theme),
            ),
            menuChildren: [
              // What effort means, as its first line, no button.
              SizedBox(
                height: _menuItemHeight(theme),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: CutText(
                      l10n.assistantEffortExplanation,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 2,
                    ),
                  ),
                ),
              ),
              for (final each in efforts.efforts)
                MenuItemButton(
                  leadingIcon: each == (efforts.chosen ?? efforts.standard)
                      ? const Icon(LucideIcons.check)
                      : const SizedBox.square(dimension: 24),
                  onPressed: () => onEffort(each),
                  child: Text(
                    each == efforts.standard
                        ? l10n.assistantEffortDefault(
                            assistantEffortName(words, each),
                          )
                        : assistantEffortName(words, each),
                  ),
                ),
            ],
            child: Text(
              l10n.assistantEffortMenu(
                assistantEffortName(words, efforts.chosen ?? efforts.standard),
              ),
            ),
          ),
        ],
      ],
      builder: (context, controller, _) => Tooltip(
        message: l10n.assistantChoose,
        child: Material(
          color: theme.colorScheme.surfaceContainerHighest,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () =>
                controller.isOpen ? controller.close() : controller.open(),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 10,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(child: label),
                  const SizedBox(width: 2),
                  Icon(
                    LucideIcons.chevronDown,
                    size: 14,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// [answerer]'s full name, as the menu shows it.
String _fullName(AppLocalizations l10n, Answerer answerer) =>
    switch (answerer) {
      WebAnswerer() => l10n.assistantWebSearch,
      AssistantAnswerer(:final choice) => choice.name,
    };

/// An answerer's name in the picker's menu, with what to know beneath:
/// that it must be agreed to first, or that it asks with the person's key.
class const _AnswererLabel({required final Answerer answerer})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final (name, note) = switch (answerer) {
      WebAnswerer() => (l10n.assistantWebSearch, null),
      AssistantAnswerer(choice: GrantedAssistant(:final assistant)) => (
        assistant.name,
        assistant.agreed ? null : l10n.assistantChooseAgree,
      ),
      AssistantAnswerer(choice: final PersonalAssistant own) => (
        own.name,
        l10n.assistantChooseOwn,
      ),
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name),
        if (note != null)
          Text(
            note,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}

/// A tick at a row's end while it is chosen ([on]); its room kept
/// otherwise, so that rows don't shift.
class const _Check({required final bool on}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 24,
    child: on
        ? Icon(LucideIcons.check, color: Theme.of(context).colorScheme.primary)
        : null,
  );
}

/// A card's image on its row, small.
class const _Thumbnail({required final String assetId})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(4),
    child: Image(
      image: StoredFileImage(PersonDependencies.of(context).assets, assetId),
      fit: BoxFit.cover,
      errorBuilder: (context, _, _) => const Icon(LucideIcons.image),
    ),
  );
}

/// A button shaped as a floating action button that unfolds into
/// [AssistantField], [expandedWidth] wide, and folds back once sent or
/// closed: the web search's floating button on Home (decided 2026-11-01)
/// and in the Library, on a studyset and while studying, at the lower left
/// (decided 2026-10-16, as Vaia has it). [beside] (a studyset's bar) fills
/// its row after it, [end] (the Library's Create studyset) stands at the
/// other end of its row; either makes way while it is unfolded.
///
/// Nothing (or only [beside] or [end]) while searching from the app is off,
/// and from expanded windows on in the tabs' frame, where the rail's button
/// opens the assistant's pane instead (the developer's, 16 Nov 2026): it
/// then tells the pane its [topic] while its screen shows.
class const AssistantButton({
  /// What questions here are about.
  required final AssistantTopic topic,

  /// How wide the field unfolds; the space it has, less a margin, when
  /// null.
  final double? expandedWidth,

  /// Smaller, as above another floating button.
  final bool small = false,

  /// A floating bar in its row after it, filling the rest (a studyset's
  /// Add material and Study, decided 2026-11-01).
  final Widget? beside,

  /// A floating button at the other end of its row.
  final Widget? end,

  /// Told whenever it unfolds (true) and folds back (false), for what it
  /// covers to make way meanwhile.
  final ValueChanged<bool>? onUnfolded,

  /// Whether what it is about went to the assistant, for its mark of a
  /// private studyset agreed to: in a session, only a card asked about
  /// (the developer's, 1 Dec 2026); null where the agreement alone marks it.
  final bool? sent,
  super.key,
}) extends StatefulWidget {
  @override
  State<AssistantButton> createState() => _AssistantButtonState();
}

class _AssistantButtonState() extends State<AssistantButton> {
  /// Whether [AssistantButton.onUnfolded] was last told it unfolded.
  var _toldUnfolded = false;

  /// The pane's topics, which this button's screen claims while it shows
  /// beside the pane.
  late final ScreenTopicsCubit _topics;

  @override
  void initState() {
    super.initState();
    _topics = context.read<ScreenTopicsCubit>();
  }

  /// Whether this button last claimed its topic.
  var _claimed = false;

  /// Claims the topic while [showing], releases it otherwise, after the
  /// frame, as the pane builds on it.
  void _claim({required bool showing}) {
    if (!showing && !_claimed) {
      return;
    }
    _claimed = showing;
    final topic = widget.topic;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      if (_claimed) {
        _topics.claim(this, topic);
      } else {
        _topics.release(this);
      }
    });
  }

  @override
  void dispose() {
    final topics = _topics;
    // After the frame: the pane builds on it.
    WidgetsBinding.instance.addPostFrameCallback((_) => topics.release(this));
    super.dispose();
  }

  void _fold() => context.read<ComposerCubit>().fold();

  /// The unfolded field, to measure where it stands.
  final _field = GlobalKey();

  /// How far below the field the window ends, the keyboard aside: what the
  /// keyboard covers before it reaches the field.
  var _below = 0.0;

  /// Measures [_below] once laid out, anew when it moved.
  void _measureBelow() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final box = _field.currentContext?.findRenderObject();
    if (!mounted || box is! RenderBox || !box.hasSize) {
      return;
    }
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final lift = (keyboard - _below).clamp(0, double.infinity);
    final bottom = box.localToGlobal(Offset(0, box.size.height)).dy;
    final below = MediaQuery.sizeOf(context).height - bottom - lift;
    if ((below - _below).abs() > 0.5) {
      setState(() => _below = below.clamp(0, double.infinity));
    }
  });

  void _unfold() => context.read<ComposerCubit>().unfold();

  /// Whether this button's screen is the one showing, so that it is the
  /// one unfolded while the field is open (D69): its route's location the
  /// router's, else, before the router said where it is, its tab showing.
  bool _showing(String? location) {
    if (location == null) {
      return TabVisibility.of(context);
    }
    return GoRouterState.of(context).matchedLocation == location;
  }

  /// Tells [AssistantButton.onUnfolded] once [unfolded] changed, after the
  /// frame, as it may change with the router or another screen's button.
  void _tell(bool unfolded) {
    if (unfolded == _toldUnfolded) {
      return;
    }
    _toldUnfolded = unfolded;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.onUnfolded?.call(unfolded);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final beside = widget.beside;
    final end = widget.end;
    final (open, location) = context.select<ComposerCubit, (bool, String?)>(
      (composer) => (composer.state.open, composer.state.location),
    );
    final on = assistantOn(context);
    // Where a pane stands, it asks in place of the field: beside the tabs
    // the rail's button stands in for this one; in a session this one
    // opens the pane, stepping aside while it is open (17 Nov 2026).
    final paneScope = on ? AssistantPaneScope.of(context) : null;
    final opensPane = paneScope?.opensPane ?? false;
    final paneOpen = context.select<AssistantPaneCubit, bool>(
      (pane) => pane.state.open,
    );
    final besidePane = paneScope != null && (!opensPane || paneOpen);
    _claim(showing: paneScope != null && _showing(location));
    final expanded = on && paneScope == null && open && _showing(location);
    _tell(expanded);
    if (!on || besidePane) {
      if (end != null && on) {
        // Create studyset stays at its end of the row.
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [const Spacer(), end]),
        );
      }
      return beside ?? end ?? const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final size = widget.small ? 44.0 : 56.0;
    // Shaped as the floating action buttons beside it (decided 2026-11-01):
    // Material 3's rounded square, 16 at their full size, 12 when small.
    final corner = widget.small ? 12.0 : 16.0;
    // Folded, it shows who answers next.
    final next = currentAnswerer(
      answerersOf(context),
      askWith: context.select<DeviceSettingsBloc, String?>(
        (bloc) => bloc.state.askWith,
      ),
    );
    final asksAssistant = next is AssistantAnswerer;
    // A conversation folded away opens again rather than the field.
    final docked = context.select<ConversationDockCubit, bool>(
      (dock) => dock.state != null,
    );
    final button = LayoutBuilder(
      builder: (context, constraints) {
        final width =
            widget.expandedWidth ??
            (constraints.maxWidth.isFinite ? constraints.maxWidth - 32 : 360);
        return expanded
            ? SizedBox(
                width: width,
                child: AssistantField(
                  topic: widget.topic,
                  autofocus: true,
                  onClose: _fold,
                  onAsked: _fold,
                ),
              )
            : _AgreementMark(
                topic: widget.topic,
                answerer: next,
                sent: widget.sent,
                builder: (context, agreed) => Tooltip(
                  message: [
                    if (docked)
                      l10n.assistantBackToConversation
                    else if (asksAssistant)
                      l10n.assistantSendAsk
                    else
                      l10n.assistantOpen,
                    if (agreed case AssistantAnswerer(:final choice))
                      l10n.assistantPrivateMark(choice.name),
                  ].join('\n'),
                  child: Badge(
                    isLabelVisible: agreed != null,
                    backgroundColor: theme.colorScheme.tertiary,
                    label: Icon(
                      LucideIcons.lockOpen,
                      size: 10,
                      color: theme.colorScheme.onTertiary,
                    ),
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            corner + assistantRingWidth,
                          ),
                        ),
                        gradient: assistantRing,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(assistantRingWidth),
                        child: Material(
                          elevation: 6,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(corner),
                          ),
                          color: theme.colorScheme.surfaceContainerHigh,
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: ticked(
                              opensPane
                                  // With the conversation folded away, if
                                  // any, as the rail's button opens it.
                                  ? () => context
                                        .read<AssistantPaneCubit>()
                                        .openPane(
                                          context.read<ConversationDockCubit>(),
                                        )
                                  : docked
                                  ? () => unawaited(reopenConversation(context))
                                  : _unfold,
                            ),
                            child: SizedBox.square(
                              dimension: size - 2 * assistantRingWidth,
                              child: Icon(
                                docked
                                    ? LucideIcons.messageCircleMore
                                    : asksAssistant
                                    ? LucideIcons.sparkles
                                    : LucideIcons.search,
                                color: theme.colorScheme.primary,
                                size: widget.small ? 20 : 24,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
      },
    );
    if (expanded) {
      // The screen keeps its size under the keyboard (D69): the field
      // rises above it itself, by as much as the keyboard reaches above
      // where it stands.
      _measureBelow();
      final keyboard = MediaQuery.viewInsetsOf(context).bottom;
      return Padding(
        padding: EdgeInsets.only(
          bottom: (keyboard - _below).clamp(0, double.infinity),
        ),
        child: KeyedSubtree(key: _field, child: button),
      );
    }
    if (end != null) {
      // Unfolded, the field alone, as wide as the screen less its margins
      // (the developer's review of 3 Nov 2026: it fell short on the
      // right); folded, the two buttons at the screen's margins.
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [button, const Spacer(), end],
        ),
      );
    }
    if (beside == null) {
      return button;
    }
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 16),
      child: Row(
        children: [
          button,
          Expanded(child: beside),
        ],
      ),
    );
  }
}

/// Builds with [answerer] where it is an assistant the person agreed may
/// be sent the private studysets [topic]'s parts come from (ADR 0021, D17),
/// for the button's mark while that holds; with null otherwise.
class const _AgreementMark({
  required final AssistantTopic topic,
  required final Answerer? answerer,
  required final bool? sent,
  required final Widget Function(BuildContext context, Answerer? agreed)
  builder,
}) extends StatefulWidget {
  @override
  State<_AgreementMark> createState() => _AgreementMarkState();
}

class _AgreementMarkState() extends State<_AgreementMark> {
  late final _settings = PersonDependencies.of(context).settings.watch();

  /// The studysets the topic's parts come from.
  late Set<String> _from = _fromOf(widget.topic);

  /// The private studysets among them, by those they are private by.
  late Future<List<String>> _private = _privateOf(_from);

  static Set<String> _fromOf(AssistantTopic topic) =>
      topic.partsFrom(topic.parts);

  Future<List<String>> _privateOf(Set<String> from) async => from.isEmpty
      ? const []
      : [
          for (final studyset in await PersonDependencies.of(
            context,
          ).assistantLookups.privateSent(AssistantScope(partsFrom: from)))
            studyset.id,
        ];

  @override
  void didUpdateWidget(_AgreementMark oldWidget) {
    super.didUpdateWidget(oldWidget);
    final from = _fromOf(widget.topic);
    if (!setEquals(from, _from)) {
      _from = from;
      _private = _privateOf(from);
    }
  }

  @override
  Widget build(BuildContext context) {
    final answerer = widget.answerer;
    if (answerer is! AssistantAnswerer ||
        _from.isEmpty ||
        widget.sent == false) {
      return widget.builder(context, null);
    }
    return FutureBuilder<List<String>>(
      future: _private,
      builder: (context, private) => StreamBuilder<PersonSettings>(
        stream: _settings,
        builder: (context, settings) {
          final agreed =
              settings.data != null &&
              (private.data ?? const []).any(
                (id) => settings.data!.agreedToSend(id, answerer.key),
              );
          return widget.builder(context, agreed ? answerer : null);
        },
      ),
    );
  }
}
