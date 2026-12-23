import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_server/src/asset/halkyon_files.dart';
import 'package:halkyone_halkyon_server/src/auth/account.dart';
import 'package:halkyone_halkyon_server/src/instance/app_compatibility.dart';
import 'package:halkyone_sync_server/halkyone_sync_server.dart';

/// Where this project's source is published, which the instance names
/// unless its operator sets `SOURCE_URL`. Both licences require offering it
/// to the people who use the instance (AGPL-3.0-or-later for the app,
/// SSPL-1.0 for the server).
const upstreamSourceCodeUrl = 'https://code.halkyon.app/halkyon-days/halkyon';

/// Halkyon's Android releases, known by their certificate: they alone may use
/// this host's passkeys and open its links (ADR 0077, D10).
const AndroidApp _androidApp = (
  package: 'one.halky.halkyon',
  certificateSha256:
      '27:E2:43:FC:BD:C8:26:FF:98:AB:7D:BB:10:43:6C:98:'
      'C3:BE:A2:4B:2A:01:5E:94:E4:CF:C7:D1:FC:2A:00:6C',
  opensLinks: true,
);

/// How Halkyon sets halkyone_base up (ADR 0014), the module giving every
/// Halkyon server its sign-in, the account and its deletion, the pruning, the
/// instance's basics and people's public profiles: the instance says it
/// serves `halkyon` (the app accepts only such an instance; never change it),
/// sign-in mails name the app, the instance names this project's source,
/// works with apps from [minimumAppBuild] on, deletes Learn's own data of a
/// person who goes ([deleteHalkyonData]), profile pages name the app at their
/// foot, and it holds the instance's register with [accounts]' members
/// ([halkyonAccounts]), and keeps people's files, which its asset rows name
/// ([halkyonFiles], Halkyon's ADR 0043), and the spaces people share on its
/// sync engine ([SyncSpaceGrants], ADR 0044). The server sets it up before
/// it starts (`server.dart`),
/// and so do tests that delete people or read profiles.
HalkyonBase halkyonBase({HoldsRegister accounts = const HoldsRegister()}) =>
    HalkyonBase(
      app: 'halkyon',
      appName: 'Halkyon',
      upstreamSourceCodeUrl: upstreamSourceCodeUrl,
      minimumAppBuild: minimumAppBuild,
      deletePersonData: const [deleteHalkyonData],
      profilePageNote: (
        english: 'On Halkyon, a spaced-repetition learning app:',
        german: 'Auf Halkyon, einer Lern-App mit verteilter Wiederholung:',
        link: Uri.parse('https://halkyon.app/learn'),
      ),
      privacyPagePoints: _privacyPagePoints,
      accounts: accounts,
      androidApp: _androidApp,
      files: halkyonFiles,
      spaces: SyncSpaceGrants(),
    );

/// Learn's part in the instance's accounts (ADR 0016), from the operator's
/// [environment]: it holds the register, telling the members
/// `INSTANCE_MEMBERS` names when an account goes. Never a member: Explore
/// searches studysets by their authors' handles in the same query as the
/// releases (`explore_endpoint.dart`), so the profiles must be in Learn's
/// own database. An `ACCOUNT_REGISTER_URL` stops the server as it starts.
HoldsRegister halkyonAccounts([Map<String, String>? environment]) =>
    switch (AccountsMode.fromEnvironment(environment)) {
      final HoldsRegister accounts => accounts,
      MemberOfRegister() => throw StateError(
        "Halkyon holds its instance's register (ADR 0016) and is "
        "never a member of another's: unset ACCOUNT_REGISTER_URL, and name "
        'the other services in INSTANCE_MEMBERS.',
      ),
    };

