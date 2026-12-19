import 'package:fifteenpuzzle/data/result.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Only created on a Play build with a working native games service.
class PlayGames {
  const PlayGames._(this._channel);

  static const _ids = {
    3: 'CgkI25T8-IoFEAIQBQ',
    4: 'CgkI25T8-IoFEAIQBg',
    5: 'CgkI25T8-IoFEAIQBw',
  };
  final MethodChannel _channel;

  static Future<PlayGames?> connect({
    String? flavor = appFlavor,
    MethodChannel channel = const MethodChannel(
      'com.artemchep.flutter/google_play_games',
    ),
  }) async {
    if (kIsWeb ||
        defaultTargetPlatform != TargetPlatform.android ||
        flavor != 'playstore') {
      return null;
    }
    try {
      if (await channel.invokeMethod<bool>('isSupported') == true) {
        return PlayGames._(channel);
      }
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
    return null;
  }

  Future<bool> submit(Result result) => result.eligibleForRanking
      ? _invoke('submitScore', result.size, score: result.time)
      : Future.value(false);
  Future<bool> show(int size) => _invoke('showLeaderboard', size);

  Future<bool> _invoke(String method, int size, {int? score}) async {
    final id = _ids[size];
    if (id == null || (score != null && score <= 0)) return false;
    try {
      await _channel.invokeMethod<void>(method, {'id': id, 'score': ?score});
      return true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
