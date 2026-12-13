import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/shell.dart';
import 'services/audio_backend.dart';
import 'services/library_service.dart';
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
    ),
  );
}

class KawaiiSongsApp extends StatelessWidget {
  const KawaiiSongsApp({
    super.key,
    required this.prefs,
    required this.audio,
    this.online,
  });

  final SharedPreferences prefs;
  final AudioBackend audio;
  final OnlineMusic? online;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<OnlineMusic?>.value(value: online),
        ChangeNotifierProvider(create: (_) => SettingsService(prefs)),
        ChangeNotifierProvider(create: (_) => LibraryService(prefs)),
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
