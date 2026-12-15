package app.kawaiisongs.kawaii_songs

import android.content.Intent
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// AudioServiceActivity: a mesma FlutterActivity, ligada ao serviço de mídia
// que deixa a música tocando com a tela apagada.
class MainActivity : AudioServiceActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, KawaiiEqualizer.CHANNEL)
            .setMethodCallHandler(KawaiiEqualizer::handle)
        MethodChannel(messenger, SpotifyLogin.CHANNEL)
            .setMethodCallHandler { call, result -> SpotifyLogin.handle(this, call, result) }
        MethodChannel(messenger, AppFront.CHANNEL)
            .setMethodCallHandler { call, result -> AppFront.handle(this, call, result) }
    }

    // A resposta do login do Spotify (SpotifyLogin.kt) volta por aqui.
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (SpotifyLogin.onActivityResult(requestCode, resultCode, data)) return
        super.onActivityResult(requestCode, resultCode, data)
    }
}
