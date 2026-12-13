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
}
