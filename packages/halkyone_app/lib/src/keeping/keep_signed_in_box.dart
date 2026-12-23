import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/app/app_scope.dart';
import 'package:material_ui/material_ui.dart';

/// *Keep me signed in* on a browser's sign-in screen (Halkyon's ADR 0046,
/// D14, D15): unticked at every sign-in, the choice made for this session
/// alone, handed to the keeping as it changes (`SignInKeeping.choose`),
/// which applies it once the sign-in sets a session or a wait. Nothing
/// where the device keeps everyone signed in.
class const KeepSignedInBox({
  required final bool value,
  required final ValueChanged<bool> onChanged,
  final bool enabled = true,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (!AppScope.of(context).keeping.offered) {
      return const SizedBox.shrink();
    }
    final l10n = HalkyonAppLocalizations.of(context);
    return CheckboxListTile(
      value: value,
      onChanged: enabled
          ? (ticked) {
              AppScope.of(context).keeping.choose(kept: ticked ?? false);
              onChanged(ticked ?? false);
            }
          : null,
      title: Text(l10n.keepSignedIn),
      subtitle: Text(l10n.keepSignedInDetail),
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: EdgeInsets.zero,
    );
  }
}

/// Shows a sign-in sheet with [show], the box unticked as it opens, and
/// takes the choice back where it closed without signing in ([signedIn]
/// false for its outcome). A sheet that a wait took the place of never
/// closes so: its choice went with the wait.
Future<T> withKeepingChoice<T>(
  BuildContext context,
  Future<T> Function() show, {
  required bool Function(T outcome) signedIn,
}) async {
  final keeping = AppScope.of(context).keeping..choose(kept: false);
  final outcome = await show();
  if (!signedIn(outcome)) {
    keeping.choose(kept: null);
  }
  return outcome;
}
