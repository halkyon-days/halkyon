import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Icons of our own, drawn to Lucide's rules (lucide.dev/contribute/icons)
/// so they stand among Lucide's: paths in a square of 24 units, at least a
/// unit from its edge, stroked 2 units wide with round caps and joins, 2
/// units apart. Their SVGs, which these are written from, are in
/// `icons/` (chosen by the developer, 17 Nov 2026).
abstract final class HalkyonIcons() {
  /// Two cards, a question on the front one, the back one tilted on its
  /// right: the cards' fronts come first (the front/back switch while off;
  /// the mirror of [cardsCheck] but for its mark, as Vaia's, 17 Nov 2026).
  static const cardsQuestion = HalkyonIconData(_cardsQuestion);

  /// Two cards, a check on the front one, the back one tilted on its left:
  /// the cards' backs come first (the front/back switch while on).
  static const cardsCheck = HalkyonIconData(_cardsCheck);

  /// 文 with a small カ raised beside it, as a reading over a kanji:
  /// furigana.
  static const furigana = HalkyonIconData(_furigana);

  /// 文 with a small ǎ raised beside it, a tone marked: pinyin (17 Nov
  /// 2026).
  static const pinyin = HalkyonIconData(_pinyin);

  /// 文 with a small ㄅ raised beside it, zhuyin's first sign: zhuyin, as
  /// Taiwan reads (17 Nov 2026).
  static const zhuyin = HalkyonIconData(_zhuyin);

  /// 文 with a small ㅎ raised beside it: a Korean reading over Hanja (17
  /// Nov 2026).
  static const hangul = HalkyonIconData(_hangul);

  /// A closed book from the front, a line along its spine, its pages
  /// showing beneath and beside the cover (after Material's book_4; the
  /// developer's feedback of 18 Dec 2026): the Library while another tab
  /// shows.
  static const bookClosed = HalkyonIconData(_bookClosed);

  /// The book open, its two pages sloping down to the spine, as if seen
  /// from a little above (after Material's book_5): the Library chosen.
  static const bookOpen = HalkyonIconData(_bookOpen);
}

/// The book's parts as it opens by [t], from closed at 0 to open at 1: the
/// pages to the right of the spine and the cover swinging over it to the
/// left, in `outline`; the spine's line and the pages showing beneath the
/// closed cover, fading as it opens, in `closedOnly`.
({Path outline, Path closedOnly}) _book(double t) {
  // The spine moves from the closed book's left edge to the middle, the
  // pages narrowing as they slope down to it.
  final spine = 4 + 8 * t;
  final width = 12 - 2.5 * t;
  final top = 2 + t;
  final bottom = 17 + 2 * t;
  final spineTop = top + 2.5 * t;
  final spineBottom = bottom + 2 * t;
  final pages = Path()
    ..moveTo(spine, spineTop)
    ..lineTo(spine + width, top)
    ..lineTo(spine + width, bottom)
    ..lineTo(spine, spineBottom)
    ..close();
  // The cover turns about the spine, lifted a little while it stands up.
  final angle = math.pi * t;
  final edge = spine + width * math.cos(angle);
  final lift = 1.5 * math.sin(angle);
  final cover = Path()
    ..moveTo(spine, spineTop)
    ..lineTo(edge, top - lift)
    ..lineTo(edge, bottom - lift)
    ..lineTo(spine, spineBottom)
    ..close();
  return (
    outline: pages..addPath(cover, Offset.zero),
    closedOnly: Path()
      ..moveTo(spine + 4, top)
      ..lineTo(spine + 4, bottom)
      ..moveTo(spine + 3, 21)
      ..lineTo(spine + width + 4, 21)
      ..lineTo(spine + width + 4, 6),
  );
}

Path _bookClosed() {
  final (:outline, :closedOnly) = _book(0);
  return outline..addPath(closedOnly, Offset.zero);
}

Path _bookOpen() => _book(1).outline;

