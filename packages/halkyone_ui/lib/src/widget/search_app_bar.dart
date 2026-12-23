import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:halkyone_ui/l10n/halkyone_ui_localizations.dart';
import 'package:halkyone_ui/src/layout/window_size.dart';
import 'package:halkyone_ui/src/widget/app_shortcut.dart';
import 'package:halkyone_ui/src/widget/list_search_bar.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// An app bar whose search grows out of its search button, as Claude's
/// does on Android (the developer's list of 17 Dec 2026; Material 3's
/// search in a top app bar): the button between [leadingActions] and
/// [actions], tapped or Ctrl+K (Cmd+K on Apple's systems), widens
/// leftwards into the field.
///
/// On a phone (a compact window) it takes the whole bar, over the title,
/// the other actions folding away and an arrow in the leading place
/// closing it, as back does. From medium windows on it grows to 400 at
/// most, the title and the other actions staying, and its × closes it.
/// Escape closes it anywhere, and so does leaving it empty. Closing
/// empties it, which [onChanged] hears.
///
/// What is typed goes to [onChanged]; a [controller] of the screen's own
/// with text already in it opens it at once.
class const SearchAppBar({
  required final Widget title,

  /// The field's hint, saying what is searched.
  required final String hintText,

  /// The search button's tooltip; "Search" unless given.
  final String? searchTooltip,
  required final ValueChanged<String> onChanged,
  final TextEditingController? controller,
  final FocusNode? focusNode,
  final ValueChanged<String>? onSubmitted,

  /// Hears it open and close, for a screen showing more while it is open.
  final ValueChanged<bool>? onOpenChanged,

  /// What comes before the search button, where it stays as the search
  /// opens: from medium windows on the field grows over it, which fades,
  /// rather than pushing it aside; on a phone it folds away as [actions].
  final List<Widget> leadingActions = const [],

  /// What follows the search button.
  final List<Widget> actions = const [],
  final Widget? leading,
  final bool automaticallyImplyLeading = true,
  final Color? backgroundColor,
  final SystemUiOverlayStyle? systemOverlayStyle,
  final double? titleSpacing,

  /// Whether the search is offered: without, a plain app bar.
  final bool searchable = true,
  super.key,
}) extends StatefulWidget implements PreferredSizeWidget {
  /// How wide the search grows at most beside the title.
  static const maxWidth = 400.0;

  /// How long it takes to open or close.
  static const duration = Duration(milliseconds: 250);

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  State<SearchAppBar> createState() => SearchAppBarState();
}

