import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/app/app_frame.dart';
import 'package:halkyone_app/src/app/app_scope.dart';
import 'package:halkyone_app/src/instance/country_names.dart';
import 'package:halkyone_app/src/instance/instance.dart';
import 'package:halkyone_app/src/instance/instance_access.dart';
import 'package:halkyone_app/src/instance/instance_checker.dart';
import 'package:halkyone_app/src/instance/instance_choice.dart';
import 'package:halkyone_app/src/instance/instance_scope.dart';
import 'package:halkyone_app/src/instance/subdivision_names.dart';
import 'package:halkyone_app/src/instance/widget/account_switcher_sheet.dart';
import 'package:halkyone_app/src/instance/widget/first_start_screen.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The app on the instance in use ([InstanceChoice]): on a new install
/// first the choice of instance ([FirstStartScreen]), then [app] on its
/// dependencies ([AppScope]), opened by [open] anew whenever the person
/// switches, the previous ones closed first. Above it all, [frame]
/// ([AppFrameScope]).
///
/// [app] is built anew for every instance (keyed by it), so nothing of one
/// instance's app reaches another's.
///
/// An app older than the oldest build its instance works with (its basics'
/// `minimum_app_build`) is held at a screen in its place, closed, until an
/// update or another account (the developer's, 15 Dec 2026). The instance
/// is asked as it opens, beside the opening; one out of reach doesn't hold
/// the app, which goes on under the minimum it last read, kept in [shelf].
class const InstanceGate({
  /// The app's name, look and own words, for this package's screens.
  required final AppFrame frame,

  required final InstanceChoice choice,

  /// Checks an address before the app moves there, and the oldest build
  /// an instance works with.
  required final InstanceChecker checker,

  /// This build of the app (the number after `+` in its version); null
  /// where it isn't known, as in a development build, which is never held.
  required final int? appBuild,

  /// The device's own documents, where the oldest build each instance
  /// works with is kept as last read (`minimum_builds.json`).
  required final DocumentShelf shelf,

  /// Asks for an address's access as it is chosen (Halkyon's ADR 0047,
  /// D12): the reading companion's; every one is reached unless given.
  final InstanceAccess access = const OpenInstanceAccess(),

  /// Names the countries instances keep their data in: Unicode CLDR's,
  /// which come with the package, unless a test gives others.
  final CountryNames countryNames = const AssetCountryNames(),

  /// Names the subdivisions (states, regions) they keep it in: Unicode
  /// CLDR's, which come with the package, unless a test gives others.
  final SubdivisionNames subdivisionNames = const AssetSubdivisionNames(),

  /// The dependencies of the app on an instance.
  required final Future<AppDependencies<Disposable>> Function(
    Instance instance,
  )
  open,

  /// Reads the device's theme mode and language, for the look while no
  /// instance's app shows; read anew as each instance opens, as they may
  /// have changed on another.
  required final Future<LookSettings> Function() readLook,

  /// The app on the instance in use.
  required final Widget app,
  super.key,
}) extends StatefulWidget {
  @override
  State<InstanceGate> createState() => _InstanceGateState();
}

class _InstanceGateState() extends State<InstanceGate> {
  Instance? _opened;
  AppDependencies<Disposable>? _dependencies;
  var _failed = false;

  /// Whether [_opened] works with no build this old: held at a screen.
  var _tooOld = false;
  LookSettings _look = (themeMode: ThemeMode.system, locale: null);

  /// The last switch, which the next one waits for.
  var _switching = Future<void>.value();

  @override
  void initState() {
    super.initState();
    widget.choice.addListener(_onChoice);
    unawaited(_readLook());
    _onChoice();
  }

  @override
  void dispose() {
    widget.choice.removeListener(_onChoice);
    unawaited(_dependencies?.dispose());
    super.dispose();
  }

  Future<void> _readLook() async {
    final look = await widget.readLook();
    if (mounted) {
      setState(() => _look = look);
    }
  }

  void _onChoice() {
    final current = widget.choice.current;
    // One the app no longer allows is never opened: nothing is sent there.
    final target = current != null && widget.choice.allows(current)
        ? current
        : null;
    if (target != _opened) {
      _switching = _switching.then((_) => _open(target));
    }
  }

  /// Closes what is open, then opens [instance]'s app; nothing when it is
  /// open already, unless [again], after a failure or a check that let it
  /// go on ([checked]: the instance is asked again unless so).
  Future<void> _open(
    Instance? instance, {
    bool again = false,
    bool checked = false,
  }) async {
    if (!mounted || (instance == _opened && !again)) {
      return;
    }
    final previous = _dependencies;
    setState(() {
      _opened = instance;
      _dependencies = null;
      _failed = false;
      _tooOld = false;
    });
    await previous?.dispose();
    if (instance == null) {
      return;
    }
    await _readLook();
    if (!checked) {
      unawaited(_check(instance));
    }
    if (_olderThan(await _keptMinimum(instance))) {
      if (mounted && _opened == instance) {
        setState(() => _tooOld = true);
      }
      return;
    }
    try {
      final dependencies = await widget.open(instance);
      if (!mounted || _opened != instance || _tooOld) {
        await dependencies.dispose();
        return;
      }
      setState(() => _dependencies = dependencies);
    } on Object catch (error, st) {
      log(
        'Opening $instance failed',
        name: 'Instances',
        error: error,
        stackTrace: st,
      );
      if (mounted && _opened == instance) {
        setState(() => _failed = true);
      }
    }
  }

