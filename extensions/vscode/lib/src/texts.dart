import 'package:halkyone_practice_link/halkyone_practice_link.dart';
import 'package:halkyone_vscode/src/vm_keeper.dart';

/// What the extension says, in the editor's language: German, British
/// English, or American English for everyone else, as the editor itself.
/// Named as Halkyon's app names things.
sealed class const Texts() {
  /// The texts for [language], as the editor names it (`de`, `en-gb`).
  factory of(String language) => switch (language.toLowerCase()) {
    final code when code == 'de' || code.startsWith('de-') => const _German(),
    'en-gb' => const _English(practise: 'practise'),
    _ => const _English(practise: 'practice'),
  };

  String get pairHow;
  String get pair;
  String get pairPrompt;
  String get pairWrong;
  String get pairRefused;
  String get unpaired;
  String get paired;
  String get today;
  String get todayNone;
  String get refresh;
  String scenarios(int count);
  String get loading;
  String stage(VmStage? stage);
  String get patience;
  String launchTitle(String environment);
  String launchSays({required bool replaces});
  String launchDeletes(String vms);
  String size(LinkEnvironment environment);
  String get whatItSetsUp;
  String get nothingToSetUp;
  String get launch;
  String get sshTitle;
  String get sshSays;
  String get sshAdd;
  String left(int count);
  String hintShow(int number);
  String hint(int number);
  String get check;
  String get checking;
  String get notYet;
  String get timedOut;
  String get said;
  String get way;
  String get wayAsk;
  String get wayAskSays;
  String get noWay;
  String get wayRated;
  String get reset;
  String get resetAsk;
  String resetAskSays({required bool freshVm});
  String get openFolder;
  String get solved;
  String get howWasIt;
  String rating(SolvedRating rating);
  String rated(SolvedRating rating);
  String get undo;
  String get next;
  String get stop;
  String get done;
  String get finish;
  String get setupFailed;
  String get skip;
  String get again;
  String get back;
  String elsewhere(String scenario);
  String get elsewhereOpen;
  String get multipassMissing;
  String get multipassTooOld;
  String get multipassGet;
  String get multipassFailed;
  String get launchTimedOut;
  String get vmUnreachable;
  String get toolsFailed;
  String get keyFailed;
  String get unreachable;
  String get away;
  String get gone;
  String get update;
  String get failed;
  String get remoteMissing;
  String get remoteGet;
  String get vmsNone;
  String get vmsPick;
  String vmState({required bool running, required bool leftOver});
  String get vmStop;
  String get vmDelete;
  String vmDeleteAsk(String name);
  String get vmDeleteSays;
}

