import 'package:flutter/foundation.dart';
import 'package:halkyone_halkyon_flutter/src/core/theme/halkyon_colors.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/bloc/study_session_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:material_ui/material_ui.dart';

/// The colour of [rating], as buttons and progress show it.
Color ratingColor(BuildContext context, Rating rating) {
  final colors = Theme.of(context).halkyonColors;
  return switch (rating) {
    Rating.again => colors.fsrsAgain,
    Rating.hard => colors.fsrsHard,
    Rating.good => colors.fsrsGood,
    Rating.easy => colors.fsrsEasy,
  };
}

/// The round's progress in spaced repetition: a pill per card, in round
/// order. Done cards are filled with their rating's colour, cards coming
/// back in a muted one, the card on screen ringed (and muted too when it
/// is back), the rest grey; a card that came only past the day's limits
/// outlined until it is rated (the developer's list of 17 Dec 2026).
///
/// It moves as Vaia's does (the developer's, 2 Dec 2026): the cards done,
/// which lead the round, share one ring, which stretches over a card as it
/// is done while the ring of the card on screen moves on to the next; a
/// pill takes its new colour gradually, and a card going back into the
/// round slides to its new place as the others close up behind it.
class const PillProgress({required final List<RoundPill> pills, super.key})
    extends StatefulWidget {
  /// How long a change takes.
  static const duration = Duration(milliseconds: 350);

  @override
  State<PillProgress> createState() => _PillProgressState();
}

