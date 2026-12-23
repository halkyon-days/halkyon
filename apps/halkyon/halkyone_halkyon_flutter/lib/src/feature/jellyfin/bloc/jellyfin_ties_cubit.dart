import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/data/jellyfin_gateway.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/data/jellyfin_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/model/person_settings.dart';

/// What of the signed-in Jellyfin server a studyset is tied to.
final class const JellyfinTiesState({
  /// The studyset's ties to the signed-in server, in the order tied; none
  /// signed out.
  final List<JellyfinTie> ties = const [],

  /// Those of [ties] the server still has, as it names them now; null until
  /// they were asked for.
  final List<JellyfinItem>? items,
}) with Equatable {
  /// Whether the item [itemId] of the signed-in server is tied.
  bool isTied(String itemId) => ties.any((tie) => tie.itemId == itemId);

  @override
  List<Object?> get props => [ties, items];
}

/// The Jellyfin items the studyset [_studysetId] is tied to, and tying or
/// untying one. The ties follow the person in their settings as ids alone
/// (decided 2026-10-13), so each is named by asking the signed-in server;
/// an item it no longer has is left out, its tie kept.
class JellyfinTiesCubit(
  final SettingsRepository _settings,
  final JellyfinRepository _jellyfin,
  final String _studysetId,
) extends Cubit<JellyfinTiesState> {
  this : super(const JellyfinTiesState()) {
    _subscription = _settings.watch().listen(
      _onSettings,
      // A failed read keeps the ties as they were; the next change reads
      // again.
      onError: (Object _) {},
    );
    _jellyfin.state.addListener(_onJellyfin);
  }

  late final StreamSubscription<PersonSettings> _subscription;

  /// The studyset's ties, of any server.
  List<JellyfinTie> _all = const [];

  /// The items named so far, by id, of the server [_serverId].
  final _named = <String, JellyfinItem>{};
  String? _serverId;
  int _reads = 0;

  void _onSettings(PersonSettings settings) {
    _all = settings.jellyfinTiesOf(_studysetId);
    unawaited(_read());
  }

  void _onJellyfin() {
    if (_jellyfin.account?.server.id != _serverId) {
      unawaited(_read());
    }
  }

  /// Names the signed-in server's ties, asking it only for those not named
  /// yet; a read overtaken by a newer one is dropped.
  Future<void> _read() async {
    final serverId = _jellyfin.account?.server.id;
    if (serverId != _serverId) {
      _named.clear();
      _serverId = serverId;
    }
    final ties = [
      if (serverId != null)
        for (final tie in _all)
          if (tie.serverId == serverId) tie,
    ];
    final read = ++_reads;
    final unnamed = [
      for (final tie in ties)
        if (!_named.containsKey(tie.itemId)) tie.itemId,
    ];
    if (unnamed.isNotEmpty) {
      emit(JellyfinTiesState(ties: ties, items: state.items));
      await Future.wait([for (final id in unnamed) _name(id)]);
      if (isClosed || read != _reads) {
        return;
      }
    }
    emit(
      JellyfinTiesState(
        ties: ties,
        items: [
          for (final tie in ties) ?_named[tie.itemId],
        ],
      ),
    );
  }

  /// Names the item [id] from the server; one it no longer has, or that
  /// can't be reached, stays unnamed and is left out.
  Future<void> _name(String id) async {
    try {
      _named[id] = await _jellyfin.item(id);
    } on JellyfinException {
      // Left out until the next read.
    }
  }

  /// Ties [item] of the signed-in server to the studyset, once.
  Future<void> tie(JellyfinItem item) async {
    final serverId = _jellyfin.account?.server.id;
    if (serverId == null) {
      return;
    }
    if (serverId == _serverId) {
      _named[item.id] = item;
    }
    await _settings.update(
      (settings) => settings.withJellyfinTie(
        _studysetId,
        JellyfinTie(serverId: serverId, itemId: item.id),
      ),
    );
  }

  /// Unties the item [itemId] of the signed-in server from the studyset.
  Future<void> untie(String itemId) async {
    final serverId = _jellyfin.account?.server.id;
    if (serverId == null) {
      return;
    }
    await _settings.update(
      (settings) => settings.withoutJellyfinTie(
        _studysetId,
        JellyfinTie(serverId: serverId, itemId: itemId),
      ),
    );
  }

  @override
  Future<void> close() async {
    _jellyfin.state.removeListener(_onJellyfin);
    await _subscription.cancel();
    await super.close();
  }
}
