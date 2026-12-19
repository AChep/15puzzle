package com.artemchep.fifteenpuzzle

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var gamesChannel: MethodChannel? = null
    private var games: PlayGamesHandler? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        games = PlayGamesHandler(this)
        gamesChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.artemchep.flutter/google_play_games",
        ).apply { setMethodCallHandler(games) }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        gamesChannel?.setMethodCallHandler(null)
        gamesChannel = null
        games?.close()
        games = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
