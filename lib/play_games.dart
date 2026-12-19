import 'package:flutter/foundation.dart';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

const _leaderboard3X3 = 'CgkI25T8-IoFEAIQBQ';
const _leaderboard4X4 = 'CgkI25T8-IoFEAIQBg';
const _leaderboard5X5 = 'CgkI25T8-IoFEAIQBw';

class PlayGames {
  /// Returns the key to a leaderboard
  /// of a puzzle
  static String? getLeaderboardOfSize(int size) {
    String? id;
    if (size == 3) {
      id = _leaderboard3X3;
    } else if (size == 4) {
      id = _leaderboard4X4;
    } else if (size == 5) {
      id = _leaderboard5X5;
    }

    return id;
  }
}

class PlayGamesContainer extends StatefulWidget {
  final Widget child;

  const PlayGamesContainer({super.key, required this.child});

  static PlayGamesContainerState of(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<_InheritedStateContainer>()!
        .data;
  }

  @override
  PlayGamesContainerState createState() => PlayGamesContainerState();
}

class PlayGamesContainerState extends State<PlayGamesContainer> {
  static const playGames = MethodChannel(
    'com.artemchep.flutter/google_play_games',
  );

  bool? isSupported = false;

  @override
  void initState() {
    super.initState();

    () async {
      final result = await () async {
        if (_isSupportedInternal()) {
          try {
            return await playGames.invokeMethod("isSupported");
          } on PlatformException {
            // The service can be unavailable while playing offline.
          }
        }
        return false;
      }();

      if (!mounted) return;
      setState(() {
        isSupported = result;
      });
    }();
  }

  void submitScore({required String? key, required int time}) async {
    if (isSupported == true) {
      try {
        await playGames.invokeMethod('submitScore', <String, dynamic>{
          'id': key,
          'score': time,
        });
      } on PlatformException {
        // The service can be unavailable while playing offline.
      }
    }
  }

  void showLeaderboard({required String? key}) async {
    if (isSupported == true) {
      try {
        await playGames.invokeMethod("showLeaderboard", <String, dynamic>{
          'id': key,
        });
      } on PlatformException {
        // The service can be unavailable while playing offline.
      }
    }
  }

  bool _isSupportedInternal() =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      appFlavor == 'playstore';

  // So the WidgetTree is actually
  // AppStateContainer --> InheritedStateContainer --> The rest of an app.
  @override
  Widget build(BuildContext context) {
    return _InheritedStateContainer(data: this, child: widget.child);
  }
}

class _InheritedStateContainer extends InheritedWidget {
  final PlayGamesContainerState data;

  const _InheritedStateContainer({required this.data, required super.child});

  @override
  bool updateShouldNotify(_InheritedStateContainer old) => true;
}
