import 'package:go_router/go_router.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The container of the tabs' navigators for a `StatefulShellRoute`:
/// halkyone_ui's [TabsStack], every tab alive and learning whether it shows.
Widget tabsContainer(
  BuildContext context,
  StatefulNavigationShell shell,
  List<Widget> tabs,
) => TabsStack(index: shell.currentIndex, children: tabs);
