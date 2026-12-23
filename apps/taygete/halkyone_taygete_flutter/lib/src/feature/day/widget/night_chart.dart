import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/model/day.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/widget/day_texts.dart';
import 'package:material_ui/material_ui.dart';

/// A night's phases over its length (ADR 0030, D37), drawn by hand as the
/// workouts' charts are: a row each for awake, REM, light and deep, the
/// time in each beside it.
class const NightChart({
  required final List<(Duration, SleepState)> phases,
  required final Duration length,
  super.key,
}) extends StatelessWidget {
  static const _rows = [
    SleepState.wake,
    SleepState.rem,
    SleepState.light,
    SleepState.deep,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colours = {
      SleepState.wake: scheme.tertiary,
      SleepState.rem: scheme.secondary,
      SleepState.light: scheme.primary.withValues(alpha: 0.55),
      SleepState.deep: scheme.primary,
    };
    final spans = _spans();
    final caption = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Semantics(
      label: [
        for (final state in _rows)
          '${sleepStateName(l10n, state)} ${hoursMinutes(l10n, _total(spans, state))}',
      ].join(', '),
      excludeSemantics: true,
      child: Column(
        children: [
          for (final state in _rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  SizedBox(
                    width: 56,
                    child: Text(sleepStateName(l10n, state), style: caption),
                  ),
                  Expanded(
                    child: SizedBox(
                      height: 16,
                      child: CustomPaint(
                        painter: _RowPainter(
                          [
                            for (final span in spans)
                              if (span.state == state) span,
                          ],
                          length: length,
                          colour: colours[state]!,
                          track: scheme.surfaceContainerHighest,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 72,
                    child: Text(
                      hoursMinutes(l10n, _total(spans, state)),
                      style: caption,
                      textAlign: TextAlign.end,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// Each phase from its start to the next one's, or the night's end; one
  /// whose state isn't known counted as awake.
  List<({Duration from, Duration to, SleepState state})> _spans() => [
    for (var i = 0; i < phases.length; i++)
      (
        from: phases[i].$1,
        to: i + 1 < phases.length ? phases[i + 1].$1 : length,
        state: phases[i].$2 == SleepState.unknown
            ? SleepState.wake
            : phases[i].$2,
      ),
  ];

  static Duration _total(
    List<({Duration from, Duration to, SleepState state})> spans,
    SleepState state,
  ) => spans
      .where((span) => span.state == state)
      .fold(Duration.zero, (sum, span) => sum + (span.to - span.from));
}

class _RowPainter(
  final List<({Duration from, Duration to, SleepState state})> _spans, {
  required final Duration length,
  required final Color colour,
  required final Color track,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(4)),
      Paint()..color = track,
    );
    final total = length.inSeconds;
    if (total <= 0) {
      return;
    }
    final paint = Paint()..color = colour;
    for (final span in _spans) {
      // Within the row, a pixel wide at least: Polar's last phase starts at
      // the night's very end, or after it, where clamping its right edge
      // between left + 1 and the width threw (the lower bound above the
      // upper), mid-paint, and left the rows below and the charts after
      // them drawn out of place (found 3 Nov 2026).
      final left = (span.from.inSeconds / total * size.width).clamp(
        0.0,
        size.width - 1,
      );
      final right = (span.to.inSeconds / total * size.width).clamp(
        left + 1,
        size.width,
      );
      canvas.drawRect(Rect.fromLTRB(left, 0, right, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(_RowPainter oldDelegate) =>
      !identical(oldDelegate._spans, _spans) ||
      oldDelegate.colour != colour ||
      oldDelegate.track != track;
}
