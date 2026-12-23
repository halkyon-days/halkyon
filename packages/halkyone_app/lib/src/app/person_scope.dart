import 'dart:async';

import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/app/app_frame.dart';
import 'package:halkyone_app/src/app/app_scope.dart';
import 'package:halkyone_app/src/auth/model/auth_status.dart';
import 'package:material_ui/material_ui.dart';

/// Opens [person]'s dependencies (`AppDependencies.openPerson`), shows
/// [child] with them, and disposes them when it goes away. `SessionGate`
/// gives every person a new `PersonScope`.
class const PersonScope({
  /// Whose dependencies these are.
  required final SignedIn person,

  /// What the person sees.
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  /// The dependencies of the person signed in above [context], as the app's
  /// own type [P] (`PersonScope.of<PersonDependencies>(context)`).
  static P of<P extends Disposable>(BuildContext context) {
    final scope = context
        .getInheritedWidgetOfExactType<_PersonDependenciesScope>();
    assert(scope != null, 'No PersonScope above this widget.');
    return scope!.dependencies as P;
  }

  /// As [of], or null where nobody is signed in above [context]: for what
  /// also shows outside a person's app and does without their data there.
  static P? maybeOf<P extends Disposable>(BuildContext context) =>
      context
              .getInheritedWidgetOfExactType<_PersonDependenciesScope>()
              ?.dependencies
          as P?;

  @override
  State<PersonScope> createState() => _PersonScopeState();
}

/// [child] seeing [dependencies] in place of the person's own above it: the
/// same person's, some of them changed, as a studyset looked at as a
/// suggestion would leave it (Halkyon's ADR 0065, D17). Nothing is opened
/// or closed here: whoever made [dependencies] closes what they opened.
class const PersonScopeOverride({
  required final Disposable dependencies,
  required final Widget child,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) =>
      _PersonDependenciesScope(dependencies: dependencies, child: child);
}

class _PersonScopeState() extends State<PersonScope> {
  Future<Disposable>? _opening;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _opening ??= AppScope.of(context).openPerson(widget.person);
  }

  @override
  void dispose() {
    unawaited(
      _opening?.then(
        (dependencies) => dependencies.dispose(),
        // Opening failed and said so on screen; there is nothing to close.
        onError: (Object _) {},
      ),
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _opening,
    builder: (context, snapshot) => switch (snapshot) {
      AsyncSnapshot(:final data?) => _PersonDependenciesScope(
        dependencies: data,
        child: widget.child,
      ),
      AsyncSnapshot(hasError: true) => Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(HalkyonAppLocalizations.of(context).personDataFailed),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => setState(() {
                  _opening = AppScope.of(context).openPerson(widget.person);
                }),
                child: Text(HalkyonAppLocalizations.of(context).tryAgain),
              ),
            ],
          ),
        ),
      ),
      _ => AppFrameScope.of(context).launchScreen,
    },
  );
}

class const _PersonDependenciesScope({
  required final Disposable dependencies,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_PersonDependenciesScope oldWidget) =>
      dependencies != oldWidget.dependencies;
}
