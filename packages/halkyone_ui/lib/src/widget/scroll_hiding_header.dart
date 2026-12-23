import 'package:material_ui/material_ui.dart';

/// [header] above [child], a scrolling view, going while the person scrolls
/// down, reading onwards, and back as soon as they scroll up, the list
/// taking its room meanwhile (the developer's, 27 Nov 2026: a list's
/// filters, as Proton Mail's and Material 3's top bars go). At the top, and
/// in a list too short to scroll, it stays.
class const ScrollHidingHeader({
  required final Widget header,
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  @override
  State<ScrollHidingHeader> createState() => _ScrollHidingHeaderState();
}

class _ScrollHidingHeaderState() extends State<ScrollHidingHeader> {
  var _shown = true;

  bool _onScroll(ScrollUpdateNotification notification) {
    final metrics = notification.metrics;
    if (notification.depth != 0 || metrics.axis != Axis.vertical) {
      return false;
    }
    final delta = notification.scrollDelta ?? 0;
    final shown = switch (metrics) {
      _ when metrics.maxScrollExtent <= 0 => true,
      _ when metrics.pixels <= metrics.minScrollExtent => true,
      _ when delta > 0 => false,
      _ when delta < 0 => true,
      _ => _shown,
    };
    if (shown != _shown) {
      setState(() => _shown = shown);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ClipRect(
        child: AnimatedAlign(
          alignment: Alignment.bottomCenter,
          heightFactor: _shown ? 1 : 0,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          child: IgnorePointer(ignoring: !_shown, child: widget.header),
        ),
      ),
      Expanded(
        child: NotificationListener<ScrollUpdateNotification>(
          onNotification: _onScroll,
          child: widget.child,
        ),
      ),
    ],
  );
}
