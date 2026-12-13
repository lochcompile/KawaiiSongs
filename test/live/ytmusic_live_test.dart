// Conversa com o YouTube Music de verdade. Só roda quando pedido:
//   KAWAII_LIVE=1 flutter test test/live
// (no GitHub Actions roda sozinho, sem travar o build se o YouTube mudar).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kawaii_songs/services/ytmusic.dart';

void main() {
  final enabled = Platform.environment.containsKey('KAWAII_LIVE');
  final api = YtMusicApi();
  tearDownAll(api.close);

  void show(String label, Object what) =>
      // ignore: avoid_print
      print('[ao vivo] $label: $what');

  // Alguns lugares (servidores na nuvem, como o do GitHub) recebem um YouTube
  // Music sem nenhuma música licenciada: só clipes comuns, podcasts e perfis.
  // Aí não dá para conferir músicas e álbuns; avisamos e conferimos o resto.
  Future<bool> licensed() async {
    final songs = await api.searchSongs('Taylor Swift');
    if (songs.isNotEmpty) return true;
    show(
      'aviso',
      'este lugar não recebe músicas licenciadas do YouTube Music; '
          'músicas, álbuns e versões não podem ser conferidos aqui',
    );
    return false;
  }

  test('a busca "Tudo" sempre mostra alguma coisa', () async {
    final all = await api.search('Taylor Swift');
    show(
      'prateleiras',
      all.sections.map(
        (s) =>
            '${s.title.isEmpty ? s.items.first.kind.name : s.title}'
            '(${s.items.length})',
      ),
    );
    expect(all.items, isNotEmpty);
    final videos = await api.search('Taylor Swift', filter: MusicFilter.videos);
    show('clipes', videos.items.take(3).map((i) => i.title));
    expect(videos.items.where((i) => i.kind == MusicKind.video), isNotEmpty);
  }, skip: !enabled);

  test('busca músicas de verdade', () async {
    if (!await licensed()) return;
    final songs = await api.searchSongs('Taylor Swift');
    show('músicas', songs.take(5).map((s) => '${s.title} – ${s.artist}'));
    expect(songs.length, greaterThan(5));
    expect(songs.where((s) => s.artist.contains('Taylor')), isNotEmpty);
    expect(songs.every((s) => s.videoId != null), isTrue);
    expect(songs.where((s) => s.duration != null), isNotEmpty);
  }, skip: !enabled);

  test('busca sem filtro, álbum, artista e rádio', () async {
    if (!await licensed()) return;
    final all = await api.search('Taylor Swift');
    show('melhor', '${all.top?.kind} ${all.top?.title}');
    show(
      'prateleiras',
      all.sections.map((s) => '${s.title}(${s.items.length})'),
    );
    expect(all.items, isNotEmpty);

    final albums = await api.search('Taylor Swift', filter: MusicFilter.albums);
    final album = albums.items.firstWhere((i) => i.kind == MusicKind.album);
    show('álbum', '${album.title} ${album.browseId}');
    final page = await api.browse(album.browseId!);
    show('faixas', page.songs.take(5).map((s) => '${s.title} – ${s.artist}'));
    expect(page.title, isNotEmpty);
    expect(page.songs, isNotEmpty);

    final artists = await api.search(
      'Taylor Swift',
      filter: MusicFilter.artists,
    );
    final artist = artists.items.firstWhere((i) => i.kind == MusicKind.artist);
    final ap = await api.browse(artist.browseId!);
    show(
      'artista',
      '${ap.title}: ${ap.songs.length} músicas, '
          '${ap.sections.map((s) => '${s.title}(${s.items.length})')}',
    );
    expect(ap.songs, isNotEmpty);

    final radio = await api.radio(page.songs.first.videoId!);
    show('rádio', radio.take(5).map((s) => '${s.title} – ${s.artist}'));
    expect(radio, isNotEmpty);

    // Um clipe famoso deve ter a versão em áudio ao lado.
    final videos = await api.search(
      'Taylor Swift Anti-Hero',
      filter: MusicFilter.videos,
    );
    final clip = videos.items.firstWhere((i) => i.kind == MusicKind.video);
    final v = await api.versions(clip.song!.videoId!);
    show(
      'versões',
      'clipe ${v?.video?.videoId} ${v?.video?.title} / '
          'áudio ${v?.audio?.videoId} ${v?.audio?.title}',
    );
    expect(v, isNotNull);
  }, skip: !enabled);
}
