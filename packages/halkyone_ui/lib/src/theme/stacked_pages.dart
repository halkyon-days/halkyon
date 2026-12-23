import 'package:flutter/rendering.dart';
import 'package:halkyone_ui/src/layout/window_size.dart';
import 'package:halkyone_ui/src/theme/page_motion.dart';
import 'package:material_ui/material_ui.dart';

/// How pages come and go from medium windows on, beside the rail or the
/// sidebar, as Vaia's stack (the developer's, 18 and 19 Dec 2026): a page
/// opened rises from below and back lets it down again. In the tabs' panel
/// every page is a card of its own, and a [StackedPage] settles a little
/// below the top, the page beneath narrowing and dimming, its top edge
/// peeking out above it, one edge alone however deep the stack. A screen
/// over the tabs in a `FramedScreen` keeps its frame's tint where it is,
/// fading in, and its panel alone rises, a sheet laid on top; one without
/// a frame rises whole. The frame's tint follows the page on top meanwhile
/// (`TintFrame`). Narrower, on phones, each platform keeps its own, iOS's
/// swipe back with it; with animations turned down, a page is there at
/// once.
///
/// The page is wrapped alike in every frame, moving or not, so that
/// nothing in it is made anew as it settles or as another opens over it.
class const StackedPageTransitionsBuilder() extends PageTransitionsBuilder {
  /// What phones get: the platform's own.
  static const _narrow = PageTransitionsTheme();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (!context.windowSize.isAtLeastMedium) {
      return _narrow.buildTransitions(
        route,
        context,
        animation,
        secondaryAnimation,
        child,
      );
    }
    final still = MediaQuery.disableAnimationsOf(context);
    final come = still ? PageSnapped(animation) : pageCurve(animation);
    final sink = still
        ? PageSnapped(secondaryAnimation)
        : pageCurve(secondaryAnimation);
    final covered = _Covered(
      secondaryAnimation: secondaryAnimation,
      child: child,
    );
    return PanePages.around(context)
        ? _InPane(route: route, come: come, sink: sink, child: covered)
        : _OverTabs(come: come, sink: sink, child: covered);
  }
}

/// A page that, beside the rail or the sidebar, lets the page beneath show
/// above it, so that the two stack as cards; on phones it hides it, as
/// Flutter's [MaterialPage] does, and is one otherwise.
class const StackedPage<T>({
  /// What the page shows.
  required final Widget child,

  /// As [MaterialPage.maintainState].
  final bool maintainState = true,

  /// As [MaterialPage.fullscreenDialog].
  final bool fullscreenDialog = false,
  super.key,
  super.name,
  super.arguments,
  super.restorationId,
}) extends Page<T> {
  @override
  Route<T> createRoute(BuildContext context) => _StackedPageRoute<T>(
    page: this,
    // Decided as it opens: a window made narrower later keeps it.
    wide: context.windowSize.isAtLeastMedium,
  );
}

class _StackedPageRoute<T>({
  required StackedPage<T> page,
  required final bool wide,
}) extends PageRoute<T> with MaterialRouteTransitionMixin<T> {
  this : super(settings: page);

  /// The page as it is now: the navigator gives an open route another page
  /// of the same key (another project's, by the same path) as its settings.
  StackedPage<T> get _page => settings as StackedPage<T>;

  @override
  Widget buildContent(BuildContext context) => _page.child;

  @override
  bool get maintainState => _page.maintainState;

  @override
  bool get fullscreenDialog => _page.fullscreenDialog;

  @override
  bool get opaque => !wide;
}

/// How far below the top a card settles, and how round a card's corners
/// are, as the panel's.
const _cardTop = 12.0;
const _radius = 16.0;

/// How much narrower, at each side, the page beneath a card grows, and how
/// much it dims.
const _narrows = 12.0;
const _dims = 0.45;

