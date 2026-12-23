/// The app's locations: the four tabs, a studyset's screen inside the library
/// tab, and the focused surfaces that cover the tabs.
abstract final class RoutePaths() {
  /// The home tab, where the app opens.
  static const home = '/';

  /// The library tab.
  static const library = '/library';

  /// The explore tab.
  static const explore = '/explore';

  /// The profile tab.
  static const profile = '/profile';

  /// Settings, over the tabs.
  static const settings = '/settings';

  /// The reading deadlines on a line of days, over the tabs.
  static const readingTimeline = '/reading-timeline';

  /// A studyset's screen, nested in the library tab, above the screens of
  /// the studysets it sits in.
  static String studyset(String id) => '/library/studysets/$id';

  /// A course's screen, nested in the library tab (ADR 0079, D7).
  static String course(String id) => '/library/courses/$id';

  /// Whether [path] is a studyset's screen or one of its own inside the
  /// tabs: its notes, paths and dictionary.
  static bool isInsideStudyset(String path) =>
      path.startsWith('/library/studysets/') || path.startsWith('/studysets/');

  /// Studying a studyset, over the tabs; [query] says how, when not as the
  /// person's settings have it (a study button's focus).
  static String study(
    String studysetId, {
    Map<String, String> query = const {},
  }) => Uri(
    path: '/study/$studysetId',
    queryParameters: query.isEmpty ? null : query,
  ).toString();

  /// A studyset's card browser, over the tabs; with [subtree], also the
  /// cards of every studyset inside it.
  static String cardBrowser(String studysetId, {bool subtree = false}) => Uri(
    path: '/studysets/$studysetId/flashcards',
    queryParameters: subtree ? const {'subtree': '1'} : null,
  ).toString();

  /// The review of the draft [threadId] within the shared space of the
  /// studyset [studysetId], over the tabs (Halkyon's ADR 0065, D16).
  static String draftReview(String studysetId, String threadId) =>
      '/studysets/$studysetId/drafts/$threadId';

  /// A new card in a studyset, over the tabs.
  static String newCard(String studysetId) =>
      '/studysets/$studysetId/cards/new';

  /// A card of a studyset, over the tabs.
  static String card(String studysetId, String cardId) =>
      '/studysets/$studysetId/cards/$cardId';

  /// A new note in a studyset, over the tabs.
  static String newNote(String studysetId) =>
      '/studysets/$studysetId/notes/new';

  /// A note of a studyset, over the tabs.
  static String note(String studysetId, String noteId) =>
      '/studysets/$studysetId/notes/$noteId';

  /// The dictionary of a studyset's language, to add words from.
  static String dictionary(String studysetId) =>
      '/studysets/$studysetId/dictionary';

  /// Watching from Jellyfin for a studyset: what of the server it is tied
  /// to and the libraries, or what [parentId] ([name]) holds.
  static String jellyfin(String studysetId, {String? parentId, String? name}) =>
      Uri(
        path: '/studysets/$studysetId/jellyfin',
        queryParameters: parentId == null
            ? null
            : {'in': parentId, 'name': ?name},
      ).toString();

  /// The person's Jellyfin server from the Library, in its tab: its
  /// libraries of every kind (the developer's, 27 Nov 2026).
  static const jellyfinLibraries = '/jellyfin';

  /// The books of the Jellyfin server (Halkyon's ADR 0048): from the
  /// Library over the tabs, or for the studyset [studysetId] inside it; its
  /// libraries, or what [parentId] ([name]) holds.
  static String books({String? studysetId, String? parentId, String? name}) =>
      Uri(
        path: studysetId == null ? '/books' : '/studysets/$studysetId/books',
        queryParameters: parentId == null
            ? null
            : {'in': parentId, 'name': ?name},
      ).toString();

  /// A book of the Jellyfin server read alone, over the tabs; added to
  /// [studysetId] where given, else to one the person picks.
  static String readBook(String itemId, {String? studysetId}) => Uri(
    path: '/books/read/$itemId',
    queryParameters: studysetId == null ? null : {'studyset': studysetId},
  ).toString();

  /// A video of the Jellyfin server, watched to learn the words of its
  /// subtitles into a studyset, over the tabs.
  static String watch(String studysetId, String itemId) =>
      '/watch/$studysetId/$itemId';

  /// A PDF, to read, over the tabs; at [page] when given, else where reading
  /// left off. Cards and screenshots tied to a page name only the PDF, which
  /// knows its studyset.
  static String pdf(String pdfId, {int? page}) => Uri(
    path: '/pdfs/$pdfId',
    queryParameters: page == null ? null : {'page': '$page'},
  ).toString();

  /// A learning path of a studyset, to work through, over the tabs.
  static String path(String studysetId, String pathId) =>
      '/studysets/$studysetId/paths/$pathId';

  /// A learning path of a studyset, to write, over the tabs.
  static String editPath(String studysetId, String pathId) =>
      '/studysets/$studysetId/paths/$pathId/edit';

  /// A step of a learning path, to write, over the tabs.
  static String pathStep(String studysetId, String pathId, String stepId) =>
      '/studysets/$studysetId/paths/$pathId/steps/$stepId';

  /// A published studyset's discussions, over the tabs: those within the
  /// topic [topic] (a studyset's id in the release [version], which asking
  /// about it names), named [title], or all; with [ask]
  /// (`<kind>:<item>:<version>`: a card, note or step), asking about it at
  /// once.
  static String discussions(
    String publicId, {
    String? topic,
    int? version,
    String? title,
    String? ask,
  }) {
    final query = {
      'topic': ?topic,
      if (version != null) 'version': '$version',
      'title': ?title,
      'ask': ?ask,
    };
    return Uri(
      path: '/discussions/$publicId',
      queryParameters: query.isEmpty ? null : query,
    ).toString();
  }

  /// A question on a published studyset, with its answers, over the tabs.
  static String discussion(String publicId, String questionId) =>
      '/discussions/$publicId/$questionId';
}
