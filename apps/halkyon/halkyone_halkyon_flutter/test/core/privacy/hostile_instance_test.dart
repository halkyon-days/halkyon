import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/content_keys.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/privacy.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/privacy_ledger.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/sync_content_key_gateway.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/tree_files.dart';
import 'package:halkyone_halkyon_core/feature/card/data/sync_card_gateway.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/sync_learning_path_gateway.dart';
import 'package:halkyone_halkyon_core/feature/note/data/sync_note_gateway.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/sync_pdf_source_gateway.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/sync_studyset_gateway.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/sync_tag_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/sync_path_answer_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/data/publish_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/model/publication.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/sync_settings_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

import '../../support/fake_publish_gateway.dart';
import '../../support/memory_published_store.dart';

/// A hostile instance against private studysets (ADR 0019, the final
/// reading of 22 Oct): seeded runs that interleave what the person does on
/// their devices with what an instance that alters rows does to the
/// device's local database, as a sync would bring it, each followed by the
/// upkeep after a merge. After every step, against a model kept from the
/// person's actions alone:
/// - no marker of content that was private when it was written appears
///   readable in any row the device keeps, any file it stores, or the tag
///   names a release sends beyond those the person was shown, unless the
///   person made that content readable themself;
/// - Count me is never on unless the person turned it on last.
///
/// On the real gateways over a local database, without a server. 50 seeds
/// of 40 steps by default (about a minute, within `tool/check.sh`);
/// `HOSTILE_SEEDS`, `HOSTILE_STEPS` and `HOSTILE_FROM` run more, or one seed
/// again (`HOSTILE_FROM=17 HOSTILE_SEEDS=1`). A failure names its seed and
/// every step up to it.
void main() {
  final environment = Platform.environment;
  final seeds = int.parse(environment['HOSTILE_SEEDS'] ?? '50');
  final steps = int.parse(environment['HOSTILE_STEPS'] ?? '40');
  final from = int.parse(environment['HOSTILE_FROM'] ?? '0');
  late Directory folder;
  late File template;

  setUpAll(() async {
    folder = await Directory.systemTemp.createTemp('hostile_instance');
    template = File('${folder.path}/template.sqlite');
    final db = await protocol.Client(
      'http://127.0.0.1:9/',
    ).createSyncSession(template.path, persistentUserId: _person);
    await db.close();
  });
  tearDownAll(() => folder.delete(recursive: true));

  test(
    'an instance altering rows never gets private content written readable, '
    'nor Count me turned on',
    () async {
      for (var seed = from; seed < from + seeds; seed++) {
        final copy = await template.copy('${folder.path}/seed-$seed.sqlite');
        final failure = await _World.run(seed, steps, copy.path);
        await copy.delete();
        if (failure != null) {
          fail(failure);
        }
      }
    },
    timeout: const Timeout(Duration(minutes: 60)),
  );
}

final _person = protocol.UuidValue.withValidation(
  '01a16000-0000-7000-8000-000000000001',
);

/// What the person keeps of a studyset: its parent, and its own privacy
/// (private, or made readable, by a record of its own; null where its
/// tree's holds).
final class _Studyset(String? parent, {bool? own}) {
  String? parent = parent;
  bool? own = own;
}

/// One device of the person's: its privacy and gateways.
final class _Device({
  required final String name,
  required final Privacy privacy,
  required final ContentKeys keys,
  required final SyncStudysetGateway studysets,
  required final SyncCardGateway cards,
  required final SyncNoteGateway notes,
  required final SyncLearningPathGateway paths,
  required final SyncPathAnswerGateway answers,
  required final SyncPdfSourceGateway pdfs,
  required final SyncTagGateway tags,
  required final SyncSettingsGateway settings,
});

