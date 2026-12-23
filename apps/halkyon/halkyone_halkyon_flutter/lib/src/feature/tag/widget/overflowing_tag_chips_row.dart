import 'package:halkyone_halkyon_core/feature/tag/model/tag.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/widget/tag_chip.dart';
import 'package:material_ui/material_ui.dart';

/// [tags] as chips on at most [maxLines] lines: as many as fit, then a chip
/// saying how many more there are. Every chip calls [onPressed].
class const OverflowingTagChipsRow({
  /// The tags, in the order shown.
  required final List<Tag> tags,

  /// Called on a tap on any chip.
  required final VoidCallback onPressed,

  /// The most lines the chips take.
  final int maxLines = 1,
  super.key,
}) extends StatelessWidget {
  /// A chip's width beside its label: its padding and border.
  static const _chrome = 34.0;

  /// The narrowest a chip is.
  static const _minWidth = 48.0;

  static const _spacing = 8.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style =
        Theme.of(context).textTheme.labelLarge ?? const TextStyle(fontSize: 14);
    return LayoutBuilder(
      builder: (context, constraints) {
        final widths = [for (final tag in tags) _width(tag.name, style)];
        final shown = _fitting(widths, constraints.maxWidth, (hidden) {
          return _width(l10n.tagChipsOverflow(hidden), style);
        });
        final hidden = tags.length - shown;
        return Wrap(
          spacing: _spacing,
          runSpacing: 8,
          children: [
            for (final tag in tags.take(shown))
              TagChip(tag: tag, onPressed: onPressed),
            if (hidden > 0)
              ActionChip(
                label: Text(l10n.tagChipsOverflow(hidden)),
                onPressed: onPressed,
              ),
          ],
        );
      },
    );
  }

  static double _width(String label, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: label, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final width = painter.width + _chrome;
    painter.dispose();
    return width < _minWidth ? _minWidth : width;
  }

  /// How many of the chips [widths] wide fit into [maxWidth], with room for
  /// the chip saying how many more there are, [overflowWidth] wide.
  int _fitting(
    List<double> widths,
    double maxWidth,
    double Function(int hidden) overflowWidth,
  ) {
    if (_fits(widths, maxWidth)) {
      return widths.length;
    }
    for (var shown = widths.length - 1; shown >= 0; shown--) {
      final trial = [
        ...widths.take(shown),
        overflowWidth(widths.length - shown),
      ];
      if (_fits(trial, maxWidth)) {
        return shown;
      }
    }
    return 0;
  }

  bool _fits(List<double> widths, double maxWidth) {
    var line = 1;
    var lineWidth = 0.0;
    for (final width in widths) {
      final wider = lineWidth == 0 ? width : lineWidth + _spacing + width;
      if (wider > maxWidth && lineWidth > 0) {
        line++;
        if (line > maxLines) {
          return false;
        }
        lineWidth = width;
      } else {
        lineWidth = wider;
      }
    }
    return true;
  }
}
