import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../l10n/l10n.dart';
import '../models/song.dart';
import 'audio_backend.dart';
import 'online_music.dart';

enum LoopMode { off, all, one }

/// Fila, play/pause, aleatório, repetir e timer de soneca.
class PlayerService extends ChangeNotifier {
  PlayerService(
    this._audio, {
    this.online,
    this.onSongStarted,
    this.onSongEnded,
    Random? random,
  }) : _random = random ?? Random() {
    _subs.add(
      _audio.position.listen((d) {
        _position = d;
        notifyListeners();
      }),
    );
    _subs.add(
      _audio.duration.listen((d) {
        _duration = d;
        notifyListeners();
      }),
    );
    _subs.add(_audio.completed.listen((_) => _onCompleted()));
    // O tocador pausou ou voltou sozinho (ligação, fone desconectado...).
    _subs.add(
      _audio.playingChanges.listen((on) {
        if (_loading || current == null || on == _playing) return;
        _playing = on;
        notifyListeners();
      }),
    );
  }

  final AudioBackend _audio;

  /// De onde vêm as músicas online (YouTube Music). Pode faltar nos testes.
  final OnlineMusic? online;
  final Random _random;
  final void Function(Song song)? onSongStarted;

  /// Saiu de uma música: até onde ouviu e quanto ela tem (para o histórico
  /// saber se foi ouvida inteira ou pulada).
  final void Function(Song song, Duration listened, Duration total)?
  onSongEnded;
  Song? _started;
  final List<StreamSubscription<dynamic>> _subs = [];

  List<Song> _original = [];
  List<Song> _queue = [];
  int _index = -1;
  bool _playing = false;
  bool _shuffle = false;
  LoopMode _repeat = LoopMode.off;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  double _volume = 1;
  Timer? _sleepTimer;
  DateTime? _sleepAt;
  Msg? _error;
  bool _loading = false;

  /// Cada pedido de tocar ganha um número; respostas atrasadas de músicas puladas são ignoradas.
  int _request = 0;

  List<Song> get queue => List.unmodifiable(_queue);
  int get index => _index;
  Song? get current =>
      (_index >= 0 && _index < _queue.length) ? _queue[_index] : null;
  bool get isPlaying => _playing;
  bool get shuffle => _shuffle;
  LoopMode get repeat => _repeat;
  Duration get position => _position;
  Duration get duration => _duration;
  double get volume => _volume;
  DateTime? get sleepAt => _sleepAt;
  Msg? get lastError => _error;

  /// true enquanto buscamos o áudio de uma música online.
  bool get isLoading => _loading;

  double get progress {
    final total = _duration.inMilliseconds;
    if (total <= 0) return 0;
    return (_position.inMilliseconds / total).clamp(0.0, 1.0);
  }

  Future<void> playQueue(List<Song> songs, {int start = 0}) async {
    if (songs.isEmpty) return;
    _original = [...songs];
    final first = songs[start.clamp(0, songs.length - 1)];
    if (_shuffle) {
      final rest = [...songs]..remove(first);
      rest.shuffle(_random);
      _queue = [first, ...rest];
      _index = 0;
    } else {
      _queue = [...songs];
      _index = start.clamp(0, songs.length - 1);
    }
    await _playCurrent();
  }

  Future<void> playSong(Song song) => playQueue([song]);

  Future<void> togglePlay() async {
    if (current == null) return;
    if (_playing) {
      await _audio.pause();
      _playing = false;
    } else {
      await _audio.resume();
      _playing = true;
    }
    notifyListeners();
  }

  Future<void> next() async {
    if (_queue.isEmpty) return;
    if (_index < _queue.length - 1) {
      _index++;
    } else if (_repeat == LoopMode.all) {
      _index = 0;
    } else {
      await _audio.stop();
      _playing = false;
      _position = Duration.zero;
      notifyListeners();
      return;
    }
    await _playCurrent();
  }

  Future<void> previous() async {
    if (_queue.isEmpty) return;
    // Como nos players de verdade: se já tocou um pouquinho, volta pro começo.
    if (_position > const Duration(seconds: 3) || _index == 0) {
      await seek(Duration.zero);
      return;
    }
    _index--;
    await _playCurrent();
  }

