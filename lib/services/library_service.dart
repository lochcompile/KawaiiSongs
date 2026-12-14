import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/music.dart';
import '../models/song.dart';

/// Biblioteca local: músicas, curtidas, playlists e tocadas recentemente.
/// Tudo fica salvo no aparelho (shared_preferences), sem conta e sem rastreio.
class LibraryService extends ChangeNotifier {
  LibraryService(this._prefs) {
    _load();
  }

  final SharedPreferences _prefs;

  static const _kSongs = 'library.songs';
  static const _kLiked = 'library.liked';
  static const _kPlaylists = 'library.playlists';
  static const _kRecent = 'library.recent';
  static const _kOnline = 'library.online';
  static const _kArtists = 'library.artists';

  /// Artistas seguidos (endereço → artista), na ordem em que foram seguidos.
  final Map<String, MusicItem> _artists = {};

  List<MusicItem> get followedArtists =>
      _artists.values.toList().reversed.toList();
  bool isFollowing(String uri) => _artists.containsKey(uri);

  void toggleFollow(MusicItem artist) {
    final uri = artist.browseId;
    if (uri == null) return;
    if (_artists.remove(uri) == null) _artists[uri] = artist;
    _save();
  }

  /// As curtidas desse artista (também quando ele aparece junto: "A, B").
  List<Song> likedBy(String name) {
    final key = name.trim().toLowerCase();
    if (key.isEmpty) return const [];
    return [
      for (final s in likedSongs)
        if (s.artist
            .toLowerCase()
            .split(RegExp(r',|&| feat\.? | ft\.? '))
            .any((a) => a.trim() == key))
          s,
    ];
  }

  final List<Song> _songs = [];
  final Set<String> _liked = {};
  final Map<String, List<String>> _playlists = {};
  final List<String> _recent = [];

  /// Músicas online que a pessoa curtiu, tocou ou pôs em playlists.
  final Map<String, Song> _online = {};

  List<Song> get songs => List.unmodifiable(_songs);
  bool get isEmpty => _songs.isEmpty;

  /// Procura uma música pelo id, entre as do aparelho e as online guardadas.
  Song? byId(String id) {
    for (final s in _songs) {
      if (s.id == id) return s;
    }
    return _online[id];
  }

  List<Song> _resolve(Iterable<String> ids) => [
    for (final id in ids) ?byId(id),
  ];

  /// Curtidas, da mais recente para a mais antiga.
  List<Song> get likedSongs => _resolve(_liked).reversed.toList();

  List<Song> get recentSongs => _resolve(_recent);

  List<Song> get newestSongs =>
      [..._songs]..sort((a, b) => b.addedAt.compareTo(a.addedAt));

  List<String> get playlistNames => _playlists.keys.toList();

  List<Song> playlist(String name) =>
      _resolve(_playlists[name] ?? const <String>[]);

  void _remember(Song s) {
    if (s.isOnline) _online[s.id] = s;
  }

  bool isLiked(Song s) => _liked.contains(s.id);

