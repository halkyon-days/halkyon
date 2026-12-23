import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_core/halkyone_core.dart';

void main() {
  late FakeNetworkWatch network;
  late MobileDataGate gate;

  setUp(() {
    network = FakeNetworkWatch();
    gate = MobileDataGate(network: network, offered: true);
    addTearDown(gate.dispose);
  });

  test('on Wi-Fi everything goes, whatever is set', () async {
    await gate.ready;
    for (final setting in MobileData.values) {
      await gate.choose(setting);
      expect(gate.metered, isFalse);
      expect(gate.allowance, SyncAllowance.everything);
      expect(gate.filesAllowed, isTrue);
    }
  });

  test('on mobile data, asking holds back everything until answered', () async {
    network.state = FakeNetworkWatch.mobile;
    await gate.ready;

    expect(gate.metered, isTrue);
    expect(gate.allowance, SyncAllowance.nothing);
    expect(gate.filesAllowed, isFalse);

    gate.answer(SyncAllowance.rows);
    expect(gate.allowance, SyncAllowance.rows, reason: 'without files');
    expect(gate.filesAllowed, isFalse);

    gate.answer(SyncAllowance.everything);
    expect(gate.filesAllowed, isTrue);
  });

  test("set to Without files or Everything, mobile data doesn't ask", () async {
    network.state = FakeNetworkWatch.mobile;
    await gate.ready;

    await gate.choose(MobileData.withoutFiles);
    expect(gate.allowance, SyncAllowance.rows);
    await gate.choose(MobileData.everything);
    expect(gate.allowance, SyncAllowance.everything);
  });

  test('an answer holds until the connection changes: Wi-Fi come and gone, '
      'or another metered network, asks again', () async {
    network.state = FakeNetworkWatch.mobile;
    await gate.ready;
    var changes = 0;
    gate
      ..addListener(() => changes++)
      ..answer(SyncAllowance.everything);
    expect(changes, 1);

    network.moveTo(FakeNetworkWatch.mobile);
    expect(changes, 1, reason: 'the same network again changes nothing');
    expect(gate.allowance, SyncAllowance.everything);

    network
      ..moveTo(FakeNetworkWatch.wifi)
      ..moveTo(FakeNetworkWatch.mobile);
    expect(gate.allowance, SyncAllowance.nothing);

    gate.answer(SyncAllowance.everything);
    network.moveTo((id: 'hotspot', metered: true));
    expect(gate.allowance, SyncAllowance.nothing);
  });

  test('a move the device never reported (the app in the background) is '
      'found when asked again', () async {
    network.state = FakeNetworkWatch.mobile;
    await gate.ready;
    var changes = 0;
    gate.addListener(() => changes++);

    network.state = FakeNetworkWatch.wifi;
    expect(gate.metered, isTrue, reason: 'nothing said so yet');

    await gate.refresh();
    expect(gate.metered, isFalse);
    expect(gate.allowance, SyncAllowance.everything);
    expect(changes, 1);

    await gate.refresh();
    expect(changes, 1, reason: 'the same network again changes nothing');
  });

  test('nothing is answered off a metered network', () async {
    await gate.ready;
    gate.answer(SyncAllowance.everything);
    network.moveTo(FakeNetworkWatch.mobile);
    expect(gate.allowance, SyncAllowance.nothing);
  });

  test('a desktop is never metered, and is offered no choice', () async {
    final desktop = MobileDataGate();
    addTearDown(desktop.dispose);
    await desktop.ready;
    expect(desktop.offered, isFalse);
    expect(desktop.allowance, SyncAllowance.everything);
  });

  group('kept on the device', () {
    late StoredDocument file;

    setUp(() => file = MemoryDocumentShelf().document('mobile_data.json'));

    test('the setting stays when the app opens again; an answer goes with '
        'the app', () async {
      network.state = FakeNetworkWatch.mobile;
      final first = await MobileDataGate.open(
        file,
        network: network,
        offered: true,
      );
      addTearDown(first.dispose);
      await first.ready;
      await first.choose(MobileData.withoutFiles);

      final again = await MobileDataGate.open(
        file,
        network: network,
        offered: true,
      );
      addTearDown(again.dispose);
      await again.ready;
      expect(again.mobileData, MobileData.withoutFiles);

      await again.choose(MobileData.ask);
      again.answer(SyncAllowance.everything);
      final third = await MobileDataGate.open(
        file,
        network: network,
        offered: true,
      );
      addTearDown(third.dispose);
      await third.ready;
      expect(third.allowance, SyncAllowance.nothing);
    });

    test('a document that is no setting asks', () async {
      for (final content in ['not json', '[1]', '{"mobileData": "never"}']) {
        await file.write(content);
        final gate = await MobileDataGate.open(
          file,
          network: network,
          offered: true,
        );
        addTearDown(gate.dispose);
        expect(gate.mobileData, MobileData.ask, reason: content);
      }
    });
  });
}