  Future<void> jumpTo(int i) async {
    if (i < 0 || i >= _queue.length) return;
    _index = i;
    await _playCurrent();
  }

  Future<void> seek(Duration to) async {
    await _audio.seek(to);
    _position = to;
    notifyListeners();
  }

  Future<void> setVolume(double v) async {
    _volume = v.clamp(0.0, 1.0);
    await _audio.setVolume(_volume);
    notifyListeners();
  }

  void toggleShuffle() {
    _shuffle = !_shuffle;
    final cur = current;
    if (cur != null) {
      if (_shuffle) {
        final rest = [..._queue]..remove(cur);
        rest.shuffle(_random);
        _queue = [cur, ...rest];
        _index = 0;
      } else {
        _queue = [..._original];
        _index = _queue.indexOf(cur);
      }
    }
    notifyListeners();
  }

  void cycleRepeat() {
    _repeat = LoopMode.values[(_repeat.index + 1) % LoopMode.values.length];
    notifyListeners();
  }

  void addToQueue(Song s) {
    _queue.add(s);
    _original.add(s);
    if (_index < 0) _index = 0;
    notifyListeners();
  }

  void removeFromLibrary(Song s) {
    final i = _queue.indexOf(s);
    _original.remove(s);
    if (i < 0) return;
    final wasCurrent = i == _index;
    _queue.removeAt(i);
    if (i < _index) _index--;
    if (wasCurrent) {
      _audio.stop();
      _playing = false;
      if (_index >= _queue.length) _index = _queue.length - 1;
    }
    notifyListeners();
  }

  /// Timer de soneca: pausa depois de [minutes]. null desliga.
  void setSleepTimer(int? minutes) {
    _sleepTimer?.cancel();
    _sleepTimer = null;
    _sleepAt = null;
    if (minutes != null && minutes > 0) {
      _sleepAt = DateTime.now().add(Duration(minutes: minutes));
      _sleepTimer = Timer(Duration(minutes: minutes), () async {
        _sleepAt = null;
        if (_playing) await togglePlay();
        notifyListeners();
      });
    }
    notifyListeners();
  }

  void _reportEnd({bool finished = false}) {
    final s = _started;
    if (s == null) return;
    _started = null;
    final total = _duration > Duration.zero
        ? _duration
        : (s.duration ?? Duration.zero);
    onSongEnded?.call(s, finished ? total : _position, total);
  }

  Future<void> _onCompleted() async {
    _reportEnd(finished: true);
    if (_repeat == LoopMode.one) {
      await _playCurrent();
    } else {
      await next();
    }
  }

  Future<void> _playCurrent() async {
    final s = current;
    if (s == null) return;
    final request = ++_request;
    _reportEnd();
    _position = Duration.zero;
    _duration = s.duration ?? Duration.zero;
    _error = null;
    _playing = true;
    _loading = s.isOnline;
    notifyListeners();
    try {
      if (s.isOnline) {
        final source = online;
        if (source == null) throw StateError('sem fonte online');
        final url = await source.audioUrl(s.videoId!);
        if (request != _request) return; // a pessoa já pulou para outra música
        await _audio.playUrl(url);
      } else {
        await _audio.playFile(s.path);
      }
      if (request != _request) return;
      _loading = false;
      notifyListeners();
      _started = s;
      onSongStarted?.call(s);
    } catch (e) {
      if (request != _request) return;
      _playing = false;
      _loading = false;
      _error = Msg(
        s.isOnline
            ? 'Não consegui tocar "{title}". Confira a internet e tente de novo.'
            : 'Não consegui tocar "{title}". O arquivo ainda existe?',
        {'title': s.title},
      );
      debugPrint('KawaiiSongs: $e');
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    for (final s in _subs) {
      s.cancel();
    }
    _audio.dispose();
    super.dispose();
  }
}

String formatDuration(Duration d) {
  final m = d.inMinutes;
  final s = d.inSeconds % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}
