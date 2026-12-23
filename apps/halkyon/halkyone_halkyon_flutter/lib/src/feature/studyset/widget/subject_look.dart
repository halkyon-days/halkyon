import 'package:halkyone_halkyon_core/feature/studyset/model/subject.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// How the app names a [SubjectGroup].
extension SubjectGroupName on SubjectGroup {
  /// The group's name in [l10n]'s language.
  String nameIn(AppLocalizations l10n) => switch (this) {
    SubjectGroup.sciences => l10n.subjectGroupSciences,
    SubjectGroup.computing => l10n.subjectGroupComputing,
    SubjectGroup.society => l10n.subjectGroupSociety,
    SubjectGroup.arts => l10n.subjectGroupArts,
    SubjectGroup.everyday => l10n.subjectGroupEveryday,
    SubjectGroup.other => l10n.subjectGroupOther,
  };
}

/// How the app shows a [Subject]: its Lucide icon, the colour a studyset
/// takes when it is chosen, and its name.
extension SubjectLook on Subject {
  /// Its icon.
  IconData get icon => switch (this) {
    Subject.biology => LucideIcons.dna,
    Subject.chemistry => LucideIcons.flaskConical,
    Subject.physics => LucideIcons.atom,
    Subject.astronomy => LucideIcons.telescope,
    Subject.earthSciences => LucideIcons.mountain,
    Subject.environmentalScience => LucideIcons.leaf,
    Subject.medicine => LucideIcons.stethoscope,
    Subject.nursing => LucideIcons.heartPulse,
    Subject.pharmacy => LucideIcons.pill,
    Subject.nutrition => LucideIcons.apple,
    Subject.psychology => LucideIcons.brain,
    Subject.sportsScience => LucideIcons.dumbbell,
    Subject.mathematics => LucideIcons.sigma,
    Subject.statistics => LucideIcons.chartColumn,
    Subject.computerScience => LucideIcons.cpu,
    Subject.softwareEngineering => LucideIcons.code,
    Subject.dataScienceAi => LucideIcons.brainCircuit,
    Subject.itOperations => LucideIcons.server,
    Subject.securityPrivacy => LucideIcons.shieldCheck,
    Subject.engineering => LucideIcons.cog,
    Subject.architecture => LucideIcons.building2,
    Subject.history => LucideIcons.landmark,
    Subject.geography => LucideIcons.globe,
    Subject.politics => LucideIcons.vote,
    Subject.law => LucideIcons.scale,
    Subject.economics => LucideIcons.trendingUp,
    Subject.business => LucideIcons.briefcase,
    Subject.marketing => LucideIcons.megaphone,
    Subject.accountingFinance => LucideIcons.calculator,
    Subject.sociology => LucideIcons.users,
    Subject.anthropology => LucideIcons.footprints,
    Subject.education => LucideIcons.school,
    Subject.mediaStudies => LucideIcons.tv,
    Subject.philosophy => LucideIcons.lightbulb,
    Subject.religiousStudies => LucideIcons.bookOpen,
    Subject.languages => LucideIcons.languages,
    Subject.literature => LucideIcons.bookMarked,
    Subject.linguistics => LucideIcons.speech,
    Subject.artDesign => LucideIcons.palette,
    Subject.music => LucideIcons.music,
    Subject.theatreFilm => LucideIcons.clapperboard,
    Subject.cookingHospitality => LucideIcons.chefHat,
    Subject.drivingLicences => LucideIcons.car,
    Subject.other => LucideIcons.circleQuestionMark,
  };

  /// The colour a studyset takes when it is chosen, its own to change from
  /// then on; none for [Subject.other].
  PaletteColor? get color => PaletteColor.byName(colorName);

  /// Its name in [l10n]'s language.
  String nameIn(AppLocalizations l10n) => switch (this) {
    Subject.biology => l10n.subjectBiology,
    Subject.chemistry => l10n.subjectChemistry,
    Subject.physics => l10n.subjectPhysics,
    Subject.astronomy => l10n.subjectAstronomy,
    Subject.earthSciences => l10n.subjectEarthSciences,
    Subject.environmentalScience => l10n.subjectEnvironmentalScience,
    Subject.medicine => l10n.subjectMedicine,
    Subject.nursing => l10n.subjectNursing,
    Subject.pharmacy => l10n.subjectPharmacy,
    Subject.nutrition => l10n.subjectNutrition,
    Subject.psychology => l10n.subjectPsychology,
    Subject.sportsScience => l10n.subjectSportsScience,
    Subject.mathematics => l10n.subjectMathematics,
    Subject.statistics => l10n.subjectStatistics,
    Subject.computerScience => l10n.subjectComputerScience,
    Subject.softwareEngineering => l10n.subjectSoftwareEngineering,
    Subject.dataScienceAi => l10n.subjectDataScienceAi,
    Subject.itOperations => l10n.subjectItOperations,
    Subject.securityPrivacy => l10n.subjectSecurityPrivacy,
    Subject.engineering => l10n.subjectEngineering,
    Subject.architecture => l10n.subjectArchitecture,
    Subject.history => l10n.subjectHistory,
    Subject.geography => l10n.subjectGeography,
    Subject.politics => l10n.subjectPolitics,
    Subject.law => l10n.subjectLaw,
    Subject.economics => l10n.subjectEconomics,
    Subject.business => l10n.subjectBusiness,
    Subject.marketing => l10n.subjectMarketing,
    Subject.accountingFinance => l10n.subjectAccountingFinance,
    Subject.sociology => l10n.subjectSociology,
    Subject.anthropology => l10n.subjectAnthropology,
    Subject.education => l10n.subjectEducation,
    Subject.mediaStudies => l10n.subjectMediaStudies,
    Subject.philosophy => l10n.subjectPhilosophy,
    Subject.religiousStudies => l10n.subjectReligiousStudies,
    Subject.languages => l10n.subjectLanguages,
    Subject.literature => l10n.subjectLiterature,
    Subject.linguistics => l10n.subjectLinguistics,
    Subject.artDesign => l10n.subjectArtDesign,
    Subject.music => l10n.subjectMusic,
    Subject.theatreFilm => l10n.subjectTheatreFilm,
    Subject.cookingHospitality => l10n.subjectCookingHospitality,
    Subject.drivingLicences => l10n.subjectDrivingLicences,
    Subject.other => l10n.subjectOther,
  };
}
