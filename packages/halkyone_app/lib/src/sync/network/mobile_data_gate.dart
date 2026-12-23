import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:halkyone_app/src/sync/network/network_watch.dart';
import 'package:halkyone_core/halkyone_core.dart';

/// What a device syncs on mobile data unasked (Halkyon's ADR 0042, D5): it
/// asks, syncs its rows without files, or syncs everything.
enum MobileData() {
  ask,
  withoutFiles,
  everything,
}

/// What may go over the network now.
enum SyncAllowance() {
  /// Nothing: sync is held back, and the person asked.
  nothing,

  /// The rows, without files.
  rows,

  /// Everything.
  everything,
}

/// Whether sync may run on the network the device is on (ADR 0042): on a
/// metered one, as the device's setting ([mobileData]) says, or, where it
/// asks, as the person answered ([answer]) for this connection: the answer
/// holds until the device moves to another network or off a metered one
/// (D4), and goes with the app. The device's, whoever is signed in: one gate
/// for every person's sync; the setting is kept in [_document] where there
/// is one, neither sealed nor synced.
class MobileDataGate({
  /// Where the device says which network it is on.
  final NetworkWatch _network = const NeverMetered(),

  /// Whether this device can be on a metered network at all, so Settings
  /// offers the choice: a phone's (D2).
  final bool offered = false,
  final StoredDocument? _document,
}) extends ChangeNotifier {
  var _setting = MobileData.ask;
  NetworkState? _state;
  ({String network, SyncAllowance allowance})? _answer;
  StreamSubscription<NetworkState>? _changes;

  /// Opens the setting [document] holds (asking where it can't be read), on
  /// [network].
  static Future<MobileDataGate> open(
    StoredDocument document, {
    required NetworkWatch network,
    required bool offered,
  }) async {
    final gate = MobileDataGate(
      network: network,
      offered: offered,
      document: document,
    );
    try {
      if (await document.read() case final text?) {
        final json = jsonDecode(text);
        if (json case {'mobileData': final String name}) {
          gate._setting = MobileData.values.firstWhere(
            (value) => value.name == name,
            orElse: () => MobileData.ask,
          );
        }
      }
    } on Object catch (error) {
      log('Mobile data not read: ${error.runtimeType}', name: 'Sync');
    }
    return gate;
  }

  /// The device's own: its [deviceNetworkWatch], offered on Android.
  static Future<MobileDataGate> forDevice(StoredDocument document) => open(
    document,
    network: deviceNetworkWatch(),
    offered: !kIsWeb && defaultTargetPlatform == TargetPlatform.android,
  );

  /// Done once the network is known: before then nothing syncs, so a phone
  /// on mobile data never syncs at start before it knows. A watch that
  /// doesn't answer in [_patience] counts as not metered.
  late final Future<void> ready = _watch();

  static const _patience = Duration(seconds: 3);

  Future<void> _watch() async {
    _changes = _network.changes.listen(
      _moved,
      onError: (Object error) =>
          log('Network not watched: $error', name: 'Sync'),
    );
    await refresh();
  }

  /// Asks the device again which network it is on: Android may hold back
  /// its reports while the app is in the background, so a phone back on
  /// Wi-Fi would otherwise go on asking until the next move.
  Future<void> refresh() async {
    try {
      _moved(await _network.current().timeout(_patience));
    } on Object catch (error) {
      log('Network not known: ${error.runtimeType}', name: 'Sync');
    }
  }

  void _moved(NetworkState state) {
    if (state == _state) {
      return;
    }
    _state = state;
    if (!state.metered || _answer?.network != state.id) {
      _answer = null;
    }
    notifyListeners();
  }

  /// What the device syncs on mobile data unasked.
  MobileData get mobileData => _setting;

  /// Whether the device is on a metered network now.
  bool get metered => _state?.metered ?? false;

  /// What may go over the network now.
  SyncAllowance get allowance => !metered
      ? SyncAllowance.everything
      : switch (_setting) {
          MobileData.everything => SyncAllowance.everything,
          MobileData.withoutFiles => SyncAllowance.rows,
          MobileData.ask => _answer?.allowance ?? SyncAllowance.nothing,
        };

  /// Whether files may go up and come down now.
  bool get filesAllowed => allowance == SyncAllowance.everything;

  /// The person answered, for this connection: sync now ([allowance]
  /// everything), or without files (rows).
  void answer(SyncAllowance allowance) {
    if (_state case final state? when state.metered) {
      _answer = (network: state.id, allowance: allowance);
      notifyListeners();
    }
  }

  /// Chooses what the device syncs on mobile data unasked, and keeps it.
  Future<void> choose(MobileData mobileData) async {
    if (mobileData == _setting) {
      return;
    }
    _setting = mobileData;
    notifyListeners();
    try {
      await _document?.write(jsonEncode({'mobileData': mobileData.name}));
    } on Object catch (error) {
      log('Mobile data not kept: ${error.runtimeType}', name: 'Sync');
    }
  }

  @override
  void dispose() {
    unawaited(_changes?.cancel());
    super.dispose();
  }
}