/// The back card, tilted 16° and left out within 2 units of the front, on
/// its left; on its right, mirrored, where [right].
Path _backCard({bool right = false}) {
  double x(double x) => right ? 24 - x : x;
  // Mirrored, its corners turn the other way.
  return Path()
    ..moveTo(x(4.991), 14.203)
    ..lineTo(x(2.979), 7.186)
    ..arcToPoint(
      Offset(x(4.35), 4.712),
      radius: const Radius.circular(2),
      clockwise: !right,
    )
    ..lineTo(x(12.04), 2.507)
    ..arcToPoint(
      Offset(x(14.514), 3.879),
      radius: const Radius.circular(2),
      clockwise: !right,
    )
    ..lineTo(x(14.541), 3.975);
}

/// The front card, 12 wide, its middle at [middle].
Path _frontCard(double middle) => Path()
  ..addRRect(
    RRect.fromLTRBR(middle - 6, 8, middle + 6, 22, const Radius.circular(2)),
  );

/// A question mark on a front card whose middle is at [middle].
Path _question(double middle) => Path()
  ..moveTo(middle - 1.75, 13.5)
  ..arcToPoint(
    Offset(middle + 0.75, 15.1),
    radius: const Radius.circular(1.75),
    largeArc: true,
  )
  ..cubicTo(middle + 0.3, 15.3, middle, 15.6, middle, 16)
  ..moveTo(middle, 19)
  ..lineTo(middle + 0.01, 19);

/// A check on a front card whose middle is at [middle].
Path _check(double middle) => Path()
  ..moveTo(middle - 2.5, 15)
  ..lineTo(middle - 0.5, 17)
  ..lineTo(middle + 3.5, 13);

/// Where the front card's middle is in [HalkyonIcons.cardsQuestion], and
/// in [HalkyonIcons.cardsCheck].
const _questionMiddle = 9.0;
const _checkMiddle = 15.0;

Path _cardsQuestion() => _backCard(right: true)
  ..addPath(_frontCard(_questionMiddle), Offset.zero)
  ..addPath(_question(_questionMiddle), Offset.zero);

Path _cardsCheck() => _backCard()
  ..addPath(_frontCard(_checkMiddle), Offset.zero)
  ..addPath(_check(_checkMiddle), Offset.zero);

/// 文 in a superscript's proportions, as Lucide's `superscript` sets its
/// x: room at the upper right for a reading.
Path _wen() => Path()
  ..moveTo(3, 12)
  ..lineTo(14, 12)
  ..moveTo(8, 9)
  ..lineTo(9, 9)
  ..moveTo(5.5, 15)
  ..lineTo(11.5, 21)
  ..moveTo(4.5, 21)
  ..lineTo(10.5, 15)
  ..lineTo(12.5, 12);

Path _furigana() => _wen()
  ..moveTo(16, 4.5)
  ..lineTo(21.5, 4.5)
  ..lineTo(21.5, 8)
  ..arcToPoint(const Offset(19.5, 10), radius: const Radius.circular(2))
  ..moveTo(19, 2.5)
  ..cubicTo(19, 5, 18, 6.5, 16, 8);

Path _pinyin() => _wen()
  ..addOval(Rect.fromCircle(center: const Offset(19, 8.25), radius: 2))
  ..moveTo(21, 6.25)
  ..lineTo(21, 10.25)
  ..moveTo(17, 2)
  ..lineTo(19, 4)
  ..lineTo(21, 2);

Path _zhuyin() => _wen()
  ..moveTo(17, 2.5)
  ..lineTo(17, 5.5)
  ..lineTo(21, 6)
  ..cubicTo(21, 8, 20, 9.5, 18.5, 10);

Path _hangul() => _wen()
  ..moveTo(18, 2)
  ..lineTo(19, 2)
  ..moveTo(16, 4.5)
  ..lineTo(21, 4.5)
  ..addOval(Rect.fromCircle(center: const Offset(18.5, 8), radius: 1.5));

/// An icon of [HalkyonIcons]: its outline in a square of 24 units, as
/// Lucide's SVGs give theirs.
class const HalkyonIconData(
  /// Makes the outline.
  final Path Function() outline,
);

