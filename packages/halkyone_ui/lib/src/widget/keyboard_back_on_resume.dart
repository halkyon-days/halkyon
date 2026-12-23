import 'package:material_ui/material_ui.dart';

/// Coming back to the app with a text field focused brings its keyboard
/// back, as other apps on Android do.
///
/// Flutter (checked with v3.47.5) gives the window back its keyboard's
/// height after the app was left while the keyboard was moving, though no
/// keyboard shows: the screen stays pushed up, as if it were there
/// ([flutter#191156](https://github.com/flutter/flutter/issues/191156),
/// open). With the keyboard back, the height is the keyboard's again.
/// Remove this once that is fixed.
class const KeyboardBackOnResume({required final Widget child, super.key})
    extends StatefulWidget {
  @override
  State<KeyboardBackOnResume> createState() => _KeyboardBackOnResumeState();
}

class _KeyboardBackOnResumeState() extends State<KeyboardBackOnResume> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _resumed);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _resumed() {
    // Once the window is back, when the keyboard may show.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final field = FocusManager.instance.primaryFocus?.context
          ?.findAncestorStateOfType<EditableTextState>();
      if (field != null && field.mounted && field.widget.focusNode.hasFocus) {
        field.requestKeyboard();
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
