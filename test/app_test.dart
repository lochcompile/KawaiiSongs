import 'package:flutter_test/flutter_test.dart';
import 'package:kawaii_songs/main.dart';
import 'package:kawaii_songs/screens/player_page.dart';
import 'package:kawaii_songs/screens/shell.dart';
import 'package:kawaii_songs/models/lyrics.dart';
import 'package:kawaii_songs/screens/lyrics_page.dart';
import 'package:kawaii_songs/services/app_log.dart';
import 'package:kawaii_songs/services/history_service.dart';
import 'package:kawaii_songs/services/library_service.dart';
import 'package:kawaii_songs/services/online_music.dart';
import 'package:kawaii_songs/screens/music_page.dart';
import 'package:kawaii_songs/services/lyrics_service.dart';
import 'package:kawaii_songs/services/player_service.dart';
import 'package:kawaii_songs/services/remote_player.dart';
import 'package:kawaii_songs/services/settings_service.dart';
import 'package:kawaii_songs/models/song.dart';
import 'package:kawaii_songs/theme/kawaii_theme.dart';
import 'package:kawaii_songs/widgets/common.dart';
import 'package:kawaii_songs/widgets/doodle.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

Future<void> pumpApp(
  WidgetTester tester,
  Size size, {
  Map<String, Object> prefs = const {},
  FakeOnline? online,
  FakeAudio? audio,
  List<LyricsSource> lyrics = const [],
  Map<PlayVia, RemotePlayer> remotes = const {},
}) async {
  kawaiiMotion = false;
  SharedPreferences.setMockInitialValues({'settings.language': 'pt', ...prefs});
  final p = await SharedPreferences.getInstance();
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    KawaiiSongsApp(
      prefs: p,
      audio: audio ?? FakeAudio(),
      online: online ?? FakeOnline(),
      lyricsSources: lyrics,
      remotes: remotes,
    ),
  );
  await tester.pump();
}

const phone = Size(400, 860);
const desktop = Size(1366, 860);

