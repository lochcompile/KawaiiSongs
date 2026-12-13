import 'package:flutter_test/flutter_test.dart';
import 'package:kawaii_songs/models/lyrics.dart';
import 'package:kawaii_songs/models/song.dart';
import 'package:kawaii_songs/services/lyrics_search.dart';
import 'package:kawaii_songs/services/lyrics_service.dart';

import 'fakes.dart';

Song yt(String id, String title, String artist) =>
    Song.online(videoId: id, title: title, artist: artist);

/// Uma letra diferente para cada música.
class _ByTitle implements LyricsSource {
  _ByTitle(this.texts);
  final Map<String, String> texts;
  @override
  Future<Lyrics?> find(Song song, {Duration? duration}) async {
    final t = texts[song.title];
    return t == null ? null : Lyrics.plain(t, source: 'teste');
  }
}

void main() {
  group('comparar letra', () {
    test('ignora acento, maiúscula e pontuação', () {
      expect(normalizeLyric('Coração, VOCÊ!'), 'coracao voce');
      expect(lyricMatch('coracao amor', 'Meu coração é de você'), 0.5);
      expect(lyricMatch('meu coração', 'Meu Coração é de você'), 1);
      expect(lyricMatch('nada a ver', 'Meu coração'), lessThan(0.5));
    });

    test('japonês compara por pedacinhos', () {
      expect(lyricMatch('きみのこえ', 'きみのこえがきこえる'), 1);
      expect(lyricMatch('きみのうた', 'きみのこえがきこえる'), greaterThan(0));
      expect(lyricMatch('ぜんぜんちがう', 'きみのこえがきこえる'), lessThan(0.3));
    });

    test('acha a linha (ou duas seguidas) que mais bate', () {
      final lines = ['Era uma vez', 'um gatinho fofo', 'que dormia no sol'];
      expect(bestLyricLine('gatinho fofo', lines)!.$1, 'um gatinho fofo');
      expect(
        bestLyricLine('gatinho fofo que dormia', lines)!.$1,
        'um gatinho fofo / que dormia no sol',
      );
      expect(bestLyricLine('x', []), isNull);
    });
  });

  test('busca pela letra: conferidas primeiro, com a linha', () async {
    final wrong = yt('w', 'Errada', 'A');
    final right = yt('r', 'Certa', 'B');
    final noLyrics = yt('n', 'Sem letra', 'C');
    final online = FakeOnline(results: [wrong, noLyrics, right, right]);
    final lyrics = LyricsService([
      _ByTitle({
        'Errada': 'Outra coisa\nnada parecido',
        'Certa': 'La la la\nO gatinho dormia no sol\nfim',
      }),
    ]);

    final hits = await searchByLyrics(
      'gatinho dormia no sol',
      online: online,
      lyrics: lyrics,
    );
    expect(online.searches, ['gatinho dormia no sol lyrics']);
    expect(hits.length, 3, reason: 'repetida aparece uma vez só');
    expect(hits.first.song, right);
    expect(hits.first.verified, isTrue);
    expect(hits.first.line, 'O gatinho dormia no sol');
    expect(hits.skip(1).every((h) => !h.verified), isTrue);
  });

  test('busca vazia não pergunta nada', () async {
    final online = FakeOnline();
    expect(
      await searchByLyrics('  ', online: online, lyrics: LyricsService([])),
      isEmpty,
    );
    expect(online.searches, isEmpty);
  });
}