final class const _English({required final String _practise}) extends Texts {
  @override
  String get pairHow =>
      'In Halkyon, open Settings and choose “Pair an editor” under '
      '“${_practise == 'practise' ? 'Practise' : 'Practice'} in VS Code”. '
      'Then paste its code here.';
  @override
  String get pair => 'Pair with Halkyon';
  @override
  String get pairPrompt => 'The code Halkyon shows';
  @override
  String get pairWrong => "That isn't a whole code. Copy it from Halkyon.";
  @override
  String get pairRefused =>
      "Halkyon didn't take this code. Choose “Pair an editor” again for a "
      'new one, and leave it open.';
  @override
  String get unpaired => "Halkyon isn't paired with this editor any more.";
  @override
  String get paired => 'Paired with Halkyon';
  @override
  String get today => "Today's practice";
  @override
  String get todayNone => 'Nothing left to $_practise today.';
  @override
  String get refresh => 'Look again';
  @override
  String scenarios(int count) => count == 1 ? '1 scenario' : '$count scenarios';
  @override
  String get loading => 'Loading…';
  @override
  String stage(VmStage? stage) => switch (stage) {
    VmStage.deleting => 'Deleting the virtual machine no longer needed…',
    VmStage.launching => 'Making the virtual machine…',
    VmStage.installing => 'Installing its tools…',
    VmStage.restoring => 'Making the virtual machine fresh again…',
    VmStage.starting => 'Starting the virtual machine…',
    null => 'Setting the scenario up…',
  };
  @override
  String get patience =>
      'The first time takes minutes. You can go on working meanwhile.';
  @override
  String launchTitle(String environment) => 'Make “$environment”?';
  @override
  String launchSays({required bool replaces}) => replaces
      ? 'Its virtual machine on this computer is out of date or unfinished. '
            'It is deleted and made again, which downloads its tools.'
      : 'You $_practise in a virtual machine on this computer. Making it '
            'downloads Ubuntu and its tools, once.';
  @override
  String launchDeletes(String vms) => 'To make room, this deletes: $vms.';
  @override
  String size(LinkEnvironment environment) =>
      'Ubuntu ${environment.release} · ${environment.cpus} processors · '
      'up to ${_gb(environment.memoryMb, '.')} GB memory and '
      '${environment.diskGb} GB disk';
  @override
  String get whatItSetsUp => 'What this sets up';
  @override
  String get nothingToSetUp => 'Nothing besides Ubuntu.';
  @override
  String get launch => 'Make it';
  @override
  String get sshTitle => 'Let the editor into the virtual machine?';
  @override
  String get sshSays =>
      'Halkyon adds one line to the top of ~/.ssh/config, which includes the '
      'virtual machines it makes. Your own hosts stay as they are.';
  @override
  String get sshAdd => 'Add the line';
  @override
  String left(int count) => count == 1 ? 'The last one today' : '$count left';
  @override
  String hintShow(int number) => 'Show hint $number';
  @override
  String hint(int number) => 'Hint $number';
  @override
  String get check => 'Check it';
  @override
  String get checking => 'Checking…';
  @override
  String get notYet => 'Not solved yet.';
  @override
  String get timedOut => 'It took longer than 10 minutes and was stopped.';
  @override
  String get said => 'What it said';
  @override
  String get way => 'Show me the way';
  @override
  String get wayAsk => 'Show you the way?';
  @override
  String get wayAskSays => 'The scenario is rated Bad and comes back soon.';
  @override
  String get noWay => 'No way to solve it is written here.';
  @override
  String get wayRated => 'Rated Bad: it comes back soon.';
  @override
  String get reset => 'Start afresh';
  @override
  String get resetAsk => 'Start this scenario afresh?';
  @override
  String resetAskSays({required bool freshVm}) => freshVm
      ? 'Everything you changed in the virtual machine is undone.'
      : 'Everything in the work folder is deleted and set up anew.';
  @override
  String get openFolder => 'Open the work folder';
  @override
  String get solved => 'Solved!';
  @override
  String get howWasIt => 'How did it go?';
  @override
  String rating(SolvedRating rating) => switch (rating) {
    SolvedRating.hard => 'OK',
    SolvedRating.good => 'Good',
    SolvedRating.easy => 'Perfect',
  };
  @override
  String rated(SolvedRating rating) => 'Rated ${this.rating(rating)}';
  @override
  String get undo => 'Undo';
  @override
  String get next => 'Next';
  @override
  String get stop => 'End session';
  @override
  String get done => "That's today's practice done.";
  @override
  String get finish => 'Done';
  @override
  String get setupFailed =>
      "This scenario couldn't be set up. That is its author's to mend.";
  @override
  String get skip => 'Skip it';
  @override
  String get again => 'Try again';
  @override
  String get back => 'Back';
  @override
  String elsewhere(String scenario) =>
      '“$scenario” goes on in the window of its virtual machine.';
  @override
  String get elsewhereOpen => 'Open that window';
  @override
  String get multipassMissing =>
      'Scenarios run in virtual machines, which Multipass makes. It is free, '
      "and isn't on this computer yet.";
  @override
  String get multipassTooOld =>
      'This Multipass is too old: Halkyon needs 1.17 or later.';
  @override
  String get multipassGet => 'Get Multipass';
  @override
  String get multipassFailed => 'Multipass failed.';
  @override
  String get launchTimedOut =>
      'The virtual machine took longer than 30 minutes to make.';
  @override
  String get vmUnreachable =>
      'The editor can’t reach the virtual machine. On a Mac, allow the editor '
      'in System Settings, under Privacy & Security, Local Network. Then try '
      'again.';
  @override
  String get toolsFailed => "The environment's tools couldn't be installed.";
  @override
  String get keyFailed =>
      "The key to the virtual machines couldn't be made with ssh-keygen.";
  @override
  String get unreachable =>
      "Halkyon doesn't answer. Start it on this computer and sign in.";
  @override
  String get away =>
      "Halkyon doesn't answer. It may not be running on this computer, or no "
      'longer be paired with this editor.';
  @override
  String get gone => "That isn't in Halkyon any more.";
  @override
  String get update =>
      "Halkyon and this extension don't understand each other. Update both.";
  @override
  String get failed => 'Something went wrong.';
  @override
  String get remoteMissing =>
      'To open the virtual machine, the editor needs its Remote - SSH '
      'extension.';
  @override
  String get remoteGet => 'Show the extension';
  @override
  String get vmsNone => 'Halkyon has no virtual machines on this computer.';
  @override
  String get vmsPick => 'Halkyon’s virtual machines on this computer';
  @override
  String vmState({required bool running, required bool leftOver}) => [
    if (running) 'Running' else 'Stopped',
    if (leftOver) 'its environment is gone',
  ].join(' · ');
  @override
  String get vmStop => 'Stop';
  @override
  String get vmDelete => 'Delete';
  @override
  String vmDeleteAsk(String name) => 'Delete “$name”?';
  @override
  String get vmDeleteSays =>
      'Everything in it goes. It is made again when you $_practise in it.';
}

