import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/handle/bloc/handle_check_cubit.dart';
import 'package:halkyone_app/src/handle/model/handle_problem.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A handle, after an `@` (ADR 0020, D5), and what the instance says of it
/// as it is typed ([checked], D30): that it is being checked, that it is
/// free, or why not. [errorText], a refusal of [errorFor] on going on, comes
/// first while that handle is typed (any, without [errorFor]). Without
/// [checked], the field alone: a handle someone has, to link their account
/// again.
class const HandleField({
  required final TextEditingController controller,
  final HandleCheckState? checked,
  final bool enabled = true,
  final bool autofocus = false,
  final String? errorText,
  final String? errorFor,
  final TextInputAction textInputAction = TextInputAction.next,
  final ValueChanged<String>? onSubmitted,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final typed = handleOf(controller.text);
        final refused = switch (checked) {
          HandleCheckState(
            check: HandleCheck.refused,
            :final handle,
            :final problem?,
          )
              when handle == typed =>
            handleProblemText(l10n, problem),
          _ => null,
        };
        return TextField(
          controller: controller,
          enabled: enabled,
          autofocus: autofocus,
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: textInputAction,
          autofillHints: const [AutofillHints.username],
          onSubmitted: onSubmitted,
          decoration: requiredDecoration(
            context,
            InputDecoration(
              labelText: l10n.handleLabel,
              prefixText: '@',
              helperText: switch (checked) {
                HandleCheckState(check: HandleCheck.checking) =>
                  l10n.handleChecking,
                HandleCheckState(check: HandleCheck.free, :final handle)
                    when handle == typed =>
                  l10n.handleFree(handle),
                _ => null,
              },
              errorText: switch (errorText) {
                final error? when errorFor == null || errorFor == typed =>
                  error,
                _ => refused,
              },
            ),
            missing: typed.isEmpty,
          ),
        );
      },
    );
  }
}

/// [problem] in the app's words.
String handleProblemText(
  HalkyonAppLocalizations l10n,
  HandleProblem problem,
) => switch (problem) {
  HandleProblem.invalid => l10n.handleInvalid,
  HandleProblem.reserved => l10n.handleReserved,
  HandleProblem.taken => l10n.handleTaken,
  HandleProblem.tooManyChecks => l10n.handleTooManyChecks,
};
