import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/l10n.dart';
import 'screens/shell.dart';
import 'services/audio_backend.dart';
import 'services/discover_service.dart';
import 'services/equalizer_service.dart';
import 'services/history_service.dart';
import 'services/library_service.dart';
import 'services/lyrics_service.dart';
import 'services/media_handler.dart';
import 'services/session_keeper.dart';
import 'widgets/ui_scale.dart';
import 'services/online_music.dart';
import 'services/player_service.dart';
import 'services/remote_player.dart';
import 'services/spotify_catalog.dart';
import 'services/spotify_desktop.dart';
import 'services/spotify_remote.dart';
import 'services/settings_service.dart';
import 'theme/kawaii_theme.dart';
import 'widgets/player_widgets.dart'
    show appNavigator, openPlayerFromNotification;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();

  // Android: ExoPlayer com equalizador + notificação/tela de bloqueio, para
  // tocar com a tela apagada. Windows: audioplayers.
  final android = !kIsWeb && Platform.isAndroid;
  final AudioBackend audio = android
      ? JustAudioBackend()
      : AudioplayersBackend();
  KawaiiMediaHandler? media;
  if (android) {
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
    media = await startMediaHandler();
    // Tocar na notificação da música abre a tela "Tocando agora".
    if (media != null) {
      AudioService.notificationClicked
          .where((clicked) => clicked)
          .listen((_) => openPlayerFromNotification());
    }
  }

  // Músicas online: o catálogo do Spotify, tocando pelo app do Spotify. No
  // Android pelo kit oficial; no Windows pela API oficial (o app do Spotify
  // do computador toca e o KawaiiSongs manda).
  String clientId() {
    final id = SettingsService.spotifyClientIdIn(prefs);
    return id.isNotEmpty ? id : spotifyDefaultClientId;
  }

  SpotifyRemote? spotify;
  OnlineMusic? online;
  if (!kIsWeb && Platform.isWindows) {
    final bridge = DesktopSpotifyBridge();
    spotify = SpotifyRemote(clientId: clientId, bridge: bridge, prefs: prefs);
    bridge.remote = spotify;
    online = SpotifyCatalog(spotify);
  } else if (android) {
    spotify = SpotifyRemote(
      prefs: prefs,
      inFront: () =>
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed,
      toFront: () async {
        try {
          await const MethodChannel('kawaii/app').invokeMethod('toFront');
        } catch (_) {}
      },
      clientId: clientId,
    );
    online = SpotifyCatalog(spotify);
  }

  runApp(
    KawaiiSongsApp(
      prefs: prefs,
      audio: audio,
      mediaHandler: media,
      sessionKeeper: media == null ? null : SessionKeeper(JustAudioSilence()),
      online: online,
      spotify: spotify,
      lyricsSources: [const LocalLrcSource(), LrcLibSource()],
    ),
  );
  // Acorda o Spotify por trás logo que o app abre (e quando volta para
  // ele), para a música começar rápido quando a pessoa tocar.
  if (spotify != null && android) {
    final s = spotify;
    Future<void>.delayed(const Duration(seconds: 2), s.warmUp);
    AppLifecycleListener(onResume: () => s.warmUp().ignore());
  }
}

class KawaiiSongsApp extends StatelessWidget {
  const KawaiiSongsApp({
    super.key,
    required this.prefs,
    required this.audio,
    this.online,
    this.lyricsSources = const [],
    this.mediaHandler,
    this.sessionKeeper,
    this.spotify,
  });

  /// O app do Spotify, que toca as músicas online (null fora do Android).
  final RemotePlayer? spotify;

  final SharedPreferences prefs;
  final AudioBackend audio;
  final OnlineMusic? online;

  /// Onde procurar letras (na ordem). Vazio nos testes.
  final List<LyricsSource> lyricsSources;

  /// Controles fora do app (notificação, tela de bloqueio). Só no Android.
  final KawaiiMediaHandler? mediaHandler;

  /// Deixa a notificação do KawaiiSongs como a principal (Android).
  final SessionKeeper? sessionKeeper;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<OnlineMusic?>.value(value: online),
        Provider<RemotePlayer?>.value(value: spotify),
        ChangeNotifierProvider(create: (_) => SettingsService(prefs)),
        ChangeNotifierProvider(create: (_) => LibraryService(prefs)),
        ChangeNotifierProvider(create: (_) => HistoryService(prefs)),
        ChangeNotifierProvider(
          create: (ctx) => DiscoverService(
            prefs,
            history: ctx.read<HistoryService>(),
            library: ctx.read<LibraryService>(),
            online: online,
          ),
        ),
        ChangeNotifierProvider(create: (_) => LyricsService(lyricsSources)),
        ChangeNotifierProvider(
          create: (_) => EqualizerService(prefs, audio.equalizer),
        ),
        ChangeNotifierProvider(
          create: (ctx) {
            final library = ctx.read<LibraryService>();
            final history = ctx.read<HistoryService>();
            final player = PlayerService(
              audio,
              online: online,
              prefs: prefs,
              onSongStarted: (s) {
                library.markPlayed(s);
                history.recordStart(s);
              },
              onSongEnded: history.recordEnd,
            );
            mediaHandler?.attach(player);
            sessionKeeper?.attach(player);
            player.remote = spotify;
            return player;
          },
        ),
      ],
      child: Consumer<SettingsService>(
        builder: (context, settings, _) {
          // "Do aparelho": o idioma do celular, se tivermos tradução.
          final code = resolveLanguage(
            settings.language,
            WidgetsBinding.instance.platformDispatcher.locale,
          );
          return MaterialApp(
            title: 'KawaiiSongs',
            navigatorKey: appNavigator,
            debugShowCheckedModeBanner: false,
            theme: buildKawaiiTheme(settings.palette),
            themeAnimationDuration: const Duration(milliseconds: 650),
            themeAnimationCurve: Curves.easeInOutCubic,
            // O idioma dos botões do sistema e a direção (hebraico, iídiche e
            // árabe leem da direita para a esquerda).
            locale: AppLanguage.byCode(code).material,
            supportedLocales: materialLocales,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            builder: (context, child) {
              final rtl = AppLanguage.byCode(code).rtl;
              return UiScale(
                scale: settings.uiSize.scale,
                child: FontRefresh(
                  fontId: settings.font.id,
                  child: LangScope(
                    code: code,
                    child: Directionality(
                      textDirection: rtl
                          ? TextDirection.rtl
                          : TextDirection.ltr,
                      child: child!,
                    ),
                  ),
                ),
              );
            },
            home: const Shell(),
          );
        },
      ),
    );
  }
}