  List<Song> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];
    return _songs
        .where(
          (s) =>
              s.title.toLowerCase().contains(q) ||
              s.artist.toLowerCase().contains(q),
        )
        .toList();
  }

  // ---- edição ----

  /// Adiciona caminhos de arquivos de áudio. Devolve quantos eram novos.
  int addPaths(Iterable<String> paths) {
    final known = _songs.map((s) => s.id).toSet();
    var added = 0;
    for (final path in paths) {
      if (!isAudioFile(path) || known.contains(path)) continue;
      _songs.add(Song.fromPath(path));
      known.add(path);
      added++;
    }
    if (added > 0) {
      _songs.sort(
        (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
      );
      _save();
    }
    return added;
  }

  void removeSong(Song s) {
    _songs.remove(s);
    _online.remove(s.id);
    _liked.remove(s.id);
    _recent.remove(s.id);
    for (final list in _playlists.values) {
      list.remove(s.id);
    }
    _save();
  }

  void toggleLike(Song s) {
    _remember(s);
    if (!_liked.remove(s.id)) _liked.add(s.id);
    _save();
  }

  void markPlayed(Song s) {
    _remember(s);
    _recent
      ..remove(s.id)
      ..insert(0, s.id);
    if (_recent.length > 50) _recent.removeLast();
    _save();
  }

  bool createPlaylist(String name) {
    final n = name.trim();
    if (n.isEmpty || _playlists.containsKey(n)) return false;
    _playlists[n] = [];
    _save();
    return true;
  }

  void deletePlaylist(String name) {
    _playlists.remove(name);
    _save();
  }

  /// Põe a música no fim da playlist. Devolve false se ela já estava lá.
  bool addToPlaylist(String name, Song s) {
    _remember(s);
    final list = _playlists.putIfAbsent(name, () => []);
    if (list.contains(s.id)) return false;
    list.add(s.id);
    _save();
    return true;
  }

  bool inPlaylist(String name, Song s) =>
      _playlists[name]?.contains(s.id) ?? false;

  /// Põe a música de volta num lugar (o "desfazer" de tirar).
  void insertIntoPlaylist(String name, int index, Song s) {
    _remember(s);
    final list = _playlists.putIfAbsent(name, () => []);
    list.remove(s.id);
    list.insert(index.clamp(0, list.length), s.id);
    _save();
  }

  /// Muda a ordem das músicas (como aparecem na tela).
  void reorderPlaylist(String name, List<Song> ordered) {
    final list = _playlists[name];
    if (list == null) return;
    final ids = [for (final s in ordered) s.id];
    _playlists[name] = [
      ...ids.where(list.contains),
      ...list.where((id) => !ids.contains(id)),
    ];
    _save();
  }

  /// Troca o nome, no mesmo lugar da lista. false se o nome novo está vazio
  /// ou já existe.
  bool renamePlaylist(String from, String to) {
    final n = to.trim();
    if (n == from) return true;
    if (n.isEmpty ||
        _playlists.containsKey(n) ||
        !_playlists.containsKey(from)) {
      return false;
    }
    final entries = _playlists.entries.toList();
    _playlists
      ..clear()
      ..addEntries([
        for (final e in entries) MapEntry(e.key == from ? n : e.key, e.value),
      ]);
    _save();
    return true;
  }

  /// Curte várias músicas de uma vez (importação). A primeira da lista fica
  /// como a curtida mais recente. Devolve quantas eram novas.
  int likeAll(List<Song> songs) {
    var added = 0;
    for (final s in songs.reversed) {
      _remember(s);
      if (_liked.remove(s.id)) {
        _liked.add(s.id);
      } else {
        _liked.add(s.id);
        added++;
      }
    }
    _save();
    return added;
  }

  /// Põe várias músicas numa playlist (cria se não existir). Devolve quantas
  /// eram novas nela.
  int addAllToPlaylist(String name, List<Song> songs) {
    final list = _playlists.putIfAbsent(name.trim(), () => []);
    var added = 0;
    for (final s in songs) {
      _remember(s);
      if (!list.contains(s.id)) {
        list.add(s.id);
        added++;
      }
    }
    _save();
    return added;
  }

  void removeFromPlaylist(String name, Song s) {
    _playlists[name]?.remove(s.id);
    _save();
  }

  // ---- importar ----

  /// Escolhe arquivos de música. No Windows usa os arquivos onde estão;
  /// no Android copia para a pasta do app (o seletor do Android não dá um caminho fixo).
  Future<int> importFiles() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: audioExtensions.toList(),
      dialogTitle: 'Escolha suas músicas',
    );
    if (files.isEmpty) return 0;
    final paths = <String>[];
    Directory? musicDir;
    for (final f in files) {
      final path = f.path;
      if (path != null && !Platform.isAndroid && File(path).existsSync()) {
        paths.add(path);
        continue;
      }
      musicDir ??= await _appMusicDir();
      final target = File(p.join(musicDir.path, f.name));
      if (!target.existsSync()) {
        final sink = target.openWrite();
        await sink.addStream(f.readAsByteStream());
        await sink.close();
      }
      paths.add(target.path);
    }
    return addPaths(paths);
  }

  /// Escolhe uma pasta e adiciona todas as músicas dentro dela (Windows).
  Future<int> importFolder() async {
    final uri = await FilePicker.pickDirectory(
      dialogTitle: 'Escolha a pasta de músicas',
    );
    if (uri == null || uri.scheme != 'file') return 0;
    final dir = uri.toFilePath();
    final found = <String>[];
    try {
      await for (final e in Directory(
        dir,
      ).list(recursive: true, followLinks: false)) {
        if (e is File && isAudioFile(e.path)) found.add(e.path);
      }
    } on FileSystemException catch (e) {
      debugPrint('KawaiiSongs: não consegui ler $dir: $e');
    }
    return addPaths(found);
  }

  static bool get canImportFolder =>
      Platform.isWindows || Platform.isLinux || Platform.isMacOS;

  Future<Directory> _appMusicDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final d = Directory(p.join(docs.path, 'KawaiiSongs', 'music'));
    if (!d.existsSync()) d.createSync(recursive: true);
    return d;
  }

  // ---- salvar/carregar ----

  void _load() {
    try {
      final raw = _prefs.getString(_kSongs);
      if (raw != null) {
        _songs.addAll(
          (jsonDecode(raw) as List).map(
            (e) => Song.fromJson(e as Map<String, dynamic>),
          ),
        );
      }
      _liked.addAll(_prefs.getStringList(_kLiked) ?? const []);
      _recent.addAll(_prefs.getStringList(_kRecent) ?? const []);
      final online = _prefs.getString(_kOnline);
      if (online != null) {
        for (final e in jsonDecode(online) as List) {
          final s = Song.fromJson(e as Map<String, dynamic>);
          _online[s.id] = s;
        }
      }
      final artists = _prefs.getString(_kArtists);
      if (artists != null) {
        for (final e in jsonDecode(artists) as List) {
          final m = e as Map<String, dynamic>;
          final uri = m['uri'] as String;
          _artists[uri] = MusicItem(
            kind: MusicKind.artist,
            title: m['name'] as String? ?? '',
            thumbnail: m['image'] as String?,
            browseId: uri,
          );
        }
      }
      final pl = _prefs.getString(_kPlaylists);
      if (pl != null) {
        (jsonDecode(pl) as Map<String, dynamic>).forEach((k, v) {
          _playlists[k] = (v as List).cast<String>().toList();
        });
      }
    } catch (e) {
      debugPrint(
        'KawaiiSongs: biblioteca salva estava estragada, começando do zero ($e)',
      );
    }
  }

  void _save() {
    notifyListeners();
    _prefs.setString(
      _kSongs,
      jsonEncode(_songs.map((s) => s.toJson()).toList()),
    );
    _prefs.setStringList(_kLiked, _liked.toList());
    _prefs.setStringList(_kRecent, _recent);
    _prefs.setString(_kPlaylists, jsonEncode(_playlists));
    _prefs.setString(
      _kArtists,
      jsonEncode([
        for (final a in _artists.values)
          {'uri': a.browseId, 'name': a.title, 'image': a.thumbnail},
      ]),
    );
    _prefs.setString(
      _kOnline,
      jsonEncode(_online.values.map((s) => s.toJson()).toList()),
    );
  }
}
