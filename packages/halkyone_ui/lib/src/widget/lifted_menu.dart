import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:halkyone_ui/src/widget/cut_text.dart';
import 'package:material_ui/material_ui.dart';

/// An entry of a [LiftedMenu]: what it hands back, its icon and its name,
/// and whether it destroys (deleting), in the error colour.
typedef LiftedMenuEntry<T> = ({
  T value,
  IconData icon,
  String label,
  bool destroys,
});

/// Opens [entries] as a menu for what [context] shows (a card): it is
/// lifted over the screen, which dims, and the menu opens beside it, never
/// over it: below it at its left edge, else above it, else at its side, else
/// in the larger room above or below it, scrolling there (the developer's
/// list of 17 Dec 2026, as Molly's messages open theirs; beside it since
/// 18 Dec 2026, when a tall menu on a short window covered the card). [lifted] builds
/// it again over the dimming, as large as it is in place. What is chosen
/// comes back; nothing when closed beside it, by back or by Escape.
Future<T?> showLiftedMenu<T>({
  required BuildContext context,
  required WidgetBuilder lifted,
  required List<LiftedMenuEntry<T>> entries,
}) {
  final box = context.findRenderObject()! as RenderBox;
  final navigator = Navigator.of(context);
  final overlay = navigator.overlay!.context.findRenderObject()! as RenderBox;
  final rect = MatrixUtils.transformRect(
    box.getTransformTo(overlay),
    Offset.zero & box.size,
  );
  final themes = InheritedTheme.capture(
    from: context,
    to: navigator.context,
  );
  return navigator.push(
    _LiftedMenuRoute<T>(
      rect: rect,
      lifted: (context) => themes.wrap(lifted(context)),
      entries: entries,
      barrierLabel: MaterialLocalizations.of(
        context,
      ).modalBarrierDismissLabel,
    ),
  );
}

class _LiftedMenuRoute<T>({
  required final Rect rect,
  required final WidgetBuilder lifted,
  required final List<LiftedMenuEntry<T>> entries,
  @override required final String barrierLabel,
}) extends PopupRoute<T> {
  @override
  Color? get barrierColor => Colors.black54;

  @override
  bool get barrierDismissible => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 180);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => LiftedMenu<T>(
    rect: rect,
    animation: animation,
    lifted: lifted(context),
    entries: entries,
  );
}

/// What [showLiftedMenu] shows over the dimmed screen: [lifted] where it
/// stood ([rect]), a little larger as it comes, and the menu beside it.
class const LiftedMenu<T>({
  required final Rect rect,
  required final Animation<double> animation,
  required final Widget lifted,
  required final List<LiftedMenuEntry<T>> entries,
  super.key,
}) extends StatelessWidget {
  /// The menu's own box, for tests to measure.
  static const menuKey = Key('liftedMenu');

  /// How far the menu stands from what it is for, and from the window's
  /// edges.
  static const gap = 8.0;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return Stack(
      children: [
        Positioned.fromRect(
          rect: rect,
          // Taps on it close the menu, as beside it.
          child: IgnorePointer(
            child: still
                ? lifted
                : ScaleTransition(
                    scale: Tween<double>(begin: 1, end: 1.03).animate(curved),
                    child: lifted,
                  ),
          ),
        ),
        FadeTransition(
          opacity: curved,
          child: _MenuPlacement(
            rect: rect,
            padding: MediaQuery.paddingOf(context),
            scale: still
                ? kAlwaysCompleteAnimation
                : Tween<double>(begin: 0.9, end: 1).animate(curved),
            child: _Menu(entries: entries),
          ),
        ),
      ],
    );
  }
}

/// Places its child, the menu, beside [rect], within the window less
/// [padding]: below it at its left edge where it fits whole, else above it,
/// else at its right, else at its left, and where it fits nowhere, in the
/// larger room above or below, made as high as that room (the menu then
/// scrolls); only where even that is less than [_leastRoom], over it at the
/// window's foot. [scale] grows it from its corner nearest [rect].
class const _MenuPlacement({
  required final Rect rect,
  required final EdgeInsets padding,
  required final Animation<double> scale,
  required super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderMenuPlacement createRenderObject(BuildContext context) =>
      _RenderMenuPlacement(rect: rect, padding: padding, scale: scale);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderMenuPlacement renderObject,
  ) {
    renderObject
      ..rect = rect
      ..padding = padding
      ..scale = scale;
  }
}

/// Below this much room above or below, a menu that fits nowhere covers
/// what it is for rather than shrinking further: three entries.
const _leastRoom = 160.0;

