import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/app/app_frame.dart';
import 'package:halkyone_app/src/app/app_scope.dart';
import 'package:halkyone_app/src/app/running_build.dart';
import 'package:halkyone_core/halkyone_core.dart' show Diagnostics;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Shows what the app is: its name (the frame's), part of Halkyon Days (the
/// project, Halkyon Days' ADR 0045, D1), and as the app gives them its
/// [version], [icon] and [legalese]; where the source of what the
/// instance runs is ([InstanceSourceCode]), which both licences require
/// offering to the people who use the instance; in a browser, the hash of
/// the build running ([RunningBuildHash]); the app's own parts
/// ([children], such as its credits); and Flutter's "View licenses", every
/// package's notice, which the BSD and MIT packages require in a
/// distributed app, the notices the app registers among them. Last, a
/// button copying what went wrong lately ([CopyDiagnostics]), from
/// [diagnostics], the app's own without.
void showAppAbout(
  BuildContext context, {
  String? version,
  Widget? icon,
  String? legalese,
  List<Widget> children = const [],
  Diagnostics? diagnostics,
}) => showAboutDialog(
  context: context,
  applicationName: AppFrameScope.of(context).name(context),
  applicationVersion: version,
  applicationIcon: icon,
  applicationLegalese: legalese,
  children: [
    Text(HalkyonAppLocalizations.of(context).aboutPartOf),
    const InstanceSourceCode(),
    // In a browser, the build's hash, to compare with its release's (ADR
    // 0046, D2).
    const RunningBuildHash(),
    ...children,
    CopyDiagnostics(
      about: [
        AppFrameScope.of(context).name(context),
        ?version,
      ].join(' '),
      diagnostics: diagnostics ?? Diagnostics.app,
    ),
  ],
);

/// Copies what went wrong lately in the app ([Diagnostics.text]) for the
/// person to send when asked: [about], the app and its version, with the
/// platform it runs on, then each error; it says it did. Nothing leaves the
/// device but what the person pastes somewhere.
class const CopyDiagnostics({
  required final String about,
  required final Diagnostics diagnostics,
  super.key,
}) extends StatefulWidget {
  @override
  State<CopyDiagnostics> createState() => _CopyDiagnosticsState();
}

class _CopyDiagnosticsState() extends State<CopyDiagnostics> {
  var _copied = false;

  static String get _platform => kIsWeb
      ? 'web, ${defaultTargetPlatform.name}'
      : defaultTargetPlatform.name;

  Future<void> _copy() async {
    await Clipboard.setData(
      ClipboardData(
        text: widget.diagnostics.text(about: '${widget.about}, $_platform'),
      ),
    );
    if (mounted) {
      setState(() => _copied = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          onPressed: _copy,
          icon: Icon(_copied ? LucideIcons.check : LucideIcons.copy),
          label: Text(_copied ? l10n.aboutCopied : l10n.aboutCopyDiagnostics),
        ),
      ),
    );
  }
}

/// Where the source of what the instance in use runs is, as it names it
/// ([AppDependencies.sourceCodeUrl]): nothing while asking, then the address
/// to select, or that the instance couldn't be asked.
class const InstanceSourceCode({super.key}) extends StatefulWidget {
  @override
  State<InstanceSourceCode> createState() => _InstanceSourceCodeState();
}

class _InstanceSourceCodeState() extends State<InstanceSourceCode> {
  late final Future<String?> _url = _ask();

  /// The address, or null where the instance couldn't be asked.
  Future<String?> _ask() async {
    try {
      return await AppScope.of<AppDependencies<Disposable>>(
        context,
      ).sourceCodeUrl();
    } on Exception {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = HalkyonAppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: FutureBuilder<String?>(
        future: _url,
        builder: (context, snapshot) =>
            switch ((snapshot.connectionState, snapshot.data)) {
              (ConnectionState.done, final url?) => Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.aboutSourceCode),
                  SelectableText(url),
                ],
              ),
              (ConnectionState.done, null) => Text(
                l10n.aboutSourceUnreachable,
              ),
              _ => const SizedBox.shrink(),
            },
      ),
    );
  }
}
