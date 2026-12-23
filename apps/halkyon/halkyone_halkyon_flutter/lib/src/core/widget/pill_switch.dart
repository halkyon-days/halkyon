import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Buttons between [values], one pill, the [current] one raised in it, each
/// named by [label]: the switch between a studyset's parts (what stands
/// beside them has underline tabs since 17 Nov 2026), and between a card
/// filter's kinds. Choosing another
/// ticks, as the navigation bar does; the current one again is [onChosen]
/// too.
class const PillSwitch<T>({
  required final List<T> values,
  required final T current,
  required final String Function(T value) label,
  required final ValueChanged<T> onChosen,
  super.key,
}) extends StatelessWidget {
  /// How high it is.
  static const height = 44.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final index = math.max(values.indexOf(current), 0);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Container(
          height: height,
          padding: const EdgeInsets.all(4),
          decoration: ShapeDecoration(
            shape: const StadiumBorder(),
            color: colors.surfaceContainerHighest,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth / values.length;
              return Stack(
                children: [
                  AnimatedPositioned(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    left: width * index,
                    width: width,
                    top: 0,
                    bottom: 0,
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        shape: const StadiumBorder(),
                        color: colors.surface,
                        shadows: [
                          BoxShadow(
                            color: colors.shadow.withValues(alpha: 0.12),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (final part in values)
                        Expanded(
                          child: Semantics(
                            button: true,
                            selected: part == current,
                            inMutuallyExclusiveGroup: true,
                            child: InkWell(
                              customBorder: const StadiumBorder(),
                              onTap: () {
                                if (part != current) {
                                  unawaited(HapticFeedback.selectionClick());
                                }
                                onChosen(part);
                              },
                              child: Center(
                                child: CutText(
                                  label(part),
                                  maxLines: 1,
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    fontWeight: part == current
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: part == current
                                        ? colors.onSurface
                                        : colors.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
