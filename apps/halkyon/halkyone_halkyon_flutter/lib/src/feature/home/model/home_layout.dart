import 'package:equatable/equatable.dart';

/// A column of the home dashboard on wide screens (the developer's, 27 Nov
/// 2026): the start, wider, and the end.
enum HomeColumn() {
  start,
  end,
}

/// A widget of the home dashboard, in the order a new dashboard shows them,
/// each in the column it stands in on wide screens unless the person put it
/// in the other: the next steps at the start, the calendar, the Pomodoro
/// timer and the favourites at the end.
enum HomeWidget(final HomeColumn column) {
  /// The study goal.
  goal(HomeColumn.start),

  /// The studysets studied, the latest first, to pick up learning in.
  pickUp(HomeColumn.start),

  /// The studysets with practice scenarios left today (ADR 0082, D6); it
  /// shows only while there are some.
  practice(HomeColumn.start),

  /// The favourite studysets, topics too (the developer's, 17 Nov 2026:
  /// in place of the library's shelf of them); it shows only while there
  /// are some.
  favourites(HomeColumn.end),

  /// The Pomodoro timer.
  pomodoro(HomeColumn.end),

  /// The reading deadlines of PDFs; it shows only while there are some.
  deadlines(HomeColumn.start),

  /// The week overview.
  week(HomeColumn.end),

  /// The activity heatmap.
  activity(HomeColumn.start),
}

/// How the home dashboard is arranged: its widgets' [order], top to bottom,
/// those [hidden], and on wide screens the column each stands in, in the
/// same order ([placed] where the person put one in another column than
/// its own, [HomeWidget.column]; the developer's, 27 Nov 2026: one order
/// for every width, so a phone shows a widget moved on a desktop where it
/// went). Every widget is in the order, also a hidden one, which keeps its
/// place.
final class const HomeLayout({
  /// The widgets, top to bottom.
  final List<HomeWidget> order = HomeWidget.values,

  /// The widgets hidden.
  final Set<HomeWidget> hidden = const {},

  /// The widgets put in another column than their own.
  final Map<HomeWidget, HomeColumn> placed = const {},
}) with Equatable {
  /// The layout with [order] (widgets a newer version knows dropped,
  /// widgets it misses added each after the one before it in a new
  /// dashboard, so that a widget new in this version shows where a new
  /// dashboard has it, not below everything) and [hidden].
  factory reconciled(
    List<HomeWidget> order,
    Set<HomeWidget> hidden, {
    Map<HomeWidget, HomeColumn> placed = const {},
  }) {
    final reconciled = [
      ...{...order},
    ];
    for (final (index, widget) in HomeWidget.values.indexed) {
      if (!reconciled.contains(widget)) {
        final before = index == 0
            ? -1
            : reconciled.indexOf(HomeWidget.values[index - 1]);
        reconciled.insert(before + 1, widget);
      }
    }
    return HomeLayout(
      order: reconciled,
      hidden: hidden,
      placed: {
        for (final MapEntry(key: widget, value: column) in placed.entries)
          if (column != widget.column) widget: column,
      },
    );
  }

  /// The column [widget] stands in on wide screens.
  HomeColumn columnOf(HomeWidget widget) => placed[widget] ?? widget.column;

  /// The widgets of [column] in the order, only those shown where
  /// [shownOnly].
  List<HomeWidget> inColumn(HomeColumn column, {bool shownOnly = false}) => [
    for (final widget in order)
      if (columnOf(widget) == column && !(shownOnly && hidden.contains(widget)))
        widget,
  ];

  /// The layout with [order] instead.
  HomeLayout withOrder(List<HomeWidget> order) =>
      HomeLayout(order: order, hidden: hidden, placed: placed);

  /// The layout with [hidden] instead.
  HomeLayout withHidden(Set<HomeWidget> hidden) =>
      HomeLayout(order: order, hidden: hidden, placed: placed);

  /// The layout with [widget] in [column], [before] a widget of it, or
  /// after its last where null; in the one order there too, so a single
  /// column shows it where it went.
  HomeLayout moved(
    HomeWidget widget,
    HomeColumn column, {
    HomeWidget? before,
  }) {
    final order = [...this.order]..remove(widget);
    final int at;
    if (before != null && before != widget) {
      at = order.indexOf(before);
    } else {
      final last = [
        for (final each in order)
          if (columnOf(each) == column) each,
      ].lastOrNull;
      at = last == null ? order.length : order.indexOf(last) + 1;
    }
    order.insert(at, widget);
    return HomeLayout(
      order: order,
      hidden: hidden,
      placed: {
        for (final MapEntry(key: each, value: placed) in this.placed.entries)
          if (each != widget) each: placed,
        if (column != widget.column) widget: column,
      },
    );
  }

  /// The widgets shown, top to bottom.
  List<HomeWidget> get shown => [
    for (final widget in order)
      if (!hidden.contains(widget)) widget,
  ];

  @override
  List<Object?> get props => [order, hidden, placed];
}