void main() {
  testWidgets('biblioteca vazia mostra a coelhinha e o botão de adicionar', (
    tester,
  ) async {
    await pumpApp(tester, phone);
    expect(find.text('Sua biblioteca está vazia'), findsOneWidget);
    expect(find.text('Descobrir'), findsOneWidget);
    expect(find.byType(KawaiiNavBar), findsOneWidget);
  });

  testWidgets('tocar uma música abre o mini player e o player cheio', (
    tester,
  ) async {
    await pumpApp(tester, phone);
    final ctx = tester.element(find.byType(KawaiiNavBar));
    ctx.read<LibraryService>().addPaths([
      '/m/Pipoca Lunar - Nuvem de Algodão.mp3',
      '/m/Mochi - Chá das Cinco.mp3',
    ]);
    await tester.pump();
    await tester.tap(find.text('Nuvem de Algodão').first);
    await tester.pump();
    expect(find.byTooltip('Pausar'), findsOneWidget);

    await tester.tap(find.text('Nuvem de Algodão').last);
    await tester.pumpAndSettle();
    expect(find.byType(PlayerPage), findsOneWidget);
    // A lista vem em ordem alfabética: Chá das Cinco, Nuvem de Algodão.
    expect(find.text('2 de 2'), findsOneWidget);
  });

  testWidgets('trocar de tema muda as cores e fica salvo', (tester) async {
    await pumpApp(tester, phone);
    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Coelhinho da Meia-Noite'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Coelhinho da Meia-Noite'));
    await tester.pumpAndSettle();
    final ctx = tester.element(find.byType(KawaiiNavBar));
    expect(ctx.read<SettingsService>().palette.id, KawaiiThemes.meiaNoite.id);
    expect(ctx.kp.bg, KawaiiThemes.meiaNoite.bg);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('settings.theme'), 'meianoite');
  });

  testWidgets('tela larga usa o layout de computador', (tester) async {
    await pumpApp(tester, desktop);
    expect(find.byType(KawaiiNavBar), findsNothing);
    expect(find.text('Escolha uma música fofa!'), findsOneWidget);
    expect(find.text('Biblioteca'), findsOneWidget);
  });

  testWidgets('todos os temas desenham sem erro nos dois layouts', (
    tester,
  ) async {
    for (final t in KawaiiThemes.all) {
      for (final size in [phone, desktop]) {
        await pumpApp(
          tester,
          size,
          prefs: {
            'settings.theme': t.id,
            'library.songs': '[{"path":"/m/A - Um.mp3","title":"Um","artist":"A","addedAt":0}]',
          },
        );
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('o botão de tema troca para o próximo tema', (tester) async {
    await pumpApp(tester, phone);
    await tester.tap(find.byType(ThemeSwitchButton));
    await tester.pumpAndSettle();
    final ctx = tester.element(find.byType(KawaiiNavBar));
    expect(ctx.read<SettingsService>().palette.id, KawaiiThemes.lavanda.id);
    expect(find.text('Tema: Lavanda Sonhadora'), findsOneWidget);
  });

  testWidgets('clima do Início abre a busca no YouTube Music e toca', (
    tester,
  ) async {
    final online = FakeOnline(
      results: [
        Song.online(
          videoId: 'abc',
          title: 'Chuva de Pétalas',
          artist: 'Mochi Band',
          duration: const Duration(minutes: 3),
        ),
      ],
    );
    await pumpApp(tester, phone, online: online);
    await tester.tap(find.text('Lo-fi fofinho'));
    await tester.pumpAndSettle();
    expect(online.musicSearches, [('lofi cute', null)]);
    expect(find.text('YouTube Music'), findsOneWidget);
    await tester.tap(find.text('Chuva de Pétalas'));
    await tester.pumpAndSettle();
    expect(online.resolved, ['abc']);
    final ctx = tester.element(find.byType(KawaiiNavBar));
    expect(ctx.read<PlayerService>().current?.videoId, 'abc');
  });

  testWidgets('player: toca o áudio e deixa trocar para o clipe', (
    tester,
  ) async {
    final clip = Song.online(
      videoId: 'clip',
      title: 'Chuva (Clipe Oficial)',
      artist: 'Mochi Band',
    );
    final audio = Song.online(
      videoId: 'aud',
      title: 'Chuva',
      artist: 'Mochi Band',
    );
    final v = SongVersions(audio: audio, video: clip);
    final online = FakeOnline()..versionsFor = {'clip': v, 'aud': v};
    await pumpApp(tester, phone, online: online);
    final ctx = tester.element(find.byType(KawaiiNavBar));
    final player = ctx.read<PlayerService>();
    player.playQueue([clip]); // termina nos pumps abaixo
    Navigator.of(ctx)
        .push(MaterialPageRoute<void>(builder: (_) => const PlayerPage()));
    await tester.pumpAndSettle();
    expect(find.text('Chuva'), findsWidgets);
    expect(find.text('Áudio'), findsOneWidget);
    await tester.tap(find.text('Clipe'));
    await tester.pumpAndSettle();
    expect(player.current, clip);
    expect(online.resolved.last, 'clip');
    expect(find.text('Chuva (Clipe Oficial)'), findsWidgets);
  });

  testWidgets('sem internet a busca mostra um aviso fofo', (tester) async {
    final online = FakeOnline()..fail = true;
    await pumpApp(tester, phone, online: online);
    await tester.tap(find.text('Buscar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'city pop');
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Não consegui falar com o YouTube Music'),
      findsOneWidget,
    );
  });

  testWidgets('letra sincronizada acompanha a música e abre em tela cheia', (
    tester,
  ) async {
    final audio = FakeAudio();
    final source = FakeLyricsSource(
      lyrics: parseLrc(
        '[00:01.00]Primeira linha fofa\n'
        '[00:05.00]Segunda linha fofa\n'
        '[00:09.00]Terceira linha fofa',
        source: 'teste',
      ),
    );
    await pumpApp(tester, phone, audio: audio, lyrics: [source]);
    final ctx = tester.element(find.byType(KawaiiNavBar));
    ctx.read<LibraryService>().addPaths([
      '/m/Pipoca Lunar - Nuvem de Algodão.mp3',
    ]);
    await tester.pump();
    await tester.tap(find.text('Nuvem de Algodão').first);
    await tester.pump();
    await tester.tap(find.text('Nuvem de Algodão').last);
    await tester.pumpAndSettle();
    expect(source.asked, ['Nuvem de Algodão']);

    audio.emitDuration(const Duration(seconds: 30));
    audio.emitPosition(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    expect(find.text('Segunda linha fofa'), findsOneWidget);
    expect(find.text('Terceira linha fofa'), findsOneWidget);
    expect(find.text('Primeira linha fofa'), findsNothing);

    await tester.tap(find.text('Segunda linha fofa'));
    await tester.pumpAndSettle();
    expect(find.byType(LyricsPage), findsOneWidget);
    expect(find.text('Primeira linha fofa'), findsOneWidget);
    expect(find.text('Letra: teste'), findsOneWidget);
    // Só procura a letra uma vez.
    expect(source.asked, hasLength(1));
  });

  testWidgets('sem internet a letra mostra um aviso e deixa tentar de novo', (
    tester,
  ) async {
    final source = FakeLyricsSource(fail: true);
    await pumpApp(tester, phone, lyrics: [source]);
    final ctx = tester.element(find.byType(KawaiiNavBar));
    ctx.read<LibraryService>().addPaths([
      '/m/Pipoca Lunar - Nuvem de Algodão.mp3',
    ]);
    await tester.pump();
    await tester.tap(find.text('Nuvem de Algodão').first);
    await tester.pump();
    await tester.tap(find.text('Nuvem de Algodão').last);
    await tester.pumpAndSettle();
    expect(find.text('Não consegui buscar a letra agora.'), findsOneWidget);
    source
      ..fail = false
      ..lyrics = Lyrics.plain('Lá lá lá', source: 'teste');
    await tester.ensureVisible(find.text('Tentar de novo'));
    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Lá lá lá'), findsOneWidget);
    expect(source.asked, hasLength(2));
  });

  testWidgets('dá para trocar o idioma para inglês e japonês', (tester) async {
    await pumpApp(tester, phone);
    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsWidgets);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Discover'), findsOneWidget);

    await tester.tap(find.text('日本語'));
    await tester.pumpAndSettle();
    expect(find.text('ホーム'), findsOneWidget);
    expect(find.text('みつける'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('settings.language'), 'ja');
  });

  testWidgets('Descobrir mostra sugestões com o porquê', (tester) async {
    final online = FakeOnline()
      ..relatedTo['s1'] = [
        Song.online(videoId: 'r1', title: 'Nuvenzinha', artist: 'Mochi'),
        Song.online(videoId: 'r2', title: 'Chá de Morango', artist: 'Pipoca'),
      ];
    await pumpApp(tester, phone, online: online);
    final ctx = tester.element(find.byType(KawaiiNavBar));
    final seed = Song.online(videoId: 's1', title: 'Semente', artist: 'Lua');
    ctx.read<HistoryService>()
      ..recordStart(seed)
      ..recordStart(seed);

    await tester.tap(find.text('Descobrir').last);
    await tester.pumpAndSettle();
    expect(find.text('Feito pra você'), findsOneWidget);
    expect(find.text('Nuvenzinha'), findsOneWidget);
    expect(find.textContaining('Porque você ouviu "Semente"'), findsWidgets);
    expect(find.text('Ouvidas recentemente'), findsOneWidget);

    await tester.tap(find.byTooltip('Não curti, tirar das sugestões').first);
    await tester.pumpAndSettle();
    expect(find.text('Nuvenzinha'), findsNothing);
  });

  testWidgets('busca pela letra mostra onde aparece', (tester) async {
    final hit = Song.online(videoId: 'v1', title: 'Gatinho', artist: 'Mochi');
    final online = FakeOnline(results: [hit]);
    final source = FakeLyricsSource(
      lyrics: Lyrics.plain(
        'Era uma vez\no gatinho dormia no sol',
        source: 'teste',
      ),
    );
    await pumpApp(tester, phone, online: online, lyrics: [source]);
    await tester.tap(find.text('Buscar').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pela letra'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'gatinho dormia');
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pumpAndSettle();
    expect(online.searches, ['gatinho dormia']);
    expect(find.text('Aparece na letra'), findsOneWidget);
    expect(find.text('Gatinho'), findsOneWidget);
    expect(find.textContaining('o gatinho dormia no sol'), findsOneWidget);
  });

  testWidgets('Ajustes: tocar pelo Spotify, com o Client ID guardado', (
    tester,
  ) async {
    final spotify = FakeRemote();
    final online = FakeOnline();
    await pumpApp(
      tester,
      phone,
      online: online,
      remotes: {PlayVia.spotify: spotify},
    );
    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    expect(find.text('Tocar músicas online por'), findsOneWidget);
    await tester.tap(find.text('Spotify'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, ' abc123 ');
    await tester.pumpAndSettle();
    final ctx = tester.element(find.byType(KawaiiNavBar));
    final settings = ctx.read<SettingsService>();
    expect(settings.playVia, PlayVia.spotify);
    expect(settings.spotifyClientId, 'abc123');
    // A música online agora vai pelo Spotify.
    final player = ctx.read<PlayerService>();
    expect(player.remote, same(spotify));
    player.playQueue([Song.online(videoId: 'v', title: 'T', artist: 'A')]);
    await tester.pumpAndSettle();
    expect(spotify.played, ['v']);
    expect(online.resolved, isEmpty);
  });

  testWidgets('Ajustes: ver o registro (log) e copiar', (tester) async {
    appLog
      ..clear()
      ..add('Spotify', 'mandei tocar spotify:track:abc');
    await pumpApp(tester, phone, remotes: {PlayVia.spotify: FakeRemote()});
    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spotify'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Ver registro (log)'));
    await tester.tap(find.text('Ver registro (log)'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('mandei tocar spotify:track:abc'),
      findsOneWidget,
    );
    await tester.tap(find.text('Limpar'));
    await tester.pumpAndSettle();
    expect(
      find.text('Nada ainda. Toque uma música e volte aqui.'),
      findsOneWidget,
    );
  });

  testWidgets('equalizador: escolher um jeito pronto liga e aplica', (
    tester,
  ) async {
    final audio = FakeAudio()..eq = FakeEqualizer();
    audio.eq!.ready.complete();
    await pumpApp(tester, phone, audio: audio);
    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Grave fofinho'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Grave fofinho'));
    await tester.pumpAndSettle();
    expect(audio.eq!.enabled, isTrue);
    expect(audio.eq!.gains[0], 6);
  });

  testWidgets('no Windows o equalizador explica que usa o do sistema', (
    tester,
  ) async {
    await pumpApp(tester, desktop);
    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Por enquanto o equalizador funciona no Android'),
      findsOneWidget,
    );
  });

  testWidgets('busca do YouTube Music: melhor resultado, músicas e álbuns', (
    tester,
  ) async {
    final hero = Song.online(
      videoId: 'v1',
      title: 'Anti-Hero',
      artist: 'Taylor Swift',
    );
    final album = MusicItem(
      kind: MusicKind.album,
      title: 'Lover',
      subtitle: 'Taylor Swift • 2019',
      browseId: 'MPREb_lover',
    );
    final online = FakeOnline()
      ..musicFor['taylor'] = MusicSearch(
        top: const MusicItem(
          kind: MusicKind.artist,
          title: 'Taylor Swift',
          subtitle: 'Artista',
          browseId: 'UCtaylor',
        ),
        sections: [
          MusicSection('Músicas', [
            MusicItem(
              kind: MusicKind.song,
              title: hero.title,
              subtitle: hero.artist,
              song: hero,
            ),
          ]),
          MusicSection('Álbuns', [album]),
        ],
      )
      ..pages['MPREb_lover'] = MusicPage(
        title: 'Lover',
        subtitle: 'Taylor Swift • 2019',
        songs: [
          Song.online(videoId: 't1', title: 'Cruel Summer', artist: 'Taylor'),
          Song.online(videoId: 't2', title: 'Paper Rings', artist: 'Taylor'),
        ],
      );
    final audio = FakeAudio();
    await pumpApp(tester, phone, online: online, audio: audio);
    await tester.tap(find.text('Buscar').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'taylor');
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();

    expect(online.musicSearches.last, ('taylor', null));
    expect(find.text('Melhor resultado'), findsOneWidget);
    expect(find.text('Taylor Swift'), findsWidgets);
    expect(find.text('Anti-Hero'), findsOneWidget);

    await tester.tap(find.text('Anti-Hero'));
    await tester.pumpAndSettle();
    expect(audio.played, ['https://audio.example/v1.m4a']);

    // Abre o álbum e toca.
    await tester.ensureVisible(find.text('Lover').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lover').first);
    await tester.pumpAndSettle();
    expect(find.byType(MusicPageScreen), findsOneWidget);
    expect(find.text('Paper Rings'), findsOneWidget);
    await tester.tap(find.text('Tocar'));
    await tester.pumpAndSettle();
    expect(audio.played.last, 'https://audio.example/t1.m4a');

    // Salvar como playlist.
    await tester.tap(find.text('Salvar como playlist'));
    await tester.pumpAndSettle();
    final ctx = tester.element(find.byType(MusicPageScreen));
    expect(ctx.read<LibraryService>().playlist('Lover'), hasLength(2));

    // Volta e filtra só álbuns.
    Navigator.of(ctx).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Álbuns').first);
    await tester.pumpAndSettle();
    expect(online.musicSearches.last, ('taylor', MusicFilter.albums));
    expect(find.text('Anti-Hero'), findsNothing);
    expect(find.text('Lover'), findsOneWidget);
  });
}
