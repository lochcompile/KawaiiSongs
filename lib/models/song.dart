import 'package:path/path.dart' as p;

/// Os desenhinhos usados nas capinhas geradas.
enum Motif { heart, star, cloud, moon, cherry }

/// Uma música da biblioteca local.
class Song {
  const Song({required this.path, required this.title, required this.artist, required this.addedAt});

  /// Caminho do arquivo; também é o identificador da música.
  final String path;
  final String title;
  final String artist;
  final DateTime addedAt;

  String get id => path;

  /// Cria a música a partir do nome do arquivo.
  /// "Artista - Título.mp3" vira artista e título; senão o artista fica "Desconhecido".
  factory Song.fromPath(String path, {DateTime? addedAt}) {
    // Aceita caminhos do Windows (\\) e do Android (/) em qualquer sistema.
    final file = path.split(RegExp(r'[\\/]')).last;
    final name = p.basenameWithoutExtension(file).replaceAll('_', ' ').trim();
    final parts = name.split(RegExp(r'\s+-\s+'));
    final hasArtist = parts.length >= 2 && parts.first.trim().isNotEmpty;
    return Song(
      path: path,
      artist: hasArtist ? parts.first.trim() : 'Artista desconhecido',
      title: hasArtist ? parts.sublist(1).join(' - ').trim() : name,
      addedAt: addedAt ?? DateTime.now(),
    );
  }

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
  };

  factory Song.fromJson(Map<String, dynamic> j) => Song(
    path: j['path'] as String,
    title: j['title'] as String,
    artist: j['artist'] as String,
    addedAt: DateTime.fromMillisecondsSinceEpoch(j['addedAt'] as int? ?? 0),
  );

  @override
  bool operator ==(Object other) => other is Song && other.path == path;

  @override
  int get hashCode => path.hashCode;
}

const audioExtensions = {'mp3', 'm4a', 'aac', 'flac', 'ogg', 'oga', 'opus', 'wav', 'wma'};

bool isAudioFile(String path) {
  final ext = p.extension(path.split(RegExp(r'[\\/]')).last).replaceFirst('.', '').toLowerCase();
  return audioExtensions.contains(ext);
}
