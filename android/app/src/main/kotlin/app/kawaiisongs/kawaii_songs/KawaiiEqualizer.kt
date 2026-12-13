package app.kawaiisongs.kawaii_songs

import android.media.audiofx.Equalizer
import android.util.Log
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Equalizador do Android preso à sessão de áudio do tocador.
 *
 * Alguns celulares não deixam criar o equalizador (ou outro app já tomou
 * conta dele). Por isso todo erro vira uma resposta de erro para o Dart, e o
 * app continua tocando normalmente, só sem equalizador.
 */
object KawaiiEqualizer {
    const val CHANNEL = "app.kawaiisongs/equalizer"
    private const val TAG = "KawaiiSongs"

    private var eq: Equalizer? = null
    private var session = 0
    private var enabled = false
    private val gains = HashMap<Int, Double>()

    fun handle(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "attach" -> {
                    attach(call.argument<Int>("session") ?: 0)
                    result.success(describe())
                }
                "setEnabled" -> {
                    enabled = call.argument<Boolean>("enabled") ?: false
                    eq?.setEnabled(enabled)
                    result.success(null)
                }
                "setGain" -> {
                    val band = call.argument<Int>("band") ?: 0
                    val db = call.argument<Double>("db") ?: 0.0
                    gains[band] = db
                    applyGain(band, db)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        } catch (e: Throwable) {
            Log.w(TAG, "equalizador: ${call.method} falhou", e)
            result.error("equalizer", e.toString(), null)
        }
    }

    private fun attach(newSession: Int) {
        if (newSession == 0) throw IllegalStateException("sem sessão de áudio")
        if (eq != null && newSession == session) return
        release()
        val e = Equalizer(0, newSession)
        eq = e
        session = newSession
        // Sessão nova (o tocador recomeçou): aplica de novo o que já estava escolhido.
        for ((band, db) in gains) applyGain(band, db)
        e.setEnabled(enabled)
    }

    private fun applyGain(band: Int, db: Double) {
        val e = eq ?: return
        if (band < 0 || band >= e.numberOfBands) return
        val range = e.bandLevelRange
        val mb = (db * 100).toInt().coerceIn(range[0].toInt(), range[1].toInt())
        e.setBandLevel(band.toShort(), mb.toShort())
    }

    private fun describe(): Map<String, Any> {
        val e = eq ?: throw IllegalStateException("equalizador não criado")
        val range = e.bandLevelRange
        return mapOf(
            // Hz (o Android devolve em miliHertz) e dB (devolve em milibéis).
            "bands" to (0 until e.numberOfBands).map { e.getCenterFreq(it.toShort()) / 1000.0 },
            "minDb" to range[0] / 100.0,
            "maxDb" to range[1] / 100.0,
        )
    }

    private fun release() {
        try {
            eq?.release()
        } catch (e: Throwable) {
            Log.w(TAG, "equalizador: release falhou", e)
        }
        eq = null
        session = 0
    }
}
