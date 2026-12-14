import 'dart:async';

import 'package:flutter/foundation.dart' show protected;

import '../l10n/l10n.dart';
import '../models/song.dart';

/// O que o outro app (Spotify) está tocando agora.
class RemoteState {
  const RemoteState({
    required this.key,
    required this.playing,
    required this.position,
    required this.duration,
    this.repeating = false,
  });

  /// Identifica a faixa lá dentro (o endereço do Spotify, ou nome + artista).
  final String? key;
  final bool playing;
  final Duration position;
  final Duration duration;

  /// O "repetir" do próprio app está ligado (aí ele recomeçaria a mesma
  /// música em vez de deixar o KawaiiSongs seguir a fila).
  final bool repeating;
}

/// O andamento da NOSSA música no outro app.
class RemotePlayback {
  const RemotePlayback({
    required this.playing,
    required this.position,
    required this.duration,
    this.ended = false,
  });
  final bool playing;
  final Duration position;
  final Duration duration;

  /// A música acabou (ou o outro app passou para outra): hora da próxima.
  final bool ended;
}

/// O outro app não tocou. [message] é para a pessoa; [detail], o motivo técnico.
class RemoteUnavailable implements Exception {
  RemoteUnavailable(this.message, [this.detail]);
  final Msg message;
  final String? detail;
  @override
  String toString() => '${message.toString()} ${detail ?? ''}'.trim();
}

/// Um app oficial que toca as músicas online por nós (com a conta Premium da
/// pessoa, sem anúncios). A fila, o aleatório, o repetir, a letra e o
/// histórico continuam no KawaiiSongs: ele só manda tocar e acompanha.
abstract class RemotePlayer {
  /// "Spotify".
  String get name;

  /// Começa [song] no outro app. Lança [RemoteUnavailable] se não der.
  Future<void> play(Song song);
  Future<void> pause();
  Future<void> resume();
  Future<void> seek(Duration to);

  /// Como vai a música que mandamos tocar (e quando ela acaba).
  Stream<RemotePlayback> get playback;

  void dispose();
}

/// A parte comum: olha o que o outro app conta ([states]) e descobre se ainda
/// é a nossa música, até onde foi e quando ela acabou.
abstract class TrackingRemote implements RemotePlayer {
  TrackingRemote({
    DateTime Function()? clock,
    this.tickEvery = const Duration(milliseconds: 250),
  }) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  /// A hora agora (o relógio dos testes, quando há).
  @protected
  DateTime now() => _clock();

  /// O Spotify só conta a posição quando algo muda (pausa, pulo...). Entre
  /// uma notícia e outra, contamos o tempo nós mesmos, nesse ritmo, para a
  /// letra andar junto.
  final Duration tickEvery;
  Timer? _tick;
  DateTime? _lastAt;
  final _out = StreamController<RemotePlayback>.broadcast();
  StreamSubscription<RemoteState>? _sub;

  /// A faixa que é nossa (descoberta depois de mandar tocar).
  String? _ours;

  /// A faixa que esperamos ver (quando o app diz qual vai tocar).
  String? _expected;
  String? _before;
  DateTime? _askedAt;
  bool _endedSent = false;
  RemoteState? _last;

  /// Completa quando o outro app mostra que começou a nossa música.
  Completer<void>? _started;

  /// Espera o outro app mostrar que começou a nossa música. false se não
  /// mostrar dentro de [timeout] (o pedido se perdeu ou a conexão caiu).
  @protected
  Future<bool> waitStarted(Duration timeout) async {
    final c = _started;
    if (c == null) return false;
    try {
      await c.future.timeout(timeout);
      return true;
    } on TimeoutException {
      return false;
    }
  }

  /// Escuta o outro app de novo do zero (depois de reconectar, a escuta
  /// antiga para de chegar).
  @protected
  void listenAgain() {
    _sub?.cancel();
    _sub = states.listen(_onState);
  }

  /// Quando NÓS pulamos para outro ponto da música (voltar pro começo não é
  /// a música recomeçando sozinha).
  DateTime? _seekAt;

  /// Avise antes de pular para outro ponto da música.
  @protected
  void noteSeek() => _seekAt = _clock();

