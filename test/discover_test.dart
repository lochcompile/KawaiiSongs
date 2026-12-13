import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kawaii_songs/models/song.dart';
import 'package:kawaii_songs/services/discover_service.dart';
import 'package:kawaii_songs/services/history_service.dart';
import 'package:kawaii_songs/services/library_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

Song yt(String id, String title, String artist) =>
    Song.online(videoId: id, title: title, artist: artist);

void main() {
  late SharedPreferences prefs;
  late HistoryService history;
  late LibraryService library;
  var now = DateTime(2026, 12, 1, 12);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    now = DateTime(2026, 12, 1, 12);
    history = HistoryService(prefs, clock: () => now);
    library = LibraryService(prefs);
  });

  void listen(Song s, {int times = 1, bool finish = true}) {
    for (var i = 0; i < times; i++) {
      history.recordStart(s);
      history.recordEnd(
        s,
        finish ? const Duration(minutes: 3) : const Duration(seconds: 5),
        const Duration(minutes: 3),
      );
    }
  }

  group('chaves', () {
    test('artista e título limpos para comparar', () {
      expect(artistKey('Banda Fofa - Topic'), artistKey('banda fofa'));
      expect(titleKey('Fofura (Official Video)'), titleKey('fofura'));
      expect(
        songKey(yt('a', 'Fofura (Lyrics)', 'Banda')),
        songKey(yt('b', 'Fofura', 'BANDA')),
      );
    });
  });

  group('gosto', () {
    test('repetir e curtir pesam mais; pular tira', () {
      final loved = yt('a', 'Amor', 'Cantora');
      final meh = yt('b', 'Meh', 'Outro');
      final liked = yt('c', 'Curtida', 'Cantora');
      listen(loved, times: 4);
      listen(meh, times: 3, finish: false);
      library.toggleLike(liked);

      final p = TasteProfile.build(history: history, library: library);
      expect(p.songWeights[loved.id]!, greaterThan(0));
      expect(p.songWeights[meh.id]!, lessThan(p.songWeights[loved.id]!));
      expect(p.topSongs.first.$1, anyOf(loved, liked));
      expect(p.topArtists.first.$1, artistKey('Cantora'));
      expect(p.knownIds, containsAll([loved.id, meh.id, liked.id]));
    });

    test('o que ouviu há muito tempo vale menos', () {
      final old = yt('a', 'Antiga', 'A');
      final fresh = yt('b', 'Nova', 'B');
      listen(old, times: 2);
      now = now.add(const Duration(days: 120));
      listen(fresh, times: 2);
      final p = TasteProfile.build(history: history, library: library);
      expect(p.songWeights[fresh.id]!, greaterThan(p.songWeights[old.id]!));
    });

    test('buscas viram palavras do gosto (sem palavrinhas soltas)', () {
      history.recordSearch('lofi para estudar');
      history.recordSearch('lofi chuva');
      final p = TasteProfile.build(history: history, library: library);
      expect(p.topTerms.first, 'lofi');
      expect(p.topTerms, isNot(contains('para')));
      expect(p.queries.keys, containsAll(['lofi para estudar', 'lofi chuva']));
      expect(p.isEmpty, isFalse);
    });

    test('"não curti" deixa o artista negativo', () {
      final s = yt('a', 'X', 'Chata');
      history.dismiss(s, artistKey('Chata'));
      history.dismiss(s, artistKey('Chata'));
      final p = TasteProfile.build(history: history, library: library);
      expect(p.artistAffinity(artistKey('Chata')), lessThan(0));
    });
  });

  group('algoritmo', () {
    test('não sugere o que já conhece nem o dispensado; explica o porquê', () {
      final seedSong = yt('s1', 'Semente', 'Cantora');
      listen(seedSong, times: 3);
      final known = yt('k', 'Semente (Lyric Video)', 'Cantora - Topic');
      final dismissed = yt('d', 'Dispensada', 'Z');
      history.dismiss(dismissed, 'nada');
      final good = yt('g', 'Boa', 'Nova Artista');
      final react = yt('r', 'Reagindo a Semente', 'Canal');

      final p = TasteProfile.build(history: history, library: library);
      final r = Recommender(p, history: history, random: Random(1));
      final seeds = r.pickSeeds();
      final songSeed = seeds.firstWhere((s) => s.kind == SeedKind.song);
      expect(songSeed.id, 's1');
      songSeed.results = [seedSong, known, dismissed, react, good];

      final mix = r.rank(seeds);
      expect(mix.map((e) => e.song), [good]);
      expect(mix.single.reason.toString(), 'Porque você ouviu "Semente"');
    });

    test('quem aparece em várias sementes sobe e varia os artistas', () {
      final a = yt('a', 'A', 'Um');
      final b = yt('b', 'B', 'Dois');
      listen(a, times: 3);
      listen(b, times: 3);
      final p = TasteProfile.build(history: history, library: library);
      final r = Recommender(p, history: history, random: Random(2));
      final seeds = r.pickSeeds().where((s) => s.kind == SeedKind.song);
      expect(seeds.length, 2);

      final both = yt('x', 'Nas duas', 'Ambas');
      final [s1, s2] = seeds.toList();
      s1.results = [
        for (var i = 0; i < 5; i++) yt('m$i', 'Mesma $i', 'Mesmo'),
        both,
      ];
      s2.results = [
        for (var i = 0; i < 5; i++) yt('n$i', 'Outra $i', 'Outro $i'),
        both,
      ];
      final mix = r.rank([s1, s2]);
      expect(mix.first.song, both);
      // No máximo 2 do mesmo artista.
      expect(mix.where((e) => e.song.artist == 'Mesmo').length, 2);
    });

    test('mostrar muitas vezes faz a sugestão ir rodando', () {
      final a = yt('a', 'A', 'Um');
      listen(a, times: 3);
      final x = yt('x', 'X', 'Dois');
      final y = yt('y', 'Y', 'Tres');
      history.markShown([x, x, x, x, x]);
      final p = TasteProfile.build(history: history, library: library);
      final r = Recommender(p, history: history, random: Random(1));
      final seeds = r.pickSeeds();
      seeds.firstWhere((s) => s.kind == SeedKind.song).results = [x, y];
      expect(r.rank(seeds).first.song, y);
    });
  });

  group('DiscoverService', () {
    late FakeOnline online;
    DiscoverService make() => DiscoverService(
      prefs,
      history: history,
      library: library,
      online: online,
      random: Random(3),
    );

    setUp(() => online = FakeOnline());

    test('sem histórico não busca nada', () async {
      final d = make();
      await d.refresh();
      expect(d.result, isNull);
      expect(online.relatedAsked, isEmpty);
      expect(online.searches, isEmpty);
    });

    test(
      'busca parecidas, monta prateleiras, guarda e atualiza sozinho',
      () async {
        final seed = yt('s1', 'Semente', 'Cantora');
        listen(seed, times: 3);
        online.relatedTo['s1'] = [
          for (var i = 0; i < 8; i++) yt('r$i', 'Parecida $i', 'Artista $i'),
        ];
        final d = make();
        expect(d.needsRefresh, isTrue);
        await d.maybeRefresh();

        expect(online.relatedAsked, ['s1']);
        // No máximo 6 vindas da mesma semente (para variar).
        expect(d.result!.mix.length, 6);
        expect(d.needsRefresh, isFalse);

        // Guarda no aparelho.
        final again = make();
        expect(again.result!.mix.length, 6);
        expect(again.result!.mix.first.reason, d.result!.mix.first.reason);

        // "Não curti" tira na hora.
        final out = d.result!.mix.first.song;
        d.dismiss(out);
        expect(d.result!.mix.map((e) => e.song), isNot(contains(out)));
        expect(history.dismissed, contains(out.id));

        // Depois de um tempo, pede de novo.
        now = now.add(const Duration(hours: 7));
        expect(d.needsRefresh, isTrue);
      },
    );

    test('sem internet mostra o erro e deixa tentar de novo', () async {
      listen(yt('s1', 'Semente', 'Cantora'), times: 2);
      online.fail = true;
      final d = make();
      await d.refresh();
      expect(d.state, DiscoverState.error);
      expect(d.error, isNotNull);

      online
        ..fail = false
        ..relatedTo['s1'] = [yt('r', 'Parecida', 'Nova')];
      await d.refresh();
      expect(d.state, DiscoverState.ready);
      expect(d.result!.mix.single.song.title, 'Parecida');
    });
  });
}
