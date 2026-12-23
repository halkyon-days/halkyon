import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:halkyone_ui/l10n/halkyone_ui_localizations.dart';
import 'package:halkyone_ui/src/layout/window_size.dart';
import 'package:halkyone_ui/src/widget/cut_text.dart';
import 'package:halkyone_ui/src/widget/haptics.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Shows [builder]'s sheet, usually a [SheetScaffold], as a bottom sheet on
/// phones and tablets in windows below expanded, and as a dialog from there
/// on and on the desktop (Linux, macOS, Windows) at every width; completes
/// with the sheet's result either way.
///
/// Expanded rather than Material's medium, because a bottom sheet is a touch
/// surface: medium windows are mostly tablets, expanded ones mostly
/// desktops, where a sheet rising from the bottom of a monitor reads as a
/// phone screen moved over. That holds for a narrow window on the desktop
/// too, so there it is always a dialog (the developer's, 1 Nov 2026).
///
/// A sheet that asks before discarding changes (with a `PopScope`) passes
/// [swipeable] false: a bottom sheet swiped away closes without asking its
/// `PopScope` (Flutter issue 152120, open with v3.47), so it then has no
/// drag handle, and closes by its close button, the back gesture or a tap
/// beside it, which all ask.
///
/// [asDialog] true shows a dialog wherever it is (Myrmex's task from medium
/// windows on, ADR 0033, D41).
Future<T?> showAdaptiveSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool swipeable = true,
  bool asDialog = false,
}) {
  if (!asDialog && !sheetShowsAsDialog(context)) {
    return showModalBottomSheet<T>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      // A sheet as tall as the window, as one is with the keyboard open,
      // would otherwise reach under the status bar.
      useSafeArea: true,
      showDragHandle: swipeable,
      enableDrag: swipeable,
      builder: (context) => _Presentation(
        isDialog: false,
        hasDragHandle: swipeable,
        child: builder(context),
      ),
    );
  }
  return showDialog<T>(
    context: context,
    builder: (context) => Dialog(
      // More room than an alert's default: sheets hold forms and lists; and
      // in a narrow desktop window less margin, so the form keeps its width.
      insetPadding: context.windowSize.isAtLeastMedium
          ? const EdgeInsets.symmetric(horizontal: 40, vertical: 32)
          : const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      clipBehavior: Clip.antiAlias,
      child: _Presentation(
        isDialog: true,
        hasDragHandle: false,
        child: builder(context),
      ),
    ),
  );
}

/// Whether [showAdaptiveSheet] shows a sheet as a dialog here: from
/// expanded windows on, and on the desktop at every width. For a sheet of
/// its own that can't go through it (one dragged to its height, as Learn's
/// conversation), so that it follows the same rule.
bool sheetShowsAsDialog(BuildContext context) =>
    context.windowSize.isAtLeastExpanded || _onDesktop;

/// Whether the app runs on the desktop, where sheets are dialogs at every
/// width.
bool get _onDesktop => switch (defaultTargetPlatform) {
  TargetPlatform.linux ||
  TargetPlatform.macOS ||
  TargetPlatform.windows => true,
  TargetPlatform.android ||
  TargetPlatform.iOS ||
  TargetPlatform.fuchsia => false,
};

/// Tells a [SheetScaffold] how it shows: as a dialog or a bottom sheet, and
/// whether a drag handle sits above it.
class const _Presentation({
  required final bool isDialog,
  required final bool hasDragHandle,
  required super.child,
}) extends InheritedWidget {
  /// How the sheet at [context] shows; a sheet shown some other way is a
  /// bottom sheet with a handle, as Material's own are.
  static ({bool isDialog, bool hasDragHandle}) at(BuildContext context) =>
      switch (context.dependOnInheritedWidgetOfExactType<_Presentation>()) {
        final presentation? => (
          isDialog: presentation.isDialog,
          hasDragHandle: presentation.hasDragHandle,
        ),
        null => (isDialog: false, hasDragHandle: true),
      };

  @override
  bool updateShouldNotify(_Presentation oldWidget) =>
      isDialog != oldWidget.isDialog ||
      hasDragHandle != oldWidget.hasDragHandle;
}

