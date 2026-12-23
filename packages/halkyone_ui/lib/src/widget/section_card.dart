import 'package:material_ui/material_ui.dart';

/// A block of a screen: a card with a 16 dp corner radius, a thin outline and
/// no shadow, meant for the lightly tinted background screens use
/// (`surfaceContainerLow`), against which its surface stands out.
///
/// [padding] is 16 dp inside by default; content that brings its own gutter,
/// such as a tab bar flush with the edge, passes [EdgeInsets.zero].
class const SectionCard({
  /// The block's content.
  required final Widget child,

  /// The space inside the card, around [child].
  final EdgeInsetsGeometry padding = const EdgeInsets.all(16),

  /// Whether a list scrolls inside it: pulled past its end on Android, the
  /// whole card stretches, its frame with it, rather than the list within a
  /// frame that stays put.
  final bool scrolls = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final stretches =
        scrolls && Theme.of(context).platform == TargetPlatform.android;
    final card = Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: padding,
        child: stretches
            // The list's own stretch is off: the card's takes its place.
            ? ScrollConfiguration(
                behavior: ScrollConfiguration.of(
                  context,
                ).copyWith(overscroll: false),
                child: child,
              )
            : child,
      ),
    );
    return stretches
        ? StretchingOverscrollIndicator(
            axisDirection: AxisDirection.down,
            child: card,
          )
        : card;
  }
}
