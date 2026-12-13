import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../l10n/l10n.dart';

import 'google_account.dart';
import 'library_service.dart';
import 'youtube_library.dart';

enum AccountState { unavailable, signedOut, signingIn, signedIn }

/// Andamento da importação de uma playlist.
class ImportProgress {
  const ImportProgress({this.running = false, this.found = 0, this.added});
  final bool running;

  /// Quantas músicas já foram lidas da playlist.
  final int found;

  /// Quantas entraram na biblioteca (quando terminou).
  final int? added;
}

/// Conta Google: entrar, listar as playlists do YouTube Music e trazê-las
/// para a biblioteca. Nada é enviado para fora: o app só lê.
class AccountService extends ChangeNotifier {
  AccountService(this._login, this._library, {this.client})
    : _state = _login.available
          ? AccountState.signedOut
          : AccountState.unavailable;

  final GoogleLogin _login;
  final LibraryService _library;

  /// Cliente HTTP da API do YouTube (os testes passam um falso).
  final http.Client? client;

  AccountState _state;
  GoogleUser? _user;
  Msg? _error;
  String? _errorDetail;
  YouTubeLibraryApi? _api;
  List<RemotePlaylist> _playlists = const [];
  bool _loading = false;
  final Map<String, ImportProgress> _progress = {};
  int _attempt = 0;

  AccountState get state => _state;
  GoogleUser? get user => _user;
  Msg? get error => _error;

  /// Detalhe técnico do último erro de login (para mandar num print).
  String? get errorDetail => _errorDetail;
  List<RemotePlaylist> get playlists => _playlists;
  bool get loadingPlaylists => _loading;
  ImportProgress progressFor(RemotePlaylist p) =>
      _progress[p.id] ?? const ImportProgress();
  bool get importing => _progress.values.any((p) => p.running);

  YouTubeLibraryApi get _yt =>
      _api ??= YouTubeLibraryApi(_login.accessToken, client: client);

  /// No Android, volta logado se a pessoa já tinha entrado.
  Future<void> restore() async {
    if (_state != AccountState.signedOut) return;
    try {
      final u = await _login.restore();
      if (u != null && _state == AccountState.signedOut) await _enter(u);
    } catch (e) {
      debugPrint('KawaiiSongs: login salvo não voltou ($e)');
    }
  }

  Future<void> signIn() async {
    if (_state == AccountState.unavailable ||
        _state == AccountState.signingIn) {
      return;
    }
    final attempt = ++_attempt;
    _state = AccountState.signingIn;
    _error = null;
    _errorDetail = null;
    notifyListeners();
    try {
      final u = await _login.signIn();
      if (attempt != _attempt) return; // a pessoa cancelou enquanto isso
      await _enter(u);
    } on LoginCanceled {
      if (attempt != _attempt) return;
      _state = AccountState.signedOut;
      notifyListeners();
    } on PermissionDenied catch (e) {
      if (attempt != _attempt) return;
      debugPrint('KawaiiSongs: $e');
      _state = AccountState.signedOut;
      _error = Msg(
        'O Google não deixou o app ver o YouTube da conta {email}. Se '
        'apareceu "Acesso bloqueado", essa conta precisa estar em "Usuários '
        'de teste" no Google Cloud (veja docs/LOGIN-GOOGLE.md). Se foi a '
        'tela de permissão, toque em Continuar e marque a opção do YouTube.',
        {'email': e.email ?? '?'},
      );
      _errorDetail = e.detail;
      notifyListeners();
    } catch (e) {
      if (attempt != _attempt) return;
      debugPrint('KawaiiSongs: login falhou: $e');
      _state = AccountState.signedOut;
      _error = const Msg(
        'Não consegui entrar com o Google agora. Confira a internet e tente de novo.',
      );
      _errorDetail = e is LoginFailed ? e.detail : '$e';
      notifyListeners();
    }
  }

  /// Desiste de esperar o login (no Windows a página fica no navegador).
  void cancelSignIn() {
    if (_state != AccountState.signingIn) return;
    _attempt++;
    _state = AccountState.signedOut;
    notifyListeners();
  }

  Future<void> _enter(GoogleUser u) async {
    _user = u;
    _state = AccountState.signedIn;
    _error = null;
    notifyListeners();
    await loadPlaylists();
  }

  Future<void> signOut() async {
    _attempt++;
    await _login.signOut();
    _user = null;
    _playlists = const [];
    _progress.clear();
    _error = null;
    _state = AccountState.signedOut;
    notifyListeners();
  }

  /// Lê o canal (nome, foto, curtidas) e as playlists.
  Future<void> loadPlaylists() async {
    if (_state != AccountState.signedIn || _loading) return;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final channel = await _yt.myChannel();
      final lists = channel == null
          ? <RemotePlaylist>[]
          : await _yt.myPlaylists();
      if (_state != AccountState.signedIn) return;
      if (channel != null) {
        _user = GoogleUser(
          name: channel.title,
          email: _user?.email,
          photoUrl: _user?.photoUrl ?? channel.photo,
        );
      }
      _playlists = [
        if (channel?.likesId != null)
          RemotePlaylist(
            id: channel!.likesId!,
            title: 'Músicas curtidas',
            count: 0,
            isLikes: true,
          ),
        ...lists,
      ];
      if (channel == null) {
        _error = const Msg(
          'Esta conta ainda não tem um canal no YouTube, então não tem playlists para trazer.',
        );
      }
    } on LoginNeeded {
      _user = null;
      _state = AccountState.signedOut;
      _error = const Msg('O login expirou. Entre de novo, por favor.');
    } catch (e) {
      _error = e is YouTubeApiException
          ? e.msg
          : const Msg(
              'Não consegui falar com o YouTube agora. Confira a internet e tente de novo.',
            );
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Traz uma playlist para a biblioteca. As curtidas viram curtidas; as
  /// outras viram playlists com o mesmo nome. Devolve quantas músicas
  /// entraram, ou null se deu erro (a mensagem fica em [error]).
  Future<int?> importPlaylist(RemotePlaylist p) async {
    if (progressFor(p).running) return null;
    _progress[p.id] = const ImportProgress(running: true);
    _error = null;
    notifyListeners();
    try {
      final songs = await _yt.playlistSongs(
        p.id,
        onProgress: (n) {
          _progress[p.id] = ImportProgress(running: true, found: n);
          notifyListeners();
        },
      );
      final added = p.isLikes
          ? _library.likeAll(songs)
          : _library.addAllToPlaylist(p.title, songs);
      _progress[p.id] = ImportProgress(found: songs.length, added: added);
      notifyListeners();
      return added;
    } catch (e) {
      _progress.remove(p.id);
      _error = switch (e) {
        YouTubeApiException() => e.msg,
        LoginNeeded() => const Msg(
          'O login expirou. Saia e entre de novo, por favor.',
        ),
        _ => Msg(
          'Não consegui trazer "{title}" agora. Confira a internet e tente de novo.',
          {'title': p.title},
        ),
      };
      notifyListeners();
      return null;
    }
  }

  /// Traz todas, uma depois da outra. Devolve o total de músicas novas.
  Future<int> importAll() async {
    var total = 0;
    for (final p in List.of(_playlists)) {
      if (_state != AccountState.signedIn) break;
      if (progressFor(p).added != null) continue;
      final n = await importPlaylist(p);
      if (n == null) break;
      total += n;
    }
    return total;
  }

  @override
  void dispose() {
    _api?.dispose();
    super.dispose();
  }
}
