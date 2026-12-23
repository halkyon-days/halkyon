import 'package:flutter/rendering.dart' show MouseTracker, RendererBinding;
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A choice shown as a tile, as Proton's account page lists its services:
/// [icon] on a white rounded square above [label]. While the pointer is
/// over it, the keyboard's focus is on it, it is
/// pressed or what it opens is [expanded], a ring running from the primary
/// colour to the tertiary (cobalt to copper, as the kingfisher's wings)
/// comes in around the square with a glow of both beneath it, and [tagline]
/// under the label. Without a mouse, which can't hover, the tagline shows
/// from the start. A [badge] sits over the square's corner, as Proton's
/// "New" does, fading in when it comes.
class const InstanceTile({
  /// What the square shows, at most [iconSize] across.
  required final Widget icon,

  /// The choice's name.
  required final String label,

  /// A few words on it.
  required final String tagline,

  /// What choosing it does.
  required final VoidCallback onTap,

  /// Whether what it opens is open; null where it opens nothing.
  final bool? expanded,

  /// What sits over the square's corner, such as the flag of where an
  /// instance keeps its data.
  final Widget? badge,
  super.key,
}) extends StatefulWidget {
  /// How large the square is.
  static const size = 88.0;

  /// How large what it shows may be.
  static const iconSize = size - 2 * ringWidth;

  /// How wide the ring is.
  static const ringWidth = 2.5;

  /// How wide the tile is at most, its label and tagline included.
  static const maxWidth = 176.0;

  /// How long the ring and the tagline take to come in or go.
  static const duration = Duration(milliseconds: 200);

  /// The ring with its glow.
  @visibleForTesting
  static const ringKey = Key('instanceTileRing');

  @override
  State<InstanceTile> createState() => _InstanceTileState();
}

class _InstanceTileState() extends State<InstanceTile> {
  final MouseTracker _mice = RendererBinding.instance.mouseTracker;
  var _hovered = false;
  var _focused = false;
  var _pressed = false;

  @override
  void initState() {
    super.initState();
    _mice.addListener(_miceChanged);
  }

  @override
  void dispose() {
    _mice.removeListener(_miceChanged);
    super.dispose();
  }

  // A mouse plugged in or out: the tagline waits for the pointer, or not.
  void _miceChanged() => setState(() {});

  void _press(bool pressed) => setState(() => _pressed = pressed);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final lit = _hovered || _focused || _pressed || (widget.expanded ?? false);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : InstanceTile.duration;
    final outer = BorderRadius.circular(InstanceTile.size * 0.22);
    final inner = BorderRadius.circular(
      InstanceTile.size * 0.22 - InstanceTile.ringWidth,
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: InstanceTile.maxWidth),
        child: MergeSemantics(
          child: Semantics(
            button: true,
            expanded: widget.expanded,
            // The pointer over it, as Proton's page has it: a hover
            // highlight would wait for a click on a phone with a mouse.
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              onEnter: (_) => setState(() => _hovered = true),
              onExit: (_) => setState(() => _hovered = false),
              child: FocusableActionDetector(
                onShowFocusHighlight: (focused) =>
                    setState(() => _focused = focused),
                actions: {
                  ActivateIntent: CallbackAction<ActivateIntent>(
                    onInvoke: (_) {
                      widget.onTap();
                      return null;
                    },
                  ),
                },
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (_) => _press(true),
                  onTapUp: (_) => _press(false),
                  onTapCancel: () => _press(false),
                  onTap: widget.onTap,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(end: lit ? 1 : 0),
                    duration: duration,
                    curve: Curves.easeOut,
                    builder: (context, glow, _) => Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox.square(
                          dimension: InstanceTile.size,
                          child: Stack(
                            fit: StackFit.expand,
                            clipBehavior: Clip.none,
                            children: [
                              Opacity(
                                key: InstanceTile.ringKey,
                                opacity: glow,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    borderRadius: outer,
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [scheme.primary, scheme.tertiary],
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: scheme.primary.withValues(
                                          alpha: 0.35,
                                        ),
                                        blurRadius: 20,
                                        offset: const Offset(-4, 4),
                                      ),
                                      BoxShadow(
                                        color: scheme.tertiary.withValues(
                                          alpha: 0.3,
                                        ),
                                        blurRadius: 20,
                                        offset: const Offset(4, 8),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(
                                  InstanceTile.ringWidth,
                                ),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    // White in both themes, as the kingfisher's
                                    // own background is.
                                    color: Colors.white,
                                    borderRadius: inner,
                                    // At rest a faint shadow of the primary
                                    // colour, giving way to the glow.
                                    boxShadow: [
                                      BoxShadow(
                                        color: scheme.primary.withValues(
                                          alpha: 0.12 * (1 - glow),
                                        ),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: ClipRRect(
                                    borderRadius: inner,
                                    child: Center(child: widget.icon),
                                  ),
                                ),
                              ),
                              PositionedDirectional(
                                top: -6,
                                end: -6,
                                child: AnimatedSwitcher(
                                  duration: duration,
                                  child:
                                      widget.badge ?? const SizedBox.shrink(),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        CutText(
                          widget.label,
                          maxLines: 1,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 4),
                        Opacity(
                          opacity: _mice.mouseIsConnected ? glow : 1,
                          // Heard whether it shows or not.
                          alwaysIncludeSemantics: true,
                          child: CutText(
                            widget.tagline,
                            maxLines: 3,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