/// The frame of a sheet from [showAdaptiveSheet]: the [title] with a close
/// button on top, the [body] below, and the [footer], usually the action that
/// completes the sheet, at the bottom. Only the body scrolls, so the close
/// button and the footer stay in view however long the body grows.
///
/// As a bottom sheet it hugs its content up to 85 % of the window's height,
/// or always takes [heightFactor] of it when that is set: a long form whose
/// optional parts come and go then doesn't jump. It stays above the keyboard.
/// As a dialog it hugs its content, at most 640 dp high and 720 dp wide
/// however large the monitor, since a share of a big screen is a slab.
class const SheetScaffold({
  /// The sheet's title.
  required final String title,

  /// Shown in the title's place where set, such as a path to what the sheet
  /// holds; [title] still names the sheet.
  final Widget? heading,

  /// Whether a close button ends the header. A sheet whose [action] is a
  /// menu holding Close leaves it out; it still closes by back, a swipe, a
  /// tap beside it or Escape.
  final bool closeButton = true,

  /// The content; a scroll view holds it, so it is a plain column rather
  /// than a list.
  final Widget body = const SizedBox.shrink(),

  /// The content as slivers in place of [body], where it is a list that may
  /// be long: only what is in view is built.
  final List<Widget>? slivers,

  /// Below the content, always in view.
  final Widget? footer,

  /// Beside the title, before the close button: an action on the sheet as a
  /// whole, such as managing what it lists.
  final Widget? action,

  /// What the close button does; by default it asks the sheet's route to
  /// close, which a `PopScope` in the sheet can stop (to ask before
  /// discarding changes, say).
  final VoidCallback? onClose,

  /// The share of the window's height a bottom sheet takes; it hugs its
  /// content when null.
  final double? heightFactor,

  /// Whether snack bars shown from inside the sheet show on it, where they
  /// can be acted on (an Undo, say); those of the screens below would sit
  /// behind its barrier. The sheet then always takes its largest height.
  final bool hasSnackBars = false,

  /// Whether something runs that mustn't be cut off, as an import: the
  /// close button is off, greyed, and back does nothing until it ends. A
  /// sheet that can be busy is shown with `swipeable` false, as a bottom
  /// sheet swiped away closes whatever it holds says.
  final bool busy = false,
  super.key,
}) extends StatelessWidget {
  /// The widest a sheet grows as a dialog.
  static const dialogMaxWidth = 720.0;

  /// The tallest a sheet grows as a dialog.
  static const dialogMaxHeight = 640.0;

  /// The line under the title while some of the body lies above.
  static const moreAboveKey = ValueKey('sheet-more-above');

  /// The line above the footer while some of the body lies below.
  static const moreBelowKey = ValueKey('sheet-more-below');

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final presentation = _Presentation.at(context);
    final isDialog = presentation.isDialog;
    final heightFactor = this.heightFactor;
    // The sides' room goes inside the scroll view, not around it: a scroll
    // view cuts what it holds at its edges, outlines' outer half pixel
    // included, and its scrollbar runs along its edge.
    final side = isDialog ? 24.0 : 20.0;
    Widget inset(Widget child) => Padding(
      padding: EdgeInsets.symmetric(horizontal: side),
      child: child,
    );
    final column = Column(
      mainAxisSize: isDialog || heightFactor == null
          ? MainAxisSize.min
          : MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        inset(
          _Header(
            title: title,
            heading: heading,
            action: action,
            closeButton: closeButton,
            onClose: busy
                ? null
                : onClose ?? () => Navigator.of(context).maybePop(),
          ),
        ),
        // Loose, so a short body keeps the sheet short; tight at a fixed
        // height, so the footer sits at the bottom.
        if (!isDialog && heightFactor != null)
          Expanded(
            child: _ScrollingBody(
              body: body,
              slivers: slivers,
              side: side,
              fill: true,
              footer: footer,
            ),
          )
        else
          Flexible(
            child: _ScrollingBody(
              body: body,
              slivers: slivers,
              side: side,
              footer: footer,
            ),
          ),
        if (footer case final footer?) ...[
          const SizedBox(height: 12),
          inset(footer),
        ],
      ],
    );
    final content = PopScope(
      canPop: !busy,
      child: hasSnackBars
          ? ScaffoldMessenger(
              child: Scaffold(
                backgroundColor: Colors.transparent,
                // The sheet keeps clear of the keyboard itself.
                resizeToAvoidBottomInset: false,
                body: column,
              ),
            )
          : column,
    );
    if (isDialog) {
      // The dialog keeps clear of the window's edges and the keyboard
      // itself; insetting here as well would count them twice.
      return ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: dialogMaxWidth,
          maxHeight: math.min(dialogMaxHeight, media.size.height - 64),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: content,
        ),
      );
    }
    // A drag handle above gives the top its space.
    final padding = EdgeInsets.fromLTRB(
      0,
      presentation.hasDragHandle ? 0 : 16,
      0,
      16,
    );
    // What's left once the keyboard and the system's bottom inset are
    // taken: raising the keyboard shrinks the body rather than pushing the
    // sheet off the window.
    final available =
        media.size.height -
        media.viewInsets.bottom -
        media.padding.bottom -
        padding.vertical;
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: padding,
          child: heightFactor == null
              ? ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: math.min(media.size.height * 0.85, available),
                  ),
                  child: content,
                )
              : SizedBox(
                  height: math.min(media.size.height * heightFactor, available),
                  child: content,
                ),
        ),
      ),
    );
  }
}

