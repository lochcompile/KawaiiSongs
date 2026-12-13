import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kawaii_songs/models/song.dart';
import 'package:kawaii_songs/services/online_music.dart';
import 'package:kawaii_songs/services/player_service.dart';

import 'fakes.dart';

List<Song> songs(int n) => [
  for (var i = 0; i < n; i++) Song.fromPath('/m/Artista - Música $i.mp3'),
];

void main() {
  late FakeAudio audio;
  late PlayerService player;
  final started = <Song>[];

  setUp(() {
    audio = FakeAudio();
    started.clear();
    player = PlayerService(
      audio,
      onSongStarted: started.add,
      random: Random(1),
    );
  });

  test('toca a fila a partir da música escolhida', () async {
    final s = songs(3);
    await player.playQueue(s, start: 1);
    expect(player.current, s[1]);
    expect(player.isPlaying, isTrue);
    expect(audio.played, [s[1].path]);
    expect(started, [s[1]]);
  });

  test('próxima no fim da fila para, a menos que repita tudo', () async {
    final s = songs(2);
    await player.playQueue(s, start: 1);
    await player.next();
    expect(player.isPlaying, isFalse);

    player.cycleRepeat(); // tudo
    expect(player.repeat, LoopMode.all);
    await player.playQueue(s, start: 1);
    await player.next();
    expect(player.current, s[0]);
  });

  test('repetir uma toca a mesma música quando acaba', () async {
    final s = songs(2);
    await player.playQueue(s);
    player
      ..cycleRepeat()
      ..cycleRepeat();
    expect(player.repeat, LoopMode.one);
    audio.finishSong();
    await Future<void>.delayed(Duration.zero);
    expect(audio.played, [s[0].path, s[0].path]);
  });

  test('quando a música acaba, vai para a próxima', () async {
    final s = songs(3);
    await player.playQueue(s);
    audio.finishSong();
    await Future<void>.delayed(Duration.zero);
    expect(player.current, s[1]);
  });

  test(
    'aleatório mantém a música atual na frente e volta à ordem original',
    () async {
      final s = songs(8);
      await player.playQueue(s, start: 3);
      player.toggleShuffle();
      expect(player.current, s[3]);
      expect(player.index, 0);
      expect(player.queue.toSet(), s.toSet());
      player.toggleShuffle();
      expect(player.queue, s);
      expect(player.index, 3);
    },
  );

  test('anterior volta ao começo se já tocou mais de 3 segundos', () async {
    final s = songs(3);
    await player.playQueue(s, start: 2);
    audio.emitPosition(const Duration(seconds: 10));
    await Future<void>.delayed(Duration.zero);
    await player.previous();
    expect(player.current, s[2]);
    expect(player.position, Duration.zero);
    await player.previous();
    expect(player.current, s[1]);
  });

  test('pausar e continuar', () async {
    await player.playQueue(songs(1));
    await player.togglePlay();
    expect(player.isPlaying, isFalse);
    expect(audio.paused, isTrue);
    await player.togglePlay();
    expect(player.isPlaying, isTrue);
  });

  test('erro ao tocar vira mensagem amigável', () async {
    audio.failNext = true;
    await player.playQueue(songs(1));
    expect(player.isPlaying, isFalse);
    expect(player.lastError.toString(), contains('Não consegui tocar'));
  });

  test('tirar a música atual da biblioteca para de tocar', () async {
    final s = songs(3);
    await player.playQueue(s, start: 1);
    player.removeFromLibrary(s[1]);
    expect(player.isPlaying, isFalse);
    expect(player.queue, [s[0], s[2]]);
  });

  test('progresso e formatação de tempo', () async {
    await player.playQueue(songs(1));
    audio.emitDuration(const Duration(minutes: 3, seconds: 20));
    audio.emitPosition(const Duration(seconds: 50));
    await Future<void>.delayed(Duration.zero);
    expect(player.progress, closeTo(0.25, 0.001));
    expect(formatDuration(const Duration(minutes: 3, seconds: 5)), '3:05');
  });

  test('timer de soneca liga e desliga', () {
    player.setSleepTimer(15);
    expect(player.sleepAt, isNotNull);
    player.setSleepTimer(null);
    expect(player.sleepAt, isNull);
  });

  group('músicas online', () {
    late FakeOnline online;
    final song = Song.online(
      videoId: 'v1',
      title: 'Um',
      artist: 'A',
      duration: const Duration(minutes: 3),
    );
    final other = Song.online(videoId: 'v2', title: 'Dois', artist: 'B');

    setUp(() {
      online = FakeOnline();
      player = PlayerService(audio, online: online, onSongStarted: started.add);
    });

    test('pede o endereço do áudio e toca pela internet', () async {
      await player.playQueue([song]);
      expect(online.resolved, ['v1']);
      expect(audio.played, ['https://audio.example/v1.m4a']);
      expect(player.isLoading, isFalse);
      expect(player.duration, const Duration(minutes: 3));
      expect(started, [song]);
    });

    test(
      'pular rápido ignora a resposta atrasada da música anterior',
      () async {
        online.delay = const Duration(milliseconds: 30);
        final first = player.playQueue([song, other]);
        await Future<void>.delayed(const Duration(milliseconds: 5));
        expect(player.isLoading, isTrue);
        final second = player.next();
        await Future.wait([first, second]);
        expect(audio.played, ['https://audio.example/v2.m4a']);
        expect(player.current, other);
      },
    );

    group('áudio ou clipe', () {
      final clip = Song.online(
        videoId: 'clip',
        title: 'Um (Clipe Oficial)',
        artist: 'A',
      );
      final audioV = Song.online(
        videoId: 'aud',
        title: 'Um',
        artist: 'A',
        duration: const Duration(minutes: 3, seconds: 5),
      );
      setUp(() {
        final v = SongVersions(audio: audioV, video: clip);
        online.versionsFor = {'clip': v, 'aud': v};
      });

      test('um clipe toca a versão em áudio', () async {
        await player.playQueue([clip, other]);
        expect(audio.played, ['https://audio.example/aud.m4a']);
        expect(player.current, audioV);
        expect(player.duration, const Duration(minutes: 3, seconds: 5));
        expect(player.canSwitchVersion, isTrue);
        expect(player.onVideo, isFalse);
        expect(started, [audioV]);
      });

      test('trocar para o clipe e voltar', () async {
        await player.playQueue([audioV]);
        expect(player.canSwitchVersion, isTrue);
        await player.switchVersion();
        expect(player.current, clip);
        expect(player.onVideo, isTrue);
        expect(audio.played.last, 'https://audio.example/clip.m4a');
        // escolheu o clipe: tocar de novo continua no clipe
        await player.playQueue([clip]);
        expect(player.current, clip);
        await player.switchVersion();
        expect(player.current, audioV);
        expect(audio.played.last, 'https://audio.example/aud.m4a');
      });

      test('sem par, toca como veio e não mostra a troca', () async {
        await player.playQueue([song]);
        expect(player.current, song);
        expect(player.canSwitchVersion, isFalse);
      });
    });

    test('YouTube recusando o áudio: aviso e o motivo de cada app', () async {
      online.audioError = AudioUnavailable('ios: LOGIN_REQUIRED\ntv: 403');
      await player.playQueue([song]);
      expect(player.isPlaying, isFalse);
      expect(player.isLoading, isFalse);
      expect(player.lastError.toString(), contains('O YouTube não deixou'));
      expect(player.errorDetail, 'ios: LOGIN_REQUIRED\ntv: 403');
      online.audioError = null;
      await player.playQueue([song]);
      expect(player.errorDetail, isNull);
    });

    test('sem internet vira mensagem amigável', () async {
      online.fail = true;
      await player.playQueue([song]);
      expect(player.isPlaying, isFalse);
      expect(player.lastError.toString(), contains('internet'));
    });
  });

  test('avisa quanto foi ouvido quando a música acaba ou é trocada', () async {
    final ended = <(Song, Duration, Duration)>[];
    final p = PlayerService(
      audio,
      onSongEnded: (s, l, t) => ended.add((s, l, t)),
    );
    final s = songs(3);
    await p.playQueue(s);
    audio
      ..emitDuration(const Duration(minutes: 3))
      ..emitPosition(const Duration(seconds: 7));
    await Future<void>.delayed(Duration.zero);
    await p.next(); // pulou
    expect(ended.single.$1, s[0]);
    expect(ended.single.$2, const Duration(seconds: 7));

    audio.emitDuration(const Duration(minutes: 2));
    await Future<void>.delayed(Duration.zero);
    audio.finishSong(); // ouviu tudo
    await Future<void>.delayed(Duration.zero);
    expect(ended[1].$1, s[1]);
    expect(ended[1].$2, const Duration(minutes: 2));
  });

  test('pausa do sistema (fone, ligação) aparece no app', () async {
    await player.playQueue(songs(1));
    expect(player.isPlaying, isTrue);
    audio.systemSetPlaying(false);
    await Future<void>.delayed(Duration.zero);
    expect(player.isPlaying, isFalse);
    audio.systemSetPlaying(true);
    await Future<void>.delayed(Duration.zero);
    expect(player.isPlaying, isTrue);
  });
}
