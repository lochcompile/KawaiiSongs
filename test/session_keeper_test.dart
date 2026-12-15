import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kawaii_songs/models/song.dart';
import 'package:kawaii_songs/services/player_service.dart';
import 'package:kawaii_songs/services/session_keeper.dart';

import 'fakes.dart';

class FakeSilence implements SilentAudio {
  final log = <String>[];
  @override
  Future<void> start() async => log.add('start');
  @override
  Future<void> stop() async => log.add('stop');
}

void main() {
  Song sp(String id) =>
      Song.online(videoId: 'spotify:track:$id', title: id, artist: 'Mochi');

  test('com o Spotify tocando, o app toca um silêncio junto (para a '
      'notificação dele ser a principal), e recomeça a cada música', () async {
    final silence = FakeSilence();
    final keeper = SessionKeeper(
      silence,
      delay: const Duration(milliseconds: 20),
    );
    final p = PlayerService(FakeAudio(), random: Random(1))
      ..remote = FakeRemote();
    keeper.attach(p);
    await p.playQueue([sp('a'), sp('b')]);
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(silence.log, ['start']);
    // Outra música: o silêncio recomeça depois dela.
    await p.next();
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(silence.log, ['start', 'stop', 'start']);
    // Pausou: o silêncio para junto.
    await p.togglePlay();
    expect(silence.log.last, 'stop');
    keeper.dispose();
  });

  test('música do celular não precisa do silêncio', () async {
    final silence = FakeSilence();
    final keeper = SessionKeeper(
      silence,
      delay: const Duration(milliseconds: 20),
    );
    final p = PlayerService(FakeAudio(), random: Random(1))
      ..remote = FakeRemote();
    keeper.attach(p);
    await p.playQueue([Song.fromPath('/m/A - Um.mp3')]);
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(silence.log, isEmpty);
    keeper.dispose();
  });
}
