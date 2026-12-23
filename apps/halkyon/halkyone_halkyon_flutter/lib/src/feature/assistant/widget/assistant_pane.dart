import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/bloc/device_settings_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/bloc/assistant_pane_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/bloc/composer_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/bloc/conversation_dock_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/answerers.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/assistant_field.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/widget/conversation_sheet.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Marks a frame with the assistant's pane at its start from expanded windows
/// on: the tabs' frame, whose rail holds the assistant's button (the
/// developer's, 16 Nov 2026), where the screens' own buttons step aside
/// ([AssistantButton]); and a study session's ([AssistantPaneFrame], 17 Nov
/// 2026), whose floating button [opensPane] in place of its field. Other
/// screens over the tabs are outside it and keep their buttons as below.
class const AssistantPaneScope({
  required super.child,

  /// Whether the screen's own button opens the pane, no rail beside it.
  final bool opensPane = false,
  super.key,
}) extends InheritedWidget {
  /// The scope [context] is in from expanded windows on, beside where the
  /// pane stands; null elsewhere and below, and where the frame has no
  /// room for the pane beside the screen (halkyone_ui's
  /// [TintFrame.paneHasRoom], the developer's review, 17 Nov 2026), as the
  /// pane is gone there too.
  static AssistantPaneScope? of(BuildContext context) =>
      context.windowSize.isAtLeastExpanded && TintFrame.paneHasRoom(context)
      ? context.getInheritedWidgetOfExactType<AssistantPaneScope>()
      : null;

  /// Whether [context] is in the tabs' frame in an expanded window, beside
  /// the pane and the rail's button.
  static bool besidePane(BuildContext context) =>
      of(context)?.opensPane == false;

  @override
  bool updateShouldNotify(AssistantPaneScope oldWidget) =>
      opensPane != oldWidget.opensPane;
}

/// A study session over the tabs framed as [FramedScreen] frames it, with
/// the assistant's pane at the window's start while open, from expanded
/// windows on (the developer's, 17 Nov 2026): the same pane as the tabs'
/// (ADR 0021, D70), opened by the session's floating button in place of
/// the field at the card's foot (D64), which it keeps below.
class const AssistantPaneFrame({required final Widget child, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final open =
        assistantOn(context) &&
        context.select<AssistantPaneCubit, bool>((pane) => pane.state.open);
    return FramedScreen(
      pane: open ? const AssistantPane() : null,
      paneAtStart: true,
      // As wide as its border was last dragged on this device, as in the
      // tabs (17 Nov 2026).
      paneWidth:
          context.select<DeviceSettingsBloc, double?>(
            (settings) => settings.state.assistantPaneWidth,
          ) ??
          NavigationFrame.sidePaneWidth,
      onPaneWidthChanged: (width) => context.read<DeviceSettingsBloc>().add(
        DeviceSettingsEventAssistantPaneResized(width),
      ),
      child: AssistantPaneScope(
        opensPane: true,
        child: AssistantShortcut(child: child),
      ),
    );
  }
}

/// The assistant's button at the foot of the rail, from expanded windows on
/// (the developer's, 16 Nov 2026): in the assistant's ring, opening and
/// closing its pane; shown as chosen while the pane is open. None where the
/// frame has no room for the pane ([TintFrame.paneHasRoom]), the screens'
/// own buttons back in its place (17 Nov 2026).
class const AssistantRailButton({super.key}) extends StatelessWidget {
  /// Its key, for tests.
  static const buttonKey = Key('assistantRailButton');

