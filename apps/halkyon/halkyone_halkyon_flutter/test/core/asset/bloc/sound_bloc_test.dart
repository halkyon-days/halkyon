import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart'
    show FakeFileServerGateway, MemoryFileCache, sha256Of;
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/asset/bloc/sound_bloc.dart';

import '../../../support/fake_sound_player.dart';

void main() {
  late MemoryFileCache files;
  late AssetRepository assets;
  late FakeSoundPlayer player;
  late String sound;

  setUp(() async {
    files = MemoryFileCache();
    assets = AssetRepository(
      FakeAssetGateway(),
      FakeFileServerGateway(),
      files,
      FakeAssetSealing(),
    );
    player = FakeSoundPlayer();
    sound = await assets.add(
      Uint8List.fromList(utf8.encode('neko')),
      fileName: 'neko.mp3',
      mimeType: 'audio/mpeg',
      studysetId: null,
    );
  });
  tearDown(() async {
    await assets.dispose();
    await player.dispose();
  });

  Future<SoundState> next(SoundBloc bloc, SoundState expected) =>
      bloc.state == expected
      ? Future.value(expected)
      : bloc.stream.firstWhere((state) => state == expected);

  test('plays the sound, and stops it again', () async {
    final bloc = SoundBloc(assets, player, sound)
      ..add(const SoundEventToggled());

    await next(bloc, SoundState.playing);
    expect(player.played, [files.pathOf(sha256Of(utf8.encode('neko')))]);

    bloc.add(const SoundEventToggled());
    await next(bloc, SoundState.idle);
    expect(player.current, isNull);
    await bloc.close();
  });

  test(
    'stops showing it plays when it ends, or another sound starts',
    () async {
      final bloc = SoundBloc(assets, player, sound)
        ..add(const SoundEventToggled());
      await next(bloc, SoundState.playing);

      player.finish();
      await next(bloc, SoundState.idle);

      bloc.add(const SoundEventToggled());
      await next(bloc, SoundState.playing);
      await player.play('/cache/other', mimeType: 'audio/mpeg');
      await next(bloc, SoundState.idle);
      await bloc.close();
    },
  );

  test(
    'is missing while its file is not on this device or the server',
    () async {
      final bloc = SoundBloc(assets, player, 'not-uploaded')
        ..add(const SoundEventToggled());

      await next(bloc, SoundState.missing);
      expect(player.played, isEmpty);
      await bloc.close();
    },
  );

  test("is unplayable when its file is here but won't play", () async {
    player.failPlay = Exception('Format not supported');
    final bloc = SoundBloc(assets, player, sound)
      ..add(const SoundEventToggled());

    await next(bloc, SoundState.unplayable);
    await bloc.close();
  });

  test('stops its sound when it goes', () async {
    final bloc = SoundBloc(assets, player, sound)
      ..add(const SoundEventToggled());
    await next(bloc, SoundState.playing);

    await bloc.close();

    expect(player.current, isNull);
  });
}
