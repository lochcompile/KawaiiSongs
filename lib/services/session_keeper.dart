import 'dart:async';

import 'package:just_audio/just_audio.dart' as ja;

import 'app_log.dart';
import 'player_service.dart';

/// Um som que não se ouve, tocado pelo próprio KawaiiSongs.
abstract class SilentAudio {
  Future<void> start();
  Future<void> stop();
}

/// O Android escolhe a notificação de música principal (a da tela de
/// bloqueio, a "ao vivo", e quem recebe os botões do fone) pelo app que
/// começou a tocar som por último. Quando a música vem do Spotify, quem toca
/// é o app dele, e a notificação dele ganha.
///
/// Então, enquanto o Spotify toca para o KawaiiSongs, o KawaiiSongs toca um
/// silêncio junto, começando logo depois de cada música. Ele não pede o foco
/// de áudio, então o Spotify continua tocando normalmente.
class SessionKeeper {
  SessionKeeper(this._silence, {this.delay = const Duration(seconds: 2)});

  final SilentAudio _silence;

  /// Espera o Spotify começar a música antes do silêncio (quem começa por
  /// último ganha).
  final Duration delay;

  PlayerService? _player;
  Timer? _timer;
  bool _on = false;
  Object? _song;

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
    final want = p.isPlaying && !p.isLoading && p.playingVia != null;
    if (!want) {
      _timer?.cancel();
      _timer = null;
      if (_on) {
        _on = false;
        _silence.stop().ignore();
      }
      return;
    }
    final key = song?.path;
    if (_on && key == _song) return;
    if (_timer != null && key == _song) return;
    _song = key;
    _timer?.cancel();
    _timer = Timer(delay, () async {
      _timer = null;
      try {
        if (_on) await _silence.stop();
        await _silence.start();
        if (!_on) {
          appLog.add(
            'Notificação',
            'o app toca um silêncio junto com o Spotify, para a notificação '
                'do KawaiiSongs ser a principal',
          );
        }
        _on = true;
      } catch (e) {
        appLog.add('Notificação', 'não deu para firmar a notificação: $e');
      }
    });
  }

  void dispose() {
    _timer?.cancel();
    _player?.removeListener(_sync);
    if (_on) _silence.stop().ignore();
  }
}

/// O silêncio de verdade, com o just_audio, sem pedir o foco de áudio.
class JustAudioSilence implements SilentAudio {
  ja.AudioPlayer? _p;

  @override
  Future<void> start() async {
    final p = _p ??= ja.AudioPlayer(
      handleInterruptions: false,
      handleAudioSessionActivation: false,
    );
    if (p.audioSource == null) {
      await p.setAsset('assets/audio/silence.wav');
      await p.setLoopMode(ja.LoopMode.one);
    }
    await p.seek(Duration.zero);
    unawaited(p.play());
  }

  @override
  Future<void> stop() async => _p?.pause();
}
