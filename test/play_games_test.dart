import 'package:fifteenpuzzle/data/result.dart';
import 'package:fifteenpuzzle/play_games.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('test.games');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];
  setUp(() {
    calls.clear();
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return call.method == 'isSupported' ? true : null;
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('unsupported flavors never contact Play Games', () async {
    expect(
      await PlayGames.connect(flavor: 'opensource', channel: channel),
      isNull,
    );
    expect(calls, isEmpty);
    messenger.setMockMethodCallHandler(channel, (call) async => false);
    expect(
      await PlayGames.connect(flavor: 'playstore', channel: channel),
      isNull,
    );
  });

  test('submit and display the correct leaderboard in milliseconds', () async {
    final games = (await PlayGames.connect(
      flavor: 'playstore',
      channel: channel,
    ))!;
    for (final entry in {
      3: 'CgkI25T8-IoFEAIQBQ',
      4: 'CgkI25T8-IoFEAIQBg',
      5: 'CgkI25T8-IoFEAIQBw',
    }.entries) {
      expect(
        await games.submit(Result(size: entry.key, steps: 15, time: 12345)),
        isTrue,
      );
      expect(calls.last.method, 'submitScore');
      expect(calls.last.arguments, {'id': entry.value, 'score': 12345});
      expect(await games.show(entry.key), isTrue);
      expect(calls.last.method, 'showLeaderboard');
      expect(calls.last.arguments, {'id': entry.value});
    }
    expect(await games.show(6), isFalse);
    expect(calls, hasLength(7));
  });

  test('offline, canceled and detached channels are recoverable', () async {
    final games = (await PlayGames.connect(
      flavor: 'playstore',
      channel: channel,
    ))!;
    messenger.setMockMethodCallHandler(
      channel,
      (call) async => throw PlatformException(code: 'offline'),
    );
    expect(
      await games.submit(const Result(size: 4, steps: 2, time: 900)),
      isFalse,
    );
    expect(await games.show(4), isFalse);
    messenger.setMockMethodCallHandler(channel, null);
    expect(await games.show(4), isFalse);
  });
}
