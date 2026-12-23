import 'package:material_ui/material_ui.dart';

/// The Library's cards in rows (the developer's, 18 Nov 2026): as many
/// columns as fit cards up to [maxWidth] wide, [spacing] apart, each row as
/// tall as its tallest card and every card in it stretched to that, so a
/// row lines up and a card leaves no more room than its row asks. In place
/// of a grid of cards all as tall, whose height had to fit a title of two
/// lines on every card.
class const SliverCardRows({
  /// How many cards.
  required final int count,

  /// The card at an index, laid out at its row's height.
  required final IndexedWidgetBuilder builder,
  final double maxWidth = 400,
  final double spacing = 12,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) {
      // As SliverGridDelegateWithMaxCrossAxisExtent counts them.
      final fitting = (constraints.crossAxisExtent / (maxWidth + spacing))
          .ceil();
      final columns = fitting < 1 ? 1 : fitting;
      final rows = (count / columns).ceil();
      return SliverList.builder(
        itemCount: rows,
        itemBuilder: (context, row) => Padding(
          padding: EdgeInsets.only(top: row == 0 ? 0 : spacing),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var column = 0; column < columns; column++) ...[
                  if (column > 0) SizedBox(width: spacing),
                  Expanded(
                    child: row * columns + column < count
                        ? builder(context, row * columns + column)
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
}
