import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/asset/widget/studyset_files.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/bloc/device_settings_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_check_controller.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_overlay.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/content_languages.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/model/person_settings.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The language an editor's text is checked in (ADR 0024): its studyset's
/// front or back language, as a card's sides are, or the one LanguageTool
/// recognises, as a note's.
enum GrammarLanguage() {
  front,
  back,
  recognised,
}

/// [child], an editor of [editorState], with its text checked for spelling
/// and grammar as it is written (ADR 0024): where the device checks
/// writing (Settings › Writing), the instance checks the language, and the
/// studyset isn't private, or the person agreed for it. In a private
/// studyset not asked yet, a dialog asks as the editor has the focus, once
/// for the studyset and its topics (the developer's, 27 Nov 2026: a banner
/// above the editor moved it, and stood out of reach on a phone); closed
/// unanswered, it asks no more while this editor is open. What is found is
/// drawn over the editor ([GrammarOverlay]).
class const GrammarHost({
  required final EditorState editorState,
  required final FocusNode focusNode,
  required final GrammarLanguage language,
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  @override
  State<GrammarHost> createState() => _GrammarHostState();
}

class _GrammarHostState() extends State<GrammarHost> {
  late final _person = PersonDependencies.of(context);
  late final _settings = _person.settings.watch();

  /// Keeps the editor as it is while what is found comes over it and goes.
  final _child = GlobalKey();

  /// The studyset the editor's studyset is private by, by the studyset's
  /// id; null for one that isn't private.
  Future<String?>? _top;
  String? _topOf;

  GrammarCheckController? _controller;

  /// Whether the question is open, or was closed unanswered here.
  bool _asking = false;
  bool _putOff = false;

  /// The language [_controller] checks in, `''` for recognised.
  String? _checkingIn;

  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_onFocus);
    unawaited(_person.grammar.look());
  }

  @override
  void didUpdateWidget(GrammarHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode.removeListener(_onFocus);
      widget.focusNode.addListener(_onFocus);
    }
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_onFocus);
    _controller?.dispose();
    super.dispose();
  }

  void _onFocus() => setState(() {});

  /// The private top of the studyset files here belong to, worked out once
  /// per studyset.
  Future<String?> _privateTop(String? studysetId) {
    if (_top == null || studysetId != _topOf) {
      _topOf = studysetId;
      _top = studysetId == null
          ? Future.value()
          : _person.studysets.all().then(
              (all) => privateTopOf(studysetId, all),
            );
    }
    return _top!;
  }

  /// Checks in [language] (`''`: recognised), or not at all for null.
  void _checkIn(String? language) {
    if (language == _checkingIn) {
      return;
    }
    _checkingIn = language;
    // Once the overlay drawn over the editor has let it go.
    if (_controller case final old?) {
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
    _controller = language == null
        ? null
        : GrammarCheckController(
            widget.editorState,
            _person.grammar.gateway,
            language: language.isEmpty ? null : language,
            focusNode: widget.focusNode,
          );
    if (_controller case final controller?) {
      // What the editor opens with is checked too, once it has drawn.
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => unawaited(controller.checkNow()),
      );
    }
  }

  Future<void> _ask(String top) async {
    final check = await showDialog<bool>(
      context: context,
      builder: (context) => const _GrammarAsk(),
    );
    _asking = false;
    if (!mounted) {
      return;
    }
    if (check == null) {
      setState(() => _putOff = true);
      return;
    }
    await _answer(top, check: check);
  }

  Future<void> _answer(String top, {required bool check}) =>
      _person.grammar.answer(
        top,
        check: check,
        store: () => _person.settings.update(
          (settings) => settings.withGrammarAnswer(top, check: check),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final on = context.select<DeviceSettingsBloc, bool>(
      (bloc) => bloc.state.checkGrammar,
    );
    final languages = ContentLanguages.of(context);
    final tag = switch (widget.language) {
      GrammarLanguage.front => languages.front,
      GrammarLanguage.back => languages.back,
      GrammarLanguage.recognised => null,
    };
    return ListenableBuilder(
      listenable: Listenable.merge([
        _person.grammar.languages,
        _person.grammar.answers,
      ]),
      builder: (context, _) => FutureBuilder<String?>(
        future: _privateTop(StudysetFiles.of(context)),
        builder: (context, top) => StreamBuilder<PersonSettings>(
          stream: _settings,
          builder: (context, settings) {
            final private = top.data;
            final checkable =
                on &&
                top.connectionState == ConnectionState.done &&
                _person.grammar.checks(tag);
            final answer = private == null
                ? true
                : _person.grammar.answers.value[private] ??
                      settings.data?.grammarAnswerOf(private);
            // Checked only once the settings tell, so a private studyset
            // never goes before its answer is known.
            final checks =
                checkable &&
                (private == null || settings.hasData) &&
                answer == true;
            _checkIn(checks ? tag ?? '' : null);
            final asks =
                checkable &&
                private != null &&
                settings.hasData &&
                answer == null &&
                // The `/` menu takes the focus for a moment: the question
                // going would move the line the menu opened by.
                (widget.focusNode.hasFocus || RichContentEditor.popupHasFocus);
            final controller = _controller;
            final child = KeyedSubtree(key: _child, child: widget.child);
            final editor = controller == null
                ? child
                : Stack(
                    children: [
                      child,
                      Positioned.fill(
                        child: GrammarOverlay(
                          editorState: widget.editorState,
                          controller: controller,
                        ),
                      ),
                    ],
                  );
            if (asks && !_asking && !_putOff) {
              _asking = true;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) {
                  unawaited(_ask(private));
                }
              });
            }
            return editor;
          },
        ),
      ),
    );
  }
}

/// Whether to check what is written in a private studyset (ADR 0024): where
/// it goes, and that it is asked once.
class const _GrammarAsk() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    return AlertDialog(
      icon: const Icon(LucideIcons.spellCheck),
      content: Text(l10n.grammarPrivateAsk(AppScope.of(context).serverName)),
      actions: [
        TextButton(
          onPressed: () => navigator.pop(false),
          child: Text(l10n.grammarPrivateNotHere),
        ),
        FilledButton.tonal(
          onPressed: () => navigator.pop(true),
          child: Text(l10n.grammarPrivateCheckHere),
        ),
      ],
    );
  }
}
