import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kawaii_songs/models/song.dart';
import 'package:kawaii_songs/services/player_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  test('próxima no fim da fila põe o rádio (parecidas) e segue', () async {
    final now = Song.online(
      videoId: 'spotify:track:a',
      title: 'A',
      artist: 'Mochi',
    );
    final b = Song.online(
      videoId: 'spotify:track:b',
      title: 'B',
      artist: 'Mochi',
    );
    final c = Song.online(
      videoId: 'spotify:track:c',
      title: 'C',
      artist: 'Mochi',
    );
    final online = FakeOnline()
      ..relatedTo = {
        'spotify:track:a': [now, b, c],
      };
    final remote = FakeRemote();
    final p = PlayerService(audio, online: online, random: Random(1))
      ..remote = remote;
    await p.playQueue([now]);
    await p.next();
    expect(p.queue.length, 3); // a atual não entra de novo
    expect(p.index, 1);
    expect(p.isPlaying, isTrue);
    expect(remote.played, ['spotify:track:a', p.current!.videoId]);
    expect({b, c}, contains(p.current));
    // Música do celular: o rádio busca pelo artista.
    online.searchFor = {
      'Artista': [b],
    };
    await p.playQueue([Song.fromPath('/m/Artista - Local.mp3')]);
    await p.next();
    expect(p.current, b);
  });

  test('o rádio não volta nas músicas que acabaram de tocar', () async {
    Song sp(String id, String title, [String artist = 'Mochi']) =>
        Song.online(videoId: 'spotify:track:$id', title: title, artist: artist);
    final a = sp('a', 'Algodão'), b = sp('b', 'Bolinho'), c = sp('c', 'Cereja');
    final online = FakeOnline()
      ..relatedTo = {
        // A mesma música com outro nome, outra que já tocou e uma nova.
        'spotify:track:c': [
          sp('a2', 'Algodão - Remastered 2020'),
          sp('b2', 'Bolinho (Ao Vivo)', 'Mochi, Pipoca'),
          b,
          sp('d', 'Doce Nova'),
        ],
      };
    final remote = FakeRemote();
    final p = PlayerService(audio, online: online, random: Random(1))
      ..remote = remote;
    await p.playQueue([a, b]);
    await p.next();
    await p.playQueue([c]); // outra fila (ex.: a página de outro artista)
    await p.next();
    expect(p.current!.title, 'Doce Nova');
    expect(p.queue.map((s) => s.title), ['Cereja', 'Doce Nova']);
    expect(remote.played.where((id) => id == 'spotify:track:a'), hasLength(1));
  });

  test('as escolhas de repetir: parar no fim, seguir e lembrar', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final b = Song.online(videoId: 'spotify:track:b', title: 'B', artist: 'X');
    final online = FakeOnline()
      ..relatedTo = {
        'spotify:track:a': [b],
      };
    final remote = FakeRemote();
    final p = PlayerService(audio, online: online, prefs: prefs)
      ..remote = remote;
    expect(p.repeatChoice, RepeatChoice.radio);
    p.setRepeatChoice(RepeatChoice.stop);
    final a = Song.online(videoId: 'spotify:track:a', title: 'A', artist: 'X');
    await p.playQueue([a]);
    await p.next();
    expect(p.isPlaying, isFalse); // parou, sem rádio
    expect(online.relatedAsked, isEmpty);

    // Abrindo o app de novo, a escolha continua.
    final again = PlayerService(audio, online: online, prefs: prefs);
    expect(again.repeatChoice, RepeatChoice.stop);
    again.setRepeatChoice(RepeatChoice.all);
    expect(again.repeat, LoopMode.all);
    expect(PlayerService(audio, prefs: prefs).repeatChoice, RepeatChoice.all);
  });

  test('tocar outra enquanto o rádio procura: vale a escolhida', () async {
    final a = Song.online(videoId: 'spotify:track:a', title: 'A', artist: 'X');
    final b = Song.online(videoId: 'spotify:track:b', title: 'B', artist: 'Y');
    final radio = Song.online(
      videoId: 'spotify:track:r',
      title: 'Rádio',
      artist: 'X',
    );
    final online = FakeOnline()
      ..relatedTo = {
        'spotify:track:a': [radio],
      }
      ..relatedGate = Completer<void>();
    final remote = FakeRemote();
    final p = PlayerService(audio, online: online)..remote = remote;
    await p.playQueue([a]);
    final ending = p.next(); // fim da fila: o rádio procura (internet lenta)
    await Future<void>.delayed(Duration.zero);
    await p.playQueue([b]); // a pessoa toca outra
    online.relatedGate!.complete();
    await ending;
    expect(p.current, b);
    expect(p.queue, [b]);
    expect(remote.played, ['spotify:track:a', 'spotify:track:b']);
    expect(p.isLoading, isFalse);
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

  test('música online sem o app do Spotify: avisa', () async {
    await player.playQueue([
      Song.online(videoId: 'spotify:track:1', title: 'Um', artist: 'A'),
    ]);
    expect(player.isPlaying, isFalse);
    expect(player.isLoading, isFalse);
    expect(player.lastError.toString(), contains('só tocam no Android'));
    expect(audio.played, isEmpty);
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
