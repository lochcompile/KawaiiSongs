import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kawaii_songs/models/lyrics.dart';
import 'package:kawaii_songs/models/song.dart';
import 'package:kawaii_songs/services/lyrics_service.dart';

import 'fakes.dart';

Song song({Duration? duration}) => Song(
  path: '/m/Bolinho & Cia - Estrelinhas no Bolso.mp3',
  title: 'Estrelinhas no Bolso',
  artist: 'Bolinho & Cia',
  addedAt: DateTime(2026),
  duration: duration,
);

void main() {
  group('parseLrc', () {
    test('lê tempos, ignora etiquetas e ordena', () {
      final l = parseLrc('''
[ar:Bolinho & Cia]
[ti:Estrelinhas]
[00:12.50]Segunda
[00:01.2]Primeira
[01:02.345]Terceira
''');
      expect(l.synced, isTrue);
      expect(l.lines, const [
        LyricLine(Duration(milliseconds: 1200), 'Primeira'),
        LyricLine(Duration(milliseconds: 12500), 'Segunda'),
        LyricLine(
          Duration(minutes: 1, seconds: 2, milliseconds: 345),
          'Terceira',
        ),
      ]);
    });

    test('vários tempos na mesma linha e linhas vazias viram pausa', () {
      final l = parseLrc('[00:01.00][00:10.00]Refrão\n[00:05.00]\n');
      expect(l.lines.map((e) => e.text), ['Refrão', '', 'Refrão']);
      expect(l.lines.last.time, const Duration(seconds: 10));
    });

    test('offset adianta a letra', () {
      final l = parseLrc('[offset:+500]\n[00:02.00]Oi');
      expect(l.lines.single.time, const Duration(milliseconds: 1500));
    });

    test('sem tempos vira letra simples', () {
      final l = parseLrc('Linha um\nLinha dois');
      expect(l.synced, isFalse);
      expect(l.lines.map((e) => e.text), ['Linha um', 'Linha dois']);
    });

    test('indexAt acha a linha certa', () {
      final l = parseLrc('[00:01.00]a\n[00:05.00]b\n[00:09.00]c');
      expect(l.indexAt(Duration.zero), -1);
      expect(l.indexAt(const Duration(seconds: 1)), 0);
      expect(l.indexAt(const Duration(seconds: 7)), 1);
      expect(l.indexAt(const Duration(minutes: 3)), 2);
    });
  });

  group('LrcLibSource', () {
    test('usa a busca exata quando acha', () async {
      final asked = <Uri>[];
      final src = LrcLibSource(
        client: MockClient((req) async {
          asked.add(req.url);
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'syncedLyrics': '[00:01.00]Estrelinhas ✨',
                'plainLyrics': 'Estrelinhas ✨',
              }),
            ),
            200,
          );
        }),
      );
      final l = await src.find(song(duration: const Duration(seconds: 215)));
      expect(l!.synced, isTrue);
      expect(l.lines.single.text, 'Estrelinhas ✨');
      expect(asked.single.path, '/api/get');
      expect(asked.single.queryParameters, {
        'track_name': 'Estrelinhas no Bolso',
        'artist_name': 'Bolinho & Cia',
        'duration': '215',
      });
    });

    test('se não acha, procura e fica com a mais parecida', () async {
      final src = LrcLibSource(
        client: MockClient((req) async {
          if (req.url.path == '/api/get') return http.Response('{}', 404);
          return http.Response.bytes(
            utf8.encode(
              jsonEncode([
                {'duration': 300, 'syncedLyrics': '[00:01.00]longe demais'},
                {'duration': 214, 'plainLyrics': 'só texto'},
                {'duration': 218, 'syncedLyrics': '[00:01.00]essa!'},
              ]),
            ),
            200,
          );
        }),
      );
      final l = await src.find(song(duration: const Duration(seconds: 215)));
      expect(l!.lines.single.text, 'essa!');
    });

    test('instrumental e erro do servidor', () async {
      expect(
        LrcLibSource.fromJson({'instrumental': true})!.instrumental,
        isTrue,
      );
      final src = LrcLibSource(
        client: MockClient((_) async => http.Response('ops', 500)),
      );
      expect(src.find(song()), throwsA(isA<Exception>()));
    });
  });

  group('LyricsService', () {
    test('tenta as fontes em ordem e guarda o resultado', () async {
      final a = FakeLyricsSource();
      final b = FakeLyricsSource(lyrics: parseLrc('[00:01.00]oi'));
      final s = LyricsService([a, b]);
      expect(s.stateFor(song()), LyricsState.idle);
      await s.ensure(song());
      await s.ensure(song());
      expect(s.stateFor(song()), LyricsState.found);
      expect(s.lyricsFor(song())!.lines.single.text, 'oi');
      expect(a.asked, hasLength(1));
      expect(b.asked, hasLength(1));
    });

    test('erro vira estado de erro e dá para tentar de novo', () async {
      final a = FakeLyricsSource(fail: true);
      final s = LyricsService([a]);
      await s.ensure(song());
      expect(s.stateFor(song()), LyricsState.error);
      a.fail = false;
      await s.retry(song());
      expect(s.stateFor(song()), LyricsState.notFound);
    });
  });
}