  /// O app está com o "repetir" dele ligado: quem herda pode desligar.
  @protected
  void onRemoteRepeating() {}

  /// O que o outro app está tocando, sempre que mudar (ou de tempos em tempos).
  Stream<RemoteState> get states;

  @override
  Stream<RemotePlayback> get playback => _out.stream;

  /// Chame logo antes de mandar o outro app tocar. [expectedKey]: a faixa
  /// que vai tocar, se souber (o Spotify sabe).
  void startTracking({String? expectedKey}) {
    _sub ??= states.listen(_onState);
    _started = Completer<void>();
    _expected = expectedKey;
    _before = _last?.key;
    _ours = null;
    _askedAt = _clock();
    _endedSent = false;
    _seekAt = null;
  }

  void stopTracking() {
    _stopTick();
    _ours = null;
    _expected = null;
    _askedAt = null;
  }

  void _onState(RemoteState s) {
    final prev = _last;
    final prevAt = _lastAt;
    _last = s;
    _lastAt = _clock();
    final asked = _askedAt;
    if (asked == null || s.key == null) return;
    if (_ours == null) {
      final waited = _clock().difference(asked);
      final isOurs = _expected != null
          ? s.key == _expected
          : (s.key != _before ||
                (waited > const Duration(seconds: 2) &&
                    s.position < const Duration(seconds: 3)));
      if (!isOurs) return;
      _ours = s.key;
      if (_started?.isCompleted == false) _started!.complete();
    }
    if (_endedSent) return;
    if (s.repeating && s.key == _ours) onRemoteRepeating();
    final nearEnd =
        s.duration > Duration.zero &&
        s.position >= s.duration - const Duration(seconds: 2);
    final justAsked = _clock().difference(asked) < const Duration(seconds: 2);
    // Logo depois de mandar tocar, o app ainda pode contar o fim da anterior.
    if (nearEnd && justAsked) return;
    if (s.key != _ours ||
        (!s.playing && nearEnd) ||
        (!justAsked && _restarted(prev, prevAt, s))) {
      // Passou para outra faixa (o outro app seguiu sozinho), parou no fim
      // ou recomeçou a mesma (o "repetir" do outro app): acabou a nossa.
      _endedSent = true;
      _stopTick();
      _out.add(
        RemotePlayback(
          playing: false,
          position: s.duration,
          duration: s.duration,
          ended: true,
        ),
      );
      return;
    }
    _out.add(
      RemotePlayback(
        playing: s.playing,
        position: s.position,
        duration: s.duration,
      ),
    );
    if (s.playing) {
      _tick ??= Timer.periodic(tickEvery, (_) => _onTick());
    } else {
      _stopTick();
    }
  }

  /// A mesma faixa voltou para o começo sem a gente pedir: ela estava no
  /// fim (pelo que contamos) e agora está nos primeiros segundos.
  bool _restarted(RemoteState? prev, DateTime? prevAt, RemoteState s) {
    if (prev == null || prevAt == null || prev.key != s.key) return false;
    final total = s.duration > Duration.zero ? s.duration : prev.duration;
    if (total <= Duration.zero) return false;
    final seek = _seekAt;
    if (seek != null &&
        _clock().difference(seek) < const Duration(seconds: 3)) {
      return false;
    }
    final was = prev.playing
        ? prev.position + _clock().difference(prevAt)
        : prev.position;
    return was >= total - const Duration(seconds: 4) &&
        s.position < const Duration(seconds: 5);
  }

  void _onTick() {
    final s = _last;
    final at = _lastAt;
    if (s == null ||
        at == null ||
        _ours == null ||
        s.key != _ours ||
        _endedSent ||
        !s.playing) {
      _stopTick();
      return;
    }
    var pos = s.position + _clock().difference(at);
    if (s.duration > Duration.zero && pos > s.duration) pos = s.duration;
    _out.add(
      RemotePlayback(playing: true, position: pos, duration: s.duration),
    );
  }

  void _stopTick() {
    _tick?.cancel();
    _tick = null;
  }

  @override
  void dispose() {
    _stopTick();
    _sub?.cancel();
    _out.close();
  }
}
