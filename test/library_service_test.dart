import 'package:flutter_test/flutter_test.dart';
import 'package:kawaii_songs/models/song.dart';
import 'package:kawaii_songs/services/library_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('adiciona só arquivos de áudio novos e guarda tudo', () async {
    final prefs = await SharedPreferences.getInstance();
    final lib = LibraryService(prefs);
    expect(
      lib.addPaths(['/m/B - Dois.mp3', '/m/A - Um.flac', '/m/capa.jpg']),
      2,
    );
    expect(lib.addPaths(['/m/A - Um.flac']), 0);
    expect(lib.songs.map((s) => s.title), ['Dois', 'Um']);

    final again = LibraryService(prefs);
    expect(again.songs.length, 2);
  });

  test('curtidas, recentes e playlists sobrevivem a reabrir o app', () async {
    final prefs = await SharedPreferences.getInstance();
    final lib = LibraryService(prefs);
    lib.addPaths(['/m/A - Um.mp3', '/m/B - Dois.mp3']);
    final um = lib.songs.firstWhere((s) => s.title == 'Um');
    final dois = lib.songs.firstWhere((s) => s.title == 'Dois');
    lib.toggleLike(um);
    lib.markPlayed(um);
    lib.markPlayed(dois);
    expect(lib.createPlaylist('Sonecas'), isTrue);
    expect(lib.createPlaylist('Sonecas'), isFalse);
    expect(lib.createPlaylist('   '), isFalse);
    lib.addToPlaylist('Sonecas', dois);
    lib.addToPlaylist('Sonecas', dois);

    final again = LibraryService(prefs);
    expect(again.likedSongs.map((s) => s.title), ['Um']);
    expect(again.recentSongs.map((s) => s.title), ['Dois', 'Um']);
    expect(again.playlist('Sonecas').map((s) => s.title), ['Dois']);
  });

  test('tirar música limpa curtidas, recentes e playlists', () async {
    final prefs = await SharedPreferences.getInstance();
    final lib = LibraryService(prefs);
    lib.addPaths(['/m/A - Um.mp3']);
    final um = lib.songs.single;
    lib.toggleLike(um);
    lib.markPlayed(um);
    lib.createPlaylist('P');
    lib.addToPlaylist('P', um);
    lib.removeSong(um);
    expect(lib.isEmpty, isTrue);
    expect(lib.likedSongs, isEmpty);
    expect(lib.recentSongs, isEmpty);
    expect(lib.playlist('P'), isEmpty);
  });

  test('busca por título ou artista, sem diferenciar maiúsculas', () async {
    final prefs = await SharedPreferences.getInstance();
    final lib = LibraryService(prefs);
    lib.addPaths(['/m/Pipoca Lunar - Nuvem.mp3', '/m/Mochi - Chá.mp3']);
    expect(lib.search('pipoca').single.title, 'Nuvem');
    expect(lib.search('CHÁ').single.artist, 'Mochi');
    expect(lib.search('  '), isEmpty);
  });

  test('dados estragados não derrubam o app', () async {
    SharedPreferences.setMockInitialValues({
      'library.songs': 'isso não é json',
    });
    final prefs = await SharedPreferences.getInstance();
    expect(LibraryService(prefs).isEmpty, isTrue);
  });

  test('músicas online curtidas e em playlists ficam guardadas', () async {
    final prefs = await SharedPreferences.getInstance();
    final lib = LibraryService(prefs);
    final s = Song.online(videoId: 'yt1', title: 'Online', artist: 'Nuvem');
    lib.toggleLike(s);
    lib.createPlaylist('Mix');
    lib.addToPlaylist('Mix', s);
    expect(
      lib.isEmpty,
      isTrue,
      reason: 'a lista de arquivos do aparelho continua vazia',
    );

    final again = LibraryService(prefs);
    expect(again.likedSongs.single.title, 'Online');
    expect(again.playlist('Mix').single.videoId, 'yt1');
  });

  test('playlists: renomear, mudar a ordem e desfazer', () async {
    final prefs = await SharedPreferences.getInstance();
    final lib = LibraryService(prefs);
    lib.addPaths(['/m/A - Um.mp3', '/m/B - Dois.mp3', '/m/C - Tres.mp3']);
    Song t(String title) => lib.songs.firstWhere((s) => s.title == title);
    lib
      ..createPlaylist('A')
      ..createPlaylist('B')
      ..createPlaylist('C');
    expect(lib.addToPlaylist('B', t('Um')), isTrue);
    expect(lib.addToPlaylist('B', t('Um')), isFalse);
    lib
      ..addToPlaylist('B', t('Dois'))
      ..addToPlaylist('B', t('Tres'));
    expect(lib.inPlaylist('B', t('Dois')), isTrue);
    expect(lib.inPlaylist('A', t('Dois')), isFalse);

    // Renomear fica no mesmo lugar; nome repetido ou vazio não vale.
    expect(lib.renamePlaylist('B', 'C'), isFalse);
    expect(lib.renamePlaylist('B', '  '), isFalse);
    expect(lib.renamePlaylist('B', ' Bê '), isTrue);
    expect(lib.playlistNames, ['A', 'Bê', 'C']);

    lib.reorderPlaylist('Bê', [t('Tres'), t('Um'), t('Dois')]);
    lib.removeFromPlaylist('Bê', t('Um'));
    lib.insertIntoPlaylist('Bê', 1, t('Um'));

    final again = LibraryService(prefs);
    expect(again.playlistNames, ['A', 'Bê', 'C']);
    expect(again.playlist('Bê').map((s) => s.title), ['Tres', 'Um', 'Dois']);
  });
}