class _RenderMenuPlacement({
  required var Rect _rect,
  required var EdgeInsets _padding,
  required var Animation<double> _scale,
}) extends RenderShiftedBox {
  this : super(null);

  set rect(Rect value) {
    if (value != _rect) {
      _rect = value;
      markNeedsLayout();
    }
  }

  set padding(EdgeInsets value) {
    if (value != _padding) {
      _padding = value;
      markNeedsLayout();
    }
  }

  set scale(Animation<double> value) {
    if (value != _scale) {
      if (attached) {
        _scale.removeListener(markNeedsPaint);
        value.addListener(markNeedsPaint);
      }
      _scale = value;
      markNeedsPaint();
    }
  }

  /// The corner of the menu it grows from, the one nearest [_rect].
  Alignment _origin = Alignment.topLeft;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _scale.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _scale.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void performLayout() {
    size = constraints.biggest;
    final child = this.child;
    if (child == null) {
      return;
    }
    const gap = LiftedMenu.gap;
    final bounds = _padding
        .add(const EdgeInsets.all(gap))
        .resolve(TextDirection.ltr)
        .deflateRect(Offset.zero & size);
    child.layout(BoxConstraints.loose(bounds.size), parentUsesSize: true);
    var menu = child.size;
    double alignedX(double width) =>
        math.max(bounds.left, math.min(_rect.left, bounds.right - width));
    double alignedY(double height) =>
        math.max(bounds.top, math.min(_rect.top, bounds.bottom - height));

    final below = bounds.bottom - _rect.bottom - gap;
    final above = _rect.top - gap - bounds.top;
    final Offset at;
    if (menu.height <= below) {
      at = Offset(alignedX(menu.width), _rect.bottom + gap);
      _origin = Alignment.topLeft;
    } else if (menu.height <= above) {
      at = Offset(alignedX(menu.width), _rect.top - gap - menu.height);
      _origin = Alignment.bottomLeft;
    } else if (_rect.right + gap + menu.width <= bounds.right) {
      at = Offset(_rect.right + gap, alignedY(menu.height));
      _origin = Alignment.topLeft;
    } else if (_rect.left - gap - menu.width >= bounds.left) {
      at = Offset(_rect.left - gap - menu.width, alignedY(menu.height));
      _origin = Alignment.topRight;
    } else if (math.max(below, above) >= _leastRoom) {
      final room = math.max(below, above);
      child.layout(
        BoxConstraints(maxWidth: bounds.width, maxHeight: room),
        parentUsesSize: true,
      );
      menu = child.size;
      if (room == below) {
        at = Offset(alignedX(menu.width), _rect.bottom + gap);
        _origin = Alignment.topLeft;
      } else {
        at = Offset(alignedX(menu.width), _rect.top - gap - menu.height);
        _origin = Alignment.bottomLeft;
      }
    } else {
      at = Offset(alignedX(menu.width), bounds.bottom - menu.height);
      _origin = Alignment.bottomLeft;
    }
    (child.parentData! as BoxParentData).offset = at;
  }

  /// The menu's growth about its [_origin], in this box's coordinates.
  Matrix4 get _transform {
    final child = this.child!;
    final offset = (child.parentData! as BoxParentData).offset;
    final origin = offset + _origin.alongSize(child.size);
    final scale = _scale.value;
    return Matrix4.identity()
      ..translateByDouble(origin.dx, origin.dy, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1)
      ..translateByDouble(-origin.dx, -origin.dy, 0, 1);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child == null) {
      return;
    }
    final at = (child.parentData! as BoxParentData).offset;
    if (_scale.value == 1) {
      context.paintChild(child, offset + at);
      return;
    }
    layer = context.pushTransform(
      needsCompositing,
      offset,
      _transform,
      (context, offset) => context.paintChild(child, offset + at),
      oldLayer: layer is TransformLayer ? layer! as TransformLayer : null,
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final child = this.child;
    if (child == null) {
      return false;
    }
    final at = (child.parentData! as BoxParentData).offset;
    return result.addWithPaintTransform(
      transform: _transform,
      position: position,
      hitTest: (result, position) =>
          child.hitTest(result, position: position - at),
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    transform.multiply(_transform);
    super.applyPaintTransform(child, transform);
  }
}

class const _Menu<T>({required final List<LiftedMenuEntry<T>> entries})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ConstrainedBox(
      key: LiftedMenu.menuKey,
      constraints: const BoxConstraints(minWidth: 200, maxWidth: 280),
      child: Material(
        color: scheme.surfaceContainer,
        elevation: 3,
        shadowColor: Colors.black,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicWidth(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final entry in entries)
                  InkWell(
                    onTap: () => Navigator.of(context).pop(entry.value),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            entry.icon,
                            size: 20,
                            color: entry.destroys
                                ? scheme.error
                                : scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 12),
                          Flexible(
                            child: CutText(
                              entry.label,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: entry.destroys
                                    ? scheme.error
                                    : scheme.onSurface,
                              ),
                              maxLines: 1,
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
      ),
    );
  }
}