class _PillProgressState()
    extends State<PillProgress>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: PillProgress.duration,
    value: 1,
  );
  late final _progress = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeInOutCubic,
  );

  /// What showed when the change under way began, as fractions of the bar.
  _PillsShown? _from;

  @override
  void didUpdateWidget(PillProgress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (listEquals(oldWidget.pills, widget.pills)) {
      return;
    }
    // From wherever the last change had come to.
    _from = _PillsShown.between(
      _from,
      _PillsShown.of(oldWidget.pills),
      _progress.value,
    );
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    Color fill(RoundPill pill) => switch (pill) {
      (state: PillState.done, rating: final rating?, id: _, extra: _) =>
        ratingColor(
          context,
          rating,
        ),
      (
        state: PillState.again || PillState.active,
        rating: final rating?,
        id: _,
        extra: _,
      ) =>
        Color.alphaBlend(
          ratingColor(context, rating).withValues(alpha: 0.5),
          colors.surface,
        ),
      _ => colors.outline,
    };
    return SizedBox(
      height: _PillPainter.height,
      child: AnimatedBuilder(
        animation: _progress,
        builder: (context, _) => CustomPaint(
          size: Size.infinite,
          painter: _PillPainter(
            from: _from,
            to: _PillsShown.of(widget.pills),
            t: _progress.value,
            fill: fill,
            pills: widget.pills,
            ring: colors.onSurface,
            groupRing: colors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

/// Where each card's pill stands along the bar (its index as a share of
/// the round, its start and width), and where the rings are, as fractions
/// of the bar's width, so that a round of another length still moves.
final class const _PillsShown({
  required final Map<String, double> starts,
  required final double width,
  required final Map<String, RoundPill> states,

  /// Where the cards done end: 0 for none.
  required final double doneEnd,

  /// Where the card on screen starts; null for none.
  required final double? active,
}) {
  /// Where [pills] stand once settled.
  factory of(List<RoundPill> pills) {
    final active = pills.indexWhere((pill) => pill.state == PillState.active);
    final share = pills.isEmpty ? 0.0 : 1 / pills.length;
    return _PillsShown(
      starts: {
        for (final (index, pill) in pills.indexed) pill.id: index * share,
      },
      width: share,
      states: {for (final pill in pills) pill.id: pill},
      doneEnd:
          pills.takeWhile((pill) => pill.state == PillState.done).length *
          share,
      active: active < 0 ? null : active * share,
    );
  }

  /// Part of the way from [from] (or [old] when nothing was moving) to the
  /// pills of [old]'s successor: what showed at [t] of the last change.
  factory between(_PillsShown? from, _PillsShown old, double t) {
    if (from == null || t >= 1) {
      return old;
    }
    double at(double a, double b) => a + (b - a) * t;
    final active = old.active;
    return _PillsShown(
      starts: {
        for (final MapEntry(:key, :value) in old.starts.entries)
          key: at(from.starts[key] ?? value, value),
      },
      width: at(from.width, old.width),
      states: old.states,
      doneEnd: at(from.doneEnd, old.doneEnd),
      active: active == null ? null : at(from.active ?? active, active),
    );
  }
}

class _PillPainter({
  required final _PillsShown? from,
  required final _PillsShown to,
  required final double t,
  required final Color Function(RoundPill) fill,
  required final List<RoundPill> pills,
  required final Color ring,
  required final Color groupRing,
}) extends CustomPainter {
  /// The pill's own height, the ring's room around it, and so the bar's.
  static const pillHeight = 8.0;
  static const ringGap = 3.0;
  static const height = pillHeight + 2 * ringGap + 2;
  static const gap = 10.0;

  double _at(double a, double b) => a + (b - a) * t;

  @override
  void paint(Canvas canvas, Size size) {
    if (pills.isEmpty) {
      return;
    }
    // Room for the rings at both ends, a gap between pills.
    const inset = ringGap + 1;
    final usable = size.width - 2 * inset + gap;
    double x(double fraction) => inset + fraction * usable;
    final pillWidth = _at(from?.width ?? to.width, to.width) * usable - gap;
    final top = (size.height - pillHeight) / 2;
    const radius = Radius.circular(pillHeight / 2);

    for (final pill in pills) {
      final start = _at(
        from?.starts[pill.id] ?? to.starts[pill.id]!,
        to.starts[pill.id]!,
      );
      final before = from?.states[pill.id];
      final color = before == null
          ? fill(pill)
          : Color.lerp(fill(before), fill(pill), t)!;
      // Past the day's limits and not rated yet: outlined, not filled.
      final outlined = pill.extra && pill.rating == null;
      const inset = 0.75;
      canvas.drawRRect(
        RRect.fromLTRBR(
          x(start) + (outlined ? inset : 0),
          top + (outlined ? inset : 0),
          x(start) + pillWidth - (outlined ? inset : 0),
          top + pillHeight - (outlined ? inset : 0),
          radius,
        ),
        outlined
            ? (Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 2 * inset
                ..color = color)
            : (Paint()..color = color),
      );
    }

    void ringAround(double left, double right, Color color) {
      if (right - left <= 0) {
        return;
      }
      canvas.drawRRect(
        RRect.fromLTRBR(
          left - ringGap,
          top - ringGap,
          right + ringGap,
          top + pillHeight + ringGap,
          const Radius.circular(pillHeight / 2 + ringGap),
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = color,
      );
    }

    // The cards done, in one ring stretching as each is done.
    final doneEnd = _at(from?.doneEnd ?? to.doneEnd, to.doneEnd);
    if (doneEnd > 0) {
      ringAround(x(0), x(doneEnd) - gap, groupRing);
    }
    // The card on screen, its ring moving on to the next.
    final active = to.active;
    if (active != null) {
      final start = _at(from?.active ?? active, active);
      ringAround(x(start), x(start) + pillWidth, ring);
    }
  }

  @override
  bool shouldRepaint(_PillPainter oldDelegate) =>
      t != oldDelegate.t ||
      !identical(to, oldDelegate.to) ||
      ring != oldDelegate.ring ||
      groupRing != oldDelegate.groupRing;
}

/// The round's progress while cramming: one bar split by how many cards got
/// each rating, the cards still to rate grey at its end.
class const CramProgress({
  required final Map<Rating, int> tally,
  required final int unrated,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox(
        height: 8,
        child: Row(
          children: [
            for (final rating in Rating.values)
              if ((tally[rating] ?? 0) > 0)
                Expanded(
                  flex: tally[rating]!,
                  child: ColoredBox(color: ratingColor(context, rating)),
                ),
            if (unrated > 0)
              Expanded(
                flex: unrated,
                child: ColoredBox(color: colors.outline),
              ),
          ],
        ),
      ),
    );
  }
}
