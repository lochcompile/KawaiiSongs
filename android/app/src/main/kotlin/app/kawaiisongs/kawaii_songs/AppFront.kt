package app.kawaiisongs.kawaii_songs

import android.app.Activity
import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.Settings
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/// Traz o KawaiiSongs de volta para a frente quando o app do Spotify se
/// abre por cima dele (o Spotify deve tocar só por trás). O Android pode
/// não deixar (regras de abrir telas em segundo plano): aí nada acontece.
object AppFront {
    const val CHANNEL = "kawaii/app"

    fun handle(activity: Activity, call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "toFront" -> result.success(toFront(activity))
            "spotifyNotifications" -> result.success(spotifyNotifications(activity))
            else -> result.notImplemented()
        }
    }

    /// Abre os ajustes de notificação do app do Spotify (para a pessoa
    /// esconder a notificação dele, se quiser). Não muda nada sozinho.
    private fun spotifyNotifications(activity: Activity): Boolean {
        val pkg = "com.spotify.music"
        val tries = listOf(
            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                .putExtra(Settings.EXTRA_APP_PACKAGE, pkg),
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                .setData(Uri.fromParts("package", pkg, null)),
        )
        for (intent in tries) {
            try {
                activity.startActivity(intent)
                return true
            } catch (e: Exception) {
                // tenta o próximo
            }
        }
        return false
    }

    private fun toFront(activity: Activity): Boolean = try {
        val am = activity.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        am.moveTaskToFront(activity.taskId, 0)
        true
    } catch (e: Exception) {
        try {
            activity.startActivity(
                Intent(activity, MainActivity::class.java).addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT,
                ),
            )
            true
        } catch (e2: Exception) {
            false
        }
    }
}
