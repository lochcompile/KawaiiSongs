import '../models/music.dart';
import '../models/song.dart';

export '../models/music.dart';

/// De onde vêm as músicas online (o catálogo do Spotify). Separado para os
/// testes usarem um falso.
abstract class OnlineMusic {
  /// Só músicas (para a busca pela letra e o Descobrir).
  Future<List<Song>> search(String query);

  /// A busca completa: melhor resultado e prateleiras (músicas, artistas,
  /// álbuns, playlists).
  Future<MusicSearch> searchMusic(String query, {MusicFilter? filter});

  /// Abre um álbum, artista ou playlist pelo endereço.
  Future<MusicPage> browse(String browseId);

  /// Músicas parecidas com esta (para o Descobrir).
  Future<List<Song>> related(String songId);

  /// O endereço da página do artista com esse nome (null se não achar).
  Future<String?> findArtist(String name);

  void dispose() {}
}