final class const _German() extends Texts {
  @override
  String get pairHow =>
      'Öffne in Halkyon die Einstellungen und wähle unter „In VS Code üben“ '
      '„Editor verbinden“. Füge den Code dann hier ein.';
  @override
  String get pair => 'Mit Halkyon verbinden';
  @override
  String get pairPrompt => 'Der Code, den Halkyon zeigt';
  @override
  String get pairWrong => 'Das ist kein ganzer Code. Kopiere ihn aus Halkyon.';
  @override
  String get pairRefused =>
      'Halkyon hat diesen Code nicht angenommen. Wähle noch einmal „Editor '
      'verbinden“ für einen neuen und lass ihn geöffnet.';
  @override
  String get unpaired => 'Halkyon ist nicht mehr mit diesem Editor verbunden.';
  @override
  String get paired => 'Mit Halkyon verbunden';
  @override
  String get today => 'Heutige Übung';
  @override
  String get todayNone => 'Heute gibt es nichts mehr zu üben.';
  @override
  String get refresh => 'Noch einmal nachsehen';
  @override
  String scenarios(int count) => count == 1 ? '1 Szenario' : '$count Szenarien';
  @override
  String get loading => 'Lädt…';
  @override
  String stage(VmStage? stage) => switch (stage) {
    VmStage.deleting =>
      'Die nicht mehr gebrauchte virtuelle Maschine wird gelöscht…',
    VmStage.launching => 'Die virtuelle Maschine wird erstellt…',
    VmStage.installing => 'Ihre Werkzeuge werden installiert…',
    VmStage.restoring => 'Die virtuelle Maschine wird zurückgesetzt…',
    VmStage.starting => 'Die virtuelle Maschine startet…',
    null => 'Das Szenario wird eingerichtet…',
  };
  @override
  String get patience =>
      'Das erste Mal dauert Minuten. Du kannst solange weiterarbeiten.';
  @override
  String launchTitle(String environment) => '„$environment“ erstellen?';
  @override
  String launchSays({required bool replaces}) => replaces
      ? 'Ihre virtuelle Maschine auf diesem Computer ist veraltet oder '
            'unfertig. Sie wird gelöscht und neu erstellt, was ihre Werkzeuge '
            'herunterlädt.'
      : 'Du übst in einer virtuellen Maschine auf diesem Computer. Sie zu '
            'erstellen lädt Ubuntu und ihre Werkzeuge herunter, einmal.';
  @override
  String launchDeletes(String vms) =>
      'Um Platz zu schaffen, wird gelöscht: $vms.';
  @override
  String size(LinkEnvironment environment) =>
      'Ubuntu ${environment.release} · ${environment.cpus} Prozessoren · '
      'bis zu ${_gb(environment.memoryMb, ',')} GB Arbeitsspeicher und '
      '${environment.diskGb} GB Festplatte';
  @override
  String get whatItSetsUp => 'Was das einrichtet';
  @override
  String get nothingToSetUp => 'Nichts außer Ubuntu.';
  @override
  String get launch => 'Erstellen';
  @override
  String get sshTitle => 'Den Editor in die virtuelle Maschine lassen?';
  @override
  String get sshSays =>
      'Halkyon fügt oben in ~/.ssh/config eine Zeile ein, die seine '
      'virtuellen Maschinen einbindet. Deine eigenen Hosts bleiben, wie sie '
      'sind.';
  @override
  String get sshAdd => 'Zeile einfügen';
  @override
  String left(int count) => count == 1 ? 'Das letzte für heute' : 'Noch $count';
  @override
  String hintShow(int number) => 'Hinweis $number zeigen';
  @override
  String hint(int number) => 'Hinweis $number';
  @override
  String get check => 'Prüfen';
  @override
  String get checking => 'Wird geprüft…';
  @override
  String get notYet => 'Noch nicht gelöst.';
  @override
  String get timedOut =>
      'Es hat länger als 10 Minuten gedauert und wurde beendet.';
  @override
  String get said => 'Die Ausgabe';
  @override
  String get way => 'Zeig mir den Weg';
  @override
  String get wayAsk => 'Den Weg zeigen?';
  @override
  String get wayAskSays =>
      'Das Szenario wird als Schlecht bewertet und kommt bald wieder.';
  @override
  String get noWay => 'Hier ist kein Lösungsweg geschrieben.';
  @override
  String get wayRated => 'Als Schlecht bewertet: Es kommt bald wieder.';
  @override
  String get reset => 'Neu beginnen';
  @override
  String get resetAsk => 'Dieses Szenario neu beginnen?';
  @override
  String resetAskSays({required bool freshVm}) => freshVm
      ? 'Alles, was du in der virtuellen Maschine geändert hast, wird '
            'rückgängig gemacht.'
      : 'Alles im Arbeitsordner wird gelöscht und neu eingerichtet.';
  @override
  String get openFolder => 'Arbeitsordner öffnen';
  @override
  String get solved => 'Gelöst!';
  @override
  String get howWasIt => 'Wie lief es?';
  @override
  String rating(SolvedRating rating) => switch (rating) {
    SolvedRating.hard => 'OK',
    SolvedRating.good => 'Gut',
    SolvedRating.easy => 'Perfekt',
  };
  @override
  String rated(SolvedRating rating) => 'Bewertet: ${this.rating(rating)}';
  @override
  String get undo => 'Rückgängig machen';
  @override
  String get next => 'Weiter';
  @override
  String get stop => 'Übung beenden';
  @override
  String get done => 'Die heutige Übung ist geschafft.';
  @override
  String get finish => 'Fertig';
  @override
  String get setupFailed =>
      'Dieses Szenario ließ sich nicht einrichten. Beheben kann das, wer es '
      'geschrieben hat.';
  @override
  String get skip => 'Überspringen';
  @override
  String get again => 'Noch einmal versuchen';
  @override
  String get back => 'Zurück';
  @override
  String elsewhere(String scenario) =>
      '„$scenario“ geht im Fenster seiner virtuellen Maschine weiter.';
  @override
  String get elsewhereOpen => 'Dieses Fenster öffnen';
  @override
  String get multipassMissing =>
      'Szenarien laufen in virtuellen Maschinen, die Multipass erstellt. Es '
      'ist kostenlos und noch nicht auf diesem Computer.';
  @override
  String get multipassTooOld =>
      'Dieses Multipass ist zu alt: Halkyon braucht 1.17 oder neuer.';
  @override
  String get multipassGet => 'Multipass holen';
  @override
  String get multipassFailed => 'Multipass ist gescheitert.';
  @override
  String get launchTimedOut =>
      'Die virtuelle Maschine zu erstellen hat länger als 30 Minuten gedauert.';
  @override
  String get vmUnreachable =>
      'Der Editor erreicht die virtuelle Maschine nicht. Erlaube ihn auf einem '
      'Mac in den Systemeinstellungen unter Datenschutz & Sicherheit, Lokales '
      'Netzwerk. Versuch es dann noch einmal.';
  @override
  String get toolsFailed =>
      'Die Werkzeuge der Umgebung ließen sich nicht installieren.';
  @override
  String get keyFailed =>
      'Der Schlüssel zu den virtuellen Maschinen ließ sich mit ssh-keygen '
      'nicht erstellen.';
  @override
  String get unreachable =>
      'Halkyon antwortet nicht. Starte es auf diesem Computer und melde dich '
      'an.';
  @override
  String get away =>
      'Halkyon antwortet nicht. Vielleicht läuft es auf diesem Computer nicht '
      'oder ist nicht mehr mit diesem Editor verbunden.';
  @override
  String get gone => 'Das gibt es in Halkyon nicht mehr.';
  @override
  String get update =>
      'Halkyon und diese Erweiterung verstehen sich nicht. Aktualisiere beide.';
  @override
  String get failed => 'Etwas ist schiefgegangen.';
  @override
  String get remoteMissing =>
      'Um die virtuelle Maschine zu öffnen, braucht der Editor seine '
      'Erweiterung Remote - SSH.';
  @override
  String get remoteGet => 'Erweiterung zeigen';
  @override
  String get vmsNone =>
      'Halkyon hat auf diesem Computer keine virtuellen Maschinen.';
  @override
  String get vmsPick => 'Halkyons virtuelle Maschinen auf diesem Computer';
  @override
  String vmState({required bool running, required bool leftOver}) => [
    if (running) 'Läuft' else 'Gestoppt',
    if (leftOver) 'ihre Umgebung gibt es nicht mehr',
  ].join(' · ');
  @override
  String get vmStop => 'Stoppen';
  @override
  String get vmDelete => 'Löschen';
  @override
  String vmDeleteAsk(String name) => '„$name“ löschen?';
  @override
  String get vmDeleteSays =>
      'Alles darin ist dann weg. Sie wird neu erstellt, wenn du wieder darin '
      'übst.';
}

String _gb(int memoryMb, String point) => memoryMb % 1024 == 0
    ? '${memoryMb ~/ 1024}'
    : (memoryMb / 1024).toStringAsFixed(1).replaceAll('.', point);
