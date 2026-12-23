import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/app/app_frame.dart';
import 'package:halkyone_app/src/instance/instance.dart';
import 'package:halkyone_app/src/instance/instance_access.dart';
import 'package:halkyone_app/src/instance/instance_checker.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Choosing an instance, as Mastodon's apps do: its address typed, checked
/// to answer as an instance, or the one the build names in one tap (unless
/// the screen offers it otherwise, [offerBuiltIn]). [onChosen] gets the
/// instance, and the server it answered as where it was asked (the build's
/// own is not).
class const InstanceStep({
  /// The instance the build names, offered in one tap.
  required final Instance builtIn,

  /// Checks a typed address.
  required final InstanceChecker checker,

  /// Asks for a typed address's access before it is checked, within the
  /// press (Halkyon's ADR 0047, D12); every one is reached unless given.
  final InstanceAccess access = const OpenInstanceAccess(),

  /// What happens with the instance chosen.
  required final void Function(Instance instance) onChosen,

  /// A line above the address: what the choice is for.
  final String? subtitle,

  /// Whether a button offers the build's instance; the first start offers
  /// it as a tile of its own.
  final bool offerBuiltIn = true,

  /// Whether the address has the focus at once.
  final bool autofocus = false,
  super.key,
}) extends StatefulWidget {
  @override
  State<InstanceStep> createState() => _InstanceStepState();
}

class _InstanceStepState() extends State<InstanceStep> {
  // Marked as required while empty, as it is typed.
  late final _address = TextEditingController()
    ..addListener(() => setState(() {}));
  var _checking = false;
  String? _error;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    final l10n = HalkyonAppLocalizations.of(context);
    final text = _address.text.trim();
    if (text.isEmpty) {
      setState(() => _error = l10n.instanceAddressRequired);
      return;
    }
    final instance = Instance.parse(text);
    if (instance == null) {
      setState(() => _error = l10n.instanceAddressInvalid);
      return;
    }
    // The build's own needs no asking.
    if (instance == widget.builtIn) {
      widget.onChosen(instance);
      return;
    }
    // Refused before anything is sent there (ADR 0017).
    if (!instance.isSecure) {
      setState(
        () => _error = l10n.instanceAddressInsecure(
          AppFrameScope.of(context).name(context),
        ),
      );
      return;
    }
    // Asked first, before anything is awaited: a browser asks the person
    // only within the press.
    final allowed = widget.access.ask(instance);
    setState(() {
      _checking = true;
      _error = null;
    });
    if (!await allowed) {
      if (mounted) {
        setState(() {
          _checking = false;
          _error = l10n.instanceAccessRefused(
            AppFrameScope.of(context).name(context),
            instance.name,
          );
        });
      }
      return;
    }
    final answers = await widget.checker.answers(instance);
    if (!mounted) {
      return;
    }
    setState(() {
      _checking = false;
      if (!answers) {
        _error = l10n.instanceUnreachable(
          AppFrameScope.of(context).name(context),
          instance.name,
        );
      }
    });
    if (answers) {
      widget.onChosen(instance);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = HalkyonAppLocalizations.of(context);
    final subtitle = widget.subtitle;
    final error = _error;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (subtitle != null) ...[
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
        ],
        TextField(
          maxLength: TextLimits.address,
          buildCounter: nearLimitCounter,
          controller: _address,
          autofocus: widget.autofocus,
          enabled: !_checking,
          autocorrect: false,
          enableSuggestions: false,
          keyboardType: TextInputType.url,
          textInputAction: TextInputAction.go,
          decoration: requiredDecoration(
            context,
            InputDecoration(
              labelText: l10n.instanceAddress,
              hintText: AppFrameScope.of(context).exampleAddress,
              border: const OutlineInputBorder(),
            ),
            missing: _address.text.trim().isEmpty,
          ),
          onSubmitted: (_) => _checking ? null : _continue(),
        ),
        if (widget.offerBuiltIn) ...[
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: _checking
                  ? null
                  : () => widget.onChosen(widget.builtIn),
              child: Text(l10n.instanceUseBuiltIn(widget.builtIn.name)),
            ),
          ),
        ],
        if (error != null) ...[
          const SizedBox(height: 8),
          Text(error, style: TextStyle(color: theme.colorScheme.error)),
        ],
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _checking ? null : _continue,
          child: _checking
              ? const ButtonLoadingIndicator()
              : Text(l10n.instanceContinue),
        ),
      ],
    );
  }
}
