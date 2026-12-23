import 'package:halkyone_ui/src/widget/cut_text.dart';
import 'package:material_ui/material_ui.dart';

/// A title with an optional kicker above it: a short qualifier, uppercased,
/// letter-spaced and in the primary colour, such as a collection's secondary
/// title. Without a kicker the title shows alone.
///
/// The title's style is the caller's, to suit each surface (a card, a list
/// row, an app bar); the kicker looks the same everywhere.
class const TitleWithKicker({
  /// The title.
  required final String title,

  /// The kicker; none when null or empty.
  final String? kicker,

  /// The title's style.
  final TextStyle? titleStyle,

  /// The lines the title may take before it is cut short.
  final int titleMaxLines = 2,

  /// Beside the title, usually an action. It lines up with the title's
  /// first line rather than with the kicker, and the title takes the rest
  /// of the width.
  final Widget? trailing,

  /// Shown on hovering the title with a mouse, as the whole of a title cut
  /// short; never on touch, where a long press means something else.
  final String? tooltip,

  /// Keeps the kicker's line free when there is no kicker, so titles (and
  /// their [trailing] actions) side by side line up whether or not each has
  /// one, as in a grid of cards.
  final bool reserveKickerSpace = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final kickerStyle = theme.textTheme.labelSmall?.copyWith(
      color: theme.colorScheme.primary,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.6,
    );
    final kicker = this.kicker;
    final hasKicker = kicker != null && kicker.isNotEmpty;
    final text = CutText(
      title,
      style: titleStyle,
      maxLines: titleMaxLines,
    );
    final titleText = switch (tooltip) {
      final message? => Tooltip(
        message: message,
        triggerMode: TooltipTriggerMode.manual,
        child: text,
      ),
      null => text,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasKicker)
          CutText(
            kicker.toUpperCase(),
            style: kickerStyle,
            maxLines: 1,
          )
        else if (reserveKickerSpace)
          // A line of the kicker's height, invisible; the no-break space
          // gives it a height on every text engine.
          Visibility.maintain(
            visible: false,
            child: Text(' ', style: kickerStyle, maxLines: 1),
          ),
        if (hasKicker || reserveKickerSpace) const SizedBox(height: 2),
        switch (trailing) {
          final trailing? => Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: titleText),
              trailing,
            ],
          ),
          null => titleText,
        },
      ],
    );
  }
}
