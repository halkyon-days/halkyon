import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/license.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_tree.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/subject.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/rich_text_screen.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/content_languages.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/license_chooser_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/subject_look.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/subject_picker.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Creates a studyset's content, or edits [initial]: its title, secondary
/// title, description, colour, licence and languages. Completes with the new
/// content once the person saves, or with null when they close the sheet;
/// closing it with changes asks first.
///
/// A studyset [insideAnother] can take the colour of the studyset it is in
/// ([inheritedColorName], shown meanwhile), and a new one does at first; at
/// the top level a new studyset is cobalt. Its languages are off until set,
/// taking those of the studyset it is in ([inheritedLanguages], which they
/// start from once set). A new studyset starts with the licence of the one
/// it is in, [inheritedLicense], its own to change from then on. What the
/// sheet doesn't show keeps its value.
Future<StudysetContent?> showStudysetSheet(
  BuildContext context, {
  StudysetContent? initial,
  bool insideAnother = false,
  String? inheritedColorName,
  StudysetLanguages inheritedLanguages = (front: null, back: null),
  StudysetLicense inheritedLicense = (license: null, holder: null, year: null),

  /// The studyset edited, whose files its description's pictures go with;
  /// none for a new one, which takes them once made.
  String? studysetId,

  /// Whether the top-level studyset edited is private (ADR 0019); null
  /// where the sheet offers no choice: a new studyset, or a topic, whose
  /// privacy is its tree's.
  bool? private,

  /// Makes it private or not at once, once the person agreed, rather than
  /// on Save, which the content alone waits for, calling `agreed` as the
  /// person agrees; whether it was changed.
  Future<bool> Function(bool private, VoidCallback agreed)? onPrivate,
}) => showAdaptiveSheet<StudysetContent>(
  context,
  // Swiping would discard changes without asking.
  swipeable: false,
  builder: (context) => _StudysetSheet(
    initial: initial,
    insideAnother: insideAnother,
    inheritedColorName: inheritedColorName,
    inheritedLanguages: inheritedLanguages,
    inheritedLicense: inheritedLicense,
    studysetId: studysetId,
    private: private,
    onPrivate: onPrivate,
  ),
);

/// A new studyset's colour at the top level: the brand's cobalt.
const _defaultColor = PaletteColor.cobalt;

class const _StudysetSheet({
  required final StudysetContent? initial,
  required final bool insideAnother,
  required final String? inheritedColorName,
  required final StudysetLanguages inheritedLanguages,
  required final StudysetLicense inheritedLicense,
  final String? studysetId,
  final bool? private,
  final Future<bool> Function(bool private, VoidCallback agreed)? onPrivate,
}) extends StatefulWidget {
  @override
  State<_StudysetSheet> createState() => _StudysetSheetState();
}

class _StudysetSheetState() extends State<_StudysetSheet> {
  late final _title = TextEditingController(text: widget.initial?.title);
  late final _secondaryTitle = TextEditingController(
    text: widget.initial?.secondaryTitle,
  );
  late var _description = widget.initial?.description ?? RichContent.empty();

  /// The licence as it was: the studyset's, or for a new one the one it is
  /// in, which it starts with.
  late final StudysetLicense _licenseBefore = switch (widget.initial) {
    final initial? => (
      license: initial.license,
      holder: initial.licenseHolder,
      year: initial.licenseYear,
    ),
    null => widget.inheritedLicense,
  };
  late final _license = TextEditingController(text: _licenseBefore.license);
  late final _licenseHolder = TextEditingController(
    text: _licenseBefore.holder,
  );
  late final _licenseYear = TextEditingController(
    text: _licenseBefore.year?.toString(),
  );
  final _licenseFocus = FocusNode();
  final _yearFocus = FocusNode();

  /// The colour's name as the content holds it: none to take the colour of
  /// the studyset it is in (or, at the top level, the neutral one of
  /// studysets from before colours). An existing studyset keeps its colour,
  /// even one only a newer app version knows, until another is picked.
  late String? _colorName = switch (widget.initial) {
    final initial? => initial.colorName,
    null => widget.insideAnother ? null : _defaultColor.name,
  };

  /// The ID of the subject it is filed under, on a top studyset alone;
  /// one only a newer app version knows is kept until another is picked.
  late String? _subject = widget.initial?.subject;