/// The sheet's title and its close button, off without [onClose]. The
/// button is there beside swiping the sheet away, which fails with wet
/// fingers, gloves or a sheet taller than the window, and a dialog can't be
/// swiped at all.
class const _Header({
  required final String title,
  required final Widget? heading,
  required final Widget? action,
  required final bool closeButton,
  required final VoidCallback? onClose,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child:
            heading ??
            CutText(
              title,
              style: Theme.of(context).textTheme.titleMedium,
              maxLines: 1,
            ),
      ),
      ?action,
      if (closeButton)
        IconButton(
          tooltip: HalkyonUiLocalizations.of(context).close,
          icon: const Icon(LucideIcons.x),
          onPressed: ticked(onClose),
        ),
    ],
  );
}

/// The sheet's body, scrolling, with a scrollbar beside it (always shown on
/// the desktop, where a wheel or touchpad scrolls without showing one) and,
/// as Material 3 has scrolling dialogs, a line under the title while some of
/// it lies above, and one above the [footer] while some of it lies below
/// (a form's last switches went unnoticed below the buttons without). [fill] takes the whole height given, rather than hugging the
/// body.
class const _ScrollingBody({
  required final Widget body,
  required final List<Widget>? slivers,
  required final Widget? footer,

  /// The room at its sides, inside the scroll view.
  required final double side,
  final bool fill = false,
}) extends StatefulWidget {
  @override
  State<_ScrollingBody> createState() => _ScrollingBodyState();
}

const _bodyKey = ValueKey('sheet-body');

class _ScrollingBodyState() extends State<_ScrollingBody> {
  final _scroll = ScrollController();
  var _moreAbove = false;
  var _moreBelow = false;

  void _update(ScrollMetrics metrics) {
    final moreAbove = metrics.pixels > metrics.minScrollExtent;
    final moreBelow = metrics.pixels < metrics.maxScrollExtent;
    if (moreAbove != _moreAbove || moreBelow != _moreBelow) {
      setState(() {
        _moreAbove = moreAbove;
        _moreBelow = moreBelow;
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final desktop = switch (defaultTargetPlatform) {
      TargetPlatform.linux ||
      TargetPlatform.windows ||
      TargetPlatform.macOS => true,
      _ => false,
    };
    // The lines keep their room while hidden, so the body doesn't jump.
    Widget line({required bool shown, required Key key}) => shown
        ? Divider(
            key: key,
            height: 1,
            indent: widget.side,
            endIndent: widget.side,
          )
        : const SizedBox(height: 1);
    final scrolling = NotificationListener<ScrollMetricsNotification>(
      // Also when the body's size changes, as a section opens.
      onNotification: (notification) {
        _update(notification.metrics);
        return false;
      },
      child: NotificationListener<ScrollUpdateNotification>(
        onNotification: (notification) {
          _update(notification.metrics);
          return false;
        },
        child: Scrollbar(
          controller: _scroll,
          thumbVisibility: desktop,
          // In place of the one Material's scroll behaviour adds on the
          // desktop, shown only while scrolling.
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(
              context,
            ).copyWith(scrollbars: false),
            child: switch (widget.slivers) {
              null => SingleChildScrollView(
                controller: _scroll,
                padding: EdgeInsets.symmetric(horizontal: widget.side),
                child: widget.body,
              ),
              final slivers => CustomScrollView(
                controller: _scroll,
                shrinkWrap: !widget.fill,
                slivers: [
                  for (final sliver in slivers)
                    SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: widget.side),
                      sliver: sliver,
                    ),
                ],
              ),
            },
          ),
        ),
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        line(shown: _moreAbove, key: SheetScaffold.moreAboveKey),
        // Keyed, so that a line coming or going beside it keeps the scroll
        // view and its position.
        if (widget.fill)
          Expanded(key: _bodyKey, child: scrolling)
        else
          Flexible(key: _bodyKey, child: scrolling),
        if (widget.footer != null)
          line(shown: _moreBelow, key: SheetScaffold.moreBelowKey),
      ],
    );
  }
}
