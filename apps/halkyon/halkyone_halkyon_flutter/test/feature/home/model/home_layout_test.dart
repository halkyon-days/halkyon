import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/model/home_layout.dart';

/// Home on wide screens in two columns (the developer's, 27 Nov 2026): one
/// order for every width, and a column for each widget, which a narrow
/// window leaves aside.
void main() {
  const layout = HomeLayout();

  test('by default the next steps stand at the start, the calendar, the '
      'Pomodoro timer and the favourites at the end, each in the order', () {
    expect(layout.inColumn(HomeColumn.start), [
      HomeWidget.goal,
      HomeWidget.pickUp,
      HomeWidget.practice,
      HomeWidget.deadlines,
      HomeWidget.activity,
    ]);
    expect(layout.inColumn(HomeColumn.end), [
      HomeWidget.favourites,
      HomeWidget.pomodoro,
      HomeWidget.week,
    ]);
  });

  test('moved into the other column before a widget, it takes that column '
      'and its place in the one order, so a phone shows it there too', () {
    final moved = layout.moved(
      HomeWidget.week,
      HomeColumn.start,
      before: HomeWidget.pickUp,
    );
    expect(moved.inColumn(HomeColumn.start), [
      HomeWidget.goal,
      HomeWidget.week,
      HomeWidget.pickUp,
      HomeWidget.practice,
      HomeWidget.deadlines,
      HomeWidget.activity,
    ]);
    expect(moved.inColumn(HomeColumn.end), [
      HomeWidget.favourites,
      HomeWidget.pomodoro,
    ]);
    expect(moved.order.indexOf(HomeWidget.week), 1);
  });

  test("moved to a column's end, it follows that column's last widget; "
      'to an empty column, it ends the order', () {
    final last = layout.moved(HomeWidget.goal, HomeColumn.end);
    expect(last.inColumn(HomeColumn.end).last, HomeWidget.goal);
    expect(
      last.order.indexOf(HomeWidget.goal),
      last.order.indexOf(HomeWidget.week) + 1,
    );

    var empty = layout;
    for (final widget in layout.inColumn(HomeColumn.end)) {
      empty = empty.moved(widget, HomeColumn.start);
    }
    final alone = empty.moved(HomeWidget.goal, HomeColumn.end);
    expect(alone.inColumn(HomeColumn.end), [HomeWidget.goal]);
    expect(alone.order.last, HomeWidget.goal);
  });

  test('hidden widgets keep their column; the shown ones of a column are '
      'its shown', () {
    final hidden = layout.withHidden({HomeWidget.pomodoro});
    expect(hidden.inColumn(HomeColumn.end, shownOnly: true), [
      HomeWidget.favourites,
      HomeWidget.week,
    ]);
    expect(hidden.columnOf(HomeWidget.pomodoro), HomeColumn.end);
    expect(hidden.withOrder(hidden.order.reversed.toList()).hidden, {
      HomeWidget.pomodoro,
    });
  });
}