/// Draws [icon] as [Icon] draws Lucide's: sized and coloured by the
/// [IconTheme] unless given, where its outline is, as Lucide's font draws
/// its glyphs where their SVGs are (`copy` measured, 17 Nov 2026).
class const HalkyonIcon(
  final HalkyonIconData icon, {
  final double? size,
  final Color? color,

  /// What a screen reader says; nothing without one, as for an [Icon].
  final String? semanticLabel,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final side = size ?? theme.size ?? 24;
    final ink =
        color ??
        (theme.color ?? const Color(0xFF000000)).withValues(
          alpha: (theme.color?.a ?? 1) * (theme.opacity ?? 1),
        );
    return Semantics(
      label: semanticLabel,
      excludeSemantics: semanticLabel == null,
      child: ExcludeSemantics(
        child: CustomPaint(
          size: Size.square(side),
          painter: HalkyonIconPainter(icon, ink),
        ),
      ),
    );
  }
}

/// Strokes a [HalkyonIconData] in [color], scaled to the canvas.
class const HalkyonIconPainter(
  final HalkyonIconData icon,
  final Color color,
) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.width / 24, size.height / 24)
      ..drawPath(
        icon.outline(),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = color,
      );
  }

  @override
  bool shouldRepaint(HalkyonIconPainter oldDelegate) =>
      oldDelegate.icon != icon || oldDelegate.color != color;
}

/// The front/back switch's icon (the developer's, 17 Nov 2026, as Vaia's):
/// [HalkyonIcons.cardsQuestion] while the cards' fronts come first,
/// [HalkyonIcons.cardsCheck] once their backs do. Switched, it turns in
/// [duration]: the front card flips, squeezing to nothing and opening
/// again with the other mark, as it moves to its other place, while the
/// back card fades out and comes back on the other side. At once where
/// animations are switched off.
class const FlashcardSidesIcon({
  /// Whether the cards' backs come first.
  required final bool backFirst,

  /// As [HalkyonIcon]'s.
  final double? size,
  final Color? color,
  final String? semanticLabel,
  super.key,
}) extends StatefulWidget {
  /// How long it takes to turn.
  static const duration = Duration(milliseconds: 180);

  @override
  State<FlashcardSidesIcon> createState() => _FlashcardSidesIconState();
}

class _FlashcardSidesIconState()
    extends State<FlashcardSidesIcon>
    with SingleTickerProviderStateMixin {
  /// From the fronts first, at 0, to the backs first, at 1.
  late final _turn = AnimationController(
    vsync: this,
    duration: FlashcardSidesIcon.duration,
    value: widget.backFirst ? 1 : 0,
  );

  @override
  void didUpdateWidget(FlashcardSidesIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.backFirst == widget.backFirst) {
      return;
    }
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _turn.value = widget.backFirst ? 1 : 0;
    } else if (widget.backFirst) {
      _turn.forward();
    } else {
      _turn.reverse();
    }
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final side = widget.size ?? theme.size ?? 24;
    final ink =
        widget.color ??
        (theme.color ?? const Color(0xFF000000)).withValues(
          alpha: (theme.color?.a ?? 1) * (theme.opacity ?? 1),
        );
    return Semantics(
      label: widget.semanticLabel,
      excludeSemantics: widget.semanticLabel == null,
      child: ExcludeSemantics(
        child: CustomPaint(
          size: Size.square(side),
          painter: _FlashcardSidesPainter(_turn, ink),
        ),
      ),
    );
  }
}

