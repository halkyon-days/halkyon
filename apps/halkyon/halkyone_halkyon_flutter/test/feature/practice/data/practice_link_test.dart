import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_core/halkyone_core.dart'
    show MemoryDocumentShelf, StoredDocument;
import 'package:halkyone_halkyon_core/feature/practice/data/practice_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/data/practice_desk.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/data/practice_link.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_practice_link/halkyone_practice_link.dart';

import '../../../support/fake_loopback_host.dart';
import '../../../support/fake_review_gateway.dart';

/// The editors paired to practise in, and who is answered (ADR 0082, D7).
void main() {
  late PracticeDesk desk;
  late StoredDocument kept;
  late FakeLoopbackHost host;
  late PracticeLink link;
  const hello = AskHello('VSCodium');

  PracticeLink linkOn(FakeLoopbackHost host) {
    final link = PracticeLink(desk, kept, host);
    addTearDown(link.dispose);
    return link;
  }

  setUp(() async {
    final studysets = StudysetRepository(FakeStudysetGateway());
    final practice = PracticeRepository(FakePracticeGateway());
    final reviews = ReviewRepository(FakeReviewGateway());
    addTearDown(() async {
      await reviews.dispose();
      await practice.dispose();
      await studysets.dispose();
    });
    desk = PracticeDesk(practice, studysets, reviews, app: '0.42.0');
    kept = MemoryDocumentShelf().document('paired_editors.json');
    host = FakeLoopbackHost();
    link = linkOn(host);
    await link.start();
  });

  /// An editor paired by a code, which it returns.
  Future<PairingCode> paired([String editor = 'VSCodium']) async {
    final offered = await link.offer();
    expect(await host.ask(offered.code, AskHello(editor)), isNotNull);
    return offered.code;
  }

  test('it listens only while a code is offered or an editor is '
      'paired', () async {
    expect(host.listening, isFalse);
    expect(link.state.editors, isEmpty);

    final offered = await link.offer();
    expect(host.listening, isTrue);
    await link.withdraw(offered.code);
    expect(host.listening, isFalse);
    expect(await offered.paired, isNull);

    await paired();
    expect(host.listening, isTrue);
    await link.unpair(link.state.editors!.single.id);
    expect(host.listening, isFalse);
  });

  test('an editor saying hello with the code is paired, and stays so after '
      'a start', () async {
    final offered = await link.offer();
    final answer = await host.ask(offered.code, hello);
    expect(HelloAnswer.of(answer!)?.app, '0.42.0');
    final editor = await offered.paired;
    expect(editor?.name, 'VSCodium');
    expect(link.state.editors, [editor]);
    // closing the sheet after takes nothing back
    await link.withdraw(offered.code);
    expect(await host.ask(offered.code, const AskToday()), isNotNull);

    final later = FakeLoopbackHost();
    final again = linkOn(later);
    await again.start();
    expect(again.state.editors, [editor]);
    expect(await later.ask(offered.code, const AskToday()), isNotNull);
  });

  test('two editors are paired side by side, and unpairing one leaves the '
      'other', () async {
    final codium = await paired();
    final code = await paired('Visual Studio Code');
    await link.unpair(link.state.editors!.first.id);

    expect(await host.ask(codium, const AskToday()), isNull);
    expect(await host.ask(code, const AskToday()), isNotNull);
    expect(link.state.editors!.single.name, 'Visual Studio Code');
  });

  group('nobody else is answered', () {
    test('a code never offered, one withdrawn, or one replaced', () async {
      await paired();
      expect(await host.ask(PairingCode.random(), hello), isNull);

      final withdrawn = await link.offer();
      await link.withdraw(withdrawn.code);
      expect(await host.ask(withdrawn.code, hello), isNull);

      final replaced = await link.offer();
      final offered = await link.offer();
      expect(await replaced.paired, isNull);
      expect(await host.ask(replaced.code, hello), isNull);
      expect(link.state.editors, hasLength(1));
      await link.withdraw(offered.code);
    });

    test('a code offered, asking before it said hello', () async {
      final offered = await link.offer();
      expect(await host.ask(offered.code, const AskToday()), isNull);
      expect(link.state.editors, isEmpty);
    });

    test("a pairing's id with another key", () async {
      final code = await paired();
      final forged = await RequestSeal.seal(
        const AskToday().toJson(),
        key: PairingCode.random().key,
        id: code.id,
      );
      expect(await host.send(forged.bytes), isNull);
    });

    test('a request sent again, at once or later', () async {
      final code = await paired();
      final request = await RequestSeal.seal(
        const AskToday().toJson(),
        key: code.key,
        id: code.id,
      );
      expect(await host.send(request.bytes), isNotNull);
      expect(await host.send(request.bytes), isNull);

      final overheard = await RequestSeal.seal(
        const AskToday().toJson(),
        key: code.key,
        id: code.id,
      );
      await withClock(
        Clock(() => DateTime.now().add(const Duration(minutes: 2))),
        () async {
          expect(await host.send(request.bytes), isNull);
          expect(await host.send(overheard.bytes), isNull);
        },
      );
    });
  });

  test('it says so where no port is free', () async {
    final link = linkOn(FakeLoopbackHost(taken: true));
    await link.start();
    expect(link.state.unreachable, isFalse, reason: 'nobody to listen for');
    await link.offer();
    expect(link.state.unreachable, isTrue);
  });

  test("pairings that can't be read are none", () async {
    for (final text in ['not json', '{"format":2}', '{"format":1}']) {
      await kept.write(text);
      final link = linkOn(FakeLoopbackHost());
      await link.start();
      expect(link.state.editors, isEmpty, reason: text);
    }
  });
}
