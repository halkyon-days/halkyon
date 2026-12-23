import 'dart:typed_data';

import 'package:halkyone_practice_link/halkyone_practice_link.dart';
import 'package:halkyone_vscode/halkyone_vscode.dart';
import 'package:test/test.dart';

import 'support/fake_halkyon.dart';

/// Asking Halkyon (ADR 0082, D7).
void main() {
  late FakeHalkyon halkyon;
  late HalkyonClient client;

  setUp(() {
    halkyon = FakeHalkyon()..scenarios.add(scenario('a'));
    client = HalkyonClient(halkyon, halkyon.code);
  });

  Matcher problem(LinkProblem problem) => throwsA(
    isA<LinkException>().having((e) => e.problem, 'problem', problem),
  );

  test('finds it on whichever port it is, then asks there first', () async {
    halkyon.port = practiceLinkPorts[2];
    expect((await client.hello('VSCodium')).app, '0.42.0');
    expect(halkyon.posted, practiceLinkPorts.take(3));

    halkyon.posted.clear();
    expect((await client.today()).single.count, 1);
    expect((await client.environments()).values, ['Git']);
    expect(halkyon.posted, [halkyon.port, halkyon.port]);

    halkyon.port = practiceLinkPorts.first;
    expect((await client.next('git')).scenario?.id, 'a');
  });

  test("another program answering on a port isn't believed", () async {
    halkyon
      ..port = practiceLinkPorts.last
      ..others[practiceLinkPorts.first] = (
        bytes: Uint8List.fromList(List.filled(200, 7)),
        refused: false,
      );
    expect(await client.today(), hasLength(1));

    halkyon.port = null;
    await expectLater(client.today(), problem(LinkProblem.unreachable));
  });

  test('says whether it is away or the pairing ended', () async {
    await expectLater(
      HalkyonClient(halkyon, PairingCode.random()).today(),
      problem(LinkProblem.unpaired),
    );
    halkyon.port = null;
    await expectLater(client.today(), problem(LinkProblem.unreachable));
  });

  test('a refusal says why', () async {
    for (final (refusal, expected) in [
      (LinkRefusal.gone, LinkProblem.gone),
      (LinkRefusal.unknown, LinkProblem.unknown),
      (LinkRefusal.failed, LinkProblem.failed),
    ]) {
      halkyon.refusal = refusal;
      await expectLater(client.next('git'), problem(expected));
    }
  });
}
