package app.kawaiisongs.kawaii_songs

import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.media.MediaMetadata
import android.media.session.MediaController
import android.media.session.MediaSessionManager
import android.media.session.PlaybackState
import android.net.Uri
import android.os.SystemClock
import android.provider.Settings
import android.service.notification.NotificationListenerService
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Só existe para o Android deixar o KawaiiSongs ver e controlar o que outro
 * app está tocando (a permissão "Acesso às notificações"). Não lê nenhuma
 * notificação.
 */
class KawaiiMediaListener : NotificationListenerService()

/**
 * Toca pelo app oficial do YouTube Music (com a conta Premium da pessoa) e
 * acompanha o que ele está tocando, pelos controles de mídia do Android.
 */
class YtMusicApp(private val context: Context) {
    companion object {
        const val CHANNEL = "app.kawaiisongs/ytmusic_app"
        const val PACKAGE = "com.google.android.apps.youtube.music"
    }

    fun handle(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "isInstalled" -> result.success(isInstalled())
                "hasAccess" -> result.success(hasAccess())
                "openAccessSettings" -> {
                    context.startActivity(
                        Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
                            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    )
                    result.success(true)
                }
                "play" -> result.success(play(call.argument<String>("videoId")!!))
                "pause" -> result.success(control { it.transportControls.pause() })
                "resume" -> result.success(control { it.transportControls.play() })
                "seek" -> {
                    val ms = (call.argument<Number>("ms") ?: 0).toLong()
                    result.success(control { it.transportControls.seekTo(ms) })
                }
                "state" -> result.success(state())
                else -> result.notImplemented()
            }
        } catch (e: SecurityException) {
            result.error("no_access", e.message, null)
        } catch (e: Exception) {
            result.error("failed", e.toString(), null)
        }
    }

    private fun isInstalled(): Boolean = try {
        context.packageManager.getPackageInfo(PACKAGE, 0)
        true
    } catch (e: Exception) {
        false
    }

    private fun hasAccess(): Boolean {
        val enabled = Settings.Secure.getString(
            context.contentResolver, "enabled_notification_listeners"
        ) ?: return false
        val me = ComponentName(context, KawaiiMediaListener::class.java)
        return enabled.split(":").any {
            ComponentName.unflattenFromString(it) == me
        }
    }

    /** O controle do YouTube Music, se ele estiver aberto (tocando ou pausado). */
    private fun controller(): MediaController? {
        if (!hasAccess()) return null
        val msm = context.getSystemService(Context.MEDIA_SESSION_SERVICE) as MediaSessionManager
        val me = ComponentName(context, KawaiiMediaListener::class.java)
        return msm.getActiveSessions(me).firstOrNull { it.packageName == PACKAGE }
    }

    private fun control(action: (MediaController) -> Unit): Boolean {
        val c = controller() ?: return false
        action(c)
        return true
    }

    /** Abre a música no YouTube Music, que começa a tocar sozinho. */
    private fun play(videoId: String): Boolean {
        val intent = Intent(
            Intent.ACTION_VIEW,
            Uri.parse("https://music.youtube.com/watch?v=$videoId")
        ).setPackage(PACKAGE).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        return try {
            context.startActivity(intent)
            true
        } catch (e: ActivityNotFoundException) {
            false
        }
    }

    private fun state(): Map<String, Any?>? {
        val c = controller() ?: return null
        val meta = c.metadata
        val ps = c.playbackState
        val playing = ps?.state == PlaybackState.STATE_PLAYING ||
            ps?.state == PlaybackState.STATE_BUFFERING
        var position = ps?.position ?: 0L
        if (ps != null && ps.state == PlaybackState.STATE_PLAYING &&
            ps.lastPositionUpdateTime > 0
        ) {
            val since = SystemClock.elapsedRealtime() - ps.lastPositionUpdateTime
            position += (since * ps.playbackSpeed).toLong()
        }
        return mapOf(
            "title" to meta?.getString(MediaMetadata.METADATA_KEY_TITLE),
            "artist" to meta?.getString(MediaMetadata.METADATA_KEY_ARTIST),
            "durationMs" to (meta?.getLong(MediaMetadata.METADATA_KEY_DURATION) ?: 0L),
            "positionMs" to position,
            "playing" to playing,
        )
    }
}
