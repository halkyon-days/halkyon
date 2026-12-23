import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:halkyone_app/l10n/halkyone_app_localizations.dart';
import 'package:halkyone_app/src/app/build_list.dart';
import 'package:material_ui/material_ui.dart';

export 'package:halkyone_app/src/app/build_list.dart' show readBuildList;

/// The hash of the build running, in About (Halkyon's ADR 0046, D2, D18):
/// the SHA-256 of its list of files (`build.sha256`, beside the page),
/// which its release's notes publish, so anyone can compare the page they
/// were served with the release. Nothing where there is no list ([readList]
/// gives null: a device, or a build no release made) or it can't be read.
class const RunningBuildHash({
  /// Reads the list; [readBuildList] but in tests.
  final Future<String?> Function() readList = readBuildList,
  super.key,
}) extends StatefulWidget {
  @override
  State<RunningBuildHash> createState() => _RunningBuildHashState();
}

class _RunningBuildHashState() extends State<RunningBuildHash> {
  late final Future<String?> _hash = _read();

  Future<String?> _read() async {
    try {
      return switch (await widget.readList()) {
        final list? => sha256.convert(utf8.encode(list)).toString(),
        null => null,
      };
    } on Exception {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<String?>(
    future: _hash,
    builder: (context, snapshot) => switch (snapshot.data) {
      final hash? => Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(HalkyonAppLocalizations.of(context).aboutBuildHash),
            SelectableText(hash),
          ],
        ),
      ),
      null => const SizedBox.shrink(),
    },
  );
}