/// Paints [FlashcardSidesIcon] where [turn] has it: either icon at rest,
/// the cards turning between.
class _FlashcardSidesPainter(
  final Animation<double> turn,
  final Color color,
) extends CustomPainter {
  this : super(repaint: turn);

  @override
  void paint(Canvas canvas, Size size) {
    final value = turn.value;
    if (value <= 0 || value >= 1) {
      HalkyonIconPainter(
        value >= 1 ? HalkyonIcons.cardsCheck : HalkyonIcons.cardsQuestion,
        color,
      ).paint(canvas, size);
      return;
    }
    final t = Curves.easeInOut.transform(value);
    Paint stroke(double opacity) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color.withValues(alpha: color.a * opacity);
    canvas.scale(size.width / 24, size.height / 24);
    // The back card fades out where it was, and in on the other side.
    final over = t >= 0.5;
    canvas.drawPath(
      _backCard(right: !over),
      stroke(over ? 2 * t - 1 : 1 - 2 * t),
    );
    // The front card turns about its middle, moving to its other place,
    // with the other mark from halfway on.
    final middle = _questionMiddle + (_checkMiddle - _questionMiddle) * t;
    final squeeze = (1 - 2 * t).abs();
    if (squeeze < 0.01) {
      return;
    }
    canvas
      ..save()
      ..translate(middle, 0)
      ..scale(squeeze, 1)
      ..translate(-middle, 0)
      ..drawPath(
        _frontCard(middle)
          ..addPath(over ? _check(middle) : _question(middle), Offset.zero),
        stroke(1),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_FlashcardSidesPainter oldDelegate) =>
      oldDelegate.turn != turn || oldDelegate.color != color;
}

/// The Library's book (the developer's feedback of 18 Dec 2026, as Vaia's):
/// [HalkyonIcons.bookOpen] while [open], else [HalkyonIcons.bookClosed],
/// its cover swinging open or shut over [duration] as it changes. A tab's
/// chosen and other icons are built apart, so it also swings as it first
/// shows where the last book shown stood the other way; at once where
/// animations are switched off.
class const OpeningBookIcon({
  /// Whether the book is open.
  required final bool open,

  /// As [HalkyonIcon]'s.
  final double? size,
  final Color? color,
  final String? semanticLabel,
  super.key,
}) extends StatefulWidget {
  /// How long it takes to open or close.
  static const duration = Duration(milliseconds: 320);

  @override
  State<OpeningBookIcon> createState() => _OpeningBookIconState();
}

class _OpeningBookIconState()
    extends State<OpeningBookIcon>
    with SingleTickerProviderStateMixin {
  /// Whether the last book shown was open, wherever: the chosen tab's icon
  /// and the other are two widgets, the one replacing the other.
  static bool? _lastOpen;

  late final _opening = AnimationController(
    vsync: this,
    duration: OpeningBookIcon.duration,
    value: (_lastOpen ?? widget.open) ? 1 : 0,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _goTo(widget.open);
  }

  @override
  void didUpdateWidget(OpeningBookIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    _goTo(widget.open);
  }

  void _goTo(bool open) {
    // Made before the last book shown is noted: it starts from there.
    final opening = _opening;
    _lastOpen = open;
    final target = open ? 1.0 : 0.0;
    if (opening.value == target) {
      return;
    }
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      opening.value = target;
    } else {
      opening.animateTo(target, curve: Curves.easeInOut);
    }
  }

  @override
  void dispose() {
    _opening.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final side = widget.size ?? theme.size ?? 24;
    final ink =
        widget.color ??
        (theme.color ?? const Color(0xFF000000)).withValues(
          alpha: (theme.color?.a ?? 1) * (theme.opacity ?? 1),
        );
    return Semantics(
      label: widget.semanticLabel,
      excludeSemantics: widget.semanticLabel == null,
      child: ExcludeSemantics(
        child: CustomPaint(
          size: Size.square(side),
          painter: _OpeningBookPainter(_opening, ink),
        ),
      ),
    );
  }
}

/// Paints [OpeningBookIcon] as far open as [opening] has it.
class _OpeningBookPainter(
  final Animation<double> opening,
  final Color color,
) extends CustomPainter {
  this : super(repaint: opening);

  @override
  void paint(Canvas canvas, Size size) {
    final t = opening.value;
    if (t <= 0 || t >= 1) {
      HalkyonIconPainter(
        t >= 1 ? HalkyonIcons.bookOpen : HalkyonIcons.bookClosed,
        color,
      ).paint(canvas, size);
      return;
    }
    Paint stroke(double opacity) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color.withValues(alpha: color.a * opacity);
    final (:outline, :closedOnly) = _book(t);
    canvas
      ..scale(size.width / 24, size.height / 24)
      ..drawPath(outline, stroke(1))
      ..drawPath(closedOnly, stroke(1 - t));
  }

  @override
  bool shouldRepaint(_OpeningBookPainter oldDelegate) =>
      oldDelegate.opening != opening || oldDelegate.color != color;
}
