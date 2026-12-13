import 'package:path/path.dart' as p;

/// Os desenhinhos usados nas capinhas geradas.
enum Motif { heart, star, cloud, moon, cherry }

/// Uma música: um arquivo do aparelho ou uma faixa do YouTube Music.
class Song {
  /// Guardado assim no aparelho; a tela traduz (veja `artistIn`).
  static const unknownArtist = 'Artista desconhecido';

  const Song({
    required this.path,
    required this.title,
    required this.artist,
    required this.addedAt,
    this.thumbnail,
    this.duration,
  });

  static const onlinePrefix = 'yt:';

  /// Caminho do arquivo, ou `yt:` + id do vídeo para músicas online.
  /// Também é o identificador da música.
  final String path;
  final String title;
  final String artist;
  final DateTime addedAt;

  /// Capa online (só para músicas do YouTube Music).
  final String? thumbnail;
  final Duration? duration;

  String get id => path;
  bool get isOnline => path.startsWith(onlinePrefix);
  String? get videoId => isOnline ? path.substring(onlinePrefix.length) : null;

  /// Cria a música a partir do nome do arquivo.
  /// "Artista - Título.mp3" vira artista e título; senão o artista fica "Desconhecido".
  factory Song.fromPath(String path, {DateTime? addedAt}) {
    // Aceita caminhos do Windows (\) e do Android (/) em qualquer sistema.
    final file = path.split(RegExp(r'[\\/]')).last;
    final name = p.basenameWithoutExtension(file).replaceAll('_', ' ').trim();
    final parts = name.split(RegExp(r'\s+-\s+'));
    final hasArtist = parts.length >= 2 && parts.first.trim().isNotEmpty;
    return Song(
      path: path,
      artist: hasArtist ? parts.first.trim() : unknownArtist,
      title: hasArtist ? parts.sublist(1).join(' - ').trim() : name,
      addedAt: addedAt ?? DateTime.now(),
    );
  }

  factory Song.online({
    required String videoId,
    required String title,
    required String artist,
    String? thumbnail,
    Duration? duration,
  }) => Song(
    path: '$onlinePrefix$videoId',
    title: title,
    artist: artist,
    addedAt: DateTime.now(),
    thumbnail: thumbnail,
    duration: duration,
  );

  /// Hash estável (não depende da execução) para escolher cor e desenho.
  int get _seed {
    var h = 0;
    for (final c in path.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    return h;
  }

  int get coverColorIndex => _seed % 4;
  Motif get motif => Motif.values[(_seed ~/ 4) % Motif.values.length];

  Map<String, dynamic> toJson() => {
    'path': path,
    'title': title,
    'artist': artist,
    'addedAt': addedAt.millisecondsSinceEpoch,
    if (thumbnail != null) 'thumb': thumbnail,
    if (duration != null) 'ms': duration!.inMilliseconds,
  };

  factory Song.fromJson(Map<String, dynamic> j) => Song(
    path: j['path'] as String,
    title: j['title'] as String,
    artist: j['artist'] as String,
    addedAt: DateTime.fromMillisecondsSinceEpoch(j['addedAt'] as int? ?? 0),
    thumbnail: j['thumb'] as String?,
    duration: j['ms'] is int ? Duration(milliseconds: j['ms'] as int) : null,
  );

  @override
  bool operator ==(Object other) => other is Song && other.path == path;

  @override
  int get hashCode => path.hashCode;
}

const audioExtensions = {
  'mp3',
  'm4a',
  'aac',
  'flac',
  'ogg',
  'oga',
  'opus',
  'wav',
  'wma',
};

bool isAudioFile(String path) {
  final ext = p
      .extension(path.split(RegExp(r'[\\/]')).last)
      .replaceFirst('.', '')
      .toLowerCase();
  return audioExtensions.contains(ext);
}

/// Limpa títulos de vídeos de música: tira "(Official Video)", "[MV]", "| Letra" etc.
String cleanVideoTitle(String title, String artist) {
  var t = title
      .replaceAll(
        RegExp(
          r'\s*[\(\[][^\)\]]*(official|oficial|video|vídeo|audio|áudio|lyric|letra|mv|m/v|visualizer|hd|4k)[^\)\]]*[\)\]]',
          caseSensitive: false,
        ),
        '',
      )
      .replaceAll(RegExp(r'\s*\|.*$'), '')
      .trim();
  // "Artista - Música" quando o canal é o próprio artista.
  final a = cleanArtist(artist);
  if (a.isNotEmpty) {
    t = t
        .replaceFirst(
          RegExp('^${RegExp.escape(a)}\\s+[-–]\\s+', caseSensitive: false),
          '',
        )
        .trim();
  }
  return t.isEmpty ? title : t;
}

/// "Artista - Topic" e "ArtistaVEVO" viram só "Artista".
String cleanArtist(String artist) => artist
    .replaceAll(RegExp(r'\s*-\s*Topic$', caseSensitive: false), '')
    .replaceAll(RegExp(r'VEVO$'), '')
    .trim();
