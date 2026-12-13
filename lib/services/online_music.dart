import 'package:flutter/foundation.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import '../models/song.dart';
import 'ytmusic.dart';

import 'discover_service.dart' show artistKey, titleKey;

export 'ytmusic.dart'
    show
        MusicFilter,
        MusicItem,
        MusicKind,
        MusicPage,
        MusicSearch,
        MusicSection,
        SongVersions;

/// Músicas online. Separado em interface para que os testes não usem a internet.
abstract class OnlineMusic {
  /// Busca músicas pelo nome, artista ou clima ("lo-fi fofinho").
  Future<List<Song>> search(String query);

  /// A busca do YouTube Music de verdade: músicas, álbuns, artistas,
  /// playlists e clipes, separados em prateleiras.
  Future<MusicSearch> searchMusic(String query, {MusicFilter? filter});

  /// Abre um álbum, artista ou playlist.
  /// [playlistId]: a playlist das faixas, se o álbum vier vazio.
  Future<MusicPage> browse(String browseId, {String? playlistId});

  /// A versão em áudio e a do clipe desta música (null se não souber).
  Future<SongVersions?> versions(Song song);

  /// Idioma dos títulos que vêm do YouTube Music ("Álbuns", "Albums"...).
  set language(String code) {}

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
  YouTubeMusicSource([YoutubeExplode? yt, YtMusicApi? music])
    : _yt = yt ?? YoutubeExplode(),
      _music = music ?? YtMusicApi();

  final YoutubeExplode _yt;
  final YtMusicApi _music;

  @override
  set language(String code) => _music.hl = code;

  @override
  Future<MusicSearch> searchMusic(String query, {MusicFilter? filter}) =>
      _music.search(query, filter: filter);

  @override
  Future<MusicPage> browse(String browseId, {String? playlistId}) =>
      _music.browse(browseId, playlistId: playlistId);

  /// O YouTube Music já diz o par (áudio ↔ clipe) de quase toda música.
  /// Quando não diz, procuramos o outro pelo nome e pelo artista.
  @override
  Future<SongVersions?> versions(Song song) async {
    final id = song.videoId;
    if (id == null) return null;
    final v = await _music.versions(id);
    if (v == null || v.hasBoth) return v;
    final have = v.audio ?? v.video!;
    final wantVideo = v.video == null;
    try {
      final found = await _music.search(
        '${have.title} ${have.artist}',
        filter: wantVideo ? MusicFilter.videos : MusicFilter.songs,
      );
      final key = '${artistKey(have.artist)}|${titleKey(have.title)}';
      for (final it in found.items.take(6)) {
        final s = it.song;
        if (s == null || s.videoId == id) continue;
        if ('${artistKey(s.artist)}|${titleKey(s.title)}' == key) {
          return wantVideo
              ? SongVersions(audio: have, video: s)
              : SongVersions(audio: s, video: have);
        }
      }
    } catch (e) {
      debugPrint('KawaiiSongs: não achei a outra versão ($e)');
    }
    return v;
  }

  /// Músicas do YouTube Music (as faixas de áudio oficiais). Se o YouTube
  /// Music falhar, cai na busca de vídeos do YouTube.
  @override
  Future<List<Song>> search(String query) async {
    final q = query.trim();
    if (q.isEmpty) return [];
    try {
      final songs = await _music.searchSongs(q);
      if (songs.isNotEmpty) return songs;
      // Sem músicas (acontece em alguns lugares): os clipes do YouTube Music.
      final clips = [
        for (final i in (await _music.search(
          q,
          filter: MusicFilter.videos,
        )).items)
          if (i.kind == MusicKind.video && i.song != null) i.song!,
      ];
      if (clips.isNotEmpty) return clips;
    } catch (e) {
      debugPrint('KawaiiSongs: busca do YouTube Music falhou ($e)');
    }
    return _searchVideos(q);
  }

  Future<List<Song>> _searchVideos(String q) async {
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

  /// O rádio do YouTube Music para esta música; se falhar, os vídeos
  /// relacionados do YouTube.
  @override
  Future<List<Song>> related(String videoId) async {
    try {
      final songs = await _music.radio(videoId);
      if (songs.isNotEmpty) return songs;
    } catch (e) {
      debugPrint('KawaiiSongs: rádio do YouTube Music falhou ($e)');
    }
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
  void dispose() {
    _yt.close();
    _music.close();
  }
}
