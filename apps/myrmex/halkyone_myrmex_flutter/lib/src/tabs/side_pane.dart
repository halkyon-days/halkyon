import 'dart:async';
import 'dart:math';

import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/pane_widths.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// [main] with [pane] beside it on the right, the line between them dragged
/// to widen one or the other (ADR 0033, D33): the pane from [SidePane.least]
/// wide, [main] keeping [SidePane.mainLeast], the width kept in [widths] as
/// [kind]'s, [fallback] until one is chosen. A window too narrow for what was
/// chosen shows less of it, and the choice stays. A [pane] coming and
/// going comes in and goes as halkyone_ui's panes do ([PaneReveal], the
/// developer's, 17 Nov 2026), [main] keeping its state either way.
class const SidePane({
  required final SidePaneKind kind,
  required final PaneWidths widths,
  required final double fallback,
  required final Widget main,

  /// The pane; none where null.
  required final Widget? pane,

  super.key,
}) extends StatefulWidget {
  /// The narrowest a pane gets.
  static const least = 300.0;

  /// The narrowest a pane leaves what is beside it.
  static const mainLeast = 360.0;

  /// How wide the line can be taken hold of.
  static const grip = 9.0;

  /// A step of the keyboard or a screen reader.
  static const _step = 20.0;

  /// The key of the line.
  static ValueKey<String> gripKey(SidePaneKind kind) =>
      ValueKey('pane-grip-${kind.name}');

  @override
  State<SidePane> createState() => _SidePaneState();
}

class _SidePaneState() extends State<SidePane> {
  var _hovered = false;
  var _dragging = false;

  /// What may be chosen in [available]; never more than leaves any of it.
  static double _fit(double width, double available) {
    final most = max(SidePane.least, available - SidePane.mainLeast);
    return min(width.clamp(SidePane.least, most), max(available - 1, 0));
  }

  void _to(double width, double available) =>
      widget.widths.drag(widget.kind, _fit(width, available));

  /// Where the line is taken hold of, the pane [width] wide in [available].
  Widget _grip(BuildContext context, double width, double available) =>
      Semantics(
        label: AppLocalizations.of(context).paneResize,
        onIncrease: () => _to(width + SidePane._step, available),
        onDecrease: () => _to(width - SidePane._step, available),
        child: MouseRegion(
          cursor: SystemMouseCursors.resizeColumn,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: (_) => setState(() => _dragging = true),
            onHorizontalDragUpdate: (details) => _to(
              (widget.widths.of(widget.kind) ?? width) - details.delta.dx,
              available,
            ),
            onHorizontalDragEnd: (_) {
              setState(() => _dragging = false);
              unawaited(widget.widths.save());
            },
            onHorizontalDragCancel: () => setState(() => _dragging = false),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth;
        return ListenableBuilder(
          listenable: widget.widths,
          // Outside, so that a drag doesn't build what is beside the line.
          child: widget.main,
          builder: (context, main) {
            final width = _fit(
              widget.widths.of(widget.kind) ?? widget.fallback,
              available,
            );
            final pane = widget.pane;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: main!),
                PaneReveal(
                  width: width + 1,
                  child: pane == null
                      ? null
                      : Stack(
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                VerticalDivider(
                                  width: 1,
                                  color: _hovered || _dragging
                                      ? scheme.primary
                                      : null,
                                ),
                                SizedBox(width: width, child: pane),
                              ],
                            ),
                            // On the line and the pane's edge, coming and
                            // going with it.
                            Positioned(
                              key: SidePane.gripKey(widget.kind),
                              top: 0,
                              bottom: 0,
                              left: 0,
                              width: SidePane.grip,
                              child: _grip(context, width, available),
                            ),
                          ],
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
