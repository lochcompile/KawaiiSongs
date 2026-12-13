import 'dart:async';

import 'package:audio_service/audio_service.dart';

import '../models/song.dart';
import 'player_service.dart';

/// Ponte entre o player e o Android: notificação com capinha e botões,
/// controles na tela de bloqueio, botões do fone/Bluetooth e, o mais
/// importante, um "serviço em primeiro plano" que deixa a música tocando
/// com a tela apagada e o app fechado.
class KawaiiMediaHandler extends BaseAudioHandler with SeekHandler {
  PlayerService? _player;

  // Última coisa mandada para o sistema, para só avisar quando muda.
  Song? _song;
  bool? _playing;
  bool? _loading;
  Duration? _duration;
  Duration _lastPos = Duration.zero;
  DateTime _lastAt = DateTime.now();

  void attach(PlayerService player) {
    _player?.removeListener(_sync);
    _player = player;
    player.addListener(_sync);
    _sync();
  }

  void _sync() {
    final p = _player;
    if (p == null) return;
    final song = p.current;
    if (song != _song || p.duration != _duration) {
      _song = song;
      _duration = p.duration;
      mediaItem.add(song == null ? null : _itemFor(song, p.duration));
    }

    // A posição o sistema anda sozinho; só avisamos quando ela pula (seek)
    // ou quando play/pause/carregando mudam.
    final now = DateTime.now();
    final expected = (_playing ?? false)
        ? _lastPos + now.difference(_lastAt)
        : _lastPos;
    final jumped = (p.position - expected).abs() > const Duration(seconds: 2);
    if (p.isPlaying != _playing || p.isLoading != _loading || jumped) {
      _playing = p.isPlaying;
      _loading = p.isLoading;
      _lastPos = p.position;
      _lastAt = now;
      playbackState.add(_stateFor(p));
    }
  }

  static MediaItem _itemFor(Song s, Duration d) => MediaItem(
    id: s.isOnline ? 'yt:${s.videoId}' : s.path,
    title: s.title,
    artist: s.artist == Song.unknownArtist ? null : s.artist,
    album: 'KawaiiSongs',
    duration: d > Duration.zero ? d : s.duration,
    artUri: s.thumbnail == null ? null : Uri.tryParse(s.thumbnail!),
  );

  static PlaybackState _stateFor(PlayerService p) => PlaybackState(
    controls: [
      MediaControl.skipToPrevious,
      p.isPlaying ? MediaControl.pause : MediaControl.play,
      MediaControl.skipToNext,
    ],
    systemActions: const {
      MediaAction.seek,
      MediaAction.seekForward,
      MediaAction.seekBackward,
    },
    androidCompactActionIndices: const [0, 1, 2],
    processingState: p.current == null
        ? AudioProcessingState.idle
        : p.isLoading
        ? AudioProcessingState.loading
        : AudioProcessingState.ready,
    playing: p.isPlaying,
    updatePosition: p.position,
    speed: 1,
  );

  @override
  Future<void> play() async {
    final p = _player;
    if (p != null && !p.isPlaying) await p.togglePlay();
  }

  @override
  Future<void> pause() async {
    final p = _player;
    if (p != null && p.isPlaying) await p.togglePlay();
  }

  @override
  Future<void> stop() => pause();

  @override
  Future<void> skipToNext() async => _player?.next();

  @override
  Future<void> skipToPrevious() async => _player?.previous();

  @override
  Future<void> seek(Duration position) async => _player?.seek(position);
}

/// Liga a notificação/tela de bloqueio. Se o sistema recusar, o app segue
/// funcionando (só sem os controles fora do app).
Future<KawaiiMediaHandler?> startMediaHandler() async {
  try {
    return await AudioService.init(
      builder: KawaiiMediaHandler.new,
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'app.kawaiisongs.audio',
        androidNotificationChannelName: 'Música tocando',
        androidNotificationChannelDescription:
            'Controles da música na notificação e na tela de bloqueio',
        androidNotificationIcon: 'drawable/ic_stat_kawaii',
        // Fica em primeiro plano também pausado: no Android 12+ voltar a
        // tocar pela tela de bloqueio depois de sair do primeiro plano
        // fecha o app (ForegroundServiceStartNotAllowedException).
        androidNotificationOngoing: false,
        androidStopForegroundOnPause: false,
      ),
    );
  } catch (e) {
    // ignore: avoid_print
    print('KawaiiSongs: sem controles de mídia: $e');
    return null;
  }
}
