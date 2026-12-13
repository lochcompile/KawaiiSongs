import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/shell.dart';
import 'services/account_service.dart';
import 'services/audio_backend.dart';
import 'services/google_account.dart';
import 'services/library_service.dart';
import 'services/lyrics_service.dart';
import 'services/online_music.dart';
import 'services/player_service.dart';
import 'services/settings_service.dart';
import 'theme/kawaii_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(
    KawaiiSongsApp(
      prefs: prefs,
      audio: AudioplayersBackend(),
      online: YouTubeMusicSource(),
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
  });

  final SharedPreferences prefs;
  final AudioBackend audio;
  final OnlineMusic? online;

  /// Onde procurar letras (na ordem). Vazio nos testes.
  final List<LyricsSource> lyricsSources;

  /// Login com Google para trazer playlists do YouTube Music.
  final GoogleLogin googleLogin;

  /// Cliente HTTP da API do YouTube (os testes passam um falso).
  final http.Client? googleHttp;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<OnlineMusic?>.value(value: online),
        ChangeNotifierProvider(create: (_) => SettingsService(prefs)),
        ChangeNotifierProvider(create: (_) => LibraryService(prefs)),
        ChangeNotifierProvider(create: (_) => LyricsService(lyricsSources)),
        ChangeNotifierProvider(
          create: (ctx) => AccountService(
            googleLogin,
            ctx.read<LibraryService>(),
            client: googleHttp,
          ),
        ),
        ChangeNotifierProvider(
          create: (ctx) => PlayerService(
            audio,
            online: online,
            onSongStarted: ctx.read<LibraryService>().markPlayed,
          ),
        ),
      ],
      child: Consumer<SettingsService>(
        builder: (context, settings, _) => MaterialApp(
          title: 'KawaiiSongs',
          debugShowCheckedModeBanner: false,
          theme: buildKawaiiTheme(settings.palette),
          themeAnimationDuration: const Duration(milliseconds: 650),
          themeAnimationCurve: Curves.easeInOutCubic,
          home: const Shell(),
        ),
      ),
    );
  }
}
