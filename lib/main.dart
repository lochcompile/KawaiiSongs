import 'dart:io';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/l10n.dart';
import 'screens/shell.dart';
import 'services/account_service.dart';
import 'services/audio_backend.dart';
import 'services/discover_service.dart';
import 'services/equalizer_service.dart';
import 'services/google_account.dart';
import 'services/history_service.dart';
import 'services/library_service.dart';
import 'services/lyrics_service.dart';
import 'services/media_handler.dart';
import 'services/online_music.dart';
import 'services/player_service.dart';
import 'services/remote_player.dart';
import 'services/spotify_catalog.dart';
import 'services/spotify_remote.dart';
import 'services/ytmusic_app_remote.dart';
import 'services/settings_service.dart';
import 'theme/kawaii_theme.dart';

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
  }

  // Músicas online: busca do YouTube Music; no modo Spotify, busca e toca
  // pelo Spotify (só no Android, onde existem os apps oficiais).
  final youtube = YouTubeMusicSource();
  OnlineMusic online = youtube;
  var remotes = const <PlayVia, RemotePlayer>{};
  if (Platform.isAndroid) {
    final spotify = SpotifyRemote(
      clientId: () {
        final id = SettingsService.spotifyClientIdIn(prefs);
        return id.isNotEmpty ? id : spotifyDefaultClientId;
      },
    );
    remotes = {
      PlayVia.spotify: spotify,
      PlayVia.youtubeMusic: YtMusicAppRemote(),
    };
    online = RoutedOnline(
      youtube,
      SpotifyCatalog(spotify),
      useSpotify: () => SettingsService.playViaIn(prefs) == PlayVia.spotify,
    );
  }

  runApp(
    KawaiiSongsApp(
      prefs: prefs,
      audio: audio,
      mediaHandler: media,
      online: online,
      remotes: remotes,
      lyricsSources: [const LocalLrcSource(), LrcLibSource()],
      googleLogin: platformGoogleLogin(),
    ),
  );
}

class KawaiiSongsApp extends StatelessWidget {
  const KawaiiSongsApp({
    super.key,
    required this.prefs,
    required this.audio,
    this.online,
    this.lyricsSources = const [],
    this.googleLogin = const NoGoogleLogin(),
    this.googleHttp,
    this.mediaHandler,
    this.remotes = const {},
  });

  /// Apps oficiais que tocam as músicas online (Spotify, YouTube Music).
  final Map<PlayVia, RemotePlayer> remotes;

  final SharedPreferences prefs;
  final AudioBackend audio;
  final OnlineMusic? online;

  /// Onde procurar letras (na ordem). Vazio nos testes.
  final List<LyricsSource> lyricsSources;

  /// Login com Google para trazer playlists do YouTube Music.
  final GoogleLogin googleLogin;

  /// Cliente HTTP da API do YouTube (os testes passam um falso).
  final http.Client? googleHttp;

  /// Controles fora do app (notificação, tela de bloqueio). Só no Android.
  final KawaiiMediaHandler? mediaHandler;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<OnlineMusic?>.value(value: online),
        Provider<Map<PlayVia, RemotePlayer>>.value(value: remotes),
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
          create: (ctx) => AccountService(
            googleLogin,
            ctx.read<LibraryService>(),
            client: googleHttp,
          ),
        ),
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
              onSongStarted: (s) {
                library.markPlayed(s);
                history.recordStart(s);
              },
              onSongEnded: history.recordEnd,
            );
            mediaHandler?.attach(player);
            // Por onde tocar as músicas online: segue o que está em Ajustes.
            final settings = ctx.read<SettingsService>();
            void sync() => player.remote = remotes[settings.playVia];
            sync();
            settings.addListener(sync);
            return player;
          },
        ),
      ],
      child: Consumer<SettingsService>(
        builder: (context, settings, _) => MaterialApp(
          title: 'KawaiiSongs',
          debugShowCheckedModeBanner: false,
          theme: buildKawaiiTheme(settings.palette),
          themeAnimationDuration: const Duration(milliseconds: 650),
          themeAnimationCurve: Curves.easeInOutCubic,
          // "Do aparelho": null deixa o Flutter escolher pelo celular.
          locale: settings.language == AppLanguage.system
              ? null
              : Locale(settings.language.code),
          supportedLocales: [for (final c in supportedLanguageCodes) Locale(c)],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (context, child) {
            final code = resolveLanguage(
              settings.language,
              Localizations.maybeLocaleOf(context),
            );
            // Os títulos do YouTube Music ("Álbuns") vêm no mesmo idioma.
            online?.language = code;
            return LangScope(code: code, child: child!);
          },
          home: const Shell(),
        ),
      ),
    );
  }
}