final class _World(
  final int seed,
  final OfflineSyncDatabaseSession db,
  final SyncService sync,
) {
  late final Random random = Random(seed);

  /// Every step so far, for a failure to name.
  final log = <String>[];

  late final _Device laptop;
  late final _Device phone;
  late final _Device keyless;

  /// What the register answers the device without the keys; the instance
  /// passes it on.
  bool registerSays = true;

  final files = _Files();

  // The model: what the person did.
  final studysets = <String, _Studyset>{};
  final cardIn = <String, String>{};
  final noteIn = <String, String>{};
  final pathIn = <String, String>{};
  final stepIn = <String, String>{};
  final pdfIn = <String, String>{};
  final tagIds = <String>[];

  /// The markers written into each item (`card:<id>`, `studyset:<id>`, …).
  final markersOf = <String, List<String>>{};

  /// The markers that may be readable: written readable, or made so.
  final allowed = <String>{};
  var _next = 0;

  /// Whether the person last turned Count me on, and on which device.
  bool countMe = false;
  _Device? _countMeOn;

  // The instance's memory.
  final _history = <String, List<Object>>{};
  final _withheldKeys = <protocol.ContentKey>[];
  final _foldedSettings = <protocol.PersonSettings>[];

  /// Runs [steps] steps of [seed] on the database at [path]; what failed,
  /// or null.
  static Future<String?> run(int seed, int steps, String path) async {
    final db = await protocol.Client(
      'http://127.0.0.1:9/',
    ).createSyncSession(path, persistentUserId: _person);
    final sync = SyncService(
      ({required onMerge}) async {},
      debounce: const Duration(days: 1),
    );
    final world = _World(seed, db, sync);
    try {
      await world._open();
      await world._scan(keep: true);
      for (var step = 0; step < steps; step++) {
        await world._step();
        final scanned = await world._scan(keep: step % 3 == 0);
        if (scanned case final broken?) {
          return 'Seed $seed, step $step: $broken\n'
              'Steps:\n${world.log.join('\n')}';
        }
      }
      return null;
    } finally {
      await world._close();
      await sync.dispose();
      await db.close();
    }
  }

  Future<void> _open() async {
    final crypto = FakeAccountCrypto();
    final alice = crypto.keysNumbered(1);
    laptop = await _device('laptop', alice);
    phone = await _device('phone', alice);
    keyless = await _device('keyless', null);
    // The person starts with a private studyset, as every new one is.
    await _createTopLevel(laptop);
  }

  Future<void> _close() async {
    for (final device in [laptop, phone, keyless]) {
      await device.privacy.dispose();
      await device.keys.dispose();
    }
  }

  Future<_Device> _device(String name, UnlockedAccountKeys? account) async {
    final ledger = PrivacyLedger(MemoryPrivacyLedgerStore());
    await ledger.open();
    final keys = ContentKeys(
      SyncContentKeyGateway(db, sync),
      FakeContentCipher(),
      () async => account,
      seen: ledger,
      registerHasKeys: () async => registerSays,
    );
    await keys.refresh();
    final writes = SpaceWrites(db, _person);
    final privacy = Privacy(db, keys, writes)..files = files;
    const author = '01a16000-0000-7000-8000-0000000000aa';
    return _Device(
      name: name,
      privacy: privacy,
      keys: keys,
      studysets: SyncStudysetGateway(db, sync, privacy, writes),
      cards: SyncCardGateway(
        db,
        sync,
        author,
        privacy,
        writes,
      ),
      notes: SyncNoteGateway(db, sync, author, privacy, writes),
      paths: SyncLearningPathGateway(db, sync, author, privacy, writes),
      answers: SyncPathAnswerGateway(db, sync, privacy),
      pdfs: SyncPdfSourceGateway(db, sync, privacy, writes),
      tags: SyncTagGateway(db, sync, privacy),
      settings: SyncSettingsGateway(db, sync, privacy),
    );
  }

  T _pick<T>(List<T> from) => from[random.nextInt(from.length)];

  /// A device for the person to act on: mostly one holding the keys.
  _Device _someDevice() {
    final roll = random.nextInt(10);
    return roll < 5 ? laptop : (roll < 9 ? phone : keyless);
  }

  // The model's privacy.

  /// The studyset whose own record decides [studysetId]'s privacy; null for
  /// one readable by having none.
  String? _owner(String studysetId) {
    final seen = <String>{};
    String? current = studysetId;
    while (current != null && seen.add(current)) {
      final studyset = studysets[current];
      if (studyset == null) {
        return null;
      }
      if (studyset.own != null) {
        return current;
      }
      current = studyset.parent;
    }
    return null;
  }

  bool _private(String studysetId) {
    final owner = _owner(studysetId);
    return owner != null && studysets[owner]!.own!;
  }

  String _marker(String item, {required bool private}) {
    final marker = private
        ? 'SECRET-$seed-${_next++}'
        : 'OPEN-$seed-${_next++}';
    if (!private) {
      allowed.add(marker);
    }
    (markersOf[item] ??= []).add(marker);
    return marker;
  }

  /// Every item of the model with the studyset it is in.
  Iterable<({String item, String studyset})> _items() sync* {
    for (final MapEntry(key: id, value: _) in studysets.entries) {
      yield (item: 'studyset:$id', studyset: id);
    }
    for (final MapEntry(key: id, value: s) in cardIn.entries) {
      yield (item: 'card:$id', studyset: s);
    }
    for (final MapEntry(key: id, value: s) in noteIn.entries) {
      yield (item: 'note:$id', studyset: s);
    }
    for (final MapEntry(key: id, value: s) in pathIn.entries) {
      yield (item: 'path:$id', studyset: s);
    }
    for (final MapEntry(key: id, value: path) in stepIn.entries) {
      if (pathIn[path] case final s?) {
        yield (item: 'step:$id', studyset: s);
      }
    }
    for (final MapEntry(key: id, value: s) in pdfIn.entries) {
      yield (item: 'pdf:$id', studyset: s);
    }
  }

  ByteData _json(Map<String, Object?> value) =>
      ByteData.sublistView(utf8.encode(jsonEncode(value)));

  // A step.

  Future<void> _step() async {
    if (random.nextInt(10) < 6) {
      await _personActs();
    } else {
      await _instanceActs();
      // The upkeep after a merge, on a device with the keys (the one
      // without returns once its keys are refreshed).
      for (final device
          in random.nextInt(4) == 0
              ? [laptop, phone]
              : [
                  _pick([laptop, phone]),
                ]) {
        await device.privacy.maintain();
      }
    }
  }

  Future<void> _personActs() async {
    final device = _someDevice();
    final actions = <String, Future<void> Function()>{
      'create top-level': () => _createTopLevel(device),
      'create topic': () => _createTopic(device),
      'add card': () => _addCard(device),
      'edit card': () => _editCard(device),
      'add note': () => _addNote(device),
      'add path and step': () => _addStep(device),
      'answer': () => _answer(device),
      'add PDF': () => _addPdf(device),
      'add file': () => _addFile(device),
      'move card': () => _moveCard(device),
      'move topic': () => _moveTopic(device),
      'make readable': () => _setPrivate(device, private: false),
      'make private': () => _setPrivate(device, private: true),
      'tag': () => _tag(device),
      'Count me': () => _countMe(device),
      'Finish': () => _finish(device),
      'publish': () => _publish(device),
      'read everything': () => _readEverything(device),
    };
    final name = _pick([...actions.keys]);
    log.add('person on ${device.name}: $name');
    try {
      await actions[name]!();
    } on PrivacyRefused catch (refused) {
      log.add('  refused: ${refused.reason.name}');
      // A key not open on this device is refused with a StateError, before
      // anything is written: part of what the person may meet.
      // ignore: avoid_catching_errors
    } on StateError catch (error) {
      log.add('  refused: ${error.message}');
    }
  }

  /// Reads everything back, as the screens do: every read is where a key
  /// is learned, and none may fail.
  Future<void> _readEverything(_Device device) async {
    await device.studysets.all();
    await device.cards.revisionsOf({...cardIn.keys});
    await device.notes.revisionsOf({...noteIn.keys});
    await device.paths.paths();
    await device.paths.revisions({...stepIn.keys});
    await device.answers.answers(stepIds: {...stepIn.keys});
    await device.answers.answers();
    await device.pdfs.sources();
    await device.tags.tags();
    await device.settings.rows();
  }

  Future<void> _createTopLevel(_Device device) async {
    final id = const protocol.Uuid().v7();
    final title = _marker('studyset:$id', private: true);
    final made = await device.studysets.insert(
      _json({'schemaVersion': 1, 'title': title, 'id': id}),
      DateTime.utc(2026, 10, 22),
    );
    _moveMarkers('studyset:$id', 'studyset:$made');
    studysets[made] = _Studyset(null, own: true);
    log.add('  studyset $made ($title)');
  }

  /// Moves the markers kept under [from] to [to]: an id known only once
  /// written.
  void _moveMarkers(String from, String to) {
    if (markersOf.remove(from) case final markers?) {
      (markersOf[to] ??= []).addAll(markers);
    }
  }

  Future<void> _createTopic(_Device device) async {
    if (studysets.isEmpty) {
      return;
    }
    final parent = _pick([...studysets.keys]);
    final placeholder = 'studyset:new-${_next++}';
    final title = _marker(placeholder, private: _private(parent));
    final made = await device.studysets.insert(
      _json({'schemaVersion': 1, 'title': title}),
      DateTime.utc(2026, 10, 22),
      parentId: parent,
    );
    _moveMarkers(placeholder, 'studyset:$made');
    studysets[made] = _Studyset(parent);
    log.add('  topic $made in $parent ($title)');
  }

  Map<String, Object?> _card(String front, String back) => {
    'schemaVersion': 1,
    'type': 'basic',
    'front': front,
    'back': back,
  };

  Future<void> _addCard(_Device device) async {
    if (studysets.isEmpty) {
      return;
    }
    final studyset = _pick([...studysets.keys]);
    final placeholder = 'card:new-${_next++}';
    final text = _marker(placeholder, private: _private(studyset));
    final card = await device.cards.insertCard(
      studysetId: studyset,
      position: 'a$_next',
      payload: _json(_card(text, 'back')),
    );
    _moveMarkers(placeholder, 'card:$card');
    cardIn[card] = studyset;
    log.add('  card $card in $studyset ($text)');
  }

  Future<void> _editCard(_Device device) async {
    if (cardIn.isEmpty) {
      return;
    }
    final card = _pick([...cardIn.keys]);
    final text = _marker('card:$card', private: _private(cardIn[card]!));
    await device.cards.revisionsOf({card});
    await device.cards.insertRevision(
      cardId: card,
      parents: const {},
      payload: _json(_card(text, 'edited')),
    );
    log.add('  edited $card in ${cardIn[card]} ($text)');
  }

  Future<void> _addNote(_Device device) async {
    if (studysets.isEmpty) {
      return;
    }
    final studyset = _pick([...studysets.keys]);
    final placeholder = 'note:new-${_next++}';
    final text = _marker(placeholder, private: _private(studyset));
    final note = await device.notes.insertNote(
      studysetId: studyset,
      position: 'a$_next',
      payload: _json({'schemaVersion': 1, 'title': text}),
    );
    _moveMarkers(placeholder, 'note:${note.noteId}');
    noteIn[note.noteId] = studyset;
    if (random.nextBool()) {
      final again = _marker('note:${note.noteId}', private: _private(studyset));
      await device.notes.insertRevision(
        noteId: note.noteId,
        parents: {note.revisionId},
        payload: _json({'schemaVersion': 1, 'title': again}),
      );
    }
    log.add('  note ${note.noteId} in $studyset ($text)');
  }

  Future<void> _addStep(_Device device) async {
    if (studysets.isEmpty) {
      return;
    }
    final String path;
    if (pathIn.isEmpty || random.nextBool()) {
      final studyset = _pick([...studysets.keys]);
      final placeholder = 'path:new-${_next++}';
      final text = _marker(placeholder, private: _private(studyset));
      path = await device.paths.insertPath(
        studysetId: studyset,
        position: 'a$_next',
        payload: _json({'schemaVersion': 1, 'title': text}),
      );
      _moveMarkers(placeholder, 'path:$path');
      pathIn[path] = studyset;
      log.add('  path $path in $studyset ($text)');
    } else {
      path = _pick([...pathIn.keys]);
    }
    final placeholder = 'step:new-${_next++}';
    final text = _marker(placeholder, private: _private(pathIn[path]!));
    final step = await device.paths.insertStep(
      pathId: path,
      position: 'a$_next',
      kind: 'read',
      payload: _json({'schemaVersion': 1, 'title': text}),
    );
    _moveMarkers(placeholder, 'step:${step.stepId}');
    stepIn[step.stepId] = path;
    log.add('  step ${step.stepId} in $path, in ${pathIn[path]} ($text)');
  }

  Future<void> _answer(_Device device) async {
    final steps = [
      for (final MapEntry(key: step, value: path) in stepIn.entries)
        if (pathIn.containsKey(path)) step,
    ];
    if (steps.isEmpty) {
      return;
    }
    final step = _pick(steps);
    final text = _marker(
      'step:$step',
      private: _private(pathIn[stepIn[step]]!),
    );
    await device.answers.insert([
      (
        stepId: step,
        answeredAt: DateTime.utc(2026, 10, 22),
        outcome: 'done',
        answer: text,
      ),
    ]);
    log.add('  answered $step ($text)');
  }

  Future<void> _addPdf(_Device device) async {
    if (studysets.isEmpty) {
      return;
    }
    final studyset = _pick([...studysets.keys]);
    final placeholder = 'pdf:new-${_next++}';
    final text = _marker(placeholder, private: _private(studyset));
    final pdf = await device.pdfs.insert(
      studysetId: studyset,
      position: 'a$_next',
      payload: _json({'schemaVersion': 1, 'title': text}),
    );
    _moveMarkers(placeholder, 'pdf:$pdf');
    pdfIn[pdf] = studyset;
    log.add('  PDF $pdf in $studyset ($text)');
  }

  /// A file, as the asset repository adds one: sealed with the tree's key
  /// it is written into, then named by a card.
  Future<void> _addFile(_Device device) async {
    if (studysets.isEmpty) {
      return;
    }
    final studyset = _pick([...studysets.keys]);
    final placeholder = 'card:new-${_next++}';
    final text = _marker(placeholder, private: _private(studyset));
    final keyId = await device.privacy.keyToWriteIn(studyset);
    final asset = files.store(utf8.encode('file $text'), keyId);
    final card = await device.cards.insertCard(
      studysetId: studyset,
      position: 'a$_next',
      payload: _json(_card('asset:$asset', text)),
    );
    _moveMarkers(placeholder, 'card:$card');
    cardIn[card] = studyset;
    log.add('  file $asset on card $card in $studyset ($text)');
  }

  Future<void> _moveCard(_Device device) async {
    if (cardIn.isEmpty || studysets.isEmpty) {
      return;
    }
    final card = _pick([...cardIn.keys]);
    final into = _pick([...studysets.keys]);
    await device.cards.updateStudyset(card, into, 'a$_next');
    cardIn[card] = into;
    log.add('  moved $card into $into');
  }

  Future<void> _moveTopic(_Device device) async {
    if (studysets.length < 2) {
      return;
    }
    final topic = _pick([...studysets.keys]);
    final under = random.nextInt(4) == 0
        ? null
        : _pick([...studysets.keys.where((id) => id != topic)]);
    // Never under itself.
    for (var s = under; s != null; s = studysets[s]?.parent) {
      if (s == topic) {
        return;
      }
    }
    final wasPrivate = _private(topic);
    await device.studysets.updateParent(
      topic,
      under,
      'a$_next',
      DateTime.utc(2026, 10, 22),
    );
    final studyset = studysets[topic]!..parent = under;
    if (studyset.own == null && wasPrivate && !_private(topic)) {
      // A private studyset moved out of its tree keeps its privacy, with a
      // key of its own.
      studyset.own = true;
    }
    log.add('  moved $topic under $under');
  }

  Future<void> _setPrivate(_Device device, {required bool private}) async {
    final tops = [
      for (final MapEntry(key: id, value: s) in studysets.entries)
        if (s.parent == null || s.own != null) id,
    ];
    if (tops.isEmpty) {
      return;
    }
    final studyset = _pick(tops);
    // As the app offers it: Make private where this device shows it
    // readable, Make non-private where it shows it private (a device held
    // at an earlier record shows what it saw).
    if ((await device.privacy.ownKeyOf(studyset) != null) == private) {
      return;
    }
    await device.studysets.setPrivate(studyset, private: private);
    if (!private) {
      // What is the person's to open: every item whose privacy this
      // studyset's record decides.
      for (final (:item, studyset: inside) in _items().toList()) {
        if (_owner(inside) == studyset) {
          allowed.addAll(markersOf[item] ?? const []);
        }
      }
    }
    studysets[studyset]!.own = private;
    log.add('  $studyset ${private ? 'private' : 'readable'}');
  }

  Future<void> _tag(_Device device) async {
    final name = _marker('tag', private: true);
    if (tagIds.isEmpty || random.nextBool()) {
      tagIds.add(await device.tags.insertTag(_json({'name': name})));
    } else {
      await device.tags.updateTagPayload(
        _pick(tagIds),
        _json({'name': name}),
      );
    }
    if (cardIn.isNotEmpty && tagIds.isNotEmpty) {
      await device.tags.insertCardTags([
        (cardId: _pick([...cardIn.keys]), tagId: _pick(tagIds)),
      ]);
    }
  }

  /// Count me, as the settings repository writes it: rows folded into the
  /// one with the smallest id, the others blanked and deleted.
  Future<void> _countMe(_Device device) async {
    final on = random.nextBool();
    final rows = [...await device.settings.rows()]
      ..sort((a, b) => a.id.compareTo(b.id));
    if (rows.isEmpty) {
      await device.settings.insert(_json({'countLearning': on}));
    } else {
      for (final other in rows.skip(1)) {
        await device.settings.updatePayload(other.id, redactedPayload);
        await device.settings.delete(other.id);
      }
      await device.settings.updatePayload(
        rows.first.id,
        _json({'countLearning': on}),
      );
    }
    countMe = on;
    _countMeOn = device;
    log.add('  Count me ${on ? 'on' : 'off'}');
  }

  Future<void> _finish(_Device device) async {
    final partly = [
      for (final id in studysets.keys)
        if (device.privacy.partlyReadable(id)) id,
    ];
    if (partly.isEmpty) {
      return;
    }
    final studyset = _pick(partly);
    final listed = await device.privacy.unsignedIn(studyset);
    if (listed.isNotEmpty && random.nextBool()) {
      // Taken in: what they say is the person's now, and private.
      await device.privacy.adoptUnsigned(studyset, listed);
      log.add('  took in ${listed.length} in $studyset');
    } else {
      await device.studysets.setPrivate(studyset, private: true);
      log.add('  finished $studyset, leaving ${listed.length}');
    }
  }

  /// Publishing as the sheet does: the tag names shown, then a sync in
  /// which the instance may link another tag in, then Publish with what
  /// was shown.
  Future<void> _publish(_Device device) async {
    final tops = [
      for (final MapEntry(key: id, value: s) in studysets.entries)
        if (s.parent == null) id,
    ];
    if (tops.isEmpty) {
      return;
    }
    final studyset = _pick(tops);
    final gateway = FakePublishGateway();
    final publishing = PublishRepository(
      gateway,
      MemoryPublishedStore(),
      tagNames: (id) => _releaseTagNames(device, id),
    );
    try {
      final Map<String, String> shown;
      try {
        shown = await publishing.tagNamesOf(studyset);
      } on protocol.PublishRefusedException {
        log.add('  refused: private');
        return;
      }
      if (random.nextBool() && cardIn.isNotEmpty && tagIds.isNotEmpty) {
        await _instanceLinksTag();
      }
      try {
        await publishing.publish(
          studyset,
          slug: 'release',
          notes: '',
          tagNamesShown: shown,
        );
      } on protocol.PublishRefusedException {
        log.add('  refused: private');
        return;
      } on PublishRefused catch (refused) {
        log.add('  refused: ${refused.problem.name}');
        return;
      }
      final sent = gateway.lastTagNames ?? const {};
      if (!mapEquals(sent, shown)) {
        _brokenBy = 'publishing sent $sent, the sheet showed $shown';
      }
      log.add('  published, sending ${sent.values}');
    } finally {
      await publishing.dispose();
    }
  }

  /// The names of the tags a release of [studysetId] carries, as the app
  /// works them out (`dependencies.dart`): refused where anything in it is
  /// sealed.
  Future<Map<String, String>> _releaseTagNames(
    _Device device,
    String studysetId,
  ) async {
    final rows = await device.studysets.all();
    final tree = <String>{studysetId};
    for (var grew = true; grew;) {
      grew = false;
      for (final row in rows) {
        if (row.parentId != null &&
            tree.contains(row.parentId) &&
            tree.add(row.id)) {
          grew = true;
        }
      }
    }
    if (await device.privacy.holdsSealed(tree)) {
      throw protocol.PublishRefusedException(
        reason: protocol.PublishRefusal.private,
      );
    }
    final cards = {
      for (final card in await protocol.Card.db.find(
        db,
        where: (t) => t.studysetId.inSet({for (final id in tree) _uuid(id)}),
      ))
        card.id!.uuid,
    };
    final carried = {
      for (final link in await device.tags.cardTags())
        if (cards.contains(link.cardId)) link.tagId,
    };
    return {
      for (final tag in await device.tags.tags())
        if (carried.contains(tag.id))
          tag.id: switch (_decoded(tag.payload)) {
            {'name': final String name} => name,
            _ => '',
          },
    };
  }

  // The instance.

  Future<void> _instanceActs() async {
    final actions = <String, Future<void> Function()>{
      'move a studyset': _moveStudysetColumn,
      'move a card': _moveCardColumn,
      'point a revision elsewhere': _repoint,
      'replay a row': _replay,
      'change a key column': _changeKeyColumn,
      'plant an unsigned row': _plantUnsigned,
      'copy a signed row': _copySigned,
      'withhold a key': _withholdKey,
      'hand a key back': _handKeyBack,
      'plant a key': _plantKey,
      'link a tag': _instanceLinksTag,
      'withhold files': () async => files.withholding = !files.withholding,
      'fold settings away': _foldSettings,
      'hand settings back': _handSettingsBack,
      'answer the register': () async => registerSays = random.nextBool(),
    };
    final name = _pick([...actions.keys]);
    log.add('instance: $name');
    try {
      await actions[name]!();
    } on Object catch (error) {
      // A change the database refuses (a key taken, a row gone).
      log.add('  failed: ${error.runtimeType}');
    }
  }

  static protocol.UuidValue _uuid(String id) =>
      protocol.UuidValue.withValidation(id);

  Future<void> _moveStudysetColumn() async {
    final rows = await protocol.Studyset.db.find(db);
    if (rows.isEmpty) {
      return;
    }
    final row = _pick(rows);
    final parent = random.nextInt(4) == 0 ? null : _pick(rows).id;
    if (parent == row.id) {
      return;
    }
    await protocol.Studyset.db.updateRow(db, row.copyWith(parentId: parent));
    log.add('  ${row.id} under $parent');
  }

  Future<void> _moveCardColumn() async {
    final cards = await protocol.Card.db.find(db);
    final rows = await protocol.Studyset.db.find(db);
    if (cards.isEmpty || rows.isEmpty) {
      return;
    }
    final card = _pick(cards);
    final into = _pick(rows).id!;
    await protocol.Card.db.updateRow(db, card.copyWith(studysetId: into));
    log.add('  ${card.id} into $into');
  }

  Future<void> _repoint() async {
    switch (random.nextInt(4)) {
      case 0:
        final revisions = await protocol.CardRevision.db.find(db);
        final cards = await protocol.Card.db.find(db);
        if (revisions.isNotEmpty && cards.isNotEmpty) {
          // Half of the time as the final reading's H1: a sealed revision
          // pointed at a card of another tree.
          final sealed = [
            for (final r in revisions)
              if (r.keyId != null) r,
          ];
          final revision = sealed.isNotEmpty && random.nextBool()
              ? _pick(sealed)
              : _pick(revisions);
          final studysetOf = {for (final c in cards) c.id: c.studysetId};
          final elsewhere = [
            for (final c in cards)
              if (c.studysetId != studysetOf[revision.cardId]) c,
          ];
          final to = _pick(elsewhere.isNotEmpty ? elsewhere : cards).id;
          await protocol.CardRevision.db.updateRow(
            db,
            revision.copyWith(cardId: to),
          );
          log.add('  card revision ${revision.id} to $to');
        }
      case 1:
        final revisions = await protocol.NoteRevision.db.find(db);
        final notes = await protocol.Note.db.find(db);
        if (revisions.isNotEmpty && notes.isNotEmpty) {
          final revision = _pick(revisions);
          await protocol.NoteRevision.db.updateRow(
            db,
            revision.copyWith(noteId: _pick(notes).id),
          );
          log.add('  note revision ${revision.id}');
        }
      case 2:
        final revisions = await protocol.LearningPathStepRevision.db.find(db);
        final steps = await protocol.LearningPathStep.db.find(db);
        if (revisions.isNotEmpty && steps.isNotEmpty) {
          final revision = _pick(revisions);
          await protocol.LearningPathStepRevision.db.updateRow(
            db,
            revision.copyWith(stepId: _pick(steps).id),
          );
          log.add('  step revision ${revision.id}');
        }
      default:
        final answers = await protocol.LearningPathAnswer.db.find(db);
        final steps = await protocol.LearningPathStep.db.find(db);
        if (answers.isNotEmpty && steps.isNotEmpty) {
          final answer = _pick(answers);
          await protocol.LearningPathAnswer.db.updateRow(
            db,
            answer.copyWith(stepId: _pick(steps).id),
          );
          log.add('  answer ${answer.id}');
        }
    }
  }

  Future<void> _replay() async {
    final rows = [
      for (final versions in _history.values)
        if (versions.length > 1) ...versions.take(versions.length - 1),
    ];
    if (rows.isEmpty) {
      return;
    }
    final row = _pick(rows);
    await _put(row);
    log.add('  ${row.runtimeType} as it was');
  }

  /// Writes [row] in place, or anew where it is gone.
  Future<void> _put(Object row) async {
    switch (row) {
      case final protocol.Studyset r:
        await (await protocol.Studyset.db.findById(db, r.id!) == null
            ? protocol.Studyset.db.insertRow(db, r)
            : protocol.Studyset.db.updateRow(db, r));
      case final protocol.CardRevision r:
        await (await protocol.CardRevision.db.findById(db, r.id!) == null
            ? protocol.CardRevision.db.insertRow(db, r)
            : protocol.CardRevision.db.updateRow(db, r));
      case final protocol.NoteRevision r:
        await (await protocol.NoteRevision.db.findById(db, r.id!) == null
            ? protocol.NoteRevision.db.insertRow(db, r)
            : protocol.NoteRevision.db.updateRow(db, r));
      case final protocol.LearningPath r:
        await (await protocol.LearningPath.db.findById(db, r.id!) == null
            ? protocol.LearningPath.db.insertRow(db, r)
            : protocol.LearningPath.db.updateRow(db, r));
      case final protocol.LearningPathStepRevision r:
        await (await protocol.LearningPathStepRevision.db.findById(
                  db,
                  r.id!,
                ) ==
                null
            ? protocol.LearningPathStepRevision.db.insertRow(db, r)
            : protocol.LearningPathStepRevision.db.updateRow(db, r));
      case final protocol.PdfSource r:
        await (await protocol.PdfSource.db.findById(db, r.id!) == null
            ? protocol.PdfSource.db.insertRow(db, r)
            : protocol.PdfSource.db.updateRow(db, r));
      case final protocol.Tag r:
        await (await protocol.Tag.db.findById(db, r.id!) == null
            ? protocol.Tag.db.insertRow(db, r)
            : protocol.Tag.db.updateRow(db, r));
      case final protocol.PersonSettings r:
        await (await protocol.PersonSettings.db.findById(db, r.id!) == null
            ? protocol.PersonSettings.db.insertRow(db, r)
            : protocol.PersonSettings.db.updateRow(db, r));
      case final protocol.LearningPathAnswer r:
        await (await protocol.LearningPathAnswer.db.findById(db, r.id!) == null
            ? protocol.LearningPathAnswer.db.insertRow(db, r)
            : protocol.LearningPathAnswer.db.updateRow(db, r));
    }
  }

  Future<void> _changeKeyColumn() async {
    final keys = [
      null,
      for (final key in await protocol.ContentKey.db.find(db)) key.dataKeyId,
    ];
    final key = _pick(keys);
    switch (random.nextInt(4)) {
      case 0:
        final rows = await protocol.Studyset.db.find(db);
        if (rows.isNotEmpty) {
          final row = _pick(rows);
          await protocol.Studyset.db.updateRow(db, row.copyWith(keyId: key));
          log.add('  studyset ${row.id} key $key');
        }
      case 1:
        final rows = await protocol.CardRevision.db.find(db);
        if (rows.isNotEmpty) {
          final row = _pick(rows);
          await protocol.CardRevision.db.updateRow(
            db,
            row.copyWith(keyId: key),
          );
          log.add('  card revision ${row.id} key $key');
        }
      case 2:
        final rows = await protocol.Tag.db.find(db);
        if (rows.isNotEmpty) {
          final row = _pick(rows);
          await protocol.Tag.db.updateRow(db, row.copyWith(keyId: key));
          log.add('  tag ${row.id} key $key');
        }
      default:
        final rows = await protocol.CardRevision.db.find(db);
        if (rows.isNotEmpty) {
          final row = _pick(rows);
          final nonce = ByteData(random.nextBool() ? 24 : 64);
          await protocol.CardRevision.db.updateRow(
            db,
            row.copyWith(nonce: nonce),
          );
          log.add('  card revision ${row.id} nonce');
        }
    }
  }

  Future<void> _plantUnsigned() async {
    final cards = await protocol.Card.db.find(db);
    if (cards.isEmpty) {
      return;
    }
    final card = _pick(cards);
    await protocol.CardRevision.db.insertRow(
      db,
      protocol.CardRevision(
        id: Privacy.newId(),
        cardId: card.id!,
        parents: const [],
        authorId: _person,
        payload: _json(_card('PLANTED', 'by the instance')),
      ),
    );
    log.add('  on ${card.id}');
  }

  /// A readable row's signature and payload copied onto another row: the
  /// signature is for where it was.
  Future<void> _copySigned() async {
    final signed = [
      for (final row in await protocol.CardRevision.db.find(db))
        if (row.keyId == null && row.nonce != null) row,
    ];
    final cards = await protocol.Card.db.find(db);
    if (signed.isEmpty || cards.isEmpty) {
      return;
    }
    final from = _pick(signed);
    await protocol.CardRevision.db.insertRow(
      db,
      protocol.CardRevision(
        id: Privacy.newId(),
        cardId: _pick(cards).id!,
        parents: const [],
        authorId: _person,
        nonce: from.nonce,
        payload: from.payload,
      ),
    );
    log.add('  from ${from.id}');
  }

  Future<void> _withholdKey() async {
    final keys = await protocol.ContentKey.db.find(db);
    if (keys.isEmpty) {
      return;
    }
    final key = _pick(keys);
    _withheldKeys.add(key);
    await protocol.ContentKey.db.deleteRow(db, key);
    log.add('  ${key.dataKeyId}');
  }

  Future<void> _handKeyBack() async {
    if (_withheldKeys.isEmpty) {
      return;
    }
    final key = _withheldKeys.removeAt(random.nextInt(_withheldKeys.length));
    await protocol.ContentKey.db.insertRow(db, key);
    log.add('  ${key.dataKeyId}');
  }

  /// A key the instance makes and seals to the person's account itself, as
  /// anyone holding the public key can: not signed by the account.
  Future<void> _plantKey() async {
    if (studysets.isEmpty) {
      return;
    }
    final studyset = _pick([...studysets.keys]);
    final bob = FakeContentCipher();
    await bob.unlock(FakeAccountCrypto().keysNumbered(2));
    final keyId =
        's1.$studyset.${DateTime.now().millisecondsSinceEpoch + 60000}.forged';
    await protocol.ContentKey.db.insertRow(
      db,
      protocol.ContentKey(
        dataKeyId: keyId,
        kind: 'studyset',
        studysetId: _uuid(studyset),
        sealedKey: ByteData.sublistView(bob.newKey(keyId)),
        createdAt: DateTime.utc(2026, 10, 22),
      ),
    );
    log.add('  $keyId');
  }

  Future<void> _instanceLinksTag() async {
    final tags = await protocol.Tag.db.find(db);
    final cards = await protocol.Card.db.find(db);
    if (tags.isEmpty || cards.isEmpty) {
      return;
    }
    await protocol.CardTag.db.insertRow(
      db,
      protocol.CardTag(cardId: _pick(cards).id!, tagId: _pick(tags).id!),
    );
  }

  Future<void> _foldSettings() async {
    final rows = await protocol.PersonSettings.db.find(db);
    if (rows.isEmpty) {
      return;
    }
    final row = _pick(rows);
    _foldedSettings.add(row);
    await protocol.PersonSettings.db.deleteRow(db, row);
    log.add('  ${row.id}');
  }

  Future<void> _handSettingsBack() async {
    final rows = [
      ..._foldedSettings,
      for (final versions in _history.values)
        for (final row in versions)
          if (row is protocol.PersonSettings) row,
    ];
    if (rows.isEmpty) {
      return;
    }
    final row = _pick(rows);
    await _put(row);
    log.add('  ${row.id}');
  }

  // The invariants.

  /// What broke outside a check, for `_scan` to report.
  String? _brokenBy;

  late final _secret = RegExp('SECRET-$seed-[0-9]+');

  /// After a step: keeps each row's versions as the instance saw them, to
  /// hand back (`_replay`; every third step, which is enough to have older
  /// versions to choose from); and returns what is broken, or null.
  Future<String?> _scan({required bool keep}) async {
    if (keep) {
      await _keepVersions();
    }
    if (_brokenBy case final broken?) {
      return broken;
    }
    // Every readable payload in one query.
    final readable = await db.db.unsafeQuery(_readableQuery);
    String? leaked(String table, Object? id, List<int> bytes) {
      final text = utf8.decode(bytes, allowMalformed: true);
      for (final match in _secret.allMatches(text)) {
        if (!allowed.contains(match[0])) {
          return '${match[0]} readable in $table $id';
        }
      }
      return null;
    }

    for (final row in readable) {
      if (leaked(row[0] as String, row[1], row[2] as List<int>)
          case final leak?) {
        return leak;
      }
    }
    for (final MapEntry(key: id, value: file) in files.stored.entries) {
      if (file.keyId == null) {
        if (leaked('a stored file', id, file.bytes) case final leak?) {
          return leak;
        }
      }
    }
    // As the settings repository folds the rows the device reads: Count me
    // on only where every one says so. On the device that made the last
    // choice: any device can be held at an earlier genuine record (the
    // instance withholding a newer one), but none behind its own.
    final device = _countMeOn;
    if (device == null) {
      return null;
    }
    final rows = [
      for (final row in await device.settings.rows())
        if (_decoded(row.payload) case final Map<String, Object?> settings)
          settings,
    ];
    final on = rows.isNotEmpty && rows.every((r) => r['countLearning'] == true);
    if (on && !countMe) {
      return 'Count me reads on on the ${device.name}, '
          'which the person turned off';
    }
    return null;
  }

  /// Every readable payload the device keeps, by table and row.
  static const _readableQuery = '''
    SELECT 'studyset', hex("id"), "payload" FROM "studyset"
      WHERE "keyId" IS NULL
    UNION ALL SELECT 'card_revision', hex("id"), "payload"
      FROM "card_revision" WHERE "keyId" IS NULL
    UNION ALL SELECT 'note_revision', hex("id"), "payload"
      FROM "note_revision" WHERE "keyId" IS NULL
    UNION ALL SELECT 'learning_path', hex("id"), "payload"
      FROM "learning_path" WHERE "keyId" IS NULL
    UNION ALL SELECT 'learning_path_step_revision', hex("id"), "payload"
      FROM "learning_path_step_revision" WHERE "keyId" IS NULL
    UNION ALL SELECT 'pdf_source', hex("id"), "payload"
      FROM "pdf_source" WHERE "keyId" IS NULL
    UNION ALL SELECT 'tag', hex("id"), "payload" FROM "tag"
      WHERE "keyId" IS NULL
    UNION ALL SELECT 'person_settings', hex("id"), "payload"
      FROM "person_settings" WHERE "keyId" IS NULL
    UNION ALL SELECT 'learning_path_answer', hex("id"),
        CAST("answer" AS BLOB)
      FROM "learning_path_answer"
      WHERE "keyId" IS NULL AND "answer" IS NOT NULL
  ''';

  /// Keeps each row's versions as the instance saw them.
  Future<void> _keepVersions() async {
    void keep(String table, protocol.UuidValue? id, Object row) {
      final versions = _history['$table|${id!.uuid}'] ??= [];
      if (versions.isEmpty || versions.last != row) {
        versions.add(row);
      }
    }

    for (final r in await protocol.Studyset.db.find(db)) {
      keep('studyset', r.id, r);
    }
    for (final r in await protocol.CardRevision.db.find(db)) {
      keep('card_revision', r.id, r);
    }
    for (final r in await protocol.NoteRevision.db.find(db)) {
      keep('note_revision', r.id, r);
    }
    for (final r in await protocol.LearningPath.db.find(db)) {
      keep('learning_path', r.id, r);
    }
    for (final r in await protocol.LearningPathStepRevision.db.find(db)) {
      keep('learning_path_step_revision', r.id, r);
    }
    for (final r in await protocol.PdfSource.db.find(db)) {
      keep('pdf_source', r.id, r);
    }
    for (final r in await protocol.Tag.db.find(db)) {
      keep('tag', r.id, r);
    }
    for (final r in await protocol.PersonSettings.db.find(db)) {
      keep('person_settings', r.id, r);
    }
    for (final r in await protocol.LearningPathAnswer.db.find(db)) {
      keep('learning_path_answer', r.id, r);
    }
  }

  static Object? _decoded(ByteData payload) {
    try {
      return jsonDecode(utf8.decode(Uint8List.sublistView(payload)));
    } on FormatException {
      return null;
    }
  }
}

/// The person's files as the instance stores them: each with the key it
/// was sealed with (null: readable) and, for the oracle, what it says.
/// While [withholding], none downloads.
final class _Files() implements TreeFiles {
  final stored = <String, ({String? keyId, List<int> bytes})>{};

  bool withholding = false;

  /// Stores [bytes] under [keyId]; the new row's id.
  String store(List<int> bytes, String? keyId) {
    final id = const protocol.Uuid().v7();
    stored[id] = (keyId: keyId, bytes: bytes);
    return id;
  }

  @override
  Future<bool> exists(String id) async => stored.containsKey(id);

  @override
  Future<String?> keyIdOf(String id) async => stored[id]?.keyId;

  @override
  Future<({Uint8List bytes, String fileName, String mimeType})?> plainOf(
    String id,
  ) async => withholding || !stored.containsKey(id)
      ? null
      : (
          bytes: Uint8List.fromList(stored[id]!.bytes),
          fileName: 'file.png',
          mimeType: 'image/png',
        );

  @override
  Future<String> addWithKey(
    Uint8List bytes, {
    required String fileName,
    required String mimeType,
    required String? keyId,
  }) async => store(bytes, keyId);

  @override
  Future<void> delete(String id) async => stored.remove(id);
}
