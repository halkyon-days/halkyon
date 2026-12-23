/// The names of the colours a studyset or topic can have: halkyone_ui's
/// `PaletteColor`s, which needs Flutter (a test of the app holds the two to
/// each other).
const studysetColorNames = [
  'carrot',
  'cerise',
  'cobalt',
  'copper',
  'enzian',
  'fern',
  'forest',
  'ocean',
  'olive',
  'pacific',
  'pickle',
  'pine',
  'pink',
  'plum',
  'purple',
  'reef',
  'sahara',
  'slateblue',
  'soil',
  'strawberry',
];

/// The groups the subject picker lists [Subject]s under.
enum SubjectGroup() {
  /// Sciences and health.
  sciences,

  /// Mathematics and computing.
  computing,

  /// Society.
  society,

  /// Languages and arts.
  arts,

  /// Everyday.
  everyday,

  /// Other.
  other,
}

/// What a studyset is about, filed under one of a fixed list (decided by
/// the developer, 9 and 10 Nov 2026: Vaia's breadth, languages as one,
/// computing in five), each with its icon, name and the colour a studyset
/// takes when it is chosen in the app (`SubjectLook`). A studyset keeps the
/// [id], never renamed; one this app version doesn't know (a newer one's) is
/// kept and read as none.
enum Subject(
  /// How studysets keep it.
  final String id,

  /// Where the picker lists it.
  final SubjectGroup group,

  /// The colour a studyset takes when it is chosen, one of
  /// [studysetColorNames], its own to change from then on; null for none.
  final String? colorName,
) {
  /// Biology.
  biology('biology', SubjectGroup.sciences, 'fern'),

  /// Chemistry.
  chemistry('chemistry', SubjectGroup.sciences, 'reef'),

  /// Physics.
  physics('physics', SubjectGroup.sciences, 'slateblue'),

  /// Astronomy.
  astronomy('astronomy', SubjectGroup.sciences, 'enzian'),

  /// Earth sciences.
  earthSciences('earth-sciences', SubjectGroup.sciences, 'sahara'),

  /// Environmental science.
  environmentalScience(
    'environmental-science',
    SubjectGroup.sciences,
    'forest',
  ),

  /// Medicine.
  medicine('medicine', SubjectGroup.sciences, 'cerise'),

  /// Nursing.
  nursing('nursing', SubjectGroup.sciences, 'strawberry'),

  /// Pharmacy.
  pharmacy('pharmacy', SubjectGroup.sciences, 'pink'),

  /// Nutrition.
  nutrition('nutrition', SubjectGroup.sciences, 'carrot'),

  /// Psychology.
  psychology('psychology', SubjectGroup.sciences, 'plum'),

  /// Sports science.
  sportsScience('sports-science', SubjectGroup.sciences, 'copper'),

  /// Mathematics.
  mathematics('mathematics', SubjectGroup.computing, 'cobalt'),

  /// Statistics.
  statistics('statistics', SubjectGroup.computing, 'ocean'),

  /// Computer science.
  computerScience('computer-science', SubjectGroup.computing, 'slateblue'),

  /// Software engineering.
  softwareEngineering('software-engineering', SubjectGroup.computing, 'enzian'),

  /// Data science and AI.
  dataScienceAi('data-science-ai', SubjectGroup.computing, 'purple'),

  /// IT and operations.
  itOperations('it-operations', SubjectGroup.computing, 'pine'),

  /// Security and privacy.
  securityPrivacy('security-privacy', SubjectGroup.computing, 'forest'),

  /// Engineering.
  engineering('engineering', SubjectGroup.computing, 'soil'),

  /// Architecture.
  architecture('architecture', SubjectGroup.computing, 'sahara'),

  /// History.
  history('history', SubjectGroup.society, 'soil'),

  /// Geography.
  geography('geography', SubjectGroup.society, 'pacific'),

  /// Politics.
  politics('politics', SubjectGroup.society, 'cobalt'),

  /// Law.
  law('law', SubjectGroup.society, 'pickle'),

  /// Economics.
  economics('economics', SubjectGroup.society, 'olive'),

  /// Business.
  business('business', SubjectGroup.society, 'copper'),

  /// Marketing.
  marketing('marketing', SubjectGroup.society, 'carrot'),

  /// Accounting and finance.
  accountingFinance('accounting-finance', SubjectGroup.society, 'pine'),

  /// Sociology.
  sociology('sociology', SubjectGroup.society, 'plum'),

  /// Anthropology.
  anthropology('anthropology', SubjectGroup.society, 'sahara'),

  /// Education.
  education('education', SubjectGroup.society, 'ocean'),

  /// Media studies.
  mediaStudies('media-studies', SubjectGroup.society, 'pink'),

  /// Philosophy.
  philosophy('philosophy', SubjectGroup.society, 'purple'),

  /// Religious studies.
  religiousStudies('religious-studies', SubjectGroup.society, 'olive'),

  /// Languages.
  languages('languages', SubjectGroup.arts, 'cerise'),

  /// Literature.
  literature('literature', SubjectGroup.arts, 'strawberry'),

  /// Linguistics.
  linguistics('linguistics', SubjectGroup.arts, 'enzian'),

  /// Art and design.
  artDesign('art-design', SubjectGroup.arts, 'pink'),

  /// Music.
  music('music', SubjectGroup.arts, 'plum'),

  /// Theatre and film.
  theatreFilm('theatre-film', SubjectGroup.arts, 'cerise'),

  /// Cooking and hospitality.
  cookingHospitality('cooking-hospitality', SubjectGroup.everyday, 'carrot'),

  /// Driving and licences.
  drivingLicences('driving-licences', SubjectGroup.everyday, 'soil'),

  /// Other / not sure.
  other('other', SubjectGroup.other, null);

  /// Whether its studysets offer practice on a machine (Halkyon's ADR 0082,
  /// D3): coding's subjects alone, so that Add material keeps its choices
  /// few elsewhere (the developer's, 19 Dec 2026).
  bool get practises => const {
    computerScience,
    softwareEngineering,
    dataScienceAi,
    itOperations,
    securityPrivacy,
    statistics,
  }.contains(this);

  /// The subject kept as [id]; null for none or one this app doesn't know.
  static Subject? byId(String? id) => _byId[id];

  static final _byId = {for (final subject in values) subject.id: subject};
}
