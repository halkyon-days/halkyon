import 'dart:async';

import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/studyset_access.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/hint_readings_adder.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/hint_readings.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/widget/hint_readings_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// [child], a screen of [studyset], offering once to add readings to the
/// hints of its tree (the developer's, 27 Nov 2026): where it is in
/// Japanese or Chinese, the person may change it, and a hint in its top
/// studyset or anything inside it has none, a sheet says so as it opens,
/// with Not now beside; offered, it is kept in the person's settings
/// (`PersonSettings.hintReadingsOffered`, by the top studyset's id), and
/// afterwards the card browser's menu adds them.
class const HintReadingsOffer({
  required final Studyset studyset,
  required final List<Studyset> all,
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  @override
  State<HintReadingsOffer> createState() => _HintReadingsOfferState();
}

class _HintReadingsOfferState() extends State<HintReadingsOffer> {
  /// The top studyset last looked at, so each is looked at once here.
  String? _looked;

  Future<void> _look(Studyset top) async {
    final person = PersonDependencies.of(context);
    if ((await person.settings.read()).hintReadingsOffered.contains(top.id)) {
      return;
    }
    if (!mounted) {
      return;
    }
    final adder = HintReadingsAdder(
      Dependencies.of(context).dictionaries,
      person.cards,
      person.studysets,
    );
    if (!await adder.hasHintsWithoutReadings(top.id) || !mounted) {
      return;
    }
    await person.settings.update(
      (settings) => settings.withHintReadingsOffered(top.id),
    );
    if (mounted) {
      await showHintReadingsSheet(context, top, offered: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final HintReadingsOffer(:studyset, :all) = widget;
    final top = ancestorsOf(studyset.id, all).firstOrNull ?? studyset;
    if (top.id != _looked &&
        !StudysetAccess.of(context).viewOnly &&
        HintReadingsLanguage.of(languagesOf(studyset.id, all)) != null) {
      _looked = top.id;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(_look(top));
        }
      });
    }
    return widget.child;
  }
}
