// Gera as capturas do README (docs/screenshots) com as fontes de verdade:
//   KAWAII_SCREENSHOTS=1 flutter test test/screenshots --update-goldens
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kawaii_songs/main.dart';
import 'package:kawaii_songs/models/lyrics.dart';
import 'package:kawaii_songs/models/song.dart';
import 'package:kawaii_songs/services/history_service.dart';
import 'package:kawaii_songs/services/library_service.dart';
import 'package:kawaii_songs/services/player_service.dart';
import 'package:kawaii_songs/theme/kawaii_theme.dart';
import 'package:kawaii_songs/widgets/doodle.dart';
import 'package:kawaii_songs/widgets/player_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes.dart';

const demo = [
  '/m/Pipoca Lunar - Nuvem de Algodão.mp3',
  '/m/Coelhinha Mochi - Chá das Cinco.mp3',
  '/m/Bolinho & Cia - Estrelinhas no Bolso.mp3',
  '/m/Mel de Morango - Cereja no Topo.mp3',
  '/m/Lua de Pelúcia - Soninho Bom.mp3',
  '/m/Pipoca Lunar - Pulinho Feliz.mp3',
];

/// Letra de exemplo (inventada) para as capturas mostrarem os balõezinhos.
final demoLyrics = parseLrc('''
[01:10.00]Guardei estrelinhas no bolso
[01:18.00]pra te dar quando a noite chegar
[01:26.00]Uma pra cada sonho bonito
[01:34.00]outra pro seu sorriso brilhar
[01:42.00]Pulinho, pulinho, lá vou eu
''', source: 'exemplo');

/// Sugestões de exemplo (inventadas) para a captura do Descobrir.
final suggestions = [
  for (final (i, (t, a)) in [
    ('Algodão-doce ao Luar', 'Nuvem Rosa'),
    ('Café com Chuvinha', 'Gatinho Lo-fi'),
    ('Pôr do Sol em Shibuya', 'Neon Pêssego'),
    ('Travesseiro de Nuvem', 'Soninho Bom'),
    ('Bicicleta de Verão', 'Mochi & Amigos'),
    ('Pirulito Estelar', 'Cometa Fofo'),
    ('Janela Aberta', 'Nuvem Rosa'),
    ('Manhã de Panqueca', 'Bolinho & Cia'),
  ].indexed)
    Song.online(
      videoId: 'demo$i',
      title: t,
      artist: a,
      duration: Duration(minutes: 3, seconds: 10 * i),
    ),
];

Future<void> loadFonts() async {
  for (final (family, asset) in [
    ('Fredoka', 'assets/fonts/Fredoka.ttf'),
    ('Nunito', 'assets/fonts/Nunito.ttf'),
    ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
  ]) {
    await (FontLoader(family)..addFont(rootBundle.load(asset))).load();
  }
}

Future<void> shoot(
  WidgetTester tester,
  KawaiiPalette t,
  Size size,
  double dpr,
  String name, {
  bool openPlayerPage = false,
  String? tab,
}) async {
  kawaiiMotion = false;
  SharedPreferences.setMockInitialValues({
    'settings.theme': t.id,
    'settings.language': 'pt',
  });
  final prefs = await SharedPreferences.getInstance();
  tester.view.physicalSize = size * dpr;
  tester.view.devicePixelRatio = dpr;
  addTearDown(tester.view.reset);
  final audio = FakeAudio();
  await tester.pumpWidget(
    KawaiiSongsApp(
      key: UniqueKey(),
      prefs: prefs,
      audio: audio,
      online: FakeOnline(results: suggestions),
      lyricsSources: [FakeLyricsSource(lyrics: demoLyrics)],
    ),
  );
  await tester.pump();
  final ctx = tester.element(find.byType(Scaffold).first);
  final lib = ctx.read<LibraryService>()..addPaths(demo);
  final songs = lib.songs;
  for (final s in songs.take(3)) {
    lib.toggleLike(s);
  }
  lib
    ..createPlaylist('Sonecas fofas')
    ..createPlaylist('Lo-fi de pelúcia')
    ..createPlaylist('Pulinhos!');
  for (final (i, s) in songs.indexed) {
    lib.addToPlaylist(
      ['Sonecas fofas', 'Lo-fi de pelúcia', 'Pulinhos!'][i % 3],
      s,
    );
  }
  final player = ctx.read<PlayerService>();
  if (tab != null) {
    // Um pouco de histórico para o Descobrir ter o que mostrar.
    await player.playQueue(songs, start: 4);
    await player.next();
    await player.next();
    ctx.read<HistoryService>()
      ..recordSearch('lofi fofinho')
      ..recordSearch('city pop');
  }
  await player.playQueue(songs, start: 2);
  audio
    ..emitDuration(const Duration(minutes: 3, seconds: 35))
    ..emitPosition(const Duration(minutes: 1, seconds: 30));
  await tester.pump();
  if (tab != null) {
    await tester.tap(find.text(tab).last);
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }
  if (openPlayerPage) {
    openPlayer(tester.element(find.byType(Scaffold).first));
  }
  // Os bichinhos pulam sem parar enquanto toca, então não dá para esperar "assentar".
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('../../docs/screenshots/$name.png'),
  );
}

void main() {
  final enabled = Platform.environment.containsKey('KAWAII_SCREENSHOTS');
  setUpAll(loadFonts);

  for (final t in KawaiiThemes.all) {
    testWidgets('captura ${t.id}', (tester) async {
      await shoot(tester, t, const Size(412, 892), 2, 'android-${t.id}-home');
      await shoot(
        tester,
        t,
        const Size(412, 892),
        2,
        'android-${t.id}-player',
        openPlayerPage: true,
      );
      await shoot(tester, t, const Size(1366, 820), 1.25, 'windows-${t.id}');
      if (t == KawaiiThemes.morango) {
        await shoot(
          tester,
          t,
          const Size(412, 892),
          2,
          'android-${t.id}-descobrir',
          tab: 'Descobrir',
        );
      }
    }, skip: !enabled);
  }
}
