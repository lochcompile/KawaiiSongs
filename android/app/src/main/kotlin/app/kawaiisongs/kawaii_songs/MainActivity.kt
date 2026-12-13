package app.kawaiisongs.kawaii_songs

import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// AudioServiceActivity: a mesma FlutterActivity, ligada ao serviço de mídia
// que deixa a música tocando com a tela apagada.
class MainActivity : AudioServiceActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, KawaiiEqualizer.CHANNEL)
            .setMethodCallHandler(KawaiiEqualizer::handle)
        val ytMusic = YtMusicApp(applicationContext)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, YtMusicApp.CHANNEL)
            .setMethodCallHandler(ytMusic::handle)
    }
}