  /// Whether the studyset gives languages of its own: off, it takes those
  /// of the studyset it is in, or has none at the top level.
  late var _setLanguages =
      widget.initial?.frontLanguage != null ||
      widget.initial?.backLanguage != null;

  /// The languages chosen, kept while switched off, for switching back on.
  late String? _frontLanguage = widget.initial?.frontLanguage;
  late String? _backLanguage = widget.initial?.backLanguage;

  /// Whether the studyset is private now, as last changed here: as soon
  /// as the person agreed, while everything in it is written anew.
  late var _private = widget.private;

  /// Whether its privacy is being changed: every row of its tree written
  /// anew, a minute for thousands of cards (the developer's review, 10 Nov
  /// 2026: the switch stood still meanwhile, as if nothing happened).
  var _changing = false;

  Future<void> _setPrivate(bool private) async {
    final before = _private;
    try {
      final changed =
          await widget.onPrivate?.call(private, () {
            if (mounted) {
              setState(() {
                _private = private;
                _changing = true;
              });
            }
          }) ??
          false;
      if (mounted && !changed) {
        setState(() => _private = before);
      }
    } on Object {
      // Cut short, as it stood: the rewrite said why.
      if (mounted) {
        setState(() => _private = before);
      }
      rethrow;
    } finally {
      if (mounted) {
        setState(() => _changing = false);
      }
    }
  }

  @override
  void initState() {
    super.initState();
    // The Create or Save button follows the title.
    _title.addListener(() => setState(() {}));
    _secondaryTitle.addListener(() => setState(() {}));
    // As are the note on an older licence and the year's error.
    _license.addListener(() => setState(() {}));
    _licenseHolder.addListener(() => setState(() {}));
    _licenseYear.addListener(() => setState(() {}));
    // A year typed only in part says so once the person moves on.
    _yearFocus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _title.dispose();
    _secondaryTitle.dispose();
    _license.dispose();
    _licenseHolder.dispose();
    _licenseYear.dispose();
    _licenseFocus.dispose();
    _yearFocus.dispose();
    super.dispose();
  }

  /// The licence as the sheet holds it.
  StudysetLicense get _licenseNow {
    final holder = _licenseHolder.text.trim();
    return (
      license: canonicalLicense(_license.text),
      holder: holder.isEmpty ? null : holder,
      year: int.tryParse(_licenseYear.text.trim()),
    );
  }

  /// Whether the year is one a copyright can have been from, as far as
  /// next year, or none is given.
  bool get _yearValid {
    final text = _licenseYear.text.trim();
    final year = int.tryParse(text);
    return text.isEmpty ||
        (year != null &&
            year >= earliestLicenseYear &&
            year <= clock.now().year + 1);
  }

  /// What is wrong with the year, once there is something to say: a whole
  /// year out of range, or part of one when the person has moved on; null
  /// while it is being typed, fine or empty.
  String? _yearError(AppLocalizations l10n) {
    final whole = _licenseYear.text.trim().length == 4;
    if (_yearValid || (!whole && _yearFocus.hasFocus)) {
      return null;
    }
    return l10n.studysetSheetLicenseYearInvalid(
      earliestLicenseYear,
      clock.now().year + 1,
    );
  }

  Future<void> _chooseLicense() async {
    if (await showLicenseChooser(context) case final license?) {
      _license.text = license;
    }
  }

  /// The content as the sheet holds it.
  StudysetContent get _content {
    final initial = widget.initial;
    final secondaryTitle = _secondaryTitle.text.trim();
    final license = _licenseNow;
    return StudysetContent(
      title: _title.text.trim(),
      description: _description,
      secondaryTitle: secondaryTitle.isEmpty ? null : secondaryTitle,
      colorName: _colorName,
      license: license.license,
      licenseHolder: license.holder,
      licenseYear: license.year,
      frontLanguage: _setLanguages ? _frontLanguage : null,
      backLanguage: _setLanguages ? _backLanguage : null,
      studyOptions: initial?.studyOptions,
      bibliography: initial?.bibliography ?? const [],
      published: initial?.published,
      publishedAt: initial?.publishedAt,
      examPlans: initial?.examPlans ?? const [],
      exam: initial?.exam,
      subject: _subject,
      // Chosen where code is written (Halkyon's ADR 0062, D10).
      codeLanguage: initial?.codeLanguage,
    );
  }