/// A page of the tabs' panel: a card of its own, rising from below; a
/// [StackedPage] above another settling [_cardTop] below the top. Covered,
/// it narrows by [_narrows] at each side up to the panel's top, dimmed, so
/// that only its top edge shows above the card.
class const _InPane({
  required final PageRoute<dynamic> route,
  required final Animation<double> come,
  required final Animation<double> sink,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // A card where what is beneath shows: the first page of its navigator,
    // and one hiding what is beneath, fill the panel.
    final card = !route.opaque && !route.isFirst;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(_radius),
      side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
    );
    return AnimatedBuilder(
      animation: Listenable.merge([come, sink]),
      child: child,
      builder: (context, child) => LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          final top = card ? _cardTop : 0.0;
          final whole = Rect.fromLTWH(0, top, size.width, size.height - top);
          final v = come.value;
          final s = sink.value;
          final beneath = Rect.fromLTRB(
            _narrows,
            0,
            size.width - _narrows,
            size.height,
          );
          final rect = Rect.lerp(
            whole.translate(0, size.height * pageRisesFrom * (1 - v)),
            beneath,
            s,
          )!;
          return Listener(
            // What peeks out above the card is the page beneath's look
            // alone: a tap there is nobody's.
            behavior: HitTestBehavior.opaque,
            child: Stack(
              children: [
                Positioned.fromRect(
                  rect: rect,
                  // A fade and a path rather than an `Opacity` and a
                  // `ClipRRect`, which screens' tests look for as their own.
                  child: FadeTransition(
                    opacity: AlwaysStoppedAnimation(pageOpacity(v)),
                    child: DecoratedBox(
                      // The border alone, over the page: filled, it would
                      // hide it (the developer's, 19 Dec 2026).
                      decoration: ShapeDecoration(shape: shape),
                      position: DecorationPosition.foreground,
                      child: ClipPath(
                        clipper: ShapeBorderClipper(shape: shape),
                        child: OverflowBox(
                          alignment: Alignment.topLeft,
                          minWidth: whole.width,
                          maxWidth: whole.width,
                          minHeight: whole.height,
                          maxHeight: whole.height,
                          child: Transform.scale(
                            scale: rect.width / whole.width,
                            alignment: Alignment.topLeft,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                // The panel's colour beneath: a screen
                                // letting it show through would show the
                                // page beneath.
                                ColoredBox(color: scheme.surface),
                                child!,
                                IgnorePointer(
                                  child: ColoredBox(
                                    color: scheme.scrim.withValues(
                                      alpha: _dims * s,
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
              ],
            ),
          );
        },
      ),
    );
  }
}

/// A page over the tabs: rising whole from below, unless a `FramedScreen`
/// in it takes the motion over ([PageMotion]); covered, dimmed.
class const _OverTabs({
  required final Animation<double> come,
  required final Animation<double> sink,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<_OverTabs> createState() => _OverTabsState();
}

class _OverTabsState() extends State<_OverTabs> {
  final _claim = PageMotionClaim();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: Listenable.merge([widget.come, widget.sink]),
      child: PageMotion(
        come: widget.come,
        claim: _claim,
        child: widget.child,
      ),
      builder: (context, child) => _Rising(
        claim: _claim,
        come: widget.come.value,
        surface: scheme.surface,
        scrim: scheme.scrim.withValues(alpha: _dims * widget.sink.value),
        child: child,
      ),
    );
  }
}

/// Paints a page over the tabs where it has come to, on the panel's colour
/// (a screen letting it show through would show the page beneath), and
/// dimmed by [scrim]; where its frame took the motion over, as it is.
/// Decided as it paints, once the frame below has been built.
class const _Rising({
  required final PageMotionClaim claim,
  required final double come,
  required final Color surface,
  required final Color scrim,
  super.child,
}) extends SingleChildRenderObjectWidget {
  @override
  _RenderRising createRenderObject(BuildContext context) =>
      _RenderRising(claim: claim, come: come, surface: surface, scrim: scrim);

  @override
  void updateRenderObject(BuildContext context, _RenderRising renderObject) =>
      renderObject
        ..claim = claim
        ..come = come
        ..surface = surface
        ..scrim = scrim;
}

class _RenderRising({
  required var PageMotionClaim claim,
  required double come,
  required Color surface,
  required Color scrim,
}) extends RenderProxyBox {
  double _come = come;
  set come(double value) {
    if (value != _come) {
      _come = value;
      markNeedsPaint();
      markNeedsCompositingBitsUpdate();
    }
  }

  Color _surface = surface;
  set surface(Color value) {
    if (value != _surface) {
      _surface = value;
      markNeedsPaint();
    }
  }

  Color _scrim = scrim;
  set scrim(Color value) {
    if (value != _scrim) {
      _scrim = value;
      markNeedsPaint();
    }
  }

  bool get _moves => !claim.claimed;

  double get _shift => _moves ? size.height * pageRisesFrom * (1 - _come) : 0;

  int get _alpha =>
      _moves ? Color.getAlphaFromOpacity(pageOpacity(_come)) : 255;

  @override
  bool get alwaysNeedsCompositing => child != null && _alpha < 255;

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintOffset(
        offset: Offset(0, _shift),
        position: position,
        hitTest: (result, position) =>
            super.hitTestChildren(result, position: position),
      );

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      transform.translateByDouble(0, _shift, 0, 1);

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    final alpha = _alpha;
    if (child == null || alpha == 0) {
      layer = null;
      return;
    }
    void body(PaintingContext context, Offset offset) {
      final at = offset.translate(0, _shift);
      if (_moves) {
        context.canvas.drawRect(at & size, Paint()..color = _surface);
      }
      context.paintChild(child, at);
      if (_scrim.a > 0) {
        context.canvas.drawRect(offset & size, Paint()..color = _scrim);
      }
    }

    if (alpha == 255) {
      layer = null;
      body(context, offset);
    } else {
      layer = context.pushOpacity(
        offset,
        alpha,
        body,
        oldLayer: layer as OpacityLayer?,
      );
    }
  }
}

/// A page covered by another, seen only while it peeks out beneath it, or
/// shows as the one above comes and goes: no tap reaches it, a screen
/// reader skips it, and tests' finders count it offstage, as they do a page
/// hidden beneath an opaque one.
class const _Covered({
  required final Animation<double> secondaryAnimation,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: secondaryAnimation,
    child: child,
    builder: (context, child) => _SeenOnly(
      only: switch (secondaryAnimation.status) {
        AnimationStatus.forward || AnimationStatus.completed => true,
        _ => false,
      },
      child: child!,
    ),
  );
}

class const _SeenOnly({required final bool only, required final Widget child})
    extends StatelessWidget {
  @override
  StatelessElement createElement() => _SeenOnlyElement(this);

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: only,
    child: ExcludeSemantics(excluding: only, child: child),
  );
}

class _SeenOnlyElement(_SeenOnly super.widget) extends StatelessElement {
  @override
  void debugVisitOnstageChildren(ElementVisitor visitor) {
    // As Flutter's `Offstage` tells its child offstage.
    if (!(widget as _SeenOnly).only) {
      super.debugVisitOnstageChildren(visitor);
    }
  }
}
