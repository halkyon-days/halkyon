import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/navigation_bar_hold.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/pane_widths.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/plan_panel.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/side_pane.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A tab whose hours have the Plan ([PlanPanel]) (ADR 0033, D30, D34): its
/// app bar's button shows or hides it, beside the hours from a medium width
/// on (remembered with the person's settings, for every calendar alike),
/// over their foot on a phone, stepping down out of the way while one of
/// its rows is dragged onto an hour, the navigation bar away while it is
/// open there.
mixin PlanHost<T extends StatefulWidget> on State<T> {
  /// The projects the Plan shows, for as long as the app runs (none: all).
  Set<String> _projects = const {};

  /// Keeps the hours where they were scrolled as the Plan comes and goes.
  final _grid = GlobalKey();

  /// Whether the Plan stands beside the hours, as the body's width allows,
  /// rather than over their foot (as last laid out).
  bool _wide = false;

  /// Whether the phone's Plan is open over the hours' foot.
  bool _sheet = false;

  /// Whether the phone's Plan has stepped down, one of its rows dragged.
  bool _lowered = false;

  /// The key of the app bar's Plan button.
  Key get planButtonKey;

  /// The key of the phone's Plan over the hours' foot.
  Key get planSheetKey;

  /// Whether the phone's Plan is open, where the add button makes way.
  bool get planSheetOpen => !_wide && _sheet;

  /// The navigation bar held away while the phone's Plan is open, its
  /// rows free of it (the developer's review, 7 Nov 2026).
  NavigationBarHold? _hold;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _hold = NavigationBarHoldScope.maybeOf(context);
  }

  /// The phone's Plan opened or closed, the navigation bar going or
  /// coming with it.
  void _setSheet(bool open) {
    setState(() => _sheet = open);
    _syncBar();
  }

  void _syncBar() => _hold?.set(this, hold: planSheetOpen);

  @override
  void dispose() {
    final hold = _hold;
    // Not while the tree is being taken down, which the bar's frame is part
    // of: just after.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => hold?.set(this, hold: false),
    );
    super.dispose();
  }

  /// The Plan shown or hidden: beside the hours, remembered with the
  /// person's settings; on a phone, its sheet.
  Future<void> _togglePlan(MyrmexState state) async {
    if (!_wide) {
      _setSheet(!_sheet);
      return;
    }
    final myrmex = PersonScope.of<MyrmexPerson>(context);
    final view = state.settings.today;
    await myrmex.settings.write(
      state.settings.copyWith(today: view.copyWith(plan: !view.plan)),
    );
  }

  /// The app bar's Plan button, counting what the Plan holds of [today].
  Widget planButton(BuildContext context, MyrmexState state, Day today) {
    final l10n = AppLocalizations.of(context);
    final shown = _wide ? state.settings.today.plan : _sheet;
    final planned = planOf(state.tasks, today, projectIds: _projects).count;
    return Tooltip(
      message: shown ? l10n.planHide : l10n.planShow,
      child: TextButton.icon(
        key: planButtonKey,
        // Where the Plan opens: beside the hours, or over their foot on a
        // phone (the developer's review, 7 Nov 2026).
        icon: Icon(switch ((_wide, shown)) {
          (true, true) => LucideIcons.panelRightClose,
          (true, false) => LucideIcons.panelRight,
          (false, true) => LucideIcons.panelBottomClose,
          (false, false) => LucideIcons.panelBottomOpen,
        }),
        label: Text(l10n.planButton(planned)),
        onPressed: () => _togglePlan(state),
      ),
    );
  }

  /// The hours [grid] makes (with its key and how much room to leave at its
  /// foot) beside or under the Plan, beside them where [shown].
  Widget plannedCalendar(
    BuildContext context, {
    required bool shown,
    required Widget Function(Key key, double foot) grid,
  }) {
    void projects(Set<String> ids) => setState(() => _projects = ids);
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = WindowSize.fromWidth(constraints.maxWidth).isAtLeastMedium;
        if (wide != _wide) {
          _wide = wide;
          // The app bar's Plan button, built before, says what it does now.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              setState(() {});
              _syncBar();
            }
          });
        }
        if (_wide) {
          return shown
              ? SidePane(
                  kind: SidePaneKind.plan,
                  widths: PersonScope.of<MyrmexPerson>(context).paneWidths,
                  fallback: 340,
                  main: grid(_grid, 0),
                  pane: PlanPanel(
                    projectIds: _projects,
                    onProjects: projects,
                  ),
                )
              : grid(_grid, 0);
        }
        // A phone's Plan over the hours' foot, above the navigation bar; held
        // rows lower it to its heading, the hours free behind it.
        final cover = FlushNavigationBar.coverOf(context);
        final height = constraints.maxHeight * 0.5;
        const heading = 56.0;
        // Back closes the Plan first, the navigation bar away meanwhile.
        return PopScope(
          canPop: !_sheet,
          onPopInvokedWithResult: (popped, _) {
            if (!popped && _sheet) {
              _setSheet(false);
            }
          },
          child: Stack(
            children: [
              Positioned.fill(child: grid(_grid, _sheet ? height : 0)),
              if (_sheet)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: height + cover,
                  child: AnimatedSlide(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOut,
                    offset: Offset(
                      0,
                      _lowered ? (height - heading) / (height + cover) : 0,
                    ),
                    child: Material(
                      key: planSheetKey,
                      elevation: 8,
                      color: Theme.of(context).colorScheme.surfaceContainerLow,
                      clipBehavior: Clip.antiAlias,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(16),
                        ),
                      ),
                      child: PlanPanel(
                        projectIds: _projects,
                        onProjects: projects,
                        onClose: () => _setSheet(false),
                        onHeaderTap: () => setState(() => _lowered = false),
                        onDragging: (dragging) {
                          if (dragging != _lowered) {
                            setState(() => _lowered = dragging);
                          }
                        },
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
