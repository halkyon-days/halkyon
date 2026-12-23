import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_dependencies.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/bloc/profile_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/model/profile.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/widget/recording_texts.dart';
import 'package:halkyone_taygete_flutter/src/feature/weight/widget/weight_card.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Opens *Your body* over [context]'s.
Future<void> openProfileScreen(BuildContext context) {
  final profile = PersonScope.of<TaygetePerson>(context).profile;
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => BlocProvider(
        create: (context) => ProfileCubit(profile)..open(),
        child: const ProfileScreen(),
      ),
    ),
  );
}

/// The figures of the person's body (ADR 0030, D33), each optional: what the
/// Loop is set up with, and calories and heart-rate zones will work from.
class const ProfileScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<ProfileCubit, ProfileState>(
      listenWhen: (before, now) => before.phase != now.phase,
      listener: (context, state) {
        if (state.phase == ProfilePhase.saved) {
          Navigator.of(context).pop();
        }
      },
      builder: (context, state) => Scaffold(
        appBar: AppBar(title: Text(l10n.profileTitle)),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: readableContentMaxWidth,
              ),
              child: switch (state.phase) {
                ProfilePhase.loading => const AppLoadingIndicator(),
                ProfilePhase.locked => Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    l10n.profileLocked,
                    textAlign: TextAlign.center,
                  ),
                ),
                _ => ProfileForm(
                  profile: state.profile,
                  onSave: (profile) =>
                      context.read<ProfileCubit>().save(profile),
                ),
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// The profile's fields, [onSave] given what they hold once each is valid.
class const ProfileForm({
  required final ProfileContent profile,
  required final void Function(ProfileContent profile) onSave,

  /// What Save says; *Save* where not given.
  final String? saveLabel,

  /// The fields shown, each then needed (the Loop's setup asks for what it
  /// lacks, ADR 0030, D34); every one, each optional, where not given.
  final Set<ProfileField>? only,

  /// What the form says first; *Your body*'s introduction where not given.
  final String? intro,
  super.key,
}) extends StatefulWidget {
  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState() extends State<ProfileForm> {
  final _form = GlobalKey<FormState>();
  late Sex? _sex = widget.profile.sex;
  late DateTime? _birthDate = widget.profile.birthDate;
  late TrainingBackground? _background = widget.profile.trainingBackground;
  late TypicalDay? _day = widget.profile.typicalDay;
  late Duration? _sleep = widget.profile.sleepGoal;
  late final _height = _text(widget.profile.heightCm);

  /// What the weight is typed in; the region's until [didChangeDependencies]
  /// where the person chose none.
  late WeightUnit _unit = widget.profile.weightUnit ?? WeightUnit.kilograms;
  late final bool _unitChosen = widget.profile.weightUnit != null;
  late final _weight = _text(widget.profile.weightKg);

  /// The weight in kilograms as it was before it was shown in [_unit],
  /// rounded, and what it was shown as: kept while the field is untouched,
  /// so that a weight passing through pounds comes back as it was.
  late double? _exactKilograms = widget.profile.weightKg;
  late String _shownWeight = _weight.text;

  /// The weight in the field, in kilograms.
  double? get _weightKilograms => _weight.text == _shownWeight
      ? _exactKilograms
      : switch (_number(_weight.text)) {
          final typed? => _unit.toKilograms(typed),
          null => null,
        };
  late final _resting = _text(widget.profile.restingHeartRate);
  late final _max = _text(widget.profile.maxHeartRate);
  late final _vo2 = _text(widget.profile.vo2Max);

  var _regionApplied = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_unitChosen && !_regionApplied) {
      _regionApplied = true;
      _setUnit(weightUnitOf(context, null), chosen: false);
    }
  }

  /// Shows the weight typed so far in [unit] from now on.
  void _setUnit(WeightUnit unit, {bool chosen = true}) {
    final kilograms = _weightKilograms;
    _unit = unit;
    if (chosen) {
      _chosenUnit = unit;
    }
    if (kilograms != null) {
      _weight.text = _figure(unit.fromKilograms(kilograms));
      _exactKilograms = kilograms;
      _shownWeight = _weight.text;
    }
  }

  /// The unit the person picked here; null until they do.
  late WeightUnit? _chosenUnit = widget.profile.weightUnit;

  static String _figure(double value) =>
      value.toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), '');

  bool _shows(ProfileField field) => widget.only?.contains(field) ?? true;

  bool get _needed => widget.only != null;

  static TextEditingController _text(num? value) => TextEditingController(
    text: switch (value) {
      null => '',
      final double kg =>
        kg.toStringAsFixed(1).replaceFirst(RegExp(r'\.0$'), ''),
      _ => '$value',
    },
  );

  @override
  void dispose() {
    for (final controller in [_height, _weight, _resting, _max, _vo2]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final born = _birthDate;
    return Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(widget.intro ?? l10n.profileIntro),
          const SizedBox(height: 16),
          if (_shows(ProfileField.sex))
            _Choice<Sex>(
              needed: _needed,
              label: l10n.profileSex,
              helper: l10n.profileSexHint,
              value: _sex,
              names: {
                Sex.female: l10n.profileSexFemale,
                Sex.male: l10n.profileSexMale,
              },
              onChanged: (sex) => setState(() => _sex = sex),
            ),
          if (_shows(ProfileField.birthDate))
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.profileBirthDate),
              subtitle: Text(
                switch (born) {
                  null when _needed => l10n.profileNeeded,
                  null => l10n.profileNotGiven,
                  _ => DateFormat.yMMMd(locale).format(born),
                },
              ),
              onTap: _pickBirthDate,
            ),
          if (_shows(ProfileField.height))
            _Figure(
              controller: _height,
              needed: _needed,
              label: l10n.profileHeight,
              unit: l10n.profileHeightUnit,
              range: (100, 250),
            ),
          if (_shows(ProfileField.weight)) ...[
            _Figure(
              controller: _weight,
              needed: _needed,
              label: l10n.profileWeight,
              unit: switch (_unit) {
                WeightUnit.kilograms => l10n.profileWeightUnit,
                WeightUnit.pounds => l10n.profileWeightUnitPounds,
              },
              range: switch (_unit) {
                WeightUnit.kilograms => (20, 300),
                WeightUnit.pounds => (44, 660),
              },
              decimal: true,
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(child: Text(l10n.profileWeightIn)),
                  SegmentedButton<WeightUnit>(
                    showSelectedIcon: false,
                    segments: [
                      ButtonSegment(
                        value: WeightUnit.kilograms,
                        label: Text(l10n.profileWeightUnit),
                        tooltip: l10n.profileWeightKilograms,
                      ),
                      ButtonSegment(
                        value: WeightUnit.pounds,
                        label: Text(l10n.profileWeightUnitPounds),
                        tooltip: l10n.profileWeightPounds,
                      ),
                    ],
                    selected: {_unit},
                    onSelectionChanged: (units) =>
                        setState(() => _setUnit(units.single)),
                  ),
                ],
              ),
            ),
          ],
          if (_shows(ProfileField.restingHeartRate))
            _Figure(
              controller: _resting,
              needed: _needed,
              label: l10n.profileRestingHeartRate,
              unit: l10n.profileBpmUnit,
              range: (20, 120),
            ),
          if (_shows(ProfileField.maxHeartRate))
            _Figure(
              controller: _max,
              needed: _needed,
              label: l10n.profileMaxHeartRate,
              unit: l10n.profileBpmUnit,
              range: (100, 240),
            ),
          if (_shows(ProfileField.vo2Max))
            _Figure(
              controller: _vo2,
              needed: _needed,
              label: l10n.profileVo2Max,
              unit: l10n.profileVo2MaxUnit,
              range: (10, 95),
            ),
          if (_shows(ProfileField.trainingBackground))
            _Choice<TrainingBackground>(
              needed: _needed,
              label: l10n.profileTrainingBackground,
              value: _background,
              names: {
                TrainingBackground.occasional: l10n.trainingOccasional,
                TrainingBackground.regular: l10n.trainingRegular,
                TrainingBackground.frequent: l10n.trainingFrequent,
                TrainingBackground.heavy: l10n.trainingHeavy,
                TrainingBackground.semiPro: l10n.trainingSemiPro,
                TrainingBackground.pro: l10n.trainingPro,
              },
              onChanged: (value) => setState(() => _background = value),
            ),
          if (_shows(ProfileField.typicalDay))
            _Choice<TypicalDay>(
              needed: _needed,
              label: l10n.profileTypicalDay,
              value: _day,
              names: {
                TypicalDay.mostlySitting: l10n.typicalDaySitting,
                TypicalDay.mostlyStanding: l10n.typicalDayStanding,
                TypicalDay.mostlyMoving: l10n.typicalDayMoving,
              },
              onChanged: (value) => setState(() => _day = value),
            ),
          if (_shows(ProfileField.sleepGoal))
            _Choice<Duration>(
              needed: _needed,
              label: l10n.profileSleepGoal,
              value: _sleep,
              names: {
                for (var minutes = 300; minutes <= 660; minutes += 30)
                  Duration(minutes: minutes): clockTime(
                    Duration(minutes: minutes),
                  ),
              },
              onChanged: (value) => setState(() => _sleep = value),
            ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _save,
            child: Text(widget.saveLabel ?? l10n.profileSave),
          ),
        ],
      ),
    );
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate?.toLocal() ?? DateTime(now.year - 30),
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked != null) {
      setState(
        () => _birthDate = DateTime.utc(picked.year, picked.month, picked.day),
      );
    }
  }

  void _save() {
    final valid = _form.currentState?.validate() ?? false;
    final bornMissing =
        _needed && _shows(ProfileField.birthDate) && _birthDate == null;
    if (!valid || bornMissing) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).profileInvalid)),
      );
      return;
    }
    int? whole(TextEditingController c) => int.tryParse(c.text.trim());
    widget.onSave(
      ProfileContent(
        sex: _sex,
        birthDate: _birthDate,
        heightCm: whole(_height),
        weightKg: _weightKilograms,
        restingHeartRate: whole(_resting),
        maxHeartRate: whole(_max),
        vo2Max: whole(_vo2),
        trainingBackground: _background,
        typicalDay: _day,
        sleepGoal: _sleep,
        // Kept as it was where the form doesn't show the weight.
        weightUnit: _shows(ProfileField.weight)
            ? _chosenUnit
            : widget.profile.weightUnit,
      ),
    );
  }
}

