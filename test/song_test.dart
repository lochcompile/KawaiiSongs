import 'package:flutter_test/flutter_test.dart';
import 'package:kawaii_songs/models/song.dart';

void main() {
  test('separa artista e título pelo nome do arquivo', () {
    final s = Song.fromPath('/musicas/Coelhinha Mochi - Chá das Cinco.mp3');
    expect(s.artist, 'Coelhinha Mochi');
    expect(s.title, 'Chá das Cinco');
  });

  test('sem traço, o artista fica desconhecido', () {
    final s = Song.fromPath(r'C:\Music\nuvem_de_algodao.flac');
    expect(s.title, 'nuvem de algodao');
    expect(s.artist, 'Artista desconhecido');
  });

  test('títulos com traço continuam inteiros', () {
    final s = Song.fromPath('/a/Banda - Música - Ao Vivo.ogg');
    expect(s.artist, 'Banda');
    expect(s.title, 'Música - Ao Vivo');
  });

  test('capinha é sempre a mesma para o mesmo arquivo', () {
    final a = Song.fromPath('/x/y.mp3');
    final b = Song.fromPath('/x/y.mp3');
    expect(a.coverColorIndex, b.coverColorIndex);
    expect(a.motif, b.motif);
  });

  test('json ida e volta', () {
    final s = Song.fromPath('/x/A - B.mp3');
    expect(Song.fromJson(s.toJson()).title, 'B');
  });

  test('reconhece extensões de áudio', () {
    expect(isAudioFile('a.MP3'), isTrue);
    expect(isAudioFile('a.opus'), isTrue);
    expect(isAudioFile('capa.jpg'), isFalse);
  });

  test('limpa títulos de vídeos de música', () {
    expect(
      cleanVideoTitle(
        'Mochi Band - Chuva de Pétalas (Official Music Video)',
        'Mochi Band',
      ),
      'Chuva de Pétalas',
    );
    expect(cleanVideoTitle('Sonho Bom [MV] | 4K', 'Lua'), 'Sonho Bom');
    expect(cleanArtist('Mochi Band - Topic'), 'Mochi Band');
    expect(cleanArtist('LuaVEVO'), 'Lua');
  });

  test('música online guarda id, capa e duração', () {
    final s = Song.online(
      videoId: 'x1',
      title: 'T',
      artist: 'A',
      thumbnail: 'https://i/x.jpg',
      duration: const Duration(seconds: 90),
    );
    expect(s.isOnline, isTrue);
    expect(s.videoId, 'x1');
    final back = Song.fromJson(s.toJson());
    expect(back.thumbnail, 'https://i/x.jpg');
    expect(back.duration, const Duration(seconds: 90));
    expect(Song.fromPath('/m/a.mp3').isOnline, isFalse);
  });
}
