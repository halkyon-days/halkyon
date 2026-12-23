import 'package:halkyone_ui/l10n/halkyone_ui_localizations.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A long list's way back to its top (the developer's, 27 Nov 2026): a
/// small, quiet button at the lower end of [child], a scrolling view, shown
/// while the person scrolls up more than a screen away from the top, as
/// they would to go back there, and gone at the top and while they read
/// onwards. A tap glides the list to its top.
class const BackToTop({
  required final Widget child,

  /// How far from the lower end the button stands.
  final EdgeInsetsDirectional margin = const EdgeInsetsDirectional.only(
    end: 16,
    bottom: 16,
  ),
  super.key,
}) extends StatefulWidget {
  @override
  State<BackToTop> createState() => _BackToTopState();
}

class _BackToTopState() extends State<BackToTop> {
  var _shown = false;

  /// The list's position, as its last scrolling told it.
  ScrollPosition? _position;

  bool _onScroll(ScrollUpdateNotification notification) {
    final metrics = notification.metrics;
    if (notification.depth != 0 || metrics.axis != Axis.vertical) {
      return false;
    }
    if (notification.context case final context?) {
      _position = Scrollable.maybeOf(context)?.position;
    }
    final delta = notification.scrollDelta ?? 0;
    final shown = switch (metrics.pixels) {
      final pixels when pixels <= metrics.viewportDimension => false,
      _ when delta < 0 => true,
      _ when delta > 0 => false,
      _ => _shown,
    };
    if (shown != _shown) {
      setState(() => _shown = shown);
    }
    return false;
  }

  Future<void> _toTop() async {
    final position = _position;
    if (position == null) {
      return;
    }
    setState(() => _shown = false);
    if (MediaQuery.disableAnimationsOf(context)) {
      position.jumpTo(0);
    } else {
      await position.animateTo(
        0,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180);
    return Stack(
      children: [
        NotificationListener<ScrollUpdateNotification>(
          onNotification: _onScroll,
          child: widget.child,
        ),
        PositionedDirectional(
          end: widget.margin.end,
          bottom: widget.margin.bottom + MediaQuery.paddingOf(context).bottom,
          child: IgnorePointer(
            ignoring: !_shown,
            child: AnimatedScale(
              scale: _shown ? 1 : 0.6,
              duration: duration,
              curve: Curves.easeOutCubic,
              child: AnimatedOpacity(
                opacity: _shown ? 1 : 0,
                duration: duration,
                child: IconButton.filledTonal(
                  tooltip: HalkyonUiLocalizations.of(context).backToTop,
                  icon: const Icon(LucideIcons.arrowUp),
                  onPressed: _toTop,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
