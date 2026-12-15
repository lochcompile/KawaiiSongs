import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:kawaii_songs/main.dart';
import 'package:kawaii_songs/screens/player_page.dart';
import 'package:kawaii_songs/screens/shell.dart';
import 'package:kawaii_songs/screens/themes_page.dart';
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
import 'package:kawaii_songs/theme/fonts.dart';
import 'package:kawaii_songs/widgets/common.dart';
import 'package:kawaii_songs/widgets/doodle.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kawaii_songs/widgets/music_widgets.dart';
import 'package:kawaii_songs/widgets/player_widgets.dart';
import 'package:kawaii_songs/l10n/l10n.dart';
import 'package:kawaii_songs/screens/artist_page.dart';
import 'package:kawaii_songs/screens/playlist_page.dart';

import 'dart:async';

import 'fakes.dart';

Future<void> pumpApp(
  WidgetTester tester,
  Size size, {
  Map<String, Object> prefs = const {},
  FakeOnline? online,
  FakeAudio? audio,
  List<LyricsSource> lyrics = const [],
  RemotePlayer? spotify,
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
      spotify: spotify,
    ),
  );
  await tester.pump();
}

const phone = Size(400, 860);

/// Rola os Ajustes do topo até achar [f].
Future<void> scrollSettingsTo(WidgetTester tester, Finder f) async {
  final list = find
      .descendant(
        of: find.byType(ThemesPage),
        matching: find.byType(Scrollable),
      )
      .first;
  await tester.fling(list, const Offset(0, 30000), 4000);
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(f, 250, scrollable: list);
  await tester.pumpAndSettle();
}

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

  testWidgets('o botãozinho de repetir mostra a escolha e fica salvo', (
    tester,
  ) async {
    await pumpApp(tester, phone);
    final ctx = tester.element(find.byType(KawaiiNavBar));
    ctx.read<LibraryService>().addPaths([
      '/m/Pipoca Lunar - Nuvem de Algodão.mp3',
    ]);
    await tester.pump();
    await tester.tap(find.text('Nuvem de Algodão').first);
    await tester.pump();
    await tester.tap(find.text('Nuvem de Algodão').last);
    await tester.pumpAndSettle();
    // Começa seguindo com parecidas.
    expect(find.text('Seguir com parecidas'), findsOneWidget);
    await tester.ensureVisible(find.text('Seguir com parecidas'));
    await tester.tap(find.text('Seguir com parecidas'));
    await tester.pumpAndSettle();
    expect(find.text('Repetir ou seguir?'), findsOneWidget);
    expect(find.text('Toca a fila uma vez e para.'), findsOneWidget);
    await tester.tap(find.text('Repetir esta música'));
    await tester.pumpAndSettle();
    expect(find.text('Repetir ou seguir?'), findsNothing);
    expect(find.text('Repetir esta música'), findsOneWidget);
    final player = ctx.read<PlayerService>();
    expect(player.repeat, LoopMode.one);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('player.repeat'), 'one');

    // O botão redondo do player muda junto (esta música → desligado).
    await tester.tap(find.byTooltip('Repetir: esta música'));
    await tester.pumpAndSettle();
    expect(find.text('Seguir com parecidas'), findsOneWidget);
  });

  testWidgets('arrastar para o lado troca de música (player e mini player)', (
    tester,
  ) async {
    await pumpApp(tester, phone);
    final ctx = tester.element(find.byType(KawaiiNavBar));
    ctx.read<LibraryService>().addPaths([
      '/m/Pipoca - Ameixa.mp3',
      '/m/Pipoca - Bolacha.mp3',
      '/m/Pipoca - Cereja.mp3',
    ]);
    await tester.pump();
    await tester.tap(find.text('Ameixa').first);
    await tester.pump();
    final player = ctx.read<PlayerService>();
    expect(player.current!.title, 'Ameixa');

    // No mini player: para a esquerda, a próxima.
    await tester.drag(find.byType(SwipeToSkip), const Offset(-250, 0));
    await tester.pumpAndSettle();
    expect(player.current!.title, 'Bolacha');

    // No "Tocando agora" (na capinha): esquerda e depois direita.
    await tester.tap(find.text('Bolacha').last);
    await tester.pumpAndSettle();
    expect(find.byType(PlayerPage), findsOneWidget);
    await tester.drag(find.byType(SwipeToSkip).last, const Offset(-250, 0));
    await tester.pumpAndSettle();
    expect(player.current!.title, 'Cereja');
    await tester.drag(find.byType(SwipeToSkip).last, const Offset(250, 0));
    await tester.pumpAndSettle();
    expect(player.current!.title, 'Bolacha');
    // Um arrastinho pequeno não troca.
    await tester.drag(find.byType(SwipeToSkip).last, const Offset(-30, 0));
    await tester.pumpAndSettle();
    expect(player.current!.title, 'Bolacha');
  });

  testWidgets('trocar de tema muda as cores e fica salvo', (tester) async {
    await pumpApp(tester, phone);
    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    // Os temas ficam à mostra, sem pastinha.
    expect(find.text('Toque para ver os temas'), findsNothing);
    await scrollSettingsTo(tester, find.text('Marshmallow de Unicórnio'));
    // Rolando até o fim, o último tema fica acima do menu de baixo (dá para
    // tocar nele).
    await tester.fling(
      find
          .descendant(
            of: find.byType(ThemesPage),
            matching: find.byType(Scrollable),
          )
          .first,
      const Offset(0, -30000),
      4000,
    );
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.text('Sapinho do Lago')).bottom,
      lessThan(tester.getRect(find.byType(KawaiiNavBar)).top),
    );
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

  testWidgets('todas as fontes e tamanhos desenham sem erro', (tester) async {
    for (final f in AppFonts.all) {
      await pumpApp(tester, phone, prefs: {'settings.font': f.id});
      expect(tester.takeException(), isNull, reason: f.id);
    }
    for (final s in UiSize.values) {
      for (final size in [phone, desktop]) {
        await pumpApp(tester, size, prefs: {'settings.uiSize': s.id});
        expect(tester.takeException(), isNull, reason: s.id);
      }
    }
    AppFonts.current = AppFonts.all.first;
  });

  testWidgets('a pastinha de fontes e o tamanho da interface ficam salvos', (
    tester,
  ) async {
    await pumpApp(tester, phone);
    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    await scrollSettingsTo(tester, find.text('Toque para ver as fontes'));
    await tester.tap(find.text('Toque para ver as fontes'));
    await tester.pumpAndSettle();
    expect(find.text('Pixeladas'), findsOneWidget);
    final pixel = find.text('VT323 · Aa Bb 123');
    await scrollSettingsTo(tester, pixel);
    await tester.tap(pixel);
    await tester.pumpAndSettle();
    final ctx = tester.element(find.byType(KawaiiNavBar));
    expect(ctx.read<SettingsService>().font.id, 'vt323');
    expect(AppFonts.current.id, 'vt323');
    await scrollSettingsTo(tester, find.text('Big'));
    await tester.tap(find.text('Big'));
    await tester.pumpAndSettle();
    expect(ctx.read<SettingsService>().uiSize, UiSize.big);
    expect(tester.takeException(), isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('settings.font'), 'vt323');
    expect(prefs.getString('settings.uiSize'), 'big');
    AppFonts.current = AppFonts.all.first;
  });

  testWidgets('o botão de tema troca para o próximo tema', (tester) async {
    await pumpApp(tester, phone);
    await tester.tap(find.byType(ThemeSwitchButton));
    await tester.pumpAndSettle();
    final ctx = tester.element(find.byType(KawaiiNavBar));
    expect(ctx.read<SettingsService>().palette.id, KawaiiThemes.lavanda.id);
    expect(find.text('Tema: Lavanda Sonhadora'), findsOneWidget);
  });

  testWidgets('clima do Início abre a busca no Spotify e toca', (tester) async {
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
    final spotify = FakeRemote();
    await pumpApp(tester, phone, online: online, spotify: spotify);
    await tester.tap(find.text('Lo-fi fofinho'));
    await tester.pumpAndSettle();
    expect(online.musicSearches, [('lofi cute', null)]);
    expect(find.text('Spotify'), findsOneWidget);
    await tester.tap(find.text('Chuva de Pétalas'));
    await tester.pumpAndSettle();
    expect(spotify.played, ['abc']);
    final ctx = tester.element(find.byType(KawaiiNavBar));
    expect(ctx.read<PlayerService>().current?.videoId, 'abc');
  });

  testWidgets('player: tocar no nome do artista abre a página dele', (
    tester,
  ) async {
    final song = Song.online(
      videoId: 'spotify:track:1',
      title: 'Le temps de l\'amour',
      artist: 'Françoise Hardy',
    );
    final online = FakeOnline()
      ..artists = {'Françoise Hardy': 'spotify:artist:fh'}
      ..artistPages = {
        'spotify:artist:fh': ArtistPage(
          uri: 'spotify:artist:fh',
          name: 'Françoise Hardy',
          popular: [song],
        ),
      };
    await pumpApp(tester, phone, online: online, spotify: FakeRemote());
    final ctx = tester.element(find.byType(KawaiiNavBar));
    ctx.read<PlayerService>().playQueue([song]);
    Navigator.of(ctx)
        .push(MaterialPageRoute<void>(builder: (_) => const PlayerPage()));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ArtistLink).first);
    await tester.pumpAndSettle();
    expect(online.artistsAsked, ['Françoise Hardy']);
    expect(online.browsed, ['spotify:artist:fh']);
    expect(find.byType(ArtistScreen), findsOneWidget);
  });

  testWidgets('player: tocar no título abre o álbum da música', (tester) async {
    final song = Song.online(
      videoId: 'spotify:track:1',
      title: 'Mon amie la rose',
      artist: 'Françoise Hardy',
    );
    final online = FakeOnline()
      ..albums = {
        'spotify:track:1': const MusicItem(
          kind: MusicKind.album,
          title: 'Mon amie la rose (álbum)',
          browseId: 'spotify:album:rose',
        ),
      }
      ..pages = {
        'spotify:album:rose': MusicPage(
          title: 'Mon amie la rose (álbum)',
          songs: [song],
        ),
      };
    await pumpApp(tester, phone, online: online, spotify: FakeRemote());
    final ctx = tester.element(find.byType(KawaiiNavBar));
    ctx.read<PlayerService>().playQueue([song]);
    Navigator.of(ctx)
        .push(MaterialPageRoute<void>(builder: (_) => const PlayerPage()));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(AlbumLink).first);
    await tester.pumpAndSettle();
    expect(online.albumsAsked, ['spotify:track:1']);
    expect(online.browsed, ['spotify:album:rose']);
    expect(find.byType(MusicPageScreen), findsOneWidget);

    // Sem álbum: avisa com carinho e não sai do lugar.
    Navigator.of(tester.element(find.byType(MusicPageScreen))).pop();
    await tester.pumpAndSettle();
    online.albums = {};
    final other = Song.online(
      videoId: 'spotify:track:2',
      title: 'Sem álbum',
      artist: 'Alguém',
    );
    ctx.read<PlayerService>().playQueue([other]);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(AlbumLink).first);
    await tester.pumpAndSettle();
    expect(find.text('Não achei o álbum desta música.'), findsOneWidget);
    expect(find.byType(MusicPageScreen), findsNothing);
  });

  testWidgets('página do artista: populares, curtidas, seguir e discografia', (
    tester,
  ) async {
    final popular = [
      for (var i = 1; i <= 8; i++)
        Song.online(
          videoId: 'spotify:track:$i',
          title: 'Hit $i',
          artist: 'Mochi Band',
        ),
    ];
    Release rel(String id, String name, ReleaseGroup g, {int tracks = 10}) =>
        Release(
          item: MusicItem(
            kind: MusicKind.album,
            title: name,
            browseId: 'spotify:album:$id',
          ),
          group: g,
          year: '2024',
          tracks: tracks,
        );
    final online = FakeOnline()
      ..artistPages = {
        'spotify:artist:mb': ArtistPage(
          uri: 'spotify:artist:mb',
          name: 'Mochi Band',
          followers: 1234567,
          popular: popular,
          popularity: {'spotify:track:1': 90},
          releases: {
            ReleaseGroup.album: [rel('a1', 'Nuvem Doce', ReleaseGroup.album)],
            ReleaseGroup.single: [
              rel('s1', 'Chuvinha', ReleaseGroup.single, tracks: 1),
              rel('e1', 'Mini EP', ReleaseGroup.single, tracks: 5),
            ],
          },
          hasMore: {ReleaseGroup.album: true},
        ),
      }
      ..moreReleases = {
        ('spotify:artist:mb', ReleaseGroup.album): [
          rel('a2', 'Segundo Álbum', ReleaseGroup.album),
        ],
      };
    final spotify = FakeRemote();
    await pumpApp(tester, phone, online: online, spotify: spotify);
    final ctx = tester.element(find.byType(KawaiiNavBar));
    ctx.read<LibraryService>().toggleLike(popular[2]);
    Navigator.of(ctx).push(
      MaterialPageRoute<void>(
        builder: (_) => const ArtistScreen(
          item: MusicItem(
            kind: MusicKind.artist,
            title: 'Mochi Band',
            browseId: 'spotify:artist:mb',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mochi Band'), findsOneWidget);
    expect(find.text('1,2 mi seguidores'), findsOneWidget);
    // Curtidas desse artista.
    expect(find.text('Músicas que você curtiu'), findsOneWidget);
    expect(find.text('1 música de Mochi Band'), findsOneWidget);
    // Seguir: aparece na Biblioteca.
    await tester.tap(find.text('Seguir'));
    await tester.pumpAndSettle();
    expect(find.text('Seguindo'), findsOneWidget);
    expect(
      ctx.read<LibraryService>().followedArtists.single.title,
      'Mochi Band',
    );
    // As 5 mais ouvidas; "Ver mais" mostra até 10.
    await tester.scrollUntilVisible(find.text('Hit 5'), 200);
    await tester.pumpAndSettle();
    expect(find.text('Hit 6'), findsNothing);
    expect(find.byType(PopularityHearts), findsOneWidget);
    // Tocar uma das populares toca a lista a partir dela.
    await tester.tap(find.text('Hit 2'));
    await tester.pumpAndSettle();
    expect(spotify.played, ['spotify:track:2']);
    await tester.tap(find.text('Ver mais').first);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Hit 8'), 200);
    expect(find.text('Hit 8'), findsOneWidget);
    // Discografia: álbuns, singles e EPs (EP pelo número de faixas).
    await tester.scrollUntilVisible(find.text('Discografia'), 200);
    await tester.pumpAndSettle();
    expect(find.text('Nuvem Doce'), findsOneWidget);
    await tester.ensureVisible(find.text('Ver mais').last);
    await tester.tap(find.text('Ver mais').last);
    await tester.pumpAndSettle();
    expect(online.releasesAsked, [
      ('spotify:artist:mb', ReleaseGroup.album, 1),
    ]);
    expect(find.text('Segundo Álbum'), findsOneWidget);
    await tester.tap(find.text('Singles e EPs'));
    await tester.pumpAndSettle();
    expect(find.text('2024 • Single'), findsOneWidget);
    expect(find.text('2024 • EP'), findsOneWidget);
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
      find.textContaining('Não consegui falar com o Spotify'),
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

  testWidgets('os idiomas ficam numa pastinha que abre ao tocar', (
    tester,
  ) async {
    await pumpApp(tester, phone);
    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    // Fechada: nada de amontoado de idiomas.
    expect(find.text('English · inglês'), findsNothing);
    expect(
      find.byIcon(Icons.folder_rounded),
      findsNWidgets(2),
    ); // idiomas e fontes

    await tester.tap(find.text('Toque para ver os idiomas'));
    await tester.pumpAndSettle();
    expect(find.text('42 idiomas'), findsOneWidget);
    expect(find.text('한국어 · coreano'), findsOneWidget);
    expect(find.text('ייִדיש · iídiche'), findsOneWidget);
    expect(find.text('Avañe\'ẽ · guarani'), findsOneWidget);
    expect(find.text('Nheengatu'), findsOneWidget);
    expect(find.text('toki pona'), findsOneWidget);
    await tester.tap(find.text('English · inglês'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsWidgets);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Discover'), findsOneWidget);
    // Escolher fecha a pastinha.
    expect(find.text('日本語 · Japanese'), findsNothing);

    await tester.tap(find.text('Tap to see the languages'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('日本語 · Japanese'));
    await tester.pumpAndSettle();
    expect(find.text('ホーム'), findsOneWidget);
    expect(find.text('みつける'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('settings.language'), 'ja');
  });

  testWidgets('árabe, hebraico e iídiche ficam da direita para a esquerda', (
    tester,
  ) async {
    for (final code in ['ar', 'he', 'yi', 'ko']) {
      await tester.pumpWidget(const SizedBox());
      await pumpApp(tester, phone, prefs: {'settings.language': code});
      final dir = Directionality.of(tester.element(find.byType(KawaiiNavBar)));
      expect(
        dir,
        code == 'ko' ? TextDirection.ltr : TextDirection.rtl,
        reason: code,
      );
    }
  });

  for (final size in [phone, desktop]) {
    testWidgets('todas as abas abrem em todos os idiomas sem estourar '
        '(${size == phone ? 'celular' : 'computador'})', (tester) async {
      for (final code in supportedLanguageCodes) {
        await tester.pumpWidget(const SizedBox());
        await pumpApp(tester, size, prefs: {'settings.language': code});
        final ctx = tester.element(find.byType(Shell));
        ctx.read<LibraryService>().addPaths([
          '/m/Pipoca Lunar - Nuvem de Algodão.mp3',
          '/m/Mochi - Chá de Morango.mp3',
        ]);
        await tester.pumpAndSettle();
        for (final tab in [
          'Início',
          'Descobrir',
          'Buscar',
          'Biblioteca',
          'Ajustes',
        ]) {
          final label = translate(code, tab);
          await tester.tap(
            find
                .byWidgetPredicate(
                  (w) =>
                      w is Semantics &&
                      w.properties.button == true &&
                      w.properties.label == label,
                )
                .first,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: '$code $tab');
        }
        await tester.tap(
          find.text(translate(code, 'Toque para ver os idiomas')),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$code idiomas');
        // Nenhum nome de idioma cortado com "…" (no computador; no teste
        // do celular a letra de teste é bem mais larga que a de verdade).
        for (final chip
            in size == phone
                ? const <RenderParagraph>[]
                : tester.renderObjectList<RenderParagraph>(
                    find.descendant(
                      of: find.byType(KawaiiChip),
                      matching: find.byType(RichText),
                    ),
                  )) {
          expect(
            chip.didExceedMaxLines,
            isFalse,
            reason: '$code: ${chip.text.toPlainText()}',
          );
        }
      }
    });
  }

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

  testWidgets('Ajustes: Spotify, com o Client ID guardado', (tester) async {
    final spotify = FakeRemote();
    await pumpApp(tester, phone, spotify: spotify);
    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Client ID do Spotify'));
    await tester.enterText(find.byType(TextField).first, ' abc123 ');
    await tester.pumpAndSettle();
    final ctx = tester.element(find.byType(KawaiiNavBar));
    expect(ctx.read<SettingsService>().spotifyClientId, 'abc123');
    // As músicas online tocam pelo Spotify.
    final player = ctx.read<PlayerService>();
    expect(player.remote, same(spotify));
    player.playQueue([Song.online(videoId: 'v', title: 'T', artist: 'A')]);
    await tester.pumpAndSettle();
    expect(spotify.played, ['v']);
  });

  testWidgets('sem o app do Spotify (Windows), não toca e explica', (
    tester,
  ) async {
    await pumpApp(tester, phone);
    final ctx = tester.element(find.byType(KawaiiNavBar));
    final player = ctx.read<PlayerService>();
    player.playQueue([Song.online(videoId: 'v', title: 'T', artist: 'A')]);
    await tester.pumpAndSettle();
    expect(player.lastError.toString(), contains('só tocam no Android'));
  });

  testWidgets('Ajustes: ver o registro (log) e copiar', (tester) async {
    appLog
      ..clear()
      ..add('Spotify', 'mandei tocar spotify:track:abc');
    await pumpApp(tester, phone, spotify: FakeRemote());
    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    await scrollSettingsTo(tester, find.text('Ver registro (log)'));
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

  testWidgets('busca do Spotify: melhor resultado, músicas e álbuns', (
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
    final spotify = FakeRemote();
    await pumpApp(tester, phone, online: online, spotify: spotify);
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
    expect(spotify.played, ['v1']);

    // Abre o álbum e toca.
    await tester.ensureVisible(find.text('Lover').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lover').first);
    await tester.pumpAndSettle();
    expect(find.byType(MusicPageScreen), findsOneWidget);
    expect(find.text('Paper Rings'), findsOneWidget);
    await tester.tap(find.text('Tocar'));
    await tester.pumpAndSettle();
    expect(spotify.played.last, 't1');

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

  testWidgets(
    'nova playlist: nome, busca no Spotify, ordem, tirar e sugestões',
    (tester) async {
      Song sp(String id, String title) => Song.online(
        videoId: 'spotify:track:$id',
        title: title,
        artist: 'Lua',
      );
      final online = FakeOnline()
        ..searchFor = {
          'lua': [sp('a', 'Algodão'), sp('b', 'Bolhas'), sp('c', 'Cereja')],
        }
        ..relatedTo = {
          'spotify:track:a': [sp('d', 'Docinho'), sp('b', 'Bolhas')],
          'spotify:track:b': [sp('d', 'Docinho')],
        };
      final spotify = FakeRemote();
      await pumpApp(tester, phone, online: online, spotify: spotify);
      await tester.tap(find.text('Biblioteca').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Playlists (0)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nova playlist'));
      await tester.pumpAndSettle();

      // Nome vazio avisa; ideia preenche.
      await tester.tap(find.text('Criar'));
      await tester.pump();
      expect(find.text('Dê um nome para a playlist.'), findsOneWidget);
      await tester.tap(find.text('Dia de chuva'));
      await tester.tap(find.text('Criar'));
      await tester.pumpAndSettle();

      // Abre a playlist já com a gaveta de pôr músicas.
      expect(find.byType(PlaylistPage), findsOneWidget);
      expect(find.text('Adicionar músicas'), findsWidgets);
      await tester.enterText(find.byType(TextField), 'lua');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(find.text('No Spotify'), findsOneWidget);
      for (final t in ['Algodão', 'Bolhas', 'Cereja']) {
        await tester.tap(
          find.descendant(
            of: find
                .ancestor(of: find.text(t), matching: find.byType(Row))
                .first,
            matching: find.byIcon(Icons.add_circle_outline_rounded),
          ),
        );
        await tester.pump();
      }
      expect(find.text('3 novas em "Dia de chuva"'), findsOneWidget);
      await tester.tap(find.text('Pronto'));
      await tester.pumpAndSettle();

      final ctx = tester.element(find.byType(PlaylistPage));
      final lib = ctx.read<LibraryService>();
      List<String> titles() =>
          lib.playlist('Dia de chuva').map((s) => s.title).toList();
      expect(titles(), ['Algodão', 'Bolhas', 'Cereja']);
      expect(find.text('3 músicas'), findsOneWidget);

      // Sugestões: parecidas, sem repetir as que já estão.
      await tester.scrollUntilVisible(find.text('Docinho'), 200);
      expect(find.text('Sugestões para esta playlist'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find
              .ancestor(of: find.text('Docinho'), matching: find.byType(Row))
              .first,
          matching: find.byIcon(Icons.add_circle_outline_rounded),
        ),
      );
      await tester.pumpAndSettle();
      expect(titles(), ['Algodão', 'Bolhas', 'Cereja', 'Docinho']);

      // Tirar deslizando, e desfazer.
      await tester.scrollUntilVisible(find.text('Bolhas'), -200);
      await tester.drag(find.text('Bolhas'), const Offset(-500, 0));
      await tester.pumpAndSettle();
      expect(titles(), ['Algodão', 'Cereja', 'Docinho']);
      await tester.tap(find.text('Desfazer'));
      await tester.pumpAndSettle();
      expect(titles(), ['Algodão', 'Bolhas', 'Cereja', 'Docinho']);

      // Renomear.
      await tester.tap(find.byTooltip('Renomear playlist'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Chuvinha');
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();
      expect(lib.playlistNames, ['Chuvinha']);
      expect(find.text('Chuvinha'), findsOneWidget);

      // Tocar toca a playlist inteira.
      await tester.tap(find.byTooltip('Tocar').first);
      await tester.pumpAndSettle();
      expect(spotify.played.first, 'spotify:track:a');
    },
  );

  testWidgets('pôr numa playlist mostra onde a música já está', (tester) async {
    final online = FakeOnline(
      results: [Song.online(videoId: 'v1', title: 'Anti-Hero', artist: 'T')],
    );
    await pumpApp(tester, phone, online: online, spotify: FakeRemote());
    final ctx = tester.element(find.byType(KawaiiNavBar));
    final lib = ctx.read<LibraryService>();
    final song = Song.online(videoId: 'v1', title: 'Anti-Hero', artist: 'T');
    lib
      ..createPlaylist('Já tem')
      ..createPlaylist('Outra')
      ..addToPlaylist('Já tem', song);
    unawaited(showAddToPlaylist(ctx, song));
    await tester.pumpAndSettle();
    // Só a que já tem a música ganha o ✓.
    expect(
      find.descendant(
        of: find.ancestor(
          of: find.text('Já tem'),
          matching: find.byType(ListTile),
        ),
        matching: find.byIcon(Icons.check_circle_rounded),
      ),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    await tester.tap(find.text('Já tem'));
    await tester.pumpAndSettle();
    expect(find.text('Já estava em "Já tem".'), findsOneWidget);
    expect(lib.playlist('Já tem'), hasLength(1));
  });
}
