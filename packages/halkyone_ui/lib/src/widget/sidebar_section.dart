import 'package:flutter/rendering.dart';
import 'package:halkyone_ui/src/widget/cut_text.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A section of the open sidebar that folds (an app's favourites, Myrmex's
/// projects; the developer's, 17 Nov 2026): its [title] over its
/// [children], the whole heading folding and unfolding it, as Todoist's.
/// A chevron at the heading's end says which way it goes: under a mouse
/// only while the pointer is over the heading or the keyboard's focus is
/// on it, always on a device without a mouse. Whether it is [folded] is
/// the app's to keep ([onFolded]), per device.
class const SidebarSection({
  /// Its heading.
  required final String title,

  /// Whether only its heading shows.
  required final bool folded,

  /// Called with whether it is to be folded, once its heading is chosen.
  required final ValueChanged<bool> onFolded,

  /// Its rows.
  required final List<Widget> children,
  super.key,
}) extends StatefulWidget {
  @override
  State<SidebarSection> createState() => _SidebarSectionState();
}

class _SidebarSectionState() extends State<SidebarSection> {
  bool _hovered = false;
  bool _focused = false;

  /// Whether a mouse is connected, as the pointer's tracker last said.
  bool _mouse = false;

  MouseTracker get _tracker => RendererBinding.instance.mouseTracker;

  @override
  void initState() {
    super.initState();
    _mouse = _tracker.mouseIsConnected;
    _tracker.addListener(_mouseChanged);
  }

  @override
  void dispose() {
    _tracker.removeListener(_mouseChanged);
    super.dispose();
  }

  void _mouseChanged() {
    final mouse = _tracker.mouseIsConnected;
    if (mouse != _mouse && mounted) {
      // The tracker tells while it updates the pointers, mid-frame.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() => _mouse = _tracker.mouseIsConnected);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colour = theme.colorScheme.onSurfaceVariant;
    final folded = widget.folded;
    final chevron = !_mouse || _hovered || _focused;
    final still = MediaQuery.disableAnimationsOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Semantics(
            button: true,
            expanded: !folded,
            child: Material(
              type: MaterialType.transparency,
              shape: const StadiumBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => widget.onFolded(!folded),
                onHover: (hovered) => setState(() => _hovered = hovered),
                onFocusChange: (focused) => setState(() => _focused = focused),
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 12, 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: CutText(
                          widget.title,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: colour,
                          ),
                          maxLines: 1,
                        ),
                      ),
                      SizedBox.square(
                        dimension: 20,
                        child: chevron
                            ? Icon(
                                folded
                                    ? LucideIcons.chevronRight
                                    : LucideIcons.chevronDown,
                                size: 18,
                                color: colour,
                              )
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: still ? Duration.zero : const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: folded
              ? const SizedBox(width: double.infinity)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: widget.children,
                ),
        ),
      ],
    );
  }
}
