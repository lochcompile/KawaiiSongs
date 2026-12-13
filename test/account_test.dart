import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:kawaii_songs/main.dart';
import 'package:kawaii_songs/screens/account_page.dart';
import 'package:kawaii_songs/services/account_service.dart';
import 'package:kawaii_songs/services/google_account.dart';
import 'package:kawaii_songs/services/library_service.dart';
import 'package:kawaii_songs/services/youtube_library.dart';
import 'package:kawaii_songs/widgets/doodle.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

Future<LibraryService> newLibrary() async {
  SharedPreferences.setMockInitialValues({});
  return LibraryService(await SharedPreferences.getInstance());
}

void main() {
  test('entende a duração no formato do YouTube', () {
    expect(
      parseIsoDuration('PT3M25S'),
      const Duration(minutes: 3, seconds: 25),
    );
    expect(parseIsoDuration('PT1H2S'), const Duration(hours: 1, seconds: 2));
    expect(parseIsoDuration('PT45S'), const Duration(seconds: 45));
    expect(parseIsoDuration('P0D'), Duration.zero);
    expect(parseIsoDuration('3 minutos'), isNull);
    expect(parseIsoDuration(null), isNull);
  });

  group('API do YouTube', () {
    test('lê canal, playlists e músicas (pulando vídeos apagados)', () async {
      final login = FakeGoogleLogin()..signedIn = true;
      final log = <String>[];
      final api = YouTubeLibraryApi(
        login.accessToken,
        client: fakeYouTube(log: log),
      );
      final ch = await api.myChannel();
      expect(ch!.title, 'Canal da Mamãe');
      expect(ch.likesId, 'LL');

      final lists = await api.myPlaylists();
      expect(lists.map((p) => p.title), ['Para cozinhar', 'Sertanejo']);
      expect(lists.first.count, 3);

      final pages = <int>[];
      final songs = await api.playlistSongs('PL1', onProgress: pages.add);
      expect(songs.map((s) => s.title), ['Bolo de Cenoura', 'Café Quentinho']);
      expect(songs.first.videoId, 'c1');
      expect(songs.first.artist, 'Cozinha Musical');
      expect(songs.first.duration, const Duration(minutes: 3, seconds: 5));
      expect(songs.first.thumbnail, 'https://i.ytimg.com/c1.jpg');
      expect(pages, [1, 2]);
      // Duas páginas da playlist e uma busca de durações.
      expect(log.where((l) => l.startsWith('playlistItems')), hasLength(2));
      expect(log.where((l) => l.startsWith('videos')), hasLength(1));
    });

    test('limpa títulos e artistas de vídeos de música', () async {
      final login = FakeGoogleLogin()..signedIn = true;
      final api = YouTubeLibraryApi(login.accessToken, client: fakeYouTube());
      final songs = await api.playlistSongs('LL');
      expect(songs.first.title, 'Fofura');
      expect(songs.first.artist, 'Banda Fofa');
    });

    test('token vencido: pede outro e tenta de novo uma vez', () async {
      final login = FakeGoogleLogin()..signedIn = true;
      final seen = <String?>[];
      final api = YouTubeLibraryApi(
        login.accessToken,
        client: MockClient((req) async {
          seen.add(req.headers['Authorization']);
          return seen.length == 1
              ? Response('{}', 401)
              : Response('{"items": []}', 200);
        }),
      );
      expect(await api.myChannel(), isNull);
      expect(seen, ['Bearer token-0', 'Bearer token-1']);
    });

    test('cota acabou vira mensagem amigável', () async {
      final login = FakeGoogleLogin()..signedIn = true;
      final api = YouTubeLibraryApi(
        login.accessToken,
        client: fakeYouTube(quota: true),
      );
      expect(
        () => api.myPlaylists(),
        throwsA(
          isA<YouTubeApiException>().having(
            (e) => e.message,
            'message',
            contains('limite diário'),
          ),
        ),
      );
    });
  });

  group('conta', () {
    test('sem as chaves do Google, o login fica desligado', () async {
      final a = AccountService(
        FakeGoogleLogin(available: false),
        await newLibrary(),
      );
      expect(a.state, AccountState.unavailable);
      await a.signIn();
      expect(a.state, AccountState.unavailable);
    });

    test('entra, lista curtidas + playlists e traz tudo', () async {
      final lib = await newLibrary();
      final a = AccountService(FakeGoogleLogin(), lib, client: fakeYouTube());
      await a.signIn();
      expect(a.state, AccountState.signedIn);
      expect(a.user!.name, 'Canal da Mamãe');
      expect(a.playlists.map((p) => p.title), [
        'Músicas curtidas',
        'Para cozinhar',
        'Sertanejo',
      ]);
      expect(a.playlists.first.isLikes, isTrue);

      final total = await a.importAll();
      expect(total, 5);
      expect(a.error, isNull);
      // Curtidas viram curtidas, na mesma ordem (a primeira é a mais recente).
      expect(lib.likedSongs.map((s) => s.title), ['Fofura', 'Outra Curtida']);
      expect(lib.playlistNames, ['Para cozinhar', 'Sertanejo']);
      expect(lib.playlist('Para cozinhar').map((s) => s.title), [
        'Bolo de Cenoura',
        'Café Quentinho',
      ]);
      expect(lib.playlist('Sertanejo').single.isOnline, isTrue);
      expect(a.progressFor(a.playlists[1]).added, 2);

      // Trazer de novo não duplica nada.
      expect(await a.importPlaylist(a.playlists[1]), 0);
      expect(lib.playlist('Para cozinhar'), hasLength(2));
    });

    test('o que foi trazido fica guardado depois de fechar o app', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final a = AccountService(
        FakeGoogleLogin(),
        LibraryService(prefs),
        client: fakeYouTube(),
      );
      await a.signIn();
      await a.importAll();
      final reopened = LibraryService(prefs);
      expect(reopened.likedSongs, hasLength(2));
      expect(reopened.playlist('Sertanejo').single.title, 'Moda de Viola');
    });

    test('desistir do login volta ao começo sem erro', () async {
      final a = AccountService(
        FakeGoogleLogin(cancel: true),
        await newLibrary(),
        client: fakeYouTube(),
      );
      await a.signIn();
      expect(a.state, AccountState.signedOut);
      expect(a.error, isNull);
    });

    test('cancelar enquanto espera o navegador ignora a resposta', () async {
      final login = FakeGoogleLogin()..hold = Completer();
      final a = AccountService(
        login,
        await newLibrary(),
        client: fakeYouTube(),
      );
      final pending = a.signIn();
      expect(a.state, AccountState.signingIn);
      a.cancelSignIn();
      expect(a.state, AccountState.signedOut);
      login.hold!.complete();
      await pending;
      expect(a.state, AccountState.signedOut);
    });

    test('Acesso bloqueado do Google: explica e mostra o detalhe', () async {
      final a = AccountService(
        FakeGoogleLogin(deny: true),
        await newLibrary(),
        client: fakeYouTube(),
      );
      await a.signIn();
      expect(a.state, AccountState.signedOut);
      expect(a.error.toString(), contains('mae@example.com'));
      expect(a.error.toString(), contains('Usuários de teste'));
      expect(a.errorDetail, 'canceled');
    });

    test('conta sem canal entra mesmo assim e explica', () async {
      final a = AccountService(
        FakeGoogleLogin(),
        await newLibrary(),
        client: fakeYouTube(noChannel: true),
      );
      await a.signIn();
      expect(a.state, AccountState.signedIn);
      expect(a.user!.name, 'Mamãe');
      expect(a.playlists, isEmpty);
      expect(a.error.toString(), contains('canal'));
    });

    test('erro da API aparece e não trava a tela', () async {
      final a = AccountService(
        FakeGoogleLogin(),
        await newLibrary(),
        client: fakeYouTube(quota: true),
      );
      await a.signIn();
      expect(a.state, AccountState.signedIn);
      expect(a.error.toString(), contains('limite diário'));
      expect(a.loadingPlaylists, isFalse);
    });
  });

  testWidgets('trazer do YouTube Music pela biblioteca', (tester) async {
    kawaiiMotion = false;
    SharedPreferences.setMockInitialValues({'settings.language': 'pt'});
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(400, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      KawaiiSongsApp(
        prefs: prefs,
        audio: FakeAudio(),
        online: FakeOnline(),
        googleLogin: FakeGoogleLogin(),
        googleHttp: fakeYouTube(),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Biblioteca'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Trazer do YouTube Music'));
    await tester.pumpAndSettle();
    expect(find.byType(AccountPage), findsOneWidget);

    await tester.tap(find.text('Entrar com Google'));
    await tester.pumpAndSettle();
    expect(find.text('Canal da Mamãe'), findsOneWidget);
    expect(find.text('Para cozinhar'), findsOneWidget);

    await tester.tap(find.text('Trazer tudo'));
    await tester.pumpAndSettle();
    expect(find.text('5 músicas chegaram!'), findsOneWidget);
    expect(find.text('2 músicas novas'), findsNWidgets(2));

    final lib = tester.element(find.byType(AccountPage)).read<LibraryService>();
    expect(lib.playlistNames, ['Para cozinhar', 'Sertanejo']);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('app montado sem chaves explica como ligar o login', (
    tester,
  ) async {
    kawaiiMotion = false;
    SharedPreferences.setMockInitialValues({'settings.language': 'pt'});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      KawaiiSongsApp(prefs: prefs, audio: FakeAudio(), online: FakeOnline()),
    );
    await tester.pump();
    openAccount(tester.element(find.byType(Scaffold).first));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('montada sem as chaves do Google'),
      findsOneWidget,
    );
    expect(find.text('Entrar com Google'), findsNothing);
    expect(const NoGoogleLogin().available, isFalse);
  });
}
