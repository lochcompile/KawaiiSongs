import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/l10n.dart';
import '../models/song.dart';
import 'audio_backend.dart';
import 'discover_service.dart' show artistKey, titleKey;
import 'online_music.dart';
import 'app_log.dart';
import 'remote_player.dart';

enum LoopMode { off, all, one }

/// O que fazer quando a música ou a fila acaba (a escolha da pessoa).
enum RepeatChoice {
  /// A fila acabou: continua com músicas parecidas (rádio).
  radio,

  /// Toca a fila uma vez e para.
  stop,

  /// Volta para a primeira da fila.
  all,

  /// A mesma música de novo.
  one,
}

/// Fila, play/pause, aleatório, repetir e timer de soneca.
class PlayerService extends ChangeNotifier {
  PlayerService(
    this._audio, {
    this.online,
    this.onSongStarted,
    this.onSongEnded,
    Random? random,
    SharedPreferences? prefs,
  }) : _random = random ?? Random(),
       _prefs = prefs {
    final saved = RepeatChoice.values
        .where((c) => c.name == prefs?.getString(_repeatPref))
        .firstOrNull;
    if (saved != null) _applyChoice(saved);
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
  final SharedPreferences? _prefs;
  static const _repeatPref = 'player.repeat';

  /// O catálogo online (Spotify). Pode faltar nos testes.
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

  /// No fim da fila (sem repetir), seguir com músicas parecidas.
  bool _radio = true;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  double _volume = 1;
  Timer? _sleepTimer;
  DateTime? _sleepAt;
  Msg? _error;
  bool _loading = false;

  /// Cada pedido de tocar ganha um número; respostas atrasadas de músicas puladas são ignoradas.
  int _request = 0;

  /// O app do Spotify, que toca as músicas online (null: no Windows e nos
  /// testes; aí as músicas online não tocam).
  RemotePlayer? _remote;
  StreamSubscription<RemotePlayback>? _remoteSub;

  /// A música atual está tocando no app oficial.
  bool _onRemote = false;

  RemotePlayer? get remote => _remote;
  set remote(RemotePlayer? r) {
    if (identical(r, _remote)) return;
    if (_onRemote) {
      _remote?.pause().ignore();
      _onRemote = false;
      _playing = false;
    }
    _remoteSub?.cancel();
    _remote = r;
    _remoteSub = r?.playback.listen(_onRemotePlayback);
    notifyListeners();
  }

  /// "Spotify" quando a música atual toca por lá.
  String? get playingVia => _onRemote ? _remote?.name : null;

  void _onRemotePlayback(RemotePlayback p) {
    if (!_onRemote || _loading) return;
    if (p.ended) {
      _onCompleted();
      return;
    }
    _playing = p.playing;
    _position = p.position;
    if (p.duration > Duration.zero) _duration = p.duration;
    notifyListeners();
  }

  List<Song> get queue => List.unmodifiable(_queue);
  int get index => _index;
  Song? get current =>
      (_index >= 0 && _index < _queue.length) ? _queue[_index] : null;
  bool get isPlaying => _playing;
  bool get shuffle => _shuffle;
  LoopMode get repeat => _repeat;

  /// A escolha de repetir/seguir, do jeito que aparece para a pessoa.
  RepeatChoice get repeatChoice => switch (_repeat) {
    LoopMode.all => RepeatChoice.all,
    LoopMode.one => RepeatChoice.one,
    LoopMode.off => _radio ? RepeatChoice.radio : RepeatChoice.stop,
  };

  void setRepeatChoice(RepeatChoice c) {
    _applyChoice(c);
    _prefs?.setString(_repeatPref, c.name);
    notifyListeners();
  }

  void _applyChoice(RepeatChoice c) {
    _repeat = switch (c) {
      RepeatChoice.all => LoopMode.all,
      RepeatChoice.one => LoopMode.one,
      RepeatChoice.radio || RepeatChoice.stop => LoopMode.off,
    };
    if (c == RepeatChoice.radio) _radio = true;
    if (c == RepeatChoice.stop) _radio = false;
  }

  Duration get position => _position;
  Duration get duration => _duration;
  double get volume => _volume;
  DateTime? get sleepAt => _sleepAt;
  Msg? get lastError => _error;

  /// O motivo técnico do último erro (pequenininho, para achar o problema).
  String? get errorDetail => _errorDetail;
  String? _errorDetail;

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
      await (_onRemote ? _remote!.pause() : _audio.pause());
      _playing = false;
    } else {
      await (_onRemote ? _remote!.resume() : _audio.resume());
      _playing = true;
    }
    notifyListeners();
  }

  Future<void> next() async {
    if (_queue.isEmpty) return;
    final request = _request;
    if (_index < _queue.length - 1) {
      _index++;
    } else if (_repeat == LoopMode.all) {
      _index = 0;
    } else if (_radio && await _addRadio()) {
      // Enquanto o rádio procurava, a pessoa escolheu outra música: vale a
      // escolha dela.
      if (request != _request) return;
      // Fim da fila: entrou o "rádio" (músicas parecidas).
      _index++;
    } else {
      if (request != _request) return;
      // Fim da fila. No app oficial, para também a música que ele puxou sozinho.
      await (_onRemote ? _remote!.pause() : _audio.stop());
      _playing = false;
      _position = Duration.zero;
      notifyListeners();
      return;
    }
    await _playCurrent();
  }

  bool _fetchingRadio = false;

  /// Rádio: no fim da fila, põe músicas parecidas com a atual (do mesmo
  /// artista, pelo Spotify). Devolve se entrou alguma.
  Future<bool> _addRadio() async {
    final source = online;
    final s = current;
    if (source == null || s == null || _fetchingRadio) return false;
    final queue = _queue;
    final request = _request;
    _fetchingRadio = true;
    _loading = true;
    notifyListeners();
    try {
      final id = s.videoId;
      var found = id != null && id.startsWith('spotify:')
          ? await source.related(id).timeout(const Duration(seconds: 10))
          : const <Song>[];
      if (found.isEmpty && s.artist != Song.unknownArtist) {
        found = await source
            .search(s.artist)
            .timeout(const Duration(seconds: 10));
      }
      // Nada que já está na fila nem que tocou há pouco: o rádio segue
      // com músicas novas em vez de voltar nas mesmas.
      final have = {for (final q in _queue) _key(q)};
      final fresh = <Song>[], heard = <Song>[];
      for (final x in found) {
        if (!have.add(_key(x))) continue;
        (_recent.contains(_key(x)) ? heard : fresh).add(x);
      }
      fresh.shuffle(_random);
      // Se só sobrou o que já tocou, melhor isso do que parar.
      final add = (fresh.isNotEmpty ? fresh : (heard..shuffle(_random)))
          .take(10)
          .toList();
      appLog.add(
        'Rádio',
        add.isEmpty
            ? 'nada parecido com ${s.title}'
            : '+${add.length} parecidas com ${s.title} — ${s.artist}',
      );
      // A fila mudou enquanto procurava (a pessoa tocou outra coisa).
      if (add.isEmpty || !identical(queue, _queue) || request != _request) {
        return false;
      }
      _queue.addAll(add);
      _original.addAll(add);
      return true;
    } catch (e) {
      appLog.add('Rádio', 'falhou: $e');
      return false;
    } finally {
      _fetchingRadio = false;
      if (request == _request) _loading = false;
      notifyListeners();
    }
  }

  /// A mesma música, mesmo em versões com outro nome ("Música - Remastered",
  /// "Música (Live)", "Artista, Convidado").
  static String _key(Song s) =>
      '${artistKey(s.artist.split(',').first)}|'
      '${titleKey(s.title.replaceFirst(RegExp(r'\s+-\s+.*$'), ''))}';

  /// As últimas músicas que tocaram (para o rádio não repetir).
  final _recent = <String>{};

  void _remember(Song s) {
    _recent
      ..remove(_key(s))
      ..add(_key(s));
    if (_recent.length > 150) _recent.remove(_recent.first);
  }

  /// A anterior. Com [restart] (o botão), se já tocou um pouquinho, volta
  /// pro começo da mesma, como nos players de verdade; arrastando, vai
  /// direto para a anterior.
  Future<void> previous({bool restart = true}) async {
    if (_queue.isEmpty) return;
    if ((restart && _position > const Duration(seconds: 3)) || _index == 0) {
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
    await (_onRemote ? _remote!.seek(to) : _audio.seek(to));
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

  /// O botão de repetir do player: desligado → tudo → esta música.
  void cycleRepeat() {
    _repeat = LoopMode.values[(_repeat.index + 1) % LoopMode.values.length];
    _prefs?.setString(_repeatPref, repeatChoice.name);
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
    _errorDetail = null;
    _playing = true;
    _loading = s.isOnline;
    notifyListeners();
    final remote = _remote;
    try {
      if (s.isOnline) {
        // Pelo app do Spotify: ele toca, nós acompanhamos.
        if (remote == null) {
          throw RemoteUnavailable(
            const Msg(
              'As músicas do Spotify só tocam no Android, com o app do Spotify instalado.',
            ),
          );
        }
        if (!_onRemote) await _audio.stop();
        _onRemote = true;
        await remote.play(s);
        if (request != _request) return;
      } else {
        await _leaveRemote();
        await _audio.playFile(s.path);
      }
      if (request != _request) return;
      _loading = false;
      notifyListeners();
      _started = s;
      _remember(s);
      onSongStarted?.call(s);
    } catch (e) {
      if (request != _request) return;
      _playing = false;
      _loading = false;
      if (e is RemoteUnavailable) {
        _error = e.message;
        _errorDetail = e.detail;
        appLog.add('Player', 'erro: ${e.message.key} ${e.detail ?? ''}');
        notifyListeners();
        return;
      }
      _error = Msg(
        s.isOnline
            ? 'Não consegui tocar "{title}". Confira a internet e tente de novo.'
            : 'Não consegui tocar "{title}". O arquivo ainda existe?',
        {'title': s.title},
      );
      _errorDetail = e.toString().split('\n').first;
      appLog.add('Player', 'não tocou "${s.title}": $_errorDetail');
      notifyListeners();
    }
  }

  /// Saindo do Spotify (música do celular): pausa ele.
  Future<void> _leaveRemote() async {
    if (!_onRemote) return;
    _onRemote = false;
    try {
      await _remote?.pause();
    } catch (_) {}
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    _remoteSub?.cancel();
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
