import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../l10n/l10n.dart';
import '../models/song.dart';
import 'audio_backend.dart';
import 'online_music.dart';
import 'app_log.dart';
import 'remote_player.dart';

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

  /// Áudio/clipe já descobertos, por videoId (das duas versões).
  final Map<String, SongVersions?> _versions = {};

  /// Clipes que a pessoa escolheu ouvir (senão vale a versão em áudio).
  final Set<String> _wantsVideo = {};

  /// App oficial que toca as músicas online (Spotify, YouTube Music), ou null
  /// para tocar direto.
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

  /// "Spotify" / "YouTube Music" quando a música atual toca por lá.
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

  /// As versões da música atual (áudio e clipe), se o YouTube Music disse.
  SongVersions? get versions {
    final id = current?.videoId;
    return id == null ? null : _versions[id];
  }

  /// Dá para trocar entre o áudio e o clipe.
  bool get canSwitchVersion => !_onRemote && (versions?.hasBoth ?? false);

  /// Tocando a versão do clipe.
  bool get onVideo {
    final s = current;
    return s != null && (versions?.isVideo(s) ?? false);
  }

  /// Troca entre o áudio oficial e o clipe (começa do início).
  Future<void> switchVersion() async {
    final s = current;
    final v = versions;
    if (s == null || v == null || !v.hasBoth) return;
    final toVideo = !v.isVideo(s);
    if (toVideo) {
      _wantsVideo.add(v.video!.videoId!);
    } else {
      _wantsVideo.remove(v.video!.videoId!);
    }
    _replaceCurrent(toVideo ? v.video! : v.audio!);
    await _playCurrent();
  }

  void _replaceCurrent(Song to) {
    final from = _queue[_index];
    _queue[_index] = to;
    final i = _original.indexOf(from);
    if (i >= 0) _original[i] = to;
  }

  Future<SongVersions?> _lookupVersions(OnlineMusic source, Song s) async {
    final id = s.videoId!;
    if (_versions.containsKey(id)) return _versions[id];
    SongVersions? v;
    try {
      // Não seguramos a música por muito tempo por causa disso.
      v = await source.versions(s).timeout(const Duration(seconds: 3));
    } catch (e) {
      debugPrint('KawaiiSongs: versões de $id: $e');
    }
    _versions[id] = v;
    for (final x in [v?.audio, v?.video]) {
      final xid = x?.videoId;
      if (xid != null) _versions[xid] = v;
    }
    return v;
  }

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
    if (_index < _queue.length - 1) {
      _index++;
    } else if (_repeat == LoopMode.all) {
      _index = 0;
    } else {
      // Fim da fila. No app oficial, para também a música que ele puxou sozinho.
      await (_onRemote ? _remote!.pause() : _audio.stop());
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
    final first = current;
    if (first == null) return;
    var s = first;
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
      if (s.isOnline && remote != null) {
        // Pelo app oficial (Spotify / YouTube Music): ele toca, nós acompanhamos.
        if (!_onRemote) await _audio.stop();
        _onRemote = true;
        await remote.play(s);
        if (request != _request) return;
      } else if (s.isOnline) {
        await _leaveRemote();
        final source = online;
        if (source == null) throw StateError('sem fonte online');
        // Ao mesmo tempo: o endereço do áudio e qual versão é esta.
        final urlFuture = source.audioUrl(s.videoId!)
          // Se der erro antes de esperarmos por ele, o erro aparece no
          // `await` lá embaixo (e não como erro solto).
          ..ignore();
        final v = await _lookupVersions(source, s);
        if (request != _request) return; // a pessoa já pulou para outra música
        String url;
        // Um clipe com versão em áudio: toca o áudio (o "MP3" de estúdio),
        // a menos que a pessoa tenha escolhido o clipe.
        if (v != null &&
            v.hasBoth &&
            v.isVideo(s) &&
            !_wantsVideo.contains(s.videoId)) {
          final audio = v.audio!;
          _replaceCurrent(audio);
          s = audio;
          _duration = audio.duration ?? _duration;
          notifyListeners();
          url = await source.audioUrl(audio.videoId!);
        } else {
          url = await urlFuture;
        }
        if (request != _request) return;
        await _audio.playUrl(url);
      } else {
        await _leaveRemote();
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
      if (e is RemoteUnavailable) {
        _error = e.message;
        _errorDetail = e.detail;
        appLog.add('Player', 'erro: ${e.message.key} ${e.detail ?? ''}');
        notifyListeners();
        return;
      }
      _error = Msg(
        e is AudioUnavailable
            ? 'O YouTube não deixou tocar "{title}". Em Ajustes, escolha tocar pelo Spotify ou pelo YouTube Music.'
            : s.isOnline
            ? 'Não consegui tocar "{title}". Confira a internet e tente de novo.'
            : 'Não consegui tocar "{title}". O arquivo ainda existe?',
        {'title': s.title},
      );
      _errorDetail = e is AudioUnavailable
          ? e.detail
          : e.toString().split('\n').first;
      appLog.add('Player', 'não tocou "${s.title}": $_errorDetail');
      notifyListeners();
    }
  }

  /// Saindo do app oficial (música do celular, ou tocar direto): pausa ele.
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
