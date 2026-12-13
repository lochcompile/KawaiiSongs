import 'package:flutter/foundation.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import '../models/song.dart';

/// Músicas online. Separado em interface para que os testes não usem a internet.
abstract class OnlineMusic {
  /// Busca músicas pelo nome, artista ou clima ("lo-fi fofinho").
  Future<List<Song>> search(String query);

  /// Endereço do áudio (só o áudio, sem vídeo) para tocar agora.
  /// Os endereços do YouTube expiram em algumas horas, então pedimos um novo a cada vez.
  Future<String> audioUrl(String videoId);

  /// Músicas parecidas com esta (os "vídeos relacionados" do YouTube).
  /// É daqui que o Descobrir tira as sugestões.
  Future<List<Song>> related(String videoId);

  void dispose() {}
}

/// Busca e toca do YouTube Music sem a interface do YouTube, como fazem o
/// Blazify, o InnerTune e o NewPipe: só o áudio, sem anúncios do app oficial e sem conta.
///
/// Atenção: isso não é o uso que os Termos de Serviço do YouTube preveem, e o
/// YouTube muda o site de vez em quando. Se parar de funcionar, atualize o pacote
/// youtube_explode_dart.
class YouTubeMusicSource implements OnlineMusic {
  YouTubeMusicSource([YoutubeExplode? yt]) : _yt = yt ?? YoutubeExplode();

  final YoutubeExplode _yt;

  @override
  Future<List<Song>> search(String query) async {
    final q = query.trim();
    if (q.isEmpty) return [];
    final results = await _yt.search.search(q);
    return [
      for (final v in results)
        if (_looksLikeASong(v.duration))
          Song.online(
            videoId: v.id.value,
            title: cleanVideoTitle(v.title, v.author),
            artist: cleanArtist(v.author),
            thumbnail: v.thumbnails.highResUrl,
            duration: v.duration,
          ),
    ];
  }

  @override
  Future<List<Song>> related(String videoId) async {
    final video = await _yt.videos.get(videoId);
    final list = await _yt.videos.getRelatedVideos(video);
    return [
      for (final v in list ?? const <Video>[])
        if (_looksLikeASong(v.duration))
          Song.online(
            videoId: v.id.value,
            title: cleanVideoTitle(v.title, v.author),
            artist: cleanArtist(v.author),
            thumbnail: v.thumbnails.highResUrl,
            duration: v.duration,
          ),
    ];
  }

  /// Fora: transmissões ao vivo (sem duração), Shorts e mixes de horas.
  static bool _looksLikeASong(Duration? d) =>
      d != null &&
      d >= const Duration(seconds: 45) &&
      d <= const Duration(minutes: 15);

  @override
  Future<String> audioUrl(String videoId) async {
    // Clientes que costumam entregar áudio sem precisar resolver desafios em JavaScript.
    final manifest = await _yt.videos.streams.getManifest(
      videoId,
      ytClients: [
        YoutubeApiClient.androidVr,
        YoutubeApiClient.android,
        YoutubeApiClient.safari,
      ],
    );
    final audio = manifest.audioOnly;
    if (audio.isEmpty) {
      throw StateError('o YouTube não mandou nenhum áudio para $videoId');
    }
    // M4A (AAC) toca no Android e no Windows; o WebM/Opus não toca no Windows.
    final m4a = audio.where((s) => s.container == StreamContainer.mp4);
    final best = (m4a.isNotEmpty ? m4a : audio).withHighestBitrate();
    debugPrint(
      'KawaiiSongs: $videoId → ${best.container.name} ${best.bitrate}',
    );
    return best.url.toString();
  }

  @override
  void dispose() => _yt.close();
}