/// [text] as a number, a decimal comma taken as a point; null for none.
double? _number(String text) =>
    double.tryParse(text.trim().replaceAll(',', '.'));

/// A figure typed in, blank or within [range].
class const _Figure({
  required final TextEditingController controller,
  required final String label,
  required final String unit,
  required final (num, num) range,
  final bool decimal = false,

  /// Whether it may not stay blank.
  final bool needed = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        suffixText: unit,
        helperText: '${range.$1}–${range.$2}',
      ),
      keyboardType: TextInputType.numberWithOptions(decimal: decimal),
      inputFormatters: [
        FilteringTextInputFormatter.allow(
          RegExp(decimal ? '[0-9.,]' : '[0-9]'),
        ),
      ],
      validator: (text) {
        if (text == null || text.trim().isEmpty) {
          return needed ? AppLocalizations.of(context).profileNeeded : null;
        }
        final value = _number(text);
        return value == null || value < range.$1 || value > range.$2
            ? '${range.$1}–${range.$2}'
            : null;
      },
    ),
  );
}

/// One of [names]' values, or none.
class const _Choice<T>({
  required final String label,
  final String? helper,
  required final T? value,
  required final Map<T, String> names,
  required final void Function(T? value) onChanged,

  /// Whether it may not stay blank.
  final bool needed = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: DropdownButtonFormField<T?>(
        initialValue: value,
        decoration: InputDecoration(labelText: label, helperText: helper),
        items: [
          DropdownMenuItem(child: Text(l10n.profileNotGiven)),
          for (final MapEntry(:key, value: name) in names.entries)
            DropdownMenuItem(value: key, child: Text(name)),
        ],
        onChanged: onChanged,
        validator: (value) =>
            needed && value == null ? l10n.profileNeeded : null,
      ),
    );
  }
}