  @override
  Widget build(BuildContext context) {
    if (!TintFrame.paneHasRoom(context)) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final open = context.select<AssistantPaneCubit, bool>(
      (pane) => pane.state.open,
    );
    final docked = context.select<ConversationDockCubit, bool>(
      (dock) => dock.state != null,
    );
    final next = currentAnswerer(
      answerersOf(context),
      askWith: context.select<DeviceSettingsBloc, String?>(
        (bloc) => bloc.state.askWith,
      ),
    );
    final asksAssistant = next is AssistantAnswerer;
    const size = 48.0;
    const corner = 14.0;
    return Tooltip(
      message: open
          ? l10n.assistantPaneClose
          : docked
          ? l10n.assistantBackToConversation
          : asksAssistant
          ? l10n.assistantSendAsk
          : l10n.assistantOpen,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(corner + assistantRingWidth),
          ),
          gradient: assistantRing,
        ),
        child: Padding(
          padding: const EdgeInsets.all(assistantRingWidth),
          child: Material(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(corner),
            ),
            color: open
                ? theme.colorScheme.primaryContainer
                : theme.colorScheme.surfaceContainerHigh,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: buttonKey,
              onTap: ticked(() => _togglePane(context, open: open)),
              child: SizedBox.square(
                dimension: size - 2 * assistantRingWidth,
                child: Icon(
                  docked
                      ? LucideIcons.messageCircleMore
                      : asksAssistant
                      ? LucideIcons.sparkles
                      : LucideIcons.search,
                  color: open
                      ? theme.colorScheme.onPrimaryContainer
                      : theme.colorScheme.primary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ctrl+J (Cmd+J on a Mac) opens the assistant and closes it again
/// wherever [child] is the screen in view, its field written in too (the
/// developer's, 27 Nov 2026, as Notion's AI takes it): its pane where the
/// window has room for one, else the field unfolding from its button.
/// Nothing where the assistant is off on this device.
class const AssistantShortcut({required final Widget child, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AppShortcut(
    activator: primaryShortcut(LogicalKeyboardKey.keyJ),
    whileWriting: true,
    onPressed: assistantOn(context) ? () => toggleAssistant(context) : null,
    child: child,
  );
}

/// Opens the assistant from [context], or closes it where it is open: its
/// pane where there is one, else the field.
void toggleAssistant(BuildContext context) {
  if (AssistantPaneScope.of(context) != null) {
    _togglePane(
      context,
      open: context.read<AssistantPaneCubit>().state.open,
    );
    return;
  }
  final composer = context.read<ComposerCubit>();
  if (composer.state.open) {
    composer.fold();
  } else {
    composer.unfold();
  }
}

/// Opens the assistant's pane, or closes it where it is [open].
void _togglePane(BuildContext context, {required bool open}) {
  final pane = context.read<AssistantPaneCubit>();
  final dock = context.read<ConversationDockCubit>();
  if (open) {
    unawaited(pane.closePane(dock));
  } else {
    pane.openPane(dock);
  }
}

/// The assistant's button at the foot of the open sidebar (the
/// developer's, 17 Nov 2026): a rounded field as wide as the sidebar, in
/// the assistant's ring, reading as the composer's field does ("✦ Ask
/// Claude Opus 4.5…", the sparkle and the model in its provider's colour,
/// as the field's chip shows who answers; "Search the web…" for a web
/// search; "Back to the conversation" while one is folded away), opening
/// and closing the pane as [AssistantRailButton] does, filled while the
/// pane is open; none, as the rail's button, where the pane has no room.
class const AssistantSidebarField({super.key}) extends StatelessWidget {
  /// Its key, for tests.
  static const fieldKey = Key('assistantSidebarField');

  @override
  Widget build(BuildContext context) {
    if (!TintFrame.paneHasRoom(context)) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final open = context.select<AssistantPaneCubit, bool>(
      (pane) => pane.state.open,
    );
    final docked = context.select<ConversationDockCubit, bool>(
      (dock) => dock.state != null,
    );
    final next = currentAnswerer(
      answerersOf(context),
      askWith: context.select<DeviceSettingsBloc, String?>(
        (bloc) => bloc.state.askWith,
      ),
    );
    final surface = open
        ? scheme.primaryContainer
        : scheme.surfaceContainerHigh;
    final text = open ? scheme.onPrimaryContainer : scheme.onSurfaceVariant;
    final style = theme.textTheme.bodyMedium?.copyWith(color: text);
    final (IconData icon, Color iconColour, InlineSpan label) = switch (next) {
      _ when docked => (
        LucideIcons.messageCircleMore,
        scheme.primary,
        TextSpan(text: l10n.assistantBackToConversation),
      ),
      AssistantAnswerer(:final choice) => () {
        final colour = readableTone(
          providerColorIn(context, AssistantProvider.of(choice.host)),
          brightness: theme.brightness,
          on: [surface],
        );
        // The hint's words around the model's name, which alone takes
        // its provider's colour.
        const mark = '\u0000';
        final parts = l10n.assistantHintAsk(mark).split(mark);
        return (
          LucideIcons.sparkles,
          colour,
          TextSpan(
            children: [
              TextSpan(text: parts.first),
              TextSpan(
                text: choice.name,
                style: TextStyle(color: colour, fontWeight: FontWeight.w600),
              ),
              if (parts.length > 1) TextSpan(text: parts.sublist(1).join()),
            ],
          ),
        );
      }(),
      _ => (
        LucideIcons.search,
        scheme.primary,
        TextSpan(text: l10n.assistantHintWeb),
      ),
    };
    const shape = StadiumBorder();
    final field = DecoratedBox(
      decoration: const ShapeDecoration(
        shape: shape,
        gradient: assistantRing,
      ),
      child: Padding(
        padding: const EdgeInsets.all(assistantRingWidth),
        child: Material(
          shape: shape,
          color: surface,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: fieldKey,
            onTap: ticked(() => _togglePane(context, open: open)),
            child: SizedBox(
              height: 48 - 2 * assistantRingWidth,
              child: Row(
                children: [
                  const SizedBox(width: 14),
                  Icon(icon, size: 18, color: iconColour),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text.rich(
                      label,
                      style: style,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 14),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    // Open, it closes the pane, as the pane's own button says.
    return open
        ? Tooltip(message: l10n.assistantPaneClose, child: field)
        : field;
  }
}

/// The assistant's pane at the window's start, beside the rail (the
/// developer's, 16 Nov 2026; at its end until 27 Nov
/// 2026): the conversation going on, ended with its Close, or else the
/// field asking about the screen in view ([ScreenTopicsCubit]). Gone (a
/// window narrowed), its conversation folds away into the floating button,
/// going on.
class const AssistantPane({super.key}) extends StatefulWidget {
  @override
  State<AssistantPane> createState() => _AssistantPaneState();
}

class _AssistantPaneState() extends State<AssistantPane> {
  late final AssistantPaneCubit _pane;
  late final ConversationDockCubit _dock;

  /// Whether the pane shows: the tabs' screen in view, no screen over them.
  bool _shows() => mounted && (ModalRoute.of(context)?.isCurrent ?? true);

  @override
  void initState() {
    super.initState();
    _pane = context.read<AssistantPaneCubit>()..attach(_shows);
    _dock = context.read<ConversationDockCubit>();
  }

  @override
  void dispose() {
    _pane.detach(_shows);
    final pane = _pane;
    final dock = _dock;
    // After the frame: the frame builds on the pane's state.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!pane.isClosed && !dock.isClosed && !pane.hosts) {
        unawaited(pane.foldAway(dock));
      }
    });
    super.dispose();
  }

  /// What the pane showed while open, shown on as it goes (the
  /// developer's, 17 Nov 2026): closed, its conversation folds away at
  /// once, but the pane narrows away still showing it rather than the
  /// field.
  Widget? _shown;

  @override
  Widget build(BuildContext context) {
    final open = context.select<AssistantPaneCubit, bool>(
      (pane) => pane.state.open,
    );
    final conversation = context
        .select<AssistantPaneCubit, ConversationDockState?>(
          (pane) => pane.state.conversation,
        );
    if (_shown case final shown? when !open) {
      return shown;
    }
    return _shown = conversation != null
        ? BlocProvider.value(
            value: conversation.cubit,
            child: ConversationPaneView(
              key: ObjectKey(conversation.cubit),
              name: conversation.name,
              scope: conversation.scope,
              choice: conversation.choice,
              onClose: () => unawaited(_pane.end(_dock)),
            ),
          )
        : _PaneField(onClose: () => unawaited(_pane.closePane(_dock)));
  }
}

/// The pane's field, asking about the screen in view, at its foot.
class const _PaneField({required final VoidCallback onClose})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final topic = context.watch<ScreenTopicsCubit>().state;
    return Padding(
      // The keyboard lifts the field.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(
            color: theme.colorScheme.surfaceContainerLow,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
              child: Row(
                children: [
                  Icon(
                    LucideIcons.sparkles,
                    size: 20,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.assistantPaneTitle,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.assistantPaneClose,
                    icon: const Icon(LucideIcons.panelLeftCloseDir),
                    onPressed: onClose,
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  l10n.assistantPaneHint,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: AssistantField(
              // Anew for another studyset, which it reads on start.
              key: ValueKey(topic.studysetId),
              topic: topic,
            ),
          ),
        ],
      ),
    );
  }
}
