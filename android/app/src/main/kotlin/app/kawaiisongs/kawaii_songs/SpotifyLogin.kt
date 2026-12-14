package app.kawaiisongs.kawaii_songs

import android.app.Activity
import android.content.Intent
import com.spotify.sdk.android.auth.AuthorizationClient
import com.spotify.sdk.android.auth.AuthorizationRequest
import com.spotify.sdk.android.auth.AuthorizationResponse
import com.spotify.sdk.android.auth.PKCEInformationFactory
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

// Login do Spotify que dura: pede um "código" com PKCE (o jeito oficial para
// apps sem segredo). O Dart troca o código por uma chave que se renova
// sozinha, então não é preciso entrar de novo a cada hora.
object SpotifyLogin {
    const val CHANNEL = "kawaii/spotify_login"
    private const val REQUEST_CODE = 4242

    private var pending: MethodChannel.Result? = null
    private var verifier: String? = null

    fun handle(activity: Activity, call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "authorize") {
            result.notImplemented()
            return
        }
        val clientId = call.argument<String>("clientId")
        val redirect = call.argument<String>("redirectUrl")
        val scopes = call.argument<String>("scopes") ?: ""
        if (clientId.isNullOrBlank() || redirect.isNullOrBlank()) {
            result.error("bad_args", "clientId/redirectUrl vazios", null)
            return
        }
        pending?.error("cancelled", "outro login começou", null)
        val pkce = try {
            PKCEInformationFactory.create()
        } catch (e: Exception) {
            result.error("pkce", e.message, null)
            return
        }
        pending = result
        verifier = pkce.verifier
        val request = AuthorizationRequest.Builder(clientId, AuthorizationResponse.Type.CODE, redirect)
            .setScopes(scopes.split(",").map { it.trim() }.filter { it.isNotEmpty() }.toTypedArray())
            .setPkceInformation(pkce)
            .build()
        AuthorizationClient.openLoginActivity(activity, REQUEST_CODE, request)
    }

    /** true se a resposta era nossa. */
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST_CODE) return false
        val result = pending ?: return true
        val v = verifier
        pending = null
        verifier = null
        val response = AuthorizationClient.getResponse(resultCode, data)
        when (response.type) {
            AuthorizationResponse.Type.CODE ->
                result.success(mapOf("code" to response.code, "verifier" to v))
            AuthorizationResponse.Type.TOKEN ->
                result.success(mapOf(
                    "accessToken" to response.accessToken,
                    "expiresIn" to response.expiresIn,
                    "refreshToken" to response.refreshToken,
                ))
            AuthorizationResponse.Type.ERROR ->
                result.error("auth", response.error ?: "erro", null)
            else -> result.error("cancelled", "login cancelado", null)
        }
        return true
    }
}