/// What the instance's privacy page says of Learn's data (ADR 0019, point 4,
/// and ADR 0021, D39): what a private studyset shows the instance, what is
/// published, what goes to it to be answered, conversations with
/// assistants (D13, D52) with the files attached and questions spoken
/// (D67), spelling and grammar checked (ADR 0024), and the learner count.
const List<PrivacyPagePoint> _privacyPagePoints = [
  (
    english:
        'Your studysets, with their flashcards, notes, learning paths and '
        'files, your tags and your settings are kept to sync them between '
        'your devices. A private studyset (new ones are, wherever the device '
        'has keys) is encrypted on your devices, as tags and settings are: '
        'the instance sees its shape, size and rhythm, never its content (its '
        'tree, when it changed, which flashcard was rated how, when, for how '
        'long and in which mode, the PDF pages reached, the outcomes of path '
        'answers, file sizes). One not private the instance can read.',
    german:
        'Deine Lernsets mit ihren Karteikarten, Notizen, Lernpfaden und '
        'Dateien, deine Tags und deine Einstellungen werden aufbewahrt, um sie '
        'zwischen deinen Geräten abzugleichen. Ein privates Lernset (neue sind '
        'es, wo immer das Gerät Schlüssel hat) wird auf deinen Geräten '
        'verschlüsselt, wie Tags und Einstellungen: Die Instanz sieht seine '
        'Form, Größe und seinen Rhythmus, nie seinen Inhalt (seinen Baum, '
        'wann es sich änderte, welche Karteikarte wie, wann, wie lange und in '
        'welchem Modus bewertet wurde, die erreichten PDF-Seiten, die '
        'Ergebnisse von Pfadantworten, Dateigrößen). Eines, das nicht privat '
        'ist, kann die Instanz lesen.',
  ),
  (
    english:
        'Your conversations with assistants are kept to sync them between '
        'your devices, encrypted on them with your key: the instance sees how '
        'many there are, how long and when they were written, never what was '
        'said. A device that can’t encrypt keeps none. An assistant gets what '
        'you choose to send with a question and, where you let it look '
        'further, what it looks up there, and the files you attach: never '
        'your progress, and a private studyset only once you agreed to send '
        'it to that assistant. A question you speak is written by your '
        'device’s own speech recognition: on Android the voice input app '
        'installed (FUTO Voice Input, for one), which hands Halkyon the text '
        'alone and decides itself whether the sound leaves the device, or '
        'else Android’s recogniser, which may send the sound to Google or '
        'the phone’s maker; it never reaches the instance.',
    german:
        'Deine Unterhaltungen mit Assistenten werden aufbewahrt, um sie '
        'zwischen '
        'deinen Geräten abzugleichen, auf ihnen mit deinem Schlüssel '
        'verschlüsselt: Die Instanz sieht, wie viele es sind, wie lang und '
        'wann sie geschrieben wurden, nie, was gesagt wurde. Ein Gerät, das '
        'nicht verschlüsseln kann, bewahrt keine auf. Ein Assistent bekommt, '
        'was du mit einer Frage zu senden auswählst, und, wo du ihn weiter '
        'suchen lässt, was er dort nachschlägt, und die Dateien, die du '
        'anhängst: nie deinen Fortschritt, und ein privates Lernset erst, '
        'nachdem du zugestimmt hast, es diesem Assistenten zu senden. Eine '
        'Frage, die du sprichst, schreibt die Spracherkennung deines Geräts: '
        'auf Android die installierte Spracheingabe-App (etwa FUTO Voice '
        'Input), die Halkyon nur den Text gibt und selbst entscheidet, ob der '
        'Ton das Gerät verlässt, sonst Androids Spracherkennung, die den Ton '
        'an Google oder den Hersteller des Telefons senden kann; die Instanz '
        'erreicht er nie.',
  ),
  (
    english:
        'A studyset you publish, and what you write on others’ (feedback, '
        'questions, answers and comments), everyone signed in here can read.',
    german:
        'Ein Lernset, das du veröffentlichst, und was du zu denen anderer '
        'schreibst (Feedback, Fragen, Antworten und Kommentare), kann jeder '
        'lesen, der hier angemeldet ist.',
  ),
  (
    english:
        'Dictionary searches, a studyset’s corrections and subtitle lines from '
        'Jellyfin go to the instance to be answered, unless your device holds '
        'the dictionaries; it keeps none of them.',
    german:
        'Wörterbuchsuchen, die Korrekturen eines Lernsets und Untertitelzeilen '
        'aus Jellyfin gehen an die Instanz, um beantwortet zu werden, außer '
        'dein Gerät hat die Wörterbücher; sie bewahrt nichts davon auf.',
  ),
  (
    english:
        'Where the instance checks spelling and grammar, what you check and, '
        'while “Check grammar while writing” is on, what you write goes to '
        'its own LanguageTool, a paragraph at a time; in a private studyset '
        'only once you agreed to it there. Neither the instance nor '
        'LanguageTool keeps any of it.',
    german:
        'Wo die Instanz Rechtschreibung und Grammatik prüft, geht, was du '
        'prüfst, und, solange „Grammatik beim Schreiben prüfen“ an ist, was du '
        'schreibst, an ihr eigenes LanguageTool, ein Absatz nach dem anderen; '
        'in einem privaten Lernset erst, nachdem du dort zugestimmt hast. '
        'Weder die Instanz noch LanguageTool bewahrt etwas davon auf.',
  ),
  (
    english:
        'While “Count my learning in Explore” is on, the instance keeps that '
        'you chose it, and which publications your copies come from, so that '
        'their authors see how many learn them.',
    german:
        'Solange „Mein Lernen in Entdecken mitzählen“ an ist, bewahrt die '
        'Instanz auf, dass du es gewählt hast und aus welchen '
        'Veröffentlichungen deine Kopien stammen, damit ihre Autoren sehen, '
        'wie viele damit lernen.',
  ),
];
