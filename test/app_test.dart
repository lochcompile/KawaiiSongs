import 'package:flutter_test/flutter_test.dart';
import 'package:kawaii_songs/main.dart';
import 'package:kawaii_songs/screens/player_page.dart';
import 'package:kawaii_songs/services/library_service.dart';
import 'package:kawaii_songs/services/settings_service.dart';
import 'package:kawaii_songs/theme/kawaii_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

Future<void> pumpApp(WidgetTester tester, Size size, {Map<String, Object> prefs = const {}}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final p = await SharedPreferences.getInstance();
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(KawaiiSongsApp(prefs: p, audio: FakeAudio()));
  await tester.pump();
}

const phone = Size(400, 860);
const desktop = Size(1366, 860);

void main() {
  testWidgets('biblioteca vazia mostra a coelhinha e o botão de adicionar', (tester) async {
    await pumpApp(tester, phone);
    expect(find.text('Sua biblioteca está vazia'), findsOneWidget);
    expect(find.text('Adicionar músicas'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('tocar uma música abre o mini player e o player cheio', (tester) async {
    await pumpApp(tester, phone);
    final ctx = tester.element(find.byType(NavigationBar));
    ctx.read<LibraryService>().addPaths(['/m/Pipoca Lunar - Nuvem de Algodão.mp3', '/m/Mochi - Chá das Cinco.mp3']);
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
    await tester.tap(find.text('Temas'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Coelhinho da Meia-Noite'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Coelhinho da Meia-Noite'));
    await tester.pumpAndSettle();
    final ctx = tester.element(find.byType(NavigationBar));
    expect(ctx.read<SettingsService>().palette.id, KawaiiThemes.meiaNoite.id);
    expect(Theme.of(ctx).scaffoldBackgroundColor, KawaiiThemes.meiaNoite.bg);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('settings.theme'), 'meianoite');
  });

  testWidgets('tela larga usa o layout de computador', (tester) async {
    await pumpApp(tester, desktop);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('Escolha uma música fofa!'), findsOneWidget);
    expect(find.text('Biblioteca'), findsOneWidget);
  });

  testWidgets('todos os temas desenham sem erro nos dois layouts', (tester) async {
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
}
