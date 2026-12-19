package com.artemchep.fifteenpuzzle

import android.app.Activity
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

internal class PlayGamesHandler(
    @Suppress("UNUSED_PARAMETER") activity: Activity,
) : MethodChannel.MethodCallHandler {
    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isSupported" -> result.success(false)
            else -> result.notImplemented()
        }
    }

    fun close() = Unit
}
