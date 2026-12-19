package com.artemchep.fifteenpuzzle

import android.app.Activity
import com.google.android.gms.common.ConnectionResult
import com.google.android.gms.common.GoogleApiAvailability
import com.google.android.gms.games.PlayGames
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import kotlinx.coroutines.tasks.await
import kotlinx.coroutines.withTimeout

// The Play Games v2 SDK auto-initializes via its manifest's PlayGamesInitProvider.
internal class PlayGamesHandler(private val activity: Activity) : MethodChannel.MethodCallHandler {
    private val scope = MainScope()

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isSupported" -> {
                val availability = GoogleApiAvailability.getInstance()
                result.success(availability.isGooglePlayServicesAvailable(activity) == ConnectionResult.SUCCESS)
            }
            "signIn" -> request(result) { authenticate(interactive = true) }
            "showLeaderboard", "submitScore" -> {
                val args = call.arguments as? Map<*, *>
                val id = args?.get("id") as? String
                val score = when (val raw = args?.get("score")) {
                    is Long -> raw
                    is Int -> raw.toLong()
                    else -> null
                }
                val show = call.method == "showLeaderboard"
                if (id.isNullOrBlank() || (!show && (score == null || score < 0))) {
                    return result.error("ERROR_INVALID_ARGS", null, null)
                }
                request(result) {
                    // Solving a puzzle must never interrupt victory with a sign-in prompt.
                    check(authenticate(interactive = show)) { "Not signed in" }
                    val leaderboards = PlayGames.getLeaderboardsClient(activity)
                    if (show) {
                        val intent = leaderboards.getLeaderboardIntent(id).await()
                        check(!activity.isFinishing && !activity.isDestroyed)
                        activity.startActivity(intent)
                    } else {
                        leaderboards.submitScoreImmediate(id, requireNotNull(score)).await()
                    }
                    null
                }
            }
            else -> result.notImplemented()
        }
    }

    private suspend fun authenticate(interactive: Boolean): Boolean {
        val client = PlayGames.getGamesSignInClient(activity)
        if (client.isAuthenticated().await().isAuthenticated) return true
        return interactive && client.signIn().await().isAuthenticated
    }

    private fun request(result: MethodChannel.Result, action: suspend () -> Any?) {
        scope.launch(Dispatchers.Main.immediate) {
            val response = try {
                withTimeout(60_000) { action() }
            } catch (e: CancellationException) {
                return@launch result.error("ERROR_CANCELED", null, null)
            } catch (e: Exception) {
                return@launch result.error("ERROR_PLAY_GAMES", e.message, null)
            }
            result.success(response)
        }
    }

    fun close() = scope.cancel()
}