  bool get _hasChanges => switch (widget.initial) {
    final initial? => _content != initial,
    null =>
      _title.text.trim().isNotEmpty ||
          _secondaryTitle.text.trim().isNotEmpty ||
          _description != RichContent.empty() ||
          _colorName != (widget.insideAnother ? null : _defaultColor.name) ||
          _licenseNow != _licenseBefore ||
          _subject != null ||
          (_setLanguages && (_frontLanguage ?? _backLanguage) != null),
  };

  /// The colour the picker shows: the studyset's own, or while it takes the
  /// colour of the studyset it is in, that one.
  PaletteColor get _shownColor =>
      PaletteColor.byName(_colorName) ??
      PaletteColor.byName(widget.inheritedColorName) ??
      _defaultColor;

  /// Asks for the subject; one picked gives the studyset its colour, the
  /// studyset's to change from then on (decided by the developer, 9 Nov
  /// 2026).
  Future<void> _pickSubject() async {
    if (await pickSubject(context, selected: Subject.byId(_subject))
        case final subject?) {
      setState(() {
        _subject = subject.id;
        _colorName = subject.color?.name ?? _colorName;
      });
    }
  }

  Future<void> _editDescription() async {
    if (await editRichText(
          context,
          _description,
          title: AppLocalizations.of(context).studysetDescriptionEditTitle,
          studysetId: widget.studysetId,
        )
        case final edited?) {
      setState(() => _description = edited);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final creating = widget.initial == null;
    final inheriting = widget.insideAnother && _colorName == null;
    return PopScope<StudysetContent>(
      canPop: !_hasChanges,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) {
          return;
        }
        final navigator = Navigator.of(context);
        if (await confirmDestructiveAction(
          context,
          title: l10n.studysetSheetDiscardTitle,
          message: l10n.studysetSheetDiscardMessage,
          confirmLabel: l10n.studysetSheetDiscardConfirm,
        )) {
          navigator.pop();
        }
      },
      child: SheetScaffold(
        title: creating
            ? l10n.studysetSheetCreateTitle
            : l10n.studysetSheetEditTitle,
        // A long form whose parts shouldn't make it jump.
        heightFactor: 0.85,
        footer: FilledButton(
          onPressed: _title.text.trim().isEmpty || !_yearValid
              ? null
              : () => Navigator.of(context).pop(_content),
          child: Text(
            creating ? l10n.studysetSheetCreate : l10n.studysetSheetSave,
          ),
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            TextField(
              maxLength: TextLimits.title,
              buildCounter: nearLimitCounter,
              controller: _title,
              // No keyboard popping up as the sheet opens: the person taps
              // the field when ready.
              textCapitalization: TextCapitalization.sentences,
              decoration: requiredDecoration(
                context,
                InputDecoration(
                  labelText: l10n.studysetSheetTitleLabel,
                  border: const OutlineInputBorder(),
                ),
                missing: _title.text.trim().isEmpty,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              // A book's subtitle fits, as long as a title (the developer's,
              // 19 Dec 2026).
              maxLength: TextLimits.title,
              buildCounter: nearLimitCounter,
              controller: _secondaryTitle,
              // Every surface shows it in capitals, so it is typed that way.
              textCapitalization: TextCapitalization.characters,
              inputFormatters: const [UpperCaseText()],
              decoration: InputDecoration(
                labelText: l10n.studysetSheetSecondaryLabel,
                suffixIcon: FieldInfoButton(l10n.studysetSheetSecondaryHelper),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            _DescriptionField(
              description: _description,
              onTap: _editDescription,
            ),
            // A sub-studyset's subject is its top studyset's.
            if (!widget.insideAnother) ...[
              const SizedBox(height: 24),
              Text(
                l10n.studysetSheetSubject,
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              _SubjectField(
                subject: Subject.byId(_subject),
                onTap: _pickSubject,
              ),
            ],
            const SizedBox(height: 24),
            Text(l10n.studysetSheetColor, style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: PaletteColorPicker(
                    selected: _shownColor,
                    // Picking a colour stops taking the other studyset's.
                    onChanged: (color) =>
                        setState(() => _colorName = color.name),
                  ),
                ),
                // Taking the colour of the studyset it is in, beside the
                // colour: a compact box and its word.
                if (widget.insideAnother) ...[
                  const SizedBox(width: 8),
                  InkWell(
                    borderRadius: BorderRadius.circular(4),
                    // Unticked, it keeps the colour it was showing.
                    onTap: () => setState(
                      () => _colorName = inheriting ? _shownColor.name : null,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Checkbox(
                            value: inheriting,
                            visualDensity: VisualDensity.compact,
                            onChanged: (inherit) => setState(
                              () => _colorName = inherit ?? false
                                  ? null
                                  : _shownColor.name,
                            ),
                          ),
                          Text(
                            l10n.studysetSheetInheritColor,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 24),
            Text(l10n.studysetSheetLicense, style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: _chooseLicense,
                icon: const Icon(LucideIcons.sparkles, size: 18),
                label: Text(l10n.studysetSheetLicenseHelp),
              ),
            ),
            const SizedBox(height: 8),
            // The licence, and its year at the end of the same line: four
            // digits need no more.
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _LicenseField(
                    controller: _license,
                    focusNode: _licenseFocus,
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 140,
                  child: TextField(
                    controller: _licenseYear,
                    focusNode: _yearFocus,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      // A Japanese or Chinese keyboard's full-width digits
                      // as the digits they are, not dropped.
                      const _HalfWidthDigits(),
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(4),
                    ],
                    decoration: InputDecoration(
                      labelText: l10n.studysetSheetLicenseYear,
                      suffixIcon: FieldInfoButton(
                        l10n.studysetSheetLicenseYearHelper,
                      ),
                      border: const OutlineInputBorder(),
                      errorText: _yearError(l10n),
                      // The error is wider than the field.
                      errorMaxLines: 4,
                    ),
                  ),
                ),
              ],
            ),
            if (_licenseNow.license case final license?)
              if (newerCreativeCommons(license) case final current?)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        LucideIcons.info,
                        size: 16,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.studysetSheetLicenseNewer(license, current),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            const SizedBox(height: 12),
            TextField(
              maxLength: TextLimits.title,
              buildCounter: nearLimitCounter,
              controller: _licenseHolder,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: l10n.studysetSheetLicenseHolder,
                suffixIcon: FieldInfoButton(
                  l10n.studysetSheetLicenseHolderHelper,
                ),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              l10n.studysetSheetLanguages,
              style: theme.textTheme.labelLarge,
            ),
            const SizedBox(height: 4),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.studysetSheetSetLanguages),
              subtitle: Text(
                widget.insideAnother
                    ? '${l10n.studysetSheetLanguagesHelper} '
                          '${l10n.studysetSheetLanguagesInherited}'
                    : l10n.studysetSheetLanguagesHelper,
              ),
              value: _setLanguages,
              onChanged: (on) => setState(() {
                _setLanguages = on;
                // Set for the first time, they start from those it took.
                if (on && _frontLanguage == null && _backLanguage == null) {
                  _frontLanguage = widget.inheritedLanguages.front;
                  _backLanguage = widget.inheritedLanguages.back;
                }
              }),
            ),
            if (_setLanguages) ...[
              const SizedBox(height: 12),
              _LanguageDropdown(
                label: l10n.studysetSheetFrontLanguage,
                value: _frontLanguage,
                onChanged: (language) =>
                    setState(() => _frontLanguage = language),
              ),
              const SizedBox(height: 12),
              _LanguageDropdown(
                label: l10n.studysetSheetBackLanguage,
                value: _backLanguage,
                onChanged: (language) =>
                    setState(() => _backLanguage = language),
              ),
            ],
            // Who can read it (ADR 0019), here rather than in its options
            // (the developer's review of 3 Nov 2026), what it means one tap
            // away.
            if (_private case final private?) ...[
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.studysetSheetVisibility,
                      style: theme.textTheme.labelLarge,
                    ),
                  ),
                  HelpButton(
                    private
                        ? l10n.studysetReadableBody
                        : l10n.studysetPrivateBody,
                    title: l10n.studysetSheetPrivate,
                  ),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: Icon(
                  private ? LucideIcons.lock : LucideIcons.lockOpen,
                ),
                title: Text(l10n.studysetSheetPrivate),
                value: private,
                onChanged: _changing ? null : _setPrivate,
              ),
              if (_changing)
                Row(
                  children: [
                    const ButtonLoadingIndicator(),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        private
                            ? l10n.studysetSheetMakingPrivate
                            : l10n.studysetSheetMakingReadable,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
            ],
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

/// The licence, typed: any text, suggesting the [knownLicenses] that hold
/// what is typed so far.
/// The subject chosen, or an invitation to choose one, opening the picker.
class const _SubjectField({
  required final Subject? subject,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListTile(
      shape: RoundedRectangleBorder(
        side: BorderSide(color: theme.colorScheme.outline),
        borderRadius: BorderRadius.circular(4),
      ),
      contentPadding: const EdgeInsetsDirectional.only(start: 12, end: 8),
      leading: switch (subject) {
        final subject? => SubjectBadge(subject),
        null => const Icon(LucideIcons.shapes),
      },
      title: Text(
        subject?.nameIn(l10n) ?? l10n.studysetSheetSubjectNone,
        style: subject == null
            ? TextStyle(color: theme.colorScheme.onSurfaceVariant)
            : null,
      ),
      trailing: const Icon(LucideIcons.chevronDown),
      onTap: onTap,
    );
  }
}

class const _LicenseField({
  required final TextEditingController controller,
  required final FocusNode focusNode,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return RawAutocomplete<String>(
      textEditingController: controller,
      focusNode: focusNode,
      optionsBuilder: (value) {
        final typed = value.text.trim().toUpperCase();
        return [
          for (final license in knownLicenses)
            if (license.toUpperCase().contains(typed)) license,
        ];
      },
      fieldViewBuilder: (context, controller, focusNode, onSubmitted) =>
          TextField(
            maxLength: TextLimits.phrase,
            buildCounter: nearLimitCounter,
            controller: controller,
            focusNode: focusNode,
            decoration: InputDecoration(
              labelText: l10n.studysetSheetLicenseLabel,
              suffixIcon: FieldInfoButton(l10n.studysetSheetLicenseHelper),
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (_) => onSubmitted(),
          ),
      optionsViewBuilder: (context, onSelected, options) => Align(
        alignment: AlignmentDirectional.topStart,
        child: Material(
          elevation: 4,
          borderRadius: BorderRadius.circular(8),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 240, maxWidth: 360),
            child: ListView(
              padding: EdgeInsets.zero,
              shrinkWrap: true,
              children: [
                for (final option in options)
                  ListTile(
                    dense: true,
                    title: Text(option),
                    onTap: () => onSelected(option),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Chooses the language of one side of the cards, by its name in the app's
/// language, or none.
class const _LanguageDropdown({
  required final String label,
  required final String? value,
  required final ValueChanged<String?> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final languages = [
      for (final tag in contentLanguages)
        (tag: tag, name: contentLanguageName(l10n, tag)),
    ]..sort((a, b) => a.name.compareTo(b.name));
    return DropdownButtonFormField<String?>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
      items: [
        DropdownMenuItem(child: Text(l10n.studysetSheetLanguageNotSet)),
        for (final language in languages)
          DropdownMenuItem(value: language.tag, child: Text(language.name)),
        // A language from a newer app version stays chosen, by its tag.
        if (value case final other? when !contentLanguages.contains(other))
          DropdownMenuItem(value: other, child: Text(other)),
      ],
      onChanged: onChanged,
    );
  }
}

/// The description as a field: its text, up to three lines, or a word that
/// there is one without text (only an image, say), or an invitation to
/// write one in italics; a chevron leads on, as tapping opens the editor.
class const _DescriptionField({
  required final RichContent description,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = description.plainText.trim();
    return ChevronField(
      label: l10n.studysetSheetDescription,
      value: description.isBlank
          ? null
          : text.isNotEmpty
          ? text
          : l10n.studysetSheetDescriptionAdded,
      placeholder: l10n.studysetSheetDescriptionAdd,
      onTap: onTap,
    );
  }
}

/// Turns what is typed into capitals: a secondary title, a studyset's and a
/// course's.
class const UpperCaseText() extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(text: newValue.text.toUpperCase());
}

/// Full-width digits (`２０２６`) as the ordinary ones.
class const _HalfWidthDigits() extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(
    text: String.fromCharCodes([
      for (final code in newValue.text.codeUnits)
        // ０ (U+FF10) to ９ (U+FF19) lie 0xFEE0 above 0 to 9.
        if (code >= 0xFF10 && code <= 0xFF19) code - 0xFEE0 else code,
    ]),
  );
}
