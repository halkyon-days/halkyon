import 'dart:math' as math;

import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_navigation.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Where a studyset sits, on one line: "📖 › Japanese › Kana › Hiragana",
/// the library as the Library tab's icon, named by its tooltip (as Todo's
/// path starts at its project's icon, Myrmex's ADR 0033, D13), the other
/// steps as plain links in a muted colour, the studyset itself last, bold
/// in the primary colour.
///
/// Every step before it goes back up there ([goUpTo]): the screens behind
/// a studyset are its path, so going up closes the screens above, as the
/// back button does one at a time. When the line doesn't fit, the first
/// steps fold into a "…" that lists them, nearest first; the studyset itself
/// always shows. Every step is a target [minTarget] high, as Material asks
/// of anything tapped, though its text is smaller.
class const StudysetBreadcrumb({
  /// The studysets it sits in, from the top level down.
  required final List<Studyset> ancestors,

  /// The studyset.
  required final Studyset current,

  /// All the person's studysets, to open a step anew where its screen isn't
  /// beneath.
  required final List<Studyset> all,

  /// What ends the line, after the path.
  final Widget? trailing,

  /// Whether the steps lead anywhere: not while something runs that leaving
  /// would cut off, as an import.
  final bool enabled = true,
  super.key,
}) extends StatelessWidget {
  /// The room around a separator, on each side.
  static const _separatorPadding = 6.0;

  /// How high every step is, to tap.
  static const minTarget = 48.0;

  /// How wide a step shown as its icon is.
  static const _iconWidth = 32.0;

  /// How far before the screen's end the line ends when [trailing] ends it.
  static const trailingEndPadding = 8.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final base = theme.textTheme.bodyMedium ?? const TextStyle();
    final muted = base.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final active = base.copyWith(
      color: theme.colorScheme.primary,
      fontWeight: FontWeight.w600,
    );
    final steps = <_Step>[
      _Step(
        l10n.libraryTitle,
        enabled ? () => goUpTo(context, null, all) : null,
        icon: LucideIcons.book,
      ),
      for (final ancestor in ancestors)
        _Step(
          ancestor.content.title,
          enabled ? () => goUpTo(context, ancestor.id, all) : null,
        ),
    ];
    Widget separator() => Padding(
      padding: const EdgeInsets.symmetric(horizontal: _separatorPadding),
      child: Text('›', style: muted),
    );
    final trailing = this.trailing;
    final path = LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context);
        double widthOf(String label, TextStyle style) {
          final painter = TextPainter(
            text: TextSpan(text: label, style: style),
            maxLines: 1,
            textDirection: Directionality.of(context),
            textScaler: scale,
          )..layout();
          final width = painter.width;
          painter.dispose();
          return width;
        }

        final separatorWidth = widthOf('›', muted) + 2 * _separatorPadding;
        final widths = [
          for (final step in steps)
            if (step.icon == null) widthOf(step.label, muted) else _iconWidth,
        ];
        final currentWidth = widthOf(current.content.title, active);
        const foldWidth = _Fold.width;
        // Fold the first steps away until the rest fits; at the least, the
        // fold and the studyset itself remain.
        var folded = 0;
        double widthFrom(int first) =>
            (first > 0 ? foldWidth + separatorWidth : 0) +
            widths.skip(first).fold(0.0, (sum, w) => sum + w) +
            (steps.length - first) * separatorWidth +
            currentWidth;
        while (folded < steps.length &&
            widthFrom(folded) > constraints.maxWidth) {
          folded++;
        }
        return Row(
          children: [
            if (folded > 0) ...[
              _Fold(
                steps: steps.take(folded).toList().reversed.toList(),
                style: muted,
                hover: muted.copyWith(color: active.color),
              ),
              separator(),
            ],
            for (final step in steps.skip(
              math.min(folded, steps.length),
            )) ...[
              MouseRegion(
                cursor: step.onTap == null
                    ? MouseCursor.defer
                    : SystemMouseCursors.click,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: step.onTap,
                  child: switch (step.icon) {
                    final icon? => Tooltip(
                      message: step.label,
                      child: SizedBox(
                        width: _iconWidth,
                        height: minTarget,
                        child: Icon(icon, size: 18, color: muted.color),
                      ),
                    ),
                    null => ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: minTarget),
                      child: Center(
                        widthFactor: 1,
                        child: Text(step.label, maxLines: 1, style: muted),
                      ),
                    ),
                  },
                ),
              ),
              separator(),
            ],
            Flexible(
              child: CutText(
                current.content.title,
                maxLines: 1,
                style: active,
              ),
            ),
          ],
        );
      },
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        trailing == null ? 16 : trailingEndPadding,
        0,
      ),
      child: Row(
        children: [
          Expanded(child: path),
          if (trailing != null) ...[const SizedBox(width: 8), trailing],
        ],
      ),
    );
  }
}

/// A step of the way, and where it leads; nowhere while null. One with an
/// [icon] shows it, its [label] the tooltip, and both in the fold's menu.
class const _Step(
  final String label,
  final VoidCallback? onTap, {
  final IconData? icon,
});

/// The steps that didn't fit, behind a "…" that turns primary under the
/// pointer, nearest first in its menu; a square target as high as a step.
class const _Fold({
  required final List<_Step> steps,
  required final TextStyle style,
  required final TextStyle hover,
}) extends StatefulWidget {
  /// How wide it is.
  static const width = StudysetBreadcrumb.minTarget;

  @override
  State<_Fold> createState() => _FoldState();
}

class _FoldState() extends State<_Fold> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) => MenuAnchor(
    menuChildren: [
      for (final step in widget.steps)
        MenuItemButton(
          onPressed: step.onTap,
          leadingIcon: step.icon == null ? null : Icon(step.icon),
          child: Text(step.label),
        ),
    ],
    builder: (context, menu, _) => MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => menu.isOpen ? menu.close() : menu.open(),
        child: SizedBox.square(
          dimension: _Fold.width,
          child: Center(
            child: Text('…', style: _hovered ? widget.hover : widget.style),
          ),
        ),
      ),
    ),
  );
}