  /// Whether this build is older than [minimum]; never where either isn't
  /// known.
  bool _olderThan(int? minimum) => switch ((widget.appBuild, minimum)) {
    (final build?, final minimum?) => build < minimum,
    _ => false,
  };

  /// Asks [instance] the oldest build it works with, keeps the answer and
  /// holds or lets go the app by it; nothing where it doesn't answer.
  Future<void> _check(Instance instance) async {
    if (widget.appBuild == null) {
      return;
    }
    final minimum = await widget.checker.minimumBuildOf(instance);
    if (minimum == null || !mounted || _opened != instance) {
      return;
    }
    await _keep(instance, minimum);
    if (!mounted || _opened != instance) {
      return;
    }
    final tooOld = _olderThan(minimum);
    if (tooOld && !_tooOld) {
      final dependencies = _dependencies;
      setState(() {
        _tooOld = true;
        _dependencies = null;
      });
      await dependencies?.dispose();
    } else if (!tooOld && _tooOld) {
      _switching = _switching.then(
        (_) => _open(instance, again: true, checked: true),
      );
    }
  }

  StoredDocument get _minimums => widget.shelf.document('minimum_builds.json');

  /// The oldest build [instance] works with as last read, by its address;
  /// null where none was, or what is kept doesn't read.
  Future<int?> _keptMinimum(Instance instance) async {
    try {
      if (await _minimums.read() case final text?) {
        if (jsonDecode(text) case final Map<String, Object?> kept) {
          if (kept['${instance.url}'] case final int minimum) {
            return minimum;
          }
        }
      }
    } on Object catch (error) {
      log('Minimum builds not read: ${error.runtimeType}', name: 'Instances');
    }
    return null;
  }

  Future<void> _keep(Instance instance, int minimum) async {
    try {
      final kept = <String, Object?>{};
      if (await _minimums.read() case final text?) {
        if (jsonDecode(text) case final Map<String, Object?> before) {
          kept.addAll(before);
        }
      }
      if (kept['${instance.url}'] != minimum) {
        kept['${instance.url}'] = minimum;
        await _minimums.write(jsonEncode(kept));
      }
    } on Object catch (error) {
      log('Minimum build not kept: ${error.runtimeType}', name: 'Instances');
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.choice.current;
    final dependencies = _dependencies;
    return AppFrameScope(
      frame: widget.frame,
      child: InstanceScope(
        notifier: widget.choice,
        checker: widget.checker,
        access: widget.access,
        countryNames: widget.countryNames,
        subdivisionNames: widget.subdivisionNames,
        child: switch (current) {
          null => PlainApp(look: _look, home: const FirstStartScreen()),
          final instance when !widget.choice.allows(instance) => PlainApp(
            look: _look,
            home: _Insecure(instance: instance, choice: widget.choice),
          ),
          final instance when _tooOld && _opened == instance => PlainApp(
            look: _look,
            home: _TooOld(
              instance: instance,
              onCheck: () => unawaited(_check(instance)),
            ),
          ),
          final instance when dependencies != null && _opened == instance =>
            AppScope(
              key: ValueKey(instance),
              dependencies: dependencies,
              child: widget.app,
            ),
          final instance when _failed && _opened == instance => PlainApp(
            look: _look,
            home: _OpenFailed(
              instance: instance,
              onRetry: () => _switching = _switching.then(
                (_) => _open(instance, again: true),
              ),
            ),
          ),
          // Opening, or closing the one before.
          _ => PlainApp(look: _look, home: widget.frame.launchScreen),
        },
      ),
    );
  }
}

/// What an app older than its instance works with shows in its place: why,
/// and the ways on.
class const _TooOld({
  required final Instance instance,
  required final VoidCallback onCheck,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: readableContentMaxWidth,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.appTooOld(
                      AppFrameScope.of(context).name(context),
                      instance.name,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: onCheck,
                    child: Text(l10n.appTooOldCheckAgain),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => showAccountSwitcher(context),
                    child: Text(l10n.accountSwitch),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class const _OpenFailed({
  required final Instance instance,
  required final VoidCallback onRetry,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.instanceOpenFailed(instance.name)),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: Text(l10n.tryAgain)),
            const SizedBox(height: 8),
            // An instance that moved or went away would hold the app here
            // for good (learn.halkyon.li, Halkyon Days' ADR 0045, D22):
            // another is chosen as an account is added, and this one's
            // stays on the device, to come back to or remove.
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (context) => const AddAccountScreen(),
                ),
              ),
              child: Text(l10n.instanceInsecureUseAnother),
            ),
          ],
        ),
      ),
    );
  }
}

/// What an instance the app no longer allows shows in place of the app
/// ([InstanceChoice.allows]): why, and the ways on.
class const _Insecure({
  required final Instance instance,
  required final InstanceChoice choice,
}) extends StatelessWidget {
  Future<void> _remove(BuildContext context) async {
    final l10n = HalkyonAppLocalizations.of(context);
    if (await confirmDestructiveAction(
      context,
      title: l10n.accountRemoveTitle,
      message: l10n.accountRemoveMessage(instance.name),
      confirmLabel: l10n.accountRemoveConfirm,
    )) {
      await choice.leave(instance, forget: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: readableContentMaxWidth,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.instanceInsecure(
                      instance.name,
                      AppFrameScope.of(context).name(context),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: () => choice.leave(instance, forget: false),
                    child: Text(l10n.instanceInsecureUseAnother),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => _remove(context),
                    child: Text(l10n.instanceInsecureRemove),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