/// Its state, through which a screen opens it ([open]).
class SearchAppBarState()
    extends State<SearchAppBar>
    with SingleTickerProviderStateMixin {
  TextEditingController? _ownController;
  FocusNode? _ownFocus;

  TextEditingController get _controller =>
      widget.controller ?? (_ownController ??= TextEditingController());

  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  late final _motion = AnimationController(
    vsync: this,
    duration: SearchAppBar.duration,
    value: _controller.text.isEmpty ? 0 : 1,
  );

  late final _curve = CurvedAnimation(
    parent: _motion,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  /// Whether it is open or opening.
  bool get _open =>
      _motion.status == AnimationStatus.forward ||
      _motion.status == AnimationStatus.completed;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocus);
  }

  @override
  void didUpdateWidget(SearchAppBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = oldWidget.focusNode ?? _ownFocus;
    if (!identical(before, _focus)) {
      before?.removeListener(_onFocus);
      _focus.addListener(_onFocus);
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocus);
    _curve.dispose();
    _motion.dispose();
    _ownController?.dispose();
    _ownFocus?.dispose();
    super.dispose();
  }

  bool get _still => MediaQuery.disableAnimationsOf(context);

  /// Opens it, ready to type, or puts the keys in it where it is open, as
  /// Ctrl+K does.
  void open() => _openSearch();

  void _openSearch() {
    if (!_open) {
      setState(() {});
      if (_still) {
        _motion.value = 1;
      } else {
        _motion.forward();
      }
      widget.onOpenChanged?.call(true);
    }
    // The field only takes the focus once it is there.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _open) {
        _focus.requestFocus();
      }
    });
  }

  /// Closes it, emptied, which shows everything again.
  void _close() {
    if (!_open) {
      return;
    }
    if (_controller.text.isNotEmpty) {
      _controller.clear();
      widget.onChanged('');
    }
    _focus.unfocus();
    setState(() {});
    if (_still) {
      _motion.value = 0;
    } else {
      _motion.reverse();
    }
    widget.onOpenChanged?.call(false);
  }

  /// Left empty, it closes, as nothing narrows what is shown.
  void _onFocus() {
    if (!_focus.hasFocus && _open && _controller.text.isEmpty) {
      _close();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.searchable) {
      return _bar(
        title: widget.title,
        actions: [...widget.leadingActions, ...widget.actions],
      );
    }
    final wide = context.windowSize.isAtLeastMedium;
    final l10n = HalkyonUiLocalizations.of(context);
    return AppShortcut(
      activator: primaryShortcut(LogicalKeyboardKey.keyK),
      onPressed: _openSearch,
      child: PopScope(
        // Back closes the search first.
        canPop: !_open,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) {
            _close();
          }
        },
        child: LayoutBuilder(
          builder: (context, constraints) => AnimatedBuilder(
            animation: _curve,
            builder: (context, _) {
              final t = _curve.value;
              final shown = _motion.value > 0;
              final full = wide
                  ? math.min(
                      SearchAppBar.maxWidth,
                      math.max<double>(240, constraints.maxWidth / 2),
                    )
                  // The whole bar but the arrow before it and a margin.
                  : constraints.maxWidth - kToolbarHeight - 8;
              final search = shown
                  ? _Field(
                      width: 48 + (full - 48) * t,
                      fullWidth: full,
                      child: CallbackShortcuts(
                        bindings: {
                          const SingleActivator(LogicalKeyboardKey.escape):
                              _close,
                        },
                        child: ListSearchBar(
                          compact: true,
                          controller: _controller,
                          focusNode: _focus,
                          hintText: widget.hintText,
                          onChanged: widget.onChanged,
                          onSubmitted: widget.onSubmitted,
                          onClose: wide ? _close : null,
                        ),
                      ),
                    )
                  : IconButton(
                      tooltip: widget.searchTooltip ?? l10n.search,
                      icon: const Icon(LucideIcons.search),
                      onPressed: _openSearch,
                    );
              if (wide) {
                return _bar(
                  title: widget.title,
                  actions: [
                    if (widget.leadingActions.isEmpty)
                      search
                    else
                      // The field grows from the button's end over what is
                      // before it, which fades and takes no taps meanwhile.
                      Stack(
                        clipBehavior: Clip.none,
                        alignment: AlignmentDirectional.centerEnd,
                        children: [
                          IgnorePointer(
                            ignoring: shown,
                            child: Opacity(
                              opacity: 1 - t,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ...widget.leadingActions,
                                  const SizedBox(width: 48),
                                ],
                              ),
                            ),
                          ),
                          PositionedDirectional(end: 0, child: search),
                        ],
                      ),
                    ...widget.actions,
                  ],
                );
              }
              // On a phone the rest folds away as it grows over the title.
              final over = _motion.value >= 1;
              return _bar(
                leading: shown
                    ? Opacity(
                        opacity: t,
                        child: IconButton(
                          tooltip: l10n.closeSearch,
                          icon: const Icon(LucideIcons.arrowLeft),
                          onPressed: _close,
                        ),
                      )
                    : null,
                title: over
                    ? const SizedBox.shrink()
                    : Opacity(opacity: 1 - t, child: widget.title),
                actions: [
                  if (!over)
                    for (final action in widget.leadingActions)
                      ClipRect(
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          widthFactor: 1 - t,
                          child: Opacity(opacity: 1 - t, child: action),
                        ),
                      ),
                  search,
                  if (!over)
                    for (final action in widget.actions)
                      ClipRect(
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          widthFactor: 1 - t,
                          child: Opacity(opacity: 1 - t, child: action),
                        ),
                      ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  AppBar _bar({
    required Widget title,
    required List<Widget> actions,
    Widget? leading,
  }) => AppBar(
    leading: leading ?? widget.leading,
    automaticallyImplyLeading: widget.automaticallyImplyLeading,
    backgroundColor: widget.backgroundColor,
    systemOverlayStyle: widget.systemOverlayStyle,
    titleSpacing: widget.titleSpacing,
    title: title,
    actions: actions,
  );
}

/// The field as wide as it has grown, laid out as wide as it grows: its
/// magnifier moves out from where the button had it, the rest uncovered
/// as it widens.
class const _Field({
  required final double width,
  required final double fullWidth,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: ListSearchBar.compactHeight,
    child: ClipRRect(
      borderRadius: const BorderRadius.all(
        Radius.circular(ListSearchBar.compactHeight / 2),
      ),
      child: OverflowBox(
        minWidth: fullWidth,
        maxWidth: fullWidth,
        alignment: AlignmentDirectional.centerStart,
        child: child,
      ),
    ),
  );
}
